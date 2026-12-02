extends Control
## Gameplay controller (v2 landscape). Owns the deterministic GridSim and the
## fixed tick; presentation is Board3D (3D board + GameCamera + Mira), the HUD is
## Hud (joystick, contextual actions, minimap). State machine:
##   INTRO -> PLAYING <-> PAUSED / CHEST -> DYING -> PLAYING | GAMEOVER, PLAYING -> WON
## The enum order of the first six states is relied on by the integration tests.

enum State { INTRO, PLAYING, DYING, PAUSED, WON, GAMEOVER, CHEST }

const TICK := 0.13
const FRAMING := {"close": 7.5, "balanced": 9.5, "wide": 12.0}
const AMBIENCE := {"jungle": "jungle", "castle": "castle", "frost": "frost", "desert": "desert", "volcano": "volcano", "abyss": "abyss"}

var level: Dictionary
var sim: GridSim
var state := State.INTRO
var _prev_state := State.PLAYING
var _acc := 0.0
var _elapsed := 0.0
var _deaths := 0
var _start_state: Dictionary
var _checkpoint_state: Dictionary = {}
var _theme_name := "jungle"

var board: Board3D
var hud: Hud
var _swipe: Control
var _overlay: Control
var _banner: PanelContainer

## Chest sequence
var _chest_queue: Array = []        # [{tier, pos}]
var _chest_ui: Control
var _chest_tw: Tween
var _chest_node: Node3D
var _chest_tier := ""

## One-at-a-time tutorial hints
var _hint_t := 0.0
var _hint_id := ""

## Autoplay (demo/recording/tests): a solution string replayed as input.
var autoplay: Array = []
var _autoplay_i := 0
var _demo_chest := false   # recordings: play the chest sequence even during autoplay


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	var lid: String = SceneRouter.params.get("level_id", LevelData.all_ids()[0])
	level = LevelData.load_level(lid)
	GameState.current_level_id = lid
	var wd := LevelData.world_of(lid)
	_theme_name = wd.get("theme", "jungle")
	if SceneRouter.params.get("autoplay", false):
		autoplay = LevelData.parse_solution(level.get("solution", ""))
		_demo_chest = bool(SceneRouter.params.get("show_chest", false))
	_build()
	_start_level(SceneRouter.params.get("resume", false))
	AudioManager.play_music(wd.get("music", "jungle"))
	AudioManager.play_ambient(AMBIENCE.get(_theme_name, ""))
	GameState.achievement_unlocked.connect(_on_achievement)
	GameState.settings_changed.connect(_apply_settings)
	GraphicsManager.quality_changed.connect(_on_quality)
	InputManager.action_pressed.connect(_on_action)
	InputManager.clear()
	GameState.bump_stat("plays")


func _exit_tree() -> void:
	if InputManager.action_pressed.is_connected(_on_action):
		InputManager.action_pressed.disconnect(_on_action)
	AudioManager.play_ambient("")


func is_gameplay() -> bool:
	return state == State.PLAYING


func _build() -> void:
	board = Board3D.new()
	board.theme_name = _theme_name
	board.tick_time = TICK
	add_child(board)
	board.chest_opened.connect(_on_chest_opened)
	_swipe = Control.new()
	_swipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_swipe.mouse_filter = Control.MOUSE_FILTER_PASS
	_swipe.gui_input.connect(_on_swipe_input)
	add_child(_swipe)
	hud = Hud.new()
	add_child(hud)
	hud.pause_pressed.connect(pause)
	hud.overview_pressed.connect(_toggle_overview)
	hud.action_pressed.connect(_on_action)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


func _apply_settings() -> void:
	if board == null or board.camera == null:
		return
	board.camera.view_rows = FRAMING.get(String(GameState.setting("camera_framing")), 9.5)
	board.camera.reduced_motion = bool(GameState.setting("reduced_motion"))
	board.camera.shake_enabled = bool(GameState.setting("screen_shake"))
	if board.mira:
		board.mira.reduced_motion = board.camera.reduced_motion
		if board.mira.outfit != String(GameState.setting("outfit")):
			board.mira.set_outfit(String(GameState.setting("outfit")))
	if not GameState.setting("show_hints"):
		hud.show_hint("")


