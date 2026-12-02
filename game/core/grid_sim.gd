class_name GridSim
extends RefCounted
## Deterministic, node-free grid simulation for Ruinbound.
##
## Everything that decides the outcome of a level lives here: player movement,
## boulder gravity/rolling/crushing, keys and doors, hazards, enemies, plates and
## pits. Rendering, audio and input only *observe* this class (via `events`), so it
## can be unit tested and brute-force solved headlessly.

# --- Static tiles -----------------------------------------------------------
const T_FLOOR := 0
const T_WALL := 1
const T_BUSH := 2
const T_GOLD_DOOR := 3
const T_SILVER_DOOR := 4
const T_CHECKPOINT := 5
const T_EXIT := 6
const T_SPIKE_A := 7
const T_SPIKE_B := 8
const T_FIRE_R := 9
const T_FIRE_L := 10
const T_PLATE := 11
const T_GATE := 12
const T_PIT := 13
const T_CRACKED := 14
const T_FIRE_D := 15
const T_FIRE_U := 16
# v2 tiles
const T_ICE := 17        # slippery: the player and pushed boulders slide until blocked
const T_PLATE_B := 18    # channel-B plate (opens channel-B gates only)
const T_GATE_B := 19
const T_QUICKSAND := 20  # safe to cross, deadly to linger on; boulders sink and fill it
const T_RUBBLE := 21     # solid; a falling boulder smashes it to floor
const T_MAGMA_A := 22    # lava vent, erupts on phase A
const T_MAGMA_B := 23    # lava vent, erupts on phase B
const T_CUR_U := 24      # water currents: carry the player (and resting boulders)
const T_CUR_D := 25
const T_CUR_L := 26
const T_CUR_R := 27

# --- Objects (one per cell) -------------------------------------------------
const O_NONE := 0
const O_BOULDER := 1
const O_DIAMOND := 2
const O_RED := 3
const O_GKEY := 4
const O_SKEY := 5
const O_CHEST := 6
const O_CHEST_RARE := 7
const O_CHEST_SECRET := 8

# --- Enemies ----------------------------------------------------------------
const E_SNAKE := 1   # patrols horizontally
const E_BEETLE := 2  # patrols vertically
const E_SPIDER := 3  # walks forward, turns clockwise when blocked

