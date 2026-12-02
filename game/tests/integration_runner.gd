extends Node
## Integration tests that drive the real Game scene (controller + renderer + HUD +
## overlays + persistence) the way a player would, sped up with Engine.time_scale.
## Run: godot --headless res://tests/integration_runner.tscn

var _pass := 0
var _fail := 0
var _log: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detach.call_deferred()


## This node is loaded as the main scene, so SceneRouter.go() -> change_scene_to_file()
## would free it (and kill the running coroutine). Hand "current scene" to a throwaway
## placeholder so scene changes replace that instead, while this node stays under root.
func _detach() -> void:
	var placeholder := Node.new()
	placeholder.name = "IntegrationPlaceholder"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	_run()


func check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("  PASS ", msg)
	else:
		_fail += 1
		_log.append(msg)
		print("  FAIL ", msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _game():
	return get_tree().current_scene


func _wait_state(states: Array, timeout_s: float) -> bool:
	var t := 0.0
	while t < timeout_s:
		var g = _game()
		if g and g.has_method("pause") and g.state in states:
			return true
		await _wait(0.1)
		t += 0.1
	return false


func _run() -> void:
	var backup: Dictionary = GameState.data.duplicate(true)
	GameState.reset_progress()
	GameState.reset_lives()
	Engine.time_scale = 6.0
	# 1. Every level completed through the real game scene, in order, from a fresh save.
	var ids := LevelData.all_ids()
	for id in ids:
		check(GameState.is_unlocked(id), "%s unlocked before playing it" % id)
		SceneRouter.go("game", {"level_id": id, "autoplay": true})
		await _wait(0.6)
		var ok := await _wait_state([4], 120.0)  # State.WON
		check(ok, "%s completed by the Game scene (state WON)" % id)
		await _wait(1.0)
		check(GameState.is_completed(id), "%s result persisted" % id)
		check(int(GameState.level_record(id).get("best_score", 0)) > 0, "%s high score stored" % id)
	check(GameState.data.achievements.has("world1"), "world 1 achievement after clearing it")
	# 2. Death -> lives -1 -> rewind to start; game over at 0 lives; retry restores lives.
	SceneRouter.go("game", {"level_id": "w1_04"})
	await _wait(0.6)
	var g = _game()
	GameState.data.lives = 2
	InputManager.press_dir(GridSim.RIGHT)
	InputManager.release_dir(GridSim.RIGHT)
	# walk right onto the spikes at (3,1) then keep walking -> spikes kill on a beat
	InputManager.press_dir(GridSim.RIGHT)
	var died := await _wait_state([2], 20.0)  # DYING
	InputManager.release_dir(GridSim.RIGHT)
	check(died, "walking into raised spikes kills the player")
	await _wait(1.5)
	check(GameState.lives() == 1, "a death costs one life (lives=%d)" % GameState.lives())
	check(g.state == 1 and g.sim.px == 1 and g.sim.py == 1 and g.sim.alive, "rewound to level start and playing again")
	g._rewind_to_checkpoint()
	var over := await _wait_state([5], 10.0)  # GAMEOVER
	check(over, "checkpoint rewind on the last life leads to game over")
	g._on_result_action("retry")
	await _wait(1.0)
	check(GameState.lives() == GameState.START_LIVES, "retry after game over restores lives")
	# 3. Pause / resume / back button
	g = _game()
	await _wait(0.3)
	g.state = 1
	g.pause()
	check(g.state == 3, "pause() enters PAUSED")
	var t0: int = g.sim.t
	await _wait(1.0)
	check(g.sim.t == t0, "simulation frozen while paused")
	g.on_back()
	await _wait(0.2)
	check(g.state == 1, "Back while paused resumes")
	g.on_back()
	check(g.state == 3, "Back while playing pauses")
	g._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(g.state == 3, "stays paused when the app is backgrounded")
	g.resume()
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.state == 3, "focus loss auto-pauses")
	# 4. Checkpoint persistence -> Continue after restart
	SceneRouter.go("game", {"level_id": "w1_00", "autoplay": true})
	await _wait(0.6)
	var hit := false
	for i in 200:
		await _wait(0.05)
		if not GameState.data.resume.is_empty():
			hit = true
			break
	check(hit, "touching a checkpoint stores a resume snapshot on disk")
	var disk := SaveManager.load_data()
	check(disk.resume.get("level_id", "") == "w1_00", "resume snapshot is in the saved file")
	SceneRouter.go("game", {"level_id": "w1_00", "resume": true})
	await _wait(0.8)
	g = _game()
	check(g.board.checkpoint_cells.size() == 1 and g.sim.tile(g.sim.px, g.sim.py) == GridSim.T_CHECKPOINT, "Continue starts on the saved checkpoint")
	# 5. Menus load
	for k in ["menu", "levels", "settings", "howto", "credits", "scores", "character", "collection", "achievements", "hud_editor"]:
		SceneRouter.go(k)
		# First load of a screen can exceed a fixed delay (level select loads all 16 levels),
		# so wait for the router's transition to finish instead of a fixed 0.6 s.
		await _wait(0.1)
		var waited := 0.0
		while SceneRouter._busy and waited < 10.0:
			await _wait(0.05)
			waited += 0.05
		check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SceneRouter.SCENES[k], "%s screen opens" % k)
	Engine.time_scale = 1.0
	GameState.data = backup
	GameState.save()
	print("\n==== integration: %d passed, %d failed ====" % [_pass, _fail])
	for l in _log:
		print("  FAIL ", l)
	get_tree().quit(_fail)