func _on_quality(q: Dictionary) -> void:
	if board:
		board.apply_quality(q)

# --- Level lifecycle -------------------------------------------------------------
func _start_level(resume: bool) -> void:
	sim = LevelData.make_sim(level)
	_start_state = sim.save_state()
	_checkpoint_state = {}
	_deaths = 0
	_elapsed = 0.0
	board.checkpoint_cells.clear()
	if resume:
		var r := GameState.get_resume(level.id)
		if not r.is_empty():
			sim.load_state(r.state)
			_checkpoint_state = r.state
			_deaths = int(r.extra.get("deaths", 0))
			_elapsed = float(r.extra.get("elapsed", 0.0))
			board.checkpoint_cells[Vector2i(sim.px, sim.py)] = true
	if GameState.lives() <= 0:
		GameState.reset_lives()
	board.quality = GraphicsManager.board_quality()
	board.rebuild(sim)
	_apply_settings()
	board.camera.snap_to(board.mira.position)
	hud.minimap.reset(sim)
	hud.layout()
	hud.refresh(sim, GameState.lives())
	_update_context()
	state = State.INTRO
	if (autoplay.is_empty() or _demo_chest) and not resume:
		var ex := _find_tile(GridSim.T_EXIT)
		board.camera.intro_sweep(Board3D.cell_pos(ex), board.mira.position)
	_show_intro()


func _find_tile(t: int) -> Vector2i:
	for y in sim.h:
		for x in sim.w:
			if sim.tile(x, y) == t:
				return Vector2i(x, y)
	return Vector2i(sim.px, sim.py)


func _show_intro() -> void:
	_banner = PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG_DEEP, 0.82), Color(UIKit.GOLD, 0.8), 2, UIKit.RADIUS, 10, 18)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	_banner.add_theme_stylebox_override("panel", sb)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_banner.add_child(vb)
	var sub := UIKit.label(String(level.get("subtitle", "")).to_upper(), 18, "heading", UIKit.GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var nm := UIKit.label(level.get("name", ""), 40, "title", UIKit.CREAM)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nm)
	var q := UIKit.label("Collect %d diamonds to open the gate" % sim.quota, 19, "body", UIKit.MUTED)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(q)
	var tap := UIKit.label("Move to begin", 17, "heading", UIKit.GOLD_HI)
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tap)
	_overlay.add_child(_banner)
	await get_tree().process_frame
	if not is_instance_valid(_banner):
		return
	_banner.reset_size()
	_banner.position = Vector2((size.x - _banner.size.x) * 0.5, size.y * 0.16)
	_banner.modulate.a = 0.0
	create_tween().tween_property(_banner, "modulate:a", 1.0, 0.3)
	var tw := tap.create_tween().set_loops()
	tw.tween_property(tap, "modulate:a", 0.35, 0.6)
	tw.tween_property(tap, "modulate:a", 1.0, 0.6)
	get_tree().create_timer(5.0).timeout.connect(_dismiss_banner)


func _dismiss_banner() -> void:
	if is_instance_valid(_banner) and not _banner.has_meta("closing"):
		var b := _banner
		b.set_meta("closing", true)
		var tw := create_tween()
		tw.tween_property(b, "modulate:a", 0.0, 0.3)
		tw.tween_callback(b.queue_free)
	if state == State.INTRO:
		state = State.PLAYING
		if board.camera.in_cinematic() and not autoplay.is_empty():
			board.camera.skip_cinematic()