# --- Directions / inputs ----------------------------------------------------
const NONE := 0
const UP := 1
const DOWN := 2
const LEFT := 3
const RIGHT := 4
const DIRS := [Vector2i.ZERO, Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

# --- Timing (in ticks) ------------------------------------------------------
const SPIKE_PERIOD := 8      # spikes A up for ticks 0..3, B up for 4..7
const FIRE_PERIOD := 10      # flames burn during the last FIRE_ON ticks of the cycle
const FIRE_ON := 3
const FIRE_RANGE := 3
const ENEMY_EVERY := 2       # enemies step every 2nd tick
const MAGMA_PERIOD := 12     # vent A erupts on ticks 0..3, vent B on 6..9 of the cycle
const MAGMA_ON := 4
const CYCLE_LCM := 120       # lcm(8, 10, 2, 12) used by the solver's state key
const SINK_TICKS := 3        # standing still on one quicksand cell for 2 ticks after arriving = death

const LEGEND := {
	"#": [T_WALL, O_NONE], ".": [T_FLOOR, O_NONE], " ": [T_FLOOR, O_NONE],
	"%": [T_BUSH, O_NONE], "o": [T_FLOOR, O_BOULDER], "d": [T_FLOOR, O_DIAMOND],
	"r": [T_FLOOR, O_RED], "k": [T_FLOOR, O_GKEY], "K": [T_GOLD_DOOR, O_NONE],
	"j": [T_FLOOR, O_SKEY], "J": [T_SILVER_DOOR, O_NONE], "C": [T_CHECKPOINT, O_NONE],
	"X": [T_EXIT, O_NONE], "^": [T_SPIKE_A, O_NONE], "v": [T_SPIKE_B, O_NONE],
	">": [T_FIRE_R, O_NONE], "<": [T_FIRE_L, O_NONE], "W": [T_FIRE_D, O_NONE],
	"M": [T_FIRE_U, O_NONE], "_": [T_PLATE, O_NONE], "=": [T_GATE, O_NONE],
	"O": [T_PIT, O_NONE], "~": [T_CRACKED, O_NONE], "h": [T_FLOOR, O_CHEST],
	"P": [T_FLOOR, O_NONE], "s": [T_FLOOR, O_NONE], "b": [T_FLOOR, O_NONE],
	"S": [T_BUSH, O_RED],  # red gem hidden inside a bush (secret)
	# v2
	"i": [T_ICE, O_NONE], ":": [T_PLATE_B, O_NONE], "|": [T_GATE_B, O_NONE],
	"q": [T_QUICKSAND, O_NONE], "x": [T_RUBBLE, O_NONE], "m": [T_MAGMA_A, O_NONE],
	"w": [T_MAGMA_B, O_NONE], "8": [T_CUR_U, O_NONE], "2": [T_CUR_D, O_NONE],
	"4": [T_CUR_L, O_NONE], "6": [T_CUR_R, O_NONE], "H": [T_FLOOR, O_CHEST_RARE],
	"G": [T_BUSH, O_CHEST_SECRET], "a": [T_FLOOR, O_NONE],
	"I": [T_ICE, O_DIAMOND], "e": [T_ICE, O_BOULDER],
}

var w := 0
var h := 0
var tiles := PackedByteArray()
var objs := PackedByteArray()
var falling := PackedByteArray()
var oid := PackedInt32Array()      # stable ids so the renderer can tween objects
var next_id := 1
var enemies: Array = []            # [{id,type,x,y,dir,alive}]

var px := 0
var py := 0
var facing := DOWN
var alive := true
var won := false
var death_cause := ""

var t := 0
var diamonds := 0
var reds := 0
var gold_keys := 0
var silver_keys := 0
var lives_gained := 0
var quota := 0
var total_diamonds := 0
var total_reds := 0
var gates_open := false
var gates_open_b := false
var slide := PackedByteArray()     # per-cell slide direction of a sliding boulder (ice)
var player_slide := NONE           # direction the player is sliding on ice
var sink := 0                      # consecutive ticks on the same quicksand cell
var relics := 0                    # treasures from rare/secret chests
var _moved_this_tick := false
var cycle := 1                     # lcm of the periods of the hazards present (solver state key)
var _just_pushed := -1             # cell of the boulder pushed this tick (no slide/drift until next tick)

var events: Array = []

# ---------------------------------------------------------------------------
static func from_rows(rows: Array, level_quota: int) -> GridSim:
	var s := GridSim.new()
	s.h = rows.size()
	for r in rows:
		s.w = max(s.w, String(r).length())
	var n := s.w * s.h
	s.tiles.resize(n)
	s.objs.resize(n)
	s.falling.resize(n)
	s.oid.resize(n)
	s.slide.resize(n)
	for y in s.h:
		var row: String = rows[y]
		for x in s.w:
			var ch := row[x] if x < row.length() else "#"
			if not LEGEND.has(ch):
				push_error("Unknown map char '%s' at %d,%d" % [ch, x, y])
				ch = "#"
			var def: Array = LEGEND[ch]
			var i := y * s.w + x
			s.tiles[i] = def[0]
			s.objs[i] = def[1]
			s.falling[i] = 0
			s.oid[i] = 0
			s.slide[i] = 0
			if def[1] != O_NONE:
				s.oid[i] = s.next_id
				s.next_id += 1
				if def[1] == O_DIAMOND:
					s.total_diamonds += 1
				elif def[1] == O_RED:
					s.total_reds += 1
			match ch:
				"P":
					s.px = x
					s.py = y
				"s":
					s.enemies.append({"id": s.next_id, "type": E_SNAKE, "x": x, "y": y, "dir": RIGHT, "alive": true})
					s.next_id += 1
				"b":
					s.enemies.append({"id": s.next_id, "type": E_BEETLE, "x": x, "y": y, "dir": DOWN, "alive": true})
					s.next_id += 1
				"a":
					s.enemies.append({"id": s.next_id, "type": E_SPIDER, "x": x, "y": y, "dir": RIGHT, "alive": true})
					s.next_id += 1
	s.quota = level_quota if level_quota > 0 else s.total_diamonds
	s._compute_cycle()
	s._update_gates()
	return s


func clone() -> GridSim:
	var s := GridSim.new()
	s.load_state(save_state())
	return s


func save_state() -> Dictionary:
	var en: Array = []
	for e in enemies:
		en.append(e.duplicate())
	return {
		"w": w, "h": h, "tiles": tiles.duplicate(), "objs": objs.duplicate(),
		"falling": falling.duplicate(), "oid": oid.duplicate(), "next_id": next_id,
		"enemies": en, "px": px, "py": py, "facing": facing, "alive": alive, "won": won,
		"t": t, "diamonds": diamonds, "reds": reds, "gold_keys": gold_keys,
		"silver_keys": silver_keys, "lives_gained": lives_gained, "quota": quota,
		"total_diamonds": total_diamonds, "total_reds": total_reds, "gates_open": gates_open,
		"gates_open_b": gates_open_b, "slide": slide.duplicate(), "player_slide": player_slide,
		"sink": sink, "relics": relics,
	}


func load_state(d: Dictionary) -> void:
	w = d.w; h = d.h
	tiles = d.tiles.duplicate(); objs = d.objs.duplicate()
	falling = d.falling.duplicate(); oid = d.oid.duplicate()
	next_id = d.next_id
	enemies = []
	for e in d.enemies:
		enemies.append(e.duplicate())
	px = d.px; py = d.py; facing = d.facing; alive = d.alive; won = d.won
	t = d.t; diamonds = d.diamonds; reds = d.reds; gold_keys = d.gold_keys
	silver_keys = d.silver_keys; lives_gained = d.lives_gained; quota = d.quota
	total_diamonds = d.total_diamonds; total_reds = d.total_reds; gates_open = d.gates_open
	# v2 keys (absent in snapshots written by v1.0 -> safe defaults)
	gates_open_b = d.get("gates_open_b", false)
	player_slide = int(d.get("player_slide", NONE))
	sink = int(d.get("sink", 0))
	relics = int(d.get("relics", 0))
	if d.has("slide"):
		slide = d.slide.duplicate()
	else:
		slide = PackedByteArray()
		slide.resize(w * h)
	death_cause = ""
	events = []
	_compute_cycle()


## Compact key used by the solver to deduplicate states.
func state_key() -> String:
	var b := PackedByteArray()
	b.append_array(tiles)
	b.append_array(objs)
	b.append_array(falling)
	b.append_array(slide)
	for e in enemies:
		if e.alive:
			b.append(e.x); b.append(e.y); b.append(e.dir)
	b.append(px); b.append(py)
	b.append(diamonds); b.append(reds); b.append(gold_keys); b.append(silver_keys)
	b.append(t % cycle)
	b.append(player_slide); b.append(sink); b.append(1 if gates_open_b else 0); b.append(1 if gates_open else 0)
	return b.hex_encode()

func _compute_cycle() -> void:
	var c := 1
	if not enemies.is_empty():
		c = _lcm(c, ENEMY_EVERY)
	for tl in tiles:
		if tl == T_SPIKE_A or tl == T_SPIKE_B:
			c = _lcm(c, SPIKE_PERIOD)
		elif is_fire_tile(tl):
			c = _lcm(c, FIRE_PERIOD)
		elif tl == T_MAGMA_A or tl == T_MAGMA_B:
			c = _lcm(c, MAGMA_PERIOD)
	cycle = c


static func _lcm(a: int, b: int) -> int:
	var x := a
	var y := b
	while y != 0:
		var tmp := y
		y = x % y
		x = tmp
	return a / x * b

# --- Queries ----------------------------------------------------------------
func idx(x: int, y: int) -> int:
	return y * w + x

func inb(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h

func tile(x: int, y: int) -> int:
	return tiles[y * w + x] if inb(x, y) else T_WALL

func obj(x: int, y: int) -> int:
	return objs[y * w + x] if inb(x, y) else O_NONE

func exit_open() -> bool:
	return diamonds >= quota

func enemy_at(x: int, y: int) -> int:
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		if e.alive and e.x == x and e.y == y:
			return i
	return -1

func spikes_up(tl: int, tick: int = -1) -> bool:
	var tt := t if tick < 0 else tick
	var ph := tt % SPIKE_PERIOD
	if tl == T_SPIKE_A:
		return ph < SPIKE_PERIOD / 2
	if tl == T_SPIKE_B:
		return ph >= SPIKE_PERIOD / 2
	return false

## Lava vents: A erupts on cycle ticks 0..3, B on 6..9 (two safe gaps per cycle).
func magma_hot(tl: int, tick: int = -1) -> bool:
	var tt := t if tick < 0 else tick
	var ph := tt % MAGMA_PERIOD
	if tl == T_MAGMA_A:
		return ph < MAGMA_ON
	if tl == T_MAGMA_B:
		return ph >= MAGMA_PERIOD / 2 and ph < MAGMA_PERIOD / 2 + MAGMA_ON
	return false

## True one tick before a vent erupts (renderer shows a glow warning).
func magma_warning(tl: int, tick: int = -1) -> bool:
	var tt := t if tick < 0 else tick
	return magma_hot(tl, tt + 1) and not magma_hot(tl, tt)

func fire_active(tick: int = -1) -> bool:
	var tt := t if tick < 0 else tick
	return (tt % FIRE_PERIOD) >= FIRE_PERIOD - FIRE_ON

func fire_warning(tick: int = -1) -> bool:
	var tt := t if tick < 0 else tick
	return (tt % FIRE_PERIOD) == FIRE_PERIOD - FIRE_ON - 1

func is_fire_tile(tl: int) -> bool:
	return tl == T_FIRE_R or tl == T_FIRE_L or tl == T_FIRE_D or tl == T_FIRE_U

func is_current(tl: int) -> bool:
	return tl >= T_CUR_U and tl <= T_CUR_R

func current_dir(tl: int) -> int:
	match tl:
		T_CUR_U: return UP
		T_CUR_D: return DOWN
		T_CUR_L: return LEFT
		T_CUR_R: return RIGHT
	return NONE

func is_chest(o: int) -> bool:
	return o == O_CHEST or o == O_CHEST_RARE or o == O_CHEST_SECRET

func fire_dir(tl: int) -> Vector2i:
	match tl:
		T_FIRE_R: return Vector2i(1, 0)
		T_FIRE_L: return Vector2i(-1, 0)
		T_FIRE_D: return Vector2i(0, 1)
		T_FIRE_U: return Vector2i(0, -1)
	return Vector2i.ZERO

## Tiles an object or creature may occupy (ignores what is standing there).
func tile_open(tl: int) -> bool:
	match tl:
		T_FLOOR, T_CHECKPOINT, T_SPIKE_A, T_SPIKE_B, T_PLATE, T_CRACKED, T_ICE, T_PLATE_B, T_MAGMA_A, T_MAGMA_B, T_CUR_U, T_CUR_D, T_CUR_L, T_CUR_R:
			return true
		T_GATE:
			return gates_open
		T_GATE_B:
			return gates_open_b
	return false

## Tiles that swallow a boulder and turn into floor.
func swallows(tl: int) -> bool:
	return tl == T_PIT or tl == T_QUICKSAND

## Cell is completely free for a boulder to move into (pits/quicksand included: they swallow it).
func free_for_boulder(x: int, y: int) -> bool:
	if not inb(x, y):
		return false
	var tl := tile(x, y)
	if not (tile_open(tl) or swallows(tl)):
		return false
	if obj(x, y) != O_NONE:
		return false
	if x == px and y == py and alive:
		return false
	return enemy_at(x, y) < 0

## Cells currently covered by flame jets.
func flame_cells() -> Array:
	var out: Array = []
	if not fire_active():
		return out
	for y in h:
		for x in w:
			var tl := tiles[y * w + x]
			if is_fire_tile(tl):
				var d := fire_dir(tl)
				var c := Vector2i(x, y) + d
				for _r in FIRE_RANGE:
					if not inb(c.x, c.y):
						break
					var ct := tile(c.x, c.y)
					if not tile_open(ct) and not swallows(ct):
						break
					if obj(c.x, c.y) != O_NONE:
						break
					out.append(c)
					c += d
	return out

## Direction the player is being carried in this tick (ice slide or water
## current), or NONE when the player is free to act. Input is ignored while forced.
func forced_dir() -> int:
	if not alive or won:
		return NONE
	var tl := tile(px, py)
	if is_current(tl):
		var cd := current_dir(tl)
		if _can_drift(cd):
			return cd
	if player_slide != NONE and tl == T_ICE and _can_drift(player_slide):
		return player_slide
	return NONE

## Pure check: can the player be carried one cell in `dir` (no pushing, no doors, no brush).
func _can_drift(dir: int) -> bool:
	var d: Vector2i = DIRS[dir]
	var nx := px + d.x
	var ny := py + d.y
	if not inb(nx, ny):
		return false
	var tl := tile(nx, ny)
	if tl == T_EXIT:
		return exit_open()
	if not tile_open(tl) and tl != T_QUICKSAND:
		return false
	var ob := obj(nx, ny)
	return ob != O_BOULDER

# --- Mutation helpers ------------------------------------------------------
func _set_tile(x: int, y: int, tl: int) -> void:
	tiles[idx(x, y)] = tl
	events.append({"e": "tile", "x": x, "y": y, "tile": tl})

func _move_obj(x: int, y: int, nx: int, ny: int, kind: String) -> void:
	var a := idx(x, y)
	var b := idx(nx, ny)
	var id := oid[a]
	var ty := objs[a]
	objs[b] = ty; oid[b] = id; falling[b] = falling[a]; slide[b] = slide[a]
	objs[a] = O_NONE; oid[a] = 0; falling[a] = 0; slide[a] = 0
	events.append({"e": "move", "id": id, "type": ty, "from": Vector2i(x, y), "to": Vector2i(nx, ny), "kind": kind})
	var tb := tile(nx, ny)
	if swallows(tb):
		# The pit / quicksand swallows the boulder and becomes solid ground.
		objs[b] = O_NONE; oid[b] = 0; falling[b] = 0; slide[b] = 0
		tiles[b] = T_FLOOR
		events.append({"e": "fill_pit", "id": id, "x": nx, "y": ny, "sand": tb == T_QUICKSAND})
		events.append({"e": "tile", "x": nx, "y": ny, "tile": T_FLOOR})

func _remove_obj(x: int, y: int) -> void:
	var a := idx(x, y)
	objs[a] = O_NONE; oid[a] = 0; falling[a] = 0; slide[a] = 0

func _kill_player(cause: String) -> void:
	if not alive:
		return
	alive = false
	death_cause = cause
	player_slide = NONE
	events.append({"e": "player_die", "cause": cause, "x": px, "y": py})

# --- Tick -------------------------------------------------------------------
## Advances the world by one tick using `input_dir` (NONE/UP/DOWN/LEFT/RIGHT).
## While the player is carried by ice or a current, `input_dir` is ignored.
func step(input_dir: int) -> void:
	events = []
	if not alive or won:
		return
	if slide.size() != w * h:
		slide.resize(w * h)
	t += 1
	var fd := forced_dir()
	var dir := input_dir
	if fd != NONE:
		dir = fd
		events.append({"e": "drift", "dir": fd, "kind": "current" if is_current(tile(px, py)) else "ice"})
	_moved_this_tick = false
	_just_pushed = -1
	_player_phase(dir, fd != NONE)
	if _moved_this_tick and tile(px, py) == T_ICE and alive:
		player_slide = dir
	else:
		player_slide = NONE
	if won:
		return
	_physics_phase()
	if t % ENEMY_EVERY == 0:
		_enemy_phase()
	_update_gates()
	_hazard_phase()


func _player_phase(dir: int, forced: bool = false) -> void:
	if dir == NONE:
		return
	facing = dir
	var d: Vector2i = DIRS[dir]
	var nx := px + d.x
	var ny := py + d.y
	if not inb(nx, ny):
		events.append({"e": "bump"})
		return
	var tl := tile(nx, ny)
	var ob := obj(nx, ny)
	var can_enter := false
	match tl:
		T_WALL, T_PIT, T_FIRE_R, T_FIRE_L, T_FIRE_D, T_FIRE_U, T_RUBBLE:
			can_enter = false
		T_BUSH:
			_set_tile(nx, ny, T_FLOOR)
			events.append({"e": "bush", "x": nx, "y": ny})
			can_enter = true
		T_GOLD_DOOR:
			if gold_keys > 0:
				gold_keys -= 1
				_set_tile(nx, ny, T_FLOOR)
				events.append({"e": "unlock", "key": "gold", "x": nx, "y": ny})
			else:
				events.append({"e": "locked", "key": "gold"})
			return
		T_SILVER_DOOR:
			if silver_keys > 0:
				silver_keys -= 1
				_set_tile(nx, ny, T_FLOOR)
				events.append({"e": "unlock", "key": "silver", "x": nx, "y": ny})
			else:
				events.append({"e": "locked", "key": "silver"})
			return
		T_GATE:
			can_enter = gates_open
		T_GATE_B:
			can_enter = gates_open_b
		T_EXIT:
			if exit_open():
				_leave_cell()
				px = nx; py = ny
				won = true
				_moved_this_tick = true
				events.append({"e": "player_move", "x": px, "y": py, "dir": dir})
				events.append({"e": "win"})
			else:
				events.append({"e": "exit_closed"})
			return
		_:
			can_enter = true
	if not can_enter:
		events.append({"e": "bump"})
		return
	# Objects in the way
	match ob:
		O_BOULDER:
			if forced or d.y != 0 or falling[idx(nx, ny)] == 1:
				events.append({"e": "bump"})
				return
			var bx := nx + d.x
			if free_for_boulder(bx, ny):
				_move_obj(nx, ny, bx, ny, "push")
				if obj(bx, ny) == O_BOULDER:
					_just_pushed = idx(bx, ny)
					if tile(bx, ny) == T_ICE:
						slide[idx(bx, ny)] = dir
				events.append({"e": "push", "x": bx, "y": ny})
			else:
				events.append({"e": "bump"})
				return
		O_DIAMOND:
			diamonds += 1
			events.append({"e": "collect", "what": "diamond", "id": oid[idx(nx, ny)], "x": nx, "y": ny})
			if diamonds == quota:
				events.append({"e": "exit_open"})
			_remove_obj(nx, ny)
		O_RED:
			reds += 1
			events.append({"e": "collect", "what": "red", "id": oid[idx(nx, ny)], "x": nx, "y": ny})
			_remove_obj(nx, ny)
		O_GKEY:
			gold_keys += 1
			events.append({"e": "collect", "what": "gold_key", "id": oid[idx(nx, ny)], "x": nx, "y": ny})
			_remove_obj(nx, ny)
		O_SKEY:
			silver_keys += 1
			events.append({"e": "collect", "what": "silver_key", "id": oid[idx(nx, ny)], "x": nx, "y": ny})
			_remove_obj(nx, ny)
		O_CHEST, O_CHEST_RARE, O_CHEST_SECRET:
			lives_gained += 1
			var tier := "standard"
			if ob == O_CHEST_RARE:
				tier = "rare"
				relics += 1
			elif ob == O_CHEST_SECRET:
				tier = "secret"
				relics += 1
			events.append({"e": "collect", "what": "chest", "tier": tier, "id": oid[idx(nx, ny)], "x": nx, "y": ny, "dir": dir})
			_remove_obj(nx, ny)
	_leave_cell()
	px = nx; py = ny
	_moved_this_tick = true
	events.append({"e": "player_move", "x": px, "y": py, "dir": dir, "forced": forced})
	if tile(px, py) == T_CHECKPOINT:
		events.append({"e": "checkpoint", "x": px, "y": py})
	if enemy_at(px, py) >= 0:
		_kill_player("enemy")


func _leave_cell() -> void:
	if tile(px, py) == T_CRACKED:
		_set_tile(px, py, T_PIT)
		events.append({"e": "collapse", "x": px, "y": py})


func _physics_phase() -> void:
	var moved := PackedByteArray()
	moved.resize(w * h)
	for y in range(h - 1, -1, -1):
		for x in w:
			var i := idx(x, y)
			if objs[i] != O_BOULDER or moved[i] == 1:
				continue
			var was_falling := falling[i] == 1
			# 1. Fall straight down
			if free_for_boulder(x, y + 1):
				falling[i] = 1
				slide[i] = 0
				_move_obj(x, y, x, y + 1, "fall")
				moved[idx(x, y + 1)] = 1
				continue
			# 1b. A falling boulder smashes rubble below it.
			if was_falling and tile(x, y + 1) == T_RUBBLE:
				_set_tile(x, y + 1, T_FLOOR)
				events.append({"e": "smash", "x": x, "y": y + 1})
				events.append({"e": "land", "id": oid[i], "x": x, "y": y})
				falling[i] = 0
				continue
			# 2. Land on the player
			if alive and px == x and py == y + 1:
				if was_falling:
					_kill_player("crushed")
				falling[i] = 0
				slide[i] = 0
				continue
			# 3. Crush a creature
			var ei := enemy_at(x, y + 1)
			if ei >= 0:
				if was_falling:
					enemies[ei].alive = false
					events.append({"e": "enemy_die", "id": enemies[ei].id, "x": x, "y": y + 1})
					_move_obj(x, y, x, y + 1, "fall")
					moved[idx(x, y + 1)] = 1
				else:
					falling[i] = 0
				continue
			# 4. Roll off other boulders
			if obj(x, y + 1) == O_BOULDER and falling[idx(x, y + 1)] == 0:
				if free_for_boulder(x - 1, y) and free_for_boulder(x - 1, y + 1):
					falling[i] = 1
					slide[i] = 0
					_move_obj(x, y, x - 1, y, "roll")
					moved[idx(x - 1, y)] = 1
					continue
				if free_for_boulder(x + 1, y) and free_for_boulder(x + 1, y + 1):
					falling[i] = 1
					slide[i] = 0
					_move_obj(x, y, x + 1, y, "roll")
					moved[idx(x + 1, y)] = 1
					continue
			if was_falling:
				events.append({"e": "land", "id": oid[i], "x": x, "y": y})
			falling[i] = 0
			if i == _just_pushed:
				continue
			# 5. Ice slide (pushed boulder keeps going while on ice)
			if slide[i] != NONE:
				var sd: Vector2i = DIRS[slide[i]]
				if tile(x, y) == T_ICE and free_for_boulder(x + sd.x, y):
					_move_obj(x, y, x + sd.x, y, "slide")
					moved[idx(x + sd.x, y)] = 1
					continue
				slide[i] = 0
				events.append({"e": "slide_stop", "id": oid[i], "x": x, "y": y})
				continue
			# 6. Water current carries a resting boulder
			var tl := tile(x, y)
			if is_current(tl):
				var cd: Vector2i = DIRS[current_dir(tl)]
				if free_for_boulder(x + cd.x, y + cd.y):
					_move_obj(x, y, x + cd.x, y + cd.y, "drift")
					moved[idx(x + cd.x, y + cd.y)] = 1


func _enemy_phase() -> void:
	for e in enemies:
		if not e.alive:
			continue
		var d: Vector2i = DIRS[e.dir]
		var nx: int = e.x + d.x
		var ny: int = e.y + d.y
		if alive and nx == px and ny == py:
			e.x = nx; e.y = ny
			events.append({"e": "enemy_move", "id": e.id, "x": nx, "y": ny})
			_kill_player("enemy")
			continue
		if inb(nx, ny) and tile_open(tile(nx, ny)) and obj(nx, ny) == O_NONE and enemy_at(nx, ny) < 0:
			e.x = nx; e.y = ny
			events.append({"e": "enemy_move", "id": e.id, "x": nx, "y": ny})
		else:
			e.dir = _clockwise(e.dir) if e.type == E_SPIDER else _reverse(e.dir)
			events.append({"e": "enemy_turn", "id": e.id, "dir": e.dir})


func _reverse(dir: int) -> int:
	match dir:
		UP: return DOWN
		DOWN: return UP
		LEFT: return RIGHT
		RIGHT: return LEFT
	return dir


func _clockwise(dir: int) -> int:
	match dir:
		UP: return RIGHT
		RIGHT: return DOWN
		DOWN: return LEFT
		LEFT: return UP
	return dir


func _plate_active(plate_tile: int) -> bool:
	for i in tiles.size():
		if tiles[i] != plate_tile:
			continue
		var x := i % w
		var y := i / w
		if objs[i] != O_NONE or (alive and px == x and py == y) or enemy_at(x, y) >= 0:
			return true
	return false


func _gate_blocked(gate_tile: int) -> bool:
	## Gates cannot close on something standing in them.
	for i in tiles.size():
		if tiles[i] == gate_tile:
			var x := i % w
			var y := i / w
			if objs[i] != O_NONE or (px == x and py == y) or enemy_at(x, y) >= 0:
				return true
	return false


func _update_gates() -> void:
	var active := _plate_active(T_PLATE)
	if active != gates_open and (active or not _gate_blocked(T_GATE)):
		gates_open = active
		events.append({"e": "gates", "open": gates_open, "channel": "a"})
	var active_b := _plate_active(T_PLATE_B)
	if active_b != gates_open_b and (active_b or not _gate_blocked(T_GATE_B)):
		gates_open_b = active_b
		events.append({"e": "gates", "open": gates_open_b, "channel": "b"})


func _hazard_phase() -> void:
	var flames := flame_cells()
	if fire_active() and (t % FIRE_PERIOD) == FIRE_PERIOD - FIRE_ON:
		events.append({"e": "fire_start"})
	var ph := t % MAGMA_PERIOD
	if ph == 0 or ph == MAGMA_PERIOD / 2:
		events.append({"e": "magma_start", "phase": "a" if ph == 0 else "b"})
	for e in enemies:
		if not e.alive:
			continue
		if flames.has(Vector2i(e.x, e.y)) or magma_hot(tile(e.x, e.y)):
			e.alive = false
			events.append({"e": "enemy_die", "id": e.id, "x": e.x, "y": e.y})
	if not alive:
		sink = 0
		return
	var tl := tile(px, py)
	if tl == T_QUICKSAND:
		sink = 1 if _moved_this_tick else sink + 1
		if sink >= SINK_TICKS:
			_kill_player("sank")
			return
		events.append({"e": "sinking", "x": px, "y": py})
	else:
		sink = 0
	if spikes_up(tl):
		_kill_player("spikes")
	elif magma_hot(tl):
		_kill_player("lava")
	elif flames.has(Vector2i(px, py)):
		_kill_player("fire")
	elif enemy_at(px, py) >= 0:
		_kill_player("enemy")
