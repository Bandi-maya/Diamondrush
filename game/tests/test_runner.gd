extends Node
## Headless automated test suite (custom runner, no addons).
## Run:  godot --headless res://tests/test_runner.tscn
## Exit code = number of failed tests.

var _pass := 0
var _fail := 0
var _failures: Array = []
var _current := ""


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	for m in get_method_list():
		var n: String = m.name
		if n.begins_with("test_"):
			_current = n
			var before := _fail
			call(n)
			if _fail == before:
				print("  PASS ", n)
	print("\n==== %d passed, %d failed (%d ms) ====" % [_pass, _fail, Time.get_ticks_msec() - t0])
	for f in _failures:
		print("  FAIL ", f)
	get_tree().quit(_fail)


func check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		_failures.append("%s: %s" % [_current, msg])
		print("  FAIL ", _current, ": ", msg)


func sim_of(rows: Array, quota: int = 0) -> GridSim:
	return GridSim.from_rows(rows, quota)


func run(s: GridSim, inputs: String) -> void:
	for a in LevelData.parse_solution(inputs):
		s.step(a)

# ---------------------------------------------------------------- physics
func test_boulder_falls_when_unsupported() -> void:
	var s := sim_of(["#####", "#.o.#", "#...#", "#...#", "#P..#", "#####"])
	s.step(GridSim.NONE)
	check(s.obj(2, 2) == GridSim.O_BOULDER and s.obj(2, 1) == GridSim.O_NONE, "boulder moved down one cell per tick")
	s.step(GridSim.NONE)
	s.step(GridSim.NONE)
	check(s.obj(2, 4) == GridSim.O_BOULDER, "boulder reached the floor")
	check(s.falling[s.idx(2, 4)] == 1, "still flagged falling on the landing tick")
	s.step(GridSim.NONE)
	check(s.falling[s.idx(2, 4)] == 0, "landed boulder stops falling")


func test_bush_supports_boulder_until_cut() -> void:
	var s := sim_of(["#####", "#.o.#", "#.%.#", "#P..#", "#####"])
	for i in 3:
		s.step(GridSim.NONE)
	check(s.obj(2, 1) == GridSim.O_BOULDER, "bush holds the boulder")
	s.step(GridSim.RIGHT)  # P (1,3)->(2,3)
	s.step(GridSim.UP)     # cut bush at (2,2), stand under boulder
	check(s.tile(2, 2) == GridSim.T_FLOOR and s.py == 2, "bush cleared and entered")
	check(s.alive and s.obj(2, 1) == GridSim.O_BOULDER, "resting boulder on head is harmless")
	s.step(GridSim.LEFT)   # step aside to (1,2)
	check(s.alive, "stepping aside survives")
	check(s.obj(2, 2) == GridSim.O_BOULDER, "boulder dropped into vacated cell")


func test_falling_boulder_crushes_player() -> void:
	var s := sim_of(["#####", "#.o.#", "#.%.#", "#...#", "#P..#", "#####"])
	run(s, "RUU")      # cut the bush and stand under the boulder
	s.step(GridSim.DOWN)   # step down: boulder starts falling behind us
	s.step(GridSim.NONE)   # stop directly underneath -> crushed
	check(not s.alive and s.death_cause == "crushed", "falling boulder crushes a player who stops below it")


func test_boulder_rolls_off_boulder() -> void:
	var s := sim_of(["#####", "#.o.#", "#.o.#", "#####", "#P..#", "#####"])
	s.step(GridSim.NONE)
	check(s.obj(1, 1) == GridSim.O_BOULDER, "top boulder rolls left first")
	s.step(GridSim.NONE)
	check(s.obj(1, 2) == GridSim.O_BOULDER, "then falls")
	var s2 := sim_of(["#####", "##o.#", "#.o.#", "#####", "#P..#", "#####"])
	s2.step(GridSim.NONE)
	check(s2.obj(3, 1) == GridSim.O_BOULDER, "rolls right when left is blocked")