func _process(delta: float) -> void:
	if state == State.INTRO:
		var d := _next_input()
		if d != GridSim.NONE:
			if board.camera.in_cinematic():
				board.camera.release(0.35)
			_dismiss_banner()
			state = State.PLAYING
			_acc = TICK
			if autoplay.is_empty():
				InputManager.press_dir(d)
				InputManager.release_dir(d)
		return
	if state == State.PLAYING:
		_elapsed += delta
		_acc += delta
		while _acc >= TICK and state == State.PLAYING:
			_acc -= TICK
			_tick()
		_tick_hints(delta)


func _next_input() -> int:
	if not autoplay.is_empty():
		if state == State.INTRO:
			return autoplay[0] if autoplay[0] != GridSim.NONE else GridSim.DOWN
		if _autoplay_i < autoplay.size():
			_autoplay_i += 1
			return autoplay[_autoplay_i - 1]
		return GridSim.NONE
	return InputManager.consume_dir()


func _tick() -> void:
	var dir := _next_input()
	sim.step(dir)
	board.apply_events(sim.events)
	_handle_events(sim.events)
	hud.refresh(sim, GameState.lives())
	_update_context()
	if not _chest_queue.is_empty() and state == State.PLAYING:
		_start_chest_sequence()


func _adjacent_chest_dir() -> int:
	for d in [GridSim.UP, GridSim.DOWN, GridSim.LEFT, GridSim.RIGHT]:
		var c := Vector2i(sim.px, sim.py) + Vector2i(GridSim.DIRS[d])
		if sim.inb(c.x, c.y) and sim.is_chest(sim.obj(c.x, c.y)) and sim.tile(c.x, c.y) != GridSim.T_BUSH:
			return d
	return GridSim.NONE


func _update_context() -> void:
	hud.set_context(sim.alive and _adjacent_chest_dir() != GridSim.NONE, not _checkpoint_state.is_empty())


func _handle_events(events: Array) -> void:
	for ev in events:
		match ev.e:
			"player_move":
				AudioManager.sfx("step", -10.0, 0.15)
			"bush":
				AudioManager.sfx("bush", -4.0)
			"push":
				AudioManager.sfx("push", -2.0)
			"land":
				AudioManager.sfx("land", -2.0)
				InputManager.vibrate(15)
			"move":
				if ev.kind == "roll":
					AudioManager.sfx("roll", -6.0)
			"smash":
				AudioManager.sfx("smash", -2.0)
				InputManager.vibrate(25)
			"sinking":
				AudioManager.sfx("sink", -4.0)
			"drift":
				AudioManager.sfx("splash", -10.0, 0.2)
			"collect":
				match ev.what:
					"diamond":
						AudioManager.sfx("diamond", 0.0, 0.03)
						hud.pulse_diamond()
						GameState.bump_stat("gems")
					"red":
						AudioManager.sfx("red_gem")
						hud.toast("Secret red gem!", UIKit.RED)
					"gold_key", "silver_key":
						AudioManager.sfx("key")
						hud.toast("%s key" % ("Gold" if ev.what == "gold_key" else "Silver"))
					"chest":
						_chest_queue.append({"tier": String(ev.get("tier", "standard")), "x": ev.x, "y": ev.y})
				InputManager.vibrate(12)
			"unlock":
				AudioManager.sfx("unlock")
			"locked":
				AudioManager.sfx("locked", -4.0)
				hud.toast("You need a %s key" % ev.key, UIKit.AMBER)
			"exit_closed":
				AudioManager.sfx("locked", -6.0)
				hud.toast("%d more diamonds needed" % (sim.quota - sim.diamonds), UIKit.AMBER)
			"exit_open":
				AudioManager.sfx("exit_open")
				hud.toast("The gate is open!")
			"checkpoint":
				_checkpoint_state = sim.save_state()
				GameState.store_resume(level.id, _checkpoint_state, {"deaths": _deaths, "elapsed": _elapsed})
				AudioManager.sfx("checkpoint")
				hud.toast("Checkpoint saved")
				board.mira.play("checkpoint")
			"enemy_die":
				AudioManager.sfx("crush")
				GameState.bump_stat("enemies_crushed")
			"fire_start":
				AudioManager.sfx("fire", -6.0)
			"collapse":
				AudioManager.sfx("collapse", -4.0)
			"fill_pit":
				AudioManager.sfx("pit_fill")
			"gates":
				AudioManager.sfx("gate")
			"player_die":
				_on_player_died(String(ev.cause))
			"win":
				_on_win()

