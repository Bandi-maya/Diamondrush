extends Node
## Visits the v2 screens and captures real rendered screenshots.
## Run (needs a display, e.g. xvfb):
##   godot --rendering-driver opengl3 --resolution 2400x1080 -- --screens --shots=/abs/dir
## Single gameplay shot: --single=<level_id>:<seconds>:<file_name>
## Subset: --only=lobby,map,...   (names below)

var out_dir := "user://shots"
var single := ""
var only: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.split("=")[1]
		elif a.begins_with("--single="):
			single = a.split("=")[1]
		elif a.begins_with("--only="):
			only = a.split("=")[1].split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _want(n: String) -> bool:
	return only.is_empty() or only.has(n)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("shot ", name, " ", img.get_size())


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _go(key: String, p: Dictionary = {}) -> void:
	SceneRouter.go(key, p)
	await _wait(0.3)
	var t := 0.0
	while SceneRouter._busy and t < 10.0:
		await _wait(0.05)
		t += 0.05
	await _wait(0.6)


func _game():
	return get_tree().current_scene


func _run() -> void:
	var backup: Dictionary = GameState.data.duplicate(true)
	if single != "":
		var parts := single.split(":")
		await _go("game", {"level_id": parts[0], "autoplay": true})
		await _wait(float(parts[1]))
		await _shot(parts[2])
		get_tree().quit()
		return
	# demo progress so the menus show something
	var ids := LevelData.all_ids()
	GameState.data.progress.unlocked = ids.slice(0, 19)
	for id in ids.slice(0, 18):
		GameState.data.progress.levels[id] = {"completed": true, "stars": 3 if id.ends_with("2") else 2, "best_score": 2400, "best_time": 61.0, "reds": 0}
	GameState.data.collection.relics = {"w1_10": "rare"}
	GameState.data.achievements = {"first_gem": true, "tutorial": true, "world1": true, "crusher": true}
	GameState.data.flags["intro_seen"] = true
	for k in ["hint_move", "hint_boulder", "hint_chest", "hint_checkpoint"]:
		GameState.data.flags[k] = true
	if _want("lobby"):
		await _go("menu")
		await _wait(1.5)
		await _shot("v2_lobby")
	if _want("map"):
		await _go("levels", {"world": 3})
		await _shot("v2_world_map")
	if _want("character"):
		await _go("character")
		await _wait(1.0)
		await _shot("v2_character")
	if _want("collection"):
		await _go("collection")
		await _shot("v2_collection")
	if _want("achievements"):
		await _go("achievements")
		await _shot("v2_achievements")
	if _want("settings"):
		await _go("settings", {"page": "Graphics"})
		await _shot("v2_settings")
		await _go("settings", {"page": "Controls"})
		await _shot("v2_settings_controls")
	if _want("hud"):
		await _go("hud_editor")
		await _shot("v2_hud_editor")
	if _want("jungle"):
		await _go("game", {"level_id": "w1_05", "autoplay": true})
		await _wait(6.0)
		await _shot("v2_gameplay_jungle")
	if _want("castle"):
		await _go("game", {"level_id": "w3_02", "autoplay": true})
		await _wait(4.5)
		await _shot("v2_gameplay_castle")
	if _want("frost"):
		await _go("game", {"level_id": "w2_03", "autoplay": true})
		await _wait(5.0)
		await _shot("v2_gameplay_frost")
	if _want("chest"):
		await _go("game", {"level_id": "w1_00", "autoplay": true, "show_chest": true})
		var t := 0.0
		while _game().state != 6 and t < 60.0:
			await _wait(0.05)
			t += 0.05
		await _wait(1.6)
		await _shot("v2_chest")
	if _want("intro"):
		GameState.data.flags.erase("hint_move")
		await _go("game", {"level_id": "w3_01"})
		await _wait(1.0)
		await _shot("v2_level_intro")
	if _want("pause"):
		# always pause from a freshly loaded level (no leftover intro/autoplay state)
		await _go("game", {"level_id": "w1_02"})
		await _wait(1.0)
		_game().state = 1
		_game().pause()
		await _wait(0.6)
		await _shot("v2_pause")
	if _want("complete"):
		await _go("game", {"level_id": "w1_01", "autoplay": true})
		var t2 := 0.0
		while _game().state != 4 and t2 < 60.0:
			await _wait(0.1)
			t2 += 0.1
		await _wait(2.6)
		await _shot("v2_level_complete")
	if _want("splash"):
		GameState.data.flags["intro_seen"] = false
		get_tree().change_scene_to_file("res://scenes/boot.tscn")
		await _wait(2.4)
		await _shot("v2_splash")
	GameState.data = backup
	GameState.save()
	print("tour done")
	get_tree().quit()