func test_no_roll_off_flat_wall() -> void:
	var s := sim_of(["#####", "#.o.#", "#####", "#P..#", "#####"])
	for i in 3:
		s.step(GridSim.NONE)
	check(s.obj(2, 1) == GridSim.O_BOULDER, "boulder on wall stays")


func test_push_rules() -> void:
	var s := sim_of(["######", "#Po..#", "######"])
	s.step(GridSim.RIGHT)
	check(s.px == 2 and s.obj(3, 1) == GridSim.O_BOULDER, "push moves boulder and player")
	s.step(GridSim.RIGHT)
	check(s.px == 3 and s.obj(4, 1) == GridSim.O_BOULDER, "second push")
	s.step(GridSim.RIGHT)
	check(s.px == 3 and s.obj(4, 1) == GridSim.O_BOULDER, "push into wall blocked")
	var v := sim_of(["####", "#P.#", "#o.#", "####"])
	v.step(GridSim.DOWN)
	check(v.py == 1 and v.obj(1, 2) == GridSim.O_BOULDER, "no vertical pushing")
	var b := sim_of(["######", "#Po%.#", "######"])
	b.step(GridSim.RIGHT)
	check(b.px == 1, "cannot push a boulder into brush")


func test_boulder_crushes_snake() -> void:
	var s := sim_of(["#######", "#P%o..#", "##.%..#", "#.s...#", "#######"])
	# snake patrols row 3; drop the boulder on it by cutting supports.
	var crushed := false
	var inputs := LevelData.parse_solution("R")
	s.step(GridSim.RIGHT)
	for i in 40:
		s.step(GridSim.NONE)
		for ev in s.events:
			if ev.e == "enemy_die":
				crushed = true
	check(not crushed, "boulder resting on brush does not move")
	var s2 := sim_of(["#######", "#.....#", "#..o..#", "#.....#", "#..s..#", "#P....#", "#######"])
	s2.step(GridSim.NONE)
	s2.step(GridSim.NONE)
	var died := false
	for i in 4:
		s2.step(GridSim.NONE)
		for ev in s2.events:
			if ev.e == "enemy_die":
				died = true
	check(died or not s2.enemies[0].alive, "a falling boulder kills the snake")


func test_pit_filled_by_boulder() -> void:
	var s := sim_of(["######", "#PoO.#", "######"])
	check(s.tile(3, 1) == GridSim.T_PIT, "pit present")
	s.step(GridSim.RIGHT)
	check(s.tile(3, 1) == GridSim.T_FLOOR and s.obj(3, 1) == GridSim.O_NONE, "boulder fills pit")
	s.step(GridSim.RIGHT)
	s.step(GridSim.RIGHT)
	check(s.px == 4, "player walks over filled pit")
	var p := sim_of(["#####", "#PO.#", "#####"])
	p.step(GridSim.RIGHT)
	check(p.px == 1 and p.alive, "player cannot walk into a pit")


func test_cracked_floor_collapses() -> void:
	var s := sim_of(["#####", "#P~.#", "#####"])
	s.step(GridSim.RIGHT)
	check(s.tile(2, 1) == GridSim.T_CRACKED, "still intact while standing")
	s.step(GridSim.RIGHT)
	check(s.tile(2, 1) == GridSim.T_PIT, "collapses after leaving")
	s.step(GridSim.LEFT)
	check(s.px == 3, "cannot go back across the new pit")


func test_plate_and_gate() -> void:
	var s := sim_of(["#######", "#Po_=.#", "#######"])
	check(not s.gates_open, "gate starts closed")
	s.step(GridSim.RIGHT)
	check(s.gates_open, "boulder on plate opens gate")
	var p := sim_of(["######", "#P_=.#", "######"])
	p.step(GridSim.RIGHT)
	check(p.gates_open, "player on plate opens gate")
	p.step(GridSim.RIGHT)
	check(p.px == 3 and p.gates_open, "stepping straight off the plate into the gate: gate cannot close on the player")
	p.step(GridSim.RIGHT)
	check(p.px == 4 and not p.gates_open, "gate shuts once the doorway is clear")
	p.step(GridSim.LEFT)
	check(p.px == 4, "closed gate blocks the way back")