# --- Chest opening sequence ---------------------------------------------------------
func _on_chest_opened(_tier: String, _pos: Vector3) -> void:
	pass  # queued from the sim event in _handle_events (same tick)


func _start_chest_sequence() -> void:
	var c: Dictionary = _chest_queue.pop_front()
	_chest_queue.clear()
	_chest_tier = c.tier
	_chest_node = board.take_pending_chest()
	_grant_chest_reward(_chest_tier)
	if (not autoplay.is_empty() and not _demo_chest) or _chest_node == null:
		_finish_chest(true)
		return
	state = State.CHEST
	InputManager.clear()
	hud.set_controls_visible(false)
	hud.show_hint("")
	var p := Board3D.cell_pos(Vector2i(c.x, c.y))
	var quick := bool(GameState.setting("reduced_motion"))
	board.camera.shot(p, 0.55, 0.45, -1.0)
	board.mira.face_dir(_dir_to(Vector2i(c.x, c.y)))
	board.mira.play("open_chest")
	AudioManager.sfx("chest_" + _chest_tier if _chest_tier != "standard" else "chest_open")
	_chest_ui = _make_chest_ui(_chest_tier)
	_overlay.add_child(_chest_ui)
	var lid: Node3D = _chest_node.get_meta("lid")
	var glow: Node3D = _chest_node.get_meta("glow")
	_chest_tw = create_tween()
	_chest_tw.tween_interval(0.15 if quick else 0.55)
	_chest_tw.tween_callback(func():
		glow.visible = true
		board.chest_light.visible = true
		board.chest_light.position = p + Vector3(0, 0.8, 0.2)
		board.chest_light.light_energy = 0.0
		var col: Color = {"standard": Color("#ffcf6a"), "rare": Color("#ff6a7a"), "secret": Color("#5affc8")}[_chest_tier]
		board.chest_light.light_color = col
		board.fx.burst("gold", p + Vector3(0, 0.45, 0), col)
		board.camera.shake(0.5)
		InputManager.vibrate(30))
	_chest_tw.tween_property(lid, "rotation:x", -1.9, 0.12 if quick else 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_chest_tw.parallel().tween_property(board.chest_light, "light_energy", 3.0, 0.4)
	_chest_tw.tween_callback(func(): _reveal_chest_ui())
	_chest_tw.tween_interval(1.0 if quick else 1.9)
	_chest_tw.tween_callback(func(): _finish_chest(false))


func _dir_to(c: Vector2i) -> int:
	var d := c - Vector2i(sim.px, sim.py)
	if d == Vector2i.ZERO:
		return sim.facing
	if absi(d.x) > absi(d.y):
		return GridSim.RIGHT if d.x > 0 else GridSim.LEFT
	return GridSim.DOWN if d.y > 0 else GridSim.UP


func _grant_chest_reward(tier: String) -> void:
	GameState.add_lives(1)
	GameState.bump_stat("chests")
	if tier != "standard":
		GameState.record_relic(level.id, tier)


func _make_chest_ui(tier: String) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_skip_chest())
	var card := PanelContainer.new()
	card.name = "Card"
	var col: Color = {"standard": UIKit.GOLD, "rare": UIKit.RED, "secret": Color("#5affc8")}[tier]
	var sb := UIKit.flat(Color(UIKit.BG_DEEP, 0.9), col, 2, UIKit.RADIUS, 16, 18)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	card.add_child(hb)
	var relic: Dictionary = Relics.for_level(level.id) if tier != "standard" else {}
	hb.add_child(UIKit.icon(relic.get("icon", "ui2/heart.png"), 84))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var head: String = {"standard": "TREASURE CHEST", "rare": "RARE CHEST", "secret": "SECRET CHEST"}[tier]
	vb.add_child(UIKit.label(head, 17, "heading", col))
	vb.add_child(UIKit.label("+1 Life", 30, "title", UIKit.CREAM))
	if not relic.is_empty():
		vb.add_child(UIKit.label("Relic found: " + String(relic.name), 19, "heading", UIKit.GOLD_HI))
	card.modulate.a = 0.0
	root.add_child(card)
	var skip := UIKit.chip("Tap to skip", UIKit.MUTED)
	skip.name = "Skip"
	root.add_child(skip)
	(func():
		if not is_instance_valid(skip):
			return
		skip.position = Vector2(size.x - skip.get_combined_minimum_size().x - 24, size.y - 56)).call_deferred()
	return root


func _reveal_chest_ui() -> void:
	if not is_instance_valid(_chest_ui):
		return
	var card: Control = _chest_ui.get_node("Card")
	card.reset_size()
	card.position = Vector2((size.x - card.size.x) * 0.5, size.y * 0.12)
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.8, 0.8)
	var tw := card.create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	AudioManager.sfx("achievement", -4.0)


func _skip_chest() -> void:
	if state == State.CHEST:
		_finish_chest(false)


func _finish_chest(instant: bool) -> void:
	if _chest_tw and _chest_tw.is_valid():
		_chest_tw.kill()
	var from := Vector2.ZERO
	if is_instance_valid(_chest_node):
		from = board.screen_pos(_chest_node.position + Vector3(0, 0.5, 0))
		var n := _chest_node
		_chest_node = null
		if instant:
			n.queue_free()
		else:
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.queue_free)
	if is_instance_valid(_chest_ui):
		_chest_ui.queue_free()
	_chest_ui = null
	board.chest_light.visible = false
	board.release_player_hold()
	if board.mira.state == MiraModel.ACTION:
		board.mira.reset_pose()
	if instant:
		hud.refresh(sim, GameState.lives())
		return
	board.camera.release(0.5)
	hud.set_controls_visible(true)
	hud.fly_reward(from, "ui2/heart.png", func():
		hud.pulse_lives()
		hud.refresh(sim, GameState.lives()))
	InputManager.clear()
	_acc = 0.0
	if state == State.CHEST:
		state = State.PLAYING

# --- Tutorial hints (one at a time, each shown once) ----------------------------------
func _near(r: int, kind: String) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := sim.px + dx
			var y := sim.py + dy
			if not sim.inb(x, y):
				continue
			var tl := sim.tile(x, y)
			match kind:
				"boulder":
					if sim.obj(x, y) == GridSim.O_BOULDER:
						return true
				"ice":
					if tl == GridSim.T_ICE:
						return true
				"quicksand":
					if tl == GridSim.T_QUICKSAND:
						return true
				"vent":
					if tl == GridSim.T_MAGMA_A or tl == GridSim.T_MAGMA_B:
						return true
				"current":
					if sim.is_current(tl):
						return true
				"plate_b":
					if tl == GridSim.T_PLATE_B:
						return true
				"spider":
					var e := sim.enemy_at(x, y)
					if e >= 0 and int(sim.enemies[e].type) == GridSim.E_SPIDER:
						return true
	return false


func _hint_candidates() -> Array:
	return [
		["move", _elapsed < 6.0 and level.id == LevelData.all_ids()[0], "Drag the joystick (or swipe) to move Mira one tile at a time."],
		["boulder", _near(2, "boulder"), "Boulders fall when nothing holds them. Push them sideways - never stand under one."],
		["chest", _adjacent_chest_dir() != GridSim.NONE, "A chest! Tap OPEN (or walk into it) for an extra life."],
		["ice", _near(1, "ice"), "Ice: you slide until something stops you."],
		["quicksand", _near(1, "quicksand"), "Quicksand: keep moving - linger and you sink."],
		["spider", _near(3, "spider"), "Spiders walk until blocked, then turn clockwise."],
		["vent", _near(2, "vent"), "Lava vents glow before they erupt. Cross between bursts."],
		["current", _near(1, "current"), "Water currents carry you along. Walk out at the sides."],
		["plate_b", _near(2, "plate_b"), "Iron plates open iron gates only. Weigh them down to keep them open."],
		["checkpoint", not _checkpoint_state.is_empty(), "Stuck? The CHECKPOINT button rewinds you here for one life."],
	]