# ---------------------------------------------------------------- keys/doors/exit
func test_keys_and_doors() -> void:
	var s := sim_of(["########", "#PK.k..#", "########"])
	s.step(GridSim.RIGHT)
	check(s.px == 1, "gold door blocks without key")
	var s2 := sim_of(["#########", "#P.kKjJ.#", "#########"])
	run(s2, "RR")
	check(s2.gold_keys == 1, "picked gold key")
	s2.step(GridSim.RIGHT)
	check(s2.tile(4, 1) == GridSim.T_FLOOR and s2.gold_keys == 0 and s2.px == 3, "door unlocked, key consumed, player stays")
	run(s2, "RR")
	check(s2.silver_keys == 1, "picked silver key")
	s2.step(GridSim.RIGHT)
	check(s2.tile(6, 1) == GridSim.T_FLOOR and s2.silver_keys == 0, "silver door opened")
	var s3 := sim_of(["#######", "#PjK..#", "#######"])
	run(s3, "RR")
	check(s3.tile(3, 1) == GridSim.T_GOLD_DOOR, "silver key does not open gold door")


func test_exit_quota() -> void:
	var s := sim_of(["#######", "#PdXd.#", "#######"], 2)
	run(s, "RR")
	check(not s.won and s.px == 2, "exit closed below quota")
	var s2 := sim_of(["#######", "#Pd.dX#", "#######"], 2)
	run(s2, "RRRR")
	check(s2.won and s2.diamonds == 2, "exit opens at quota and wins")

# ---------------------------------------------------------------- hazards/enemies
func test_spikes_rhythm() -> void:
	var s := sim_of(["#####", "#P^.#", "#####"])
	# t becomes 1 on first step: spikes A are up for t%8 in 0..3 -> deadly
	s.step(GridSim.RIGHT)
	check(not s.alive and s.death_cause == "spikes", "raised spikes kill")
	var s2 := sim_of(["#####", "#P^.#", "#####"])
	run(s2, "....")      # t = 4 after this, next step t=5 (spikes down)
	s2.step(GridSim.RIGHT)
	check(s2.alive, "lowered spikes are safe")
	run(s2, "R")
	check(s2.alive and s2.px == 3, "crossed")
	var s3 := sim_of(["#####", "#Pv.#", "#####"])
	s3.step(GridSim.RIGHT)
	check(s3.alive, "phase-B spikes are down while A are up")


func test_fire_jet() -> void:
	var s := sim_of(["######", "#>..P#", "######"])
	var died_at := -1
	s.step(GridSim.LEFT)  # into range
	for i in 12:
		s.step(GridSim.NONE)
		if not s.alive:
			died_at = s.t
			break
	check(died_at >= 0 and s.death_cause == "fire", "flame kills inside its range")
	check(died_at % GridSim.FIRE_PERIOD >= GridSim.FIRE_PERIOD - GridSim.FIRE_ON, "only during the active phase")
	var b := sim_of(["#######", "#>o.P.#", "#######"])
	for i in 12:
		b.step(GridSim.NONE)
	check(b.alive, "boulder blocks the flame")


func test_snake_patrol_and_bite() -> void:
	var s := sim_of(["#######", "#s...#", "#####P#", "#######"])
	var xs: Array = []
	for i in 12:
		s.step(GridSim.NONE)
		xs.append(s.enemies[0].x)
	check(xs.max() == 4 and xs.min() == 1, "snake bounces between walls (%s)" % str(xs))
	var k := sim_of(["######", "#P.s.#", "######"])
	for i in 12:
		k.step(GridSim.NONE)
	check(not k.alive and k.death_cause == "enemy", "snake bite kills")
	var bt := sim_of(["#####", "#.b.#", "#...#", "#...#", "#P..#", "#####"])
	var ys: Array = []
	for i in 10:
		bt.step(GridSim.NONE)
		ys.append(bt.enemies[0].y)
	check(ys.max() == 4 or ys.max() == 3, "beetle moves vertically (%s)" % str(ys))


func test_chest_gives_life() -> void:
	var s := sim_of(["#####", "#Ph.#", "#####"])
	s.step(GridSim.RIGHT)
	check(s.lives_gained == 1 and s.obj(2, 1) == GridSim.O_NONE, "chest grants a life")

# ---------------------------------------------------------------- state / determinism
func test_snapshot_roundtrip() -> void:
	var lv := LevelData.load_level("w1_03")
	var s := LevelData.make_sim(lv)
	run(s, String(lv.solution).substr(0, 20))
	var snap := s.save_state()
	var key := s.state_key()
	run(s, "RRLLUD")
	s.load_state(snap)
	check(s.state_key() == key, "load_state restores exact state")
	var bytes := var_to_bytes(snap)
	var back: Dictionary = bytes_to_var(bytes)
	var s2 := GridSim.new()
	s2.load_state(back)
	check(s2.state_key() == key, "serialized checkpoint (resume) restores exact state")


func test_determinism() -> void:
	for id in ["w1_03", "w1_05"]:
		var lv := LevelData.load_level(id)
		var a := LevelData.make_sim(lv)
		var b := LevelData.make_sim(lv)
		run(a, lv.solution)
		run(b, lv.solution)
		check(a.state_key() == b.state_key(), id + " replays deterministically")

# ---------------------------------------------------------------- scoring
func test_scoring() -> void:
	var sc := GameState.compute_score(6, 1, 50.0, 90, 0)
	check(sc.gems == 1100 and sc.time == 400 and sc.flawless == 500 and sc.total == 3000, "score breakdown %s" % str(sc))
	var sc2 := GameState.compute_score(6, 0, 200.0, 90, 2)
	check(sc2.time == 0 and sc2.flawless == 0 and sc2.total == 1600, "no negative time bonus, no flawless")
	check(GameState.compute_stars(1, 1, 0) == 3, "three stars")
	check(GameState.compute_stars(0, 1, 0) == 2, "missing red gem")
	check(GameState.compute_stars(0, 0, 3) == 2, "no reds in level counts as found")
	check(GameState.compute_stars(0, 2, 1) == 1, "one star minimum")

# ---------------------------------------------------------------- persistence
const TP := "user://test_save.json"

func test_save_roundtrip() -> void:
	SaveManager.delete_all(TP)
	var d := SaveManager.default_data()
	d.lives = 7
	d.progress.unlocked = ["w1_00", "w1_01", "w1_02"]
	d.settings.music_volume = 0.25
	check(SaveManager.save(d, TP), "save ok")
	var back := SaveManager.load_data(TP)
	check(SaveManager.last_load_status == "ok", "status ok")
	check(int(back.lives) == 7 and back.progress.unlocked.size() == 3 and is_equal_approx(back.settings.music_volume, 0.25), "values round-trip")