func _tick_hints(delta: float) -> void:
	if not GameState.setting("show_hints") or not autoplay.is_empty():
		return
	if _hint_id != "":
		_hint_t -= delta
		if _hint_t <= 0.0:
			hud.show_hint("")
			_hint_id = ""
			_hint_t = -1.5   # small gap before the next hint
		return
	if _hint_t < 0.0:
		_hint_t += delta
		return
	if Engine.get_process_frames() % 8 != 0:
		return
	for h in _hint_candidates():
		if h[1] and not GameState.flag("hint_" + h[0]):
			_hint_id = h[0]
			_hint_t = 5.0
			GameState.set_flag("hint_" + h[0], true)
			hud.show_hint(h[2])
			return

# --- Death / rewind / game over -----------------------------------------------------
func _on_player_died(cause: String) -> void:
	state = State.DYING
	AudioManager.sfx("death")
	InputManager.vibrate(120)
	_deaths += 1
	GameState.bump_stat("deaths")
	GameState.add_lives(-1)
	hud.refresh(sim, GameState.lives())
	hud.set_context(false, false)
	var msg: String = {"crushed": "Crushed by a boulder!", "spikes": "Impaled on spikes!", "fire": "Burned!", "lava": "Caught by the lava!",
		"enemy": "Bitten!", "sank": "Swallowed by quicksand!"}.get(cause, "Ouch!")
	hud.toast(msg, UIKit.RED)
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	if GameState.lives() <= 0:
		_game_over()
	else:
		_restore_checkpoint()


func _restore_checkpoint() -> void:
	var st := _checkpoint_state if not _checkpoint_state.is_empty() else _start_state
	sim.load_state(st)
	board.rebuild(sim)
	_apply_settings()
	hud.refresh(sim, GameState.lives())
	_update_context()
	InputManager.clear()
	AudioManager.sfx("rewind")
	_acc = 0.0
	state = State.PLAYING


func _rewind_to_checkpoint() -> void:
	if state != State.PLAYING:
		return
	# Costs a life, exactly like a death (the classic "stuck" escape hatch).
	sim.alive = false
	sim.events = [{"e": "player_die", "cause": "rewind", "x": sim.px, "y": sim.py}]
	board.apply_events(sim.events)
	_deaths += 1
	GameState.add_lives(-1)
	hud.refresh(sim, GameState.lives())
	state = State.DYING
	hud.toast("Returning to checkpoint...")
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	if GameState.lives() <= 0:
		_game_over()
	else:
		_restore_checkpoint()


func _game_over() -> void:
	state = State.GAMEOVER
	GameState.clear_resume()
	AudioManager.sfx("gameover")
	hud.set_controls_visible(false)
	var p := ResultPanel.new()
	p.setup_game_over(level)
	p.action.connect(_on_result_action)
	_overlay.add_child(p)

# --- Win --------------------------------------------------------------------------
func _on_win() -> void:
	state = State.WON
	AudioManager.sfx("win")
	InputManager.vibrate(60)
	hud.set_controls_visible(false)
	hud.show_hint("")
	var secs := _elapsed
	var sc := GameState.compute_score(sim.diamonds, sim.reds, secs, int(level.get("par_seconds", 120)), _deaths)
	var stars := GameState.compute_stars(sim.reds, sim.total_reds, _deaths)
	var res := GameState.record_result(level.id, sc.total, secs, stars, sim.reds, _deaths)
	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree():
		return
	var p := ResultPanel.new()
	p.setup_win(level, sc, stars, secs, res.new_best, res.unlocked, sim)
	p.action.connect(_on_result_action)
	_overlay.add_child(p)