func test_save_corruption_uses_backup() -> void:
	SaveManager.delete_all(TP)
	var d := SaveManager.default_data()
	d.lives = 3
	SaveManager.save(d, TP)
	d.lives = 4
	SaveManager.save(d, TP)   # previous file becomes the backup
	var f := FileAccess.open(TP, FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	var back := SaveManager.load_data(TP)
	check(SaveManager.last_load_status == "backup", "fell back to backup (%s)" % SaveManager.last_load_status)
	check(int(back.lives) == 3, "backup contents restored")
	var again := SaveManager.load_data(TP)
	check(SaveManager.last_load_status == "ok" and int(again.lives) == 3, "main file repaired from backup")


func test_save_tamper_and_total_loss() -> void:
	SaveManager.delete_all(TP)
	var d := SaveManager.default_data()
	SaveManager.save(d, TP)
	var txt := FileAccess.get_file_as_string(TP)
	var f := FileAccess.open(TP, FileAccess.WRITE)
	f.store_string(txt.replace("\\\"lives\\\":5", "\\\"lives\\\":9"))
	f.close()
	SaveManager.delete_all(TP + ".bak")
	DirAccess.remove_absolute(TP + ".bak")
	var back := SaveManager.load_data(TP)
	check(SaveManager.last_load_status in ["reset", "backup"], "checksum mismatch detected (%s)" % SaveManager.last_load_status)
	check(int(back.lives) == 5, "defaults used")
	SaveManager.delete_all(TP)
	SaveManager.load_data(TP)
	check(SaveManager.last_load_status == "new", "first launch reported as new")


func test_schema_migration() -> void:
	var old := {"schema": 1, "lives": 42, "music": 0.1, "sfx": 0.2, "progress": {"unlocked": ["w1_00"], "levels": {}}}
	var m := SaveManager.migrate(old)
	check(int(m.schema) == SaveManager.SCHEMA_VERSION, "schema bumped")
	check(is_equal_approx(m.settings.music_volume, 0.1) and is_equal_approx(m.settings.sfx_volume, 0.2), "v1 audio settings migrated")
	check(int(m.lives) == 9, "lives clamped")
	check(m.settings.has("control_style") and m.has("achievements"), "missing keys filled")


func test_progress_unlocks_and_reset() -> void:
	var saved := GameState.data.duplicate(true)
	GameState.reset_progress()
	check(GameState.is_unlocked("w1_00") and GameState.is_unlocked("w1_01") and not GameState.is_unlocked("w1_02"), "fresh unlocks")
	var r := GameState.record_result("w1_01", 2500, 40.0, 2, 0, 1)
	check(r.unlocked == "w1_02" and GameState.is_unlocked("w1_02"), "completing a level unlocks the next")
	check(GameState.level_record("w1_01").best_score == 2500, "high score stored")
	GameState.record_result("w1_01", 1200, 30.0, 1, 0, 1)
	check(GameState.level_record("w1_01").best_score == 2500 and GameState.level_record("w1_01").best_time == 30.0, "best score kept, best time improved")
	GameState.set_setting("music_volume", 0.33)
	GameState.reset_progress()
	check(not GameState.is_completed("w1_01") and is_equal_approx(GameState.setting("music_volume"), 0.33), "reset clears progress but keeps settings")
	GameState.data = saved
	GameState.save()


func test_input_queue() -> void:
	InputManager.repeat_delay = 0   # immediate repeat (the setting defaults to 1 tick)
	InputManager.clear()
	InputManager.press_dir(GridSim.UP)
	InputManager.release_dir(GridSim.UP)
	InputManager.press_dir(GridSim.LEFT)
	check(InputManager.consume_dir() == GridSim.UP, "quick tap not lost")
	check(InputManager.consume_dir() == GridSim.LEFT, "queued in order")
	check(InputManager.consume_dir() == GridSim.LEFT, "held direction repeats")
	InputManager.release_dir(GridSim.LEFT)
	check(InputManager.consume_dir() == GridSim.NONE, "released")
	InputManager.clear()
	# with a 2-tick repeat delay a held direction moves once, waits 2 ticks, then repeats
	InputManager.repeat_delay = 2
	InputManager.press_dir(GridSim.RIGHT)
	var seq: Array = []
	for i in 5:
		seq.append(InputManager.consume_dir())
	check(seq == [GridSim.RIGHT, GridSim.NONE, GridSim.NONE, GridSim.RIGHT, GridSim.RIGHT], "repeat delay holds 2 ticks before repeating (%s)" % str(seq))
	InputManager.release_dir(GridSim.RIGHT)
	InputManager.clear()
	InputManager.repeat_delay = -1


func test_joystick_snap() -> void:
	check(InputManager.snap_cardinal(Vector2(0.1, 0.05), GridSim.NONE, 0.28) == GridSim.NONE, "inside dead zone = no move")
	check(InputManager.snap_cardinal(Vector2(0.9, 0.2), GridSim.NONE, 0.28) == GridSim.RIGHT, "mostly right = RIGHT")
	check(InputManager.snap_cardinal(Vector2(-0.2, -0.9), GridSim.NONE, 0.28) == GridSim.UP, "mostly up = UP")
	check(InputManager.snap_cardinal(Vector2(0.6, 0.65), GridSim.RIGHT, 0.28) == GridSim.RIGHT, "hysteresis keeps the current axis on a diagonal")
	check(InputManager.snap_cardinal(Vector2(0.3, 0.9), GridSim.RIGHT, 0.28) == GridSim.DOWN, "clearly vertical switches axis")
	InputManager.set_stick_dir(GridSim.LEFT)
	check(InputManager.is_holding(), "stick direction is held")
	InputManager.set_stick_dir(GridSim.NONE)
	check(not InputManager.is_holding(), "releasing the stick releases the direction (no stuck input)")
	InputManager.clear()


func test_unverified_levels_not_playable() -> void:
	## Only levels whose recorded solution replays to a win are playable; the rest are "coming soon".
	var playable := LevelData.all_ids()
	for wd in LevelData.worlds():
		for id in LevelData.coming_soon(wd):
			check(not playable.has(id), id + " (unverified) is not playable")
			check(not LevelData.is_playable(id), id + " is_playable() is false")
		for id in wd.levels:
			check(FileAccess.file_exists("res://levels/%s.json" % id), id + " level file exists")
	check(playable.size() >= 20, "at least 20 verified playable levels (%d)" % playable.size())


func test_relic_catalogue() -> void:
	var cat := Relics.catalog()
	check(cat.size() >= 3, "relic catalogue has entries (%d)" % cat.size())
	for r in cat:
		check(LevelData.is_playable(r.level_id), "relic level %s is playable" % r.level_id)
		check(ResourceLoader.exists("res://assets/" + String(r.icon)), "relic icon exists " + String(r.icon))

# ---------------------------------------------------------------- every level
func test_all_levels_valid_and_solvable() -> void:
	var ids := LevelData.all_ids()
	check(ids.size() >= 11, "at least tutorial + 10 levels (%d)" % ids.size())
	for id in ids:
		var lv := LevelData.load_level(id)
		var s := LevelData.make_sim(lv)
		check(s.quota <= s.total_diamonds, id + " quota reachable in principle")
		var settle := s.clone()
		for i in 4:
			settle.step(GridSim.NONE)
		check(settle.objs == s.objs, id + " starts with every boulder at rest")
		check(lv.has("solution") and String(lv.solution).length() > 0, id + " has a recorded solution")
		run(s, lv.get("solution", ""))
		check(s.won, id + " scripted solution reaches the gate (diamonds %d/%d, alive %s)" % [s.diamonds, s.quota, s.alive])
		check(s.alive, id + " solved without losing a life")


func test_red_gems_reachable() -> void:
	## Each level that hides red gems must have a recorded full solution collecting them.
	for id in LevelData.all_ids():
		var lv := LevelData.load_level(id)
		var s := LevelData.make_sim(lv)
		if s.total_reds == 0:
			continue
		if not lv.has("solution_all"):
			check(false, id + " is missing solution_all for its red gems")
			continue
		run(s, lv.solution_all)
		check(s.won and s.reds == s.total_reds, id + " every red gem can be collected (%d/%d)" % [s.reds, s.total_reds])

# ---------------------------------------------------------------- v2 mechanics
func test_v2_ice_slide_player() -> void:
	var s := sim_of(["#########", "#P.iii..#", "#########"])
	s.step(GridSim.RIGHT)  # (2,1) floor
	s.step(GridSim.RIGHT)  # onto ice (3,1) -> sliding
	check(s.player_slide == GridSim.RIGHT and s.forced_dir() == GridSim.RIGHT, "stepping onto ice starts a slide")
	s.step(GridSim.LEFT)   # input ignored while sliding
	check(s.px == 4, "input ignored while sliding (px=%d)" % s.px)
	s.step(GridSim.NONE)
	check(s.px == 5, "slides to the last ice cell")
	s.step(GridSim.NONE)
	check(s.px == 6 and s.player_slide == GridSim.NONE, "leaves the ice onto floor and stops")
	s.step(GridSim.NONE)
	check(s.px == 6, "no further movement on floor")


func test_v2_ice_slide_stops_at_wall_and_boulder() -> void:
	var s := sim_of(["#######", "#Pii.o#", "#######"])
	s.step(GridSim.RIGHT)
	s.step(GridSim.NONE)
	s.step(GridSim.NONE)
	check(s.px == 3 or s.px == 4, "slid along the ice")
	for i in 4:
		s.step(GridSim.NONE)
	check(s.px == 4 and s.obj(5, 1) == GridSim.O_BOULDER, "a slide never pushes a boulder")
	var s2 := sim_of(["######", "#Piii#", "######"])
	s2.step(GridSim.RIGHT)
	for i in 5:
		s2.step(GridSim.NONE)
	check(s2.px == 4 and s2.forced_dir() == GridSim.NONE, "slide stops at a wall and frees the player")
	s2.step(GridSim.LEFT)
	check(s2.px == 3, "player can act again after the slide")


func test_v2_boulder_slides_on_ice() -> void:
	var s := sim_of(["########", "#Poiii.#", "########"])
	s.step(GridSim.RIGHT)  # push boulder onto ice
	check(s.obj(3, 1) == GridSim.O_BOULDER and s.slide[s.idx(3, 1)] == GridSim.RIGHT, "pushed boulder on ice gets momentum")
	for i in 5:
		s.step(GridSim.NONE)
	check(s.obj(6, 1) == GridSim.O_BOULDER, "boulder slid across the ice onto the floor (deterministic)")
	check(s.slide[s.idx(6, 1)] == 0, "momentum cleared once it stops")


func test_v2_channel_plates() -> void:
	var s := sim_of(["#######", "#P_.:#", "#=.|.#", "#.....#", "#######"].map(func(r): return r))
	s = sim_of(["#######", "#P_.:.#", "#=..|.#", "#######"])
	s.step(GridSim.RIGHT)  # onto plate A
	check(s.gates_open and not s.gates_open_b, "plate A opens only channel A")
	s.step(GridSim.RIGHT)
	s.step(GridSim.RIGHT)  # onto plate B
	check(s.gates_open_b and not s.gates_open, "plate B opens only channel B; A closed again")


func test_v2_quicksand() -> void:
	var s := sim_of(["#######", "#Pqqq.#", "#######"])
	s.step(GridSim.RIGHT)
	s.step(GridSim.RIGHT)
	s.step(GridSim.RIGHT)
	s.step(GridSim.RIGHT)
	check(s.alive and s.px == 5, "crossing quicksand without stopping is safe")
	var s2 := sim_of(["#######", "#Pqqq.#", "#######"])
	s2.step(GridSim.RIGHT)
	s2.step(GridSim.NONE)
	check(s2.alive, "one idle tick on quicksand is survivable")
	s2.step(GridSim.NONE)
	check(not s2.alive and s2.death_cause == "sank", "lingering on quicksand kills")
	var s3 := sim_of(["######", "#Poq.#", "######"])
	s3.step(GridSim.RIGHT)
	check(s3.tile(3, 1) == GridSim.T_FLOOR and s3.obj(3, 1) == GridSim.O_NONE, "a boulder pushed into quicksand sinks and fills it")


func test_v2_rubble_smashed_by_falling_boulder() -> void:
	var s := sim_of(["#####", "#.o.#", "#.%.#", "#.x.#", "#...#", "#P..#", "#####"])
	s.step(GridSim.NONE)
	check(s.tile(2, 3) == GridSim.T_RUBBLE, "a resting boulder does not break rubble")
	s.step(GridSim.UP)  # (1,4)
	s.step(GridSim.UP)  # (1,3)
	s.step(GridSim.UP)  # (1,2)
	s.step(GridSim.RIGHT)  # cut the bush under the boulder (player enters (2,2))
	s.step(GridSim.LEFT)   # step back out; boulder falls into (2,2)
	s.step(GridSim.NONE)
	s.step(GridSim.NONE)
	check(s.tile(2, 3) == GridSim.T_FLOOR, "falling boulder smashed the rubble")
	for i in 4:
		s.step(GridSim.NONE)
	check(s.obj(2, 5) == GridSim.O_BOULDER or s.obj(2, 4) == GridSim.O_BOULDER, "boulder continued falling through the gap")
	var s2 := sim_of(["#####", "#Px.#", "#####"])
	s2.step(GridSim.RIGHT)
	check(s2.px == 1, "player cannot walk through rubble")


func test_v2_magma_timing() -> void:
	var s := sim_of(["#####", "#Pm.#", "#####"])
	var hot := []
	for tick in 12:
		hot.append(s.magma_hot(GridSim.T_MAGMA_A, tick))
	check(hot.count(true) == 4 and hot[0] and hot[3] and not hot[4], "vent A erupts 4 of 12 ticks")
	check(s.magma_hot(GridSim.T_MAGMA_B, 6) and not s.magma_hot(GridSim.T_MAGMA_B, 0), "vent B is offset by half a cycle")
	# t starts at 0; step increments first. Enter at t=5 (cool), leave at t=6.
	for i in 4:
		s.step(GridSim.NONE)
	s.step(GridSim.RIGHT)  # t=5
	check(s.alive and s.px == 2, "standing on a cool vent is safe")
	s.step(GridSim.RIGHT)  # t=6
	check(s.alive and s.px == 3, "crossed in the safe window")
	var s2 := sim_of(["#####", "#Pm.#", "#####"])
	for i in 10:
		s2.step(GridSim.NONE)
	s2.step(GridSim.RIGHT)  # t=11 cool
	s2.step(GridSim.NONE)   # t=12 -> phase 0, hot
	check(not s2.alive and s2.death_cause == "lava", "erupting vent kills")


func test_v2_current_carries_player_and_boulder() -> void:
	var s := sim_of(["########", "#P666..#", "########"])
	s.step(GridSim.RIGHT)  # onto current (2,1) by own move
	check(s.forced_dir() == GridSim.RIGHT, "current takes over")
	s.step(GridSim.LEFT)
	check(s.px == 3, "player carried against input")
	s.step(GridSim.NONE)
	s.step(GridSim.NONE)
	check(s.px == 5 and s.forced_dir() == GridSim.NONE, "dropped off at the end of the current")
	var s2 := sim_of(["#######", "#P.o66.#", "#######"])
	s2 = sim_of(["#######", "#Po66.#", "#######"])
	s2.step(GridSim.RIGHT)  # push boulder onto current
	for i in 3:
		s2.step(GridSim.NONE)
	check(s2.obj(5, 1) == GridSim.O_BOULDER, "current carried the boulder downstream")


func test_v2_spider_turns_clockwise() -> void:
	var s := sim_of(["#####", "#a..#", "#...#", "#..P#", "#####"])
	var e: Dictionary = s.enemies[0]
	for i in 4:
		s.step(GridSim.NONE)
	check(e.x == 3 and e.y == 1, "spider walked right to the wall (%d,%d)" % [e.x, e.y])
	s.step(GridSim.NONE)
	s.step(GridSim.NONE)
	check(e.dir == GridSim.DOWN, "turned clockwise (right -> down)")


func test_v2_chest_tiers() -> void:
	var s := sim_of(["######", "#PhHG#", "######"])
	s.step(GridSim.RIGHT)
	var tier := ""
	for ev in s.events:
		if ev.e == "collect":
			tier = ev.tier
	check(tier == "standard" and s.lives_gained == 1 and s.relics == 0, "standard chest: +1 life")
	s.step(GridSim.RIGHT)
	check(s.lives_gained == 2 and s.relics == 1, "rare chest: life + relic")
	s.step(GridSim.RIGHT)
	check(s.lives_gained == 3 and s.relics == 2 and s.px == 4, "secret chest hidden in brush is found by cutting it")


func test_v2_old_snapshot_loads() -> void:
	## A v1.0 resume snapshot (no v2 keys) must still load.
	var s := sim_of(["#####", "#P.d#", "#####"])
	var st := s.save_state()
	for k in ["gates_open_b", "slide", "player_slide", "sink", "relics"]:
		st.erase(k)
	var s2 := GridSim.new()
	s2.load_state(st)
	s2.step(GridSim.RIGHT)
	s2.step(GridSim.RIGHT)
	check(s2.diamonds == 1 and s2.slide.size() == s2.w * s2.h, "v1 snapshot loads with defaults and plays on")