func _on_result_action(what: String) -> void:
	match what:
		"retry":
			if GameState.lives() <= 0:
				GameState.reset_lives()
			SceneRouter.go("game", {"level_id": level.id})
		"next":
			var nxt := GameState.next_level_id(level.id)
			if nxt != "" and LevelData.is_playable(nxt):
				SceneRouter.go("game", {"level_id": nxt})
			else:
				SceneRouter.go("levels", {"world": LevelData.world_of(level.id).get("id", 1)})
		"levels":
			SceneRouter.go("levels", {"world": LevelData.world_of(level.id).get("id", 1)})
		"menu":
			SceneRouter.go("menu")
		"resume":
			resume()

# --- Pause ------------------------------------------------------------------------
func pause() -> void:
	if state not in [State.PLAYING, State.INTRO]:
		return
	_prev_state = state
	state = State.PAUSED
	InputManager.clear()
	hud.set_controls_visible(false)
	# the level-intro banner would otherwise show through above the pause panel
	if is_instance_valid(_banner):
		_banner.queue_free()
		_banner = null
	var p := PauseMenu.new()
	p.level = level
	p.sim = sim
	p.action.connect(_on_pause_action)
	_overlay.add_child(p)


func resume() -> void:
	if state == State.PAUSED:
		state = _prev_state
		_acc = 0.0
		InputManager.clear()
		hud.set_controls_visible(true)


func _on_pause_action(what: String) -> void:
	match what:
		"resume":
			resume()
		"restart":
			GameState.clear_resume()
			SceneRouter.go("game", {"level_id": level.id})
		"settings":
			# settings open over the paused game; closing them returns to the pause menu
			state = State.PAUSED
			var st: Control = load("res://scenes/ui/settings.gd").new()
			st.set("embedded", true)
			_overlay.add_child(st)
			st.connect("closed", func():
				state = _prev_state
				pause())
		"levels":
			SceneRouter.go("levels", {"world": LevelData.world_of(level.id).get("id", 1)})
		"menu":
			SceneRouter.go("menu")


func on_back() -> bool:
	if state == State.CHEST:
		_skip_chest()
		return true
	if board.camera.overview:
		_toggle_overview()
		return true
	if state == State.PAUSED:
		for c in _overlay.get_children():
			if c.get("embedded") == true and c.has_method("on_back"):
				return c.on_back()
		for c in _overlay.get_children():
			if c is PauseMenu:
				c.close("resume")
				return true
		return true
	if state in [State.PLAYING, State.INTRO]:
		pause()
		return true
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state in [State.PLAYING, State.INTRO] and autoplay.is_empty():
			pause()


func _toggle_overview() -> void:
	if state not in [State.PLAYING, State.INTRO]:
		return
	board.camera.overview = not board.camera.overview
	AudioManager.sfx("click", -6.0)
	hud.toast("Overview - tap the map button to return" if board.camera.overview else "Back to Mira", UIKit.MUTED)


func _on_action(a: String) -> void:
	match a:
		"pause":
			if state == State.PAUSED:
				on_back()
			else:
				pause()
		"checkpoint":
			_rewind_to_checkpoint()
		"overview":
			_toggle_overview()
		"interact":
			if state == State.CHEST:
				_skip_chest()
			elif state == State.PLAYING:
				var d := _adjacent_chest_dir()
				if d != GridSim.NONE:
					InputManager.press_dir(d)
					InputManager.release_dir(d)


func _on_swipe_input(event: InputEvent) -> void:
	if state == State.CHEST:
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			_skip_chest()
		return
	if GameState.setting("control_style") != "joystick":
		InputManager.handle_swipe_event(event)


func _on_achievement(_id: String, title: String) -> void:
	AudioManager.sfx("achievement")
	hud.toast("Achievement: " + title.get_slice(":", 0), UIKit.GOLD_HI)
