extends SceneTree
## Replays every level's recorded solution in the deterministic GridSim and
## rewrites levels/index.json so that only verified levels are playable:
## verified ids stay in "levels", the rest move to "coming_soon" (shown locked).
## Usage: godot --headless --script res://tools/verify_levels.gd


func _init() -> void:
	var f := FileAccess.open("res://levels/index.json", FileAccess.READ)
	var idx: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var bad := 0
	for wd in idx.worlds:
		var ids: Array = wd.levels.duplicate()
		ids.append_array(wd.get("coming_soon", []))
		ids.sort()
		var ok: Array = []
		var soon: Array = []
		for id in ids:
			var lv := LevelData.load_level(id)
			var sim := LevelData.make_sim(lv)
			var sol: String = lv.get("solution", "")
			for a in LevelData.parse_solution(sol):
				sim.step(a)
				if sim.won or not sim.alive:
					break
			if sol != "" and sim.won:
				ok.append(id)
				print("VERIFIED ", id, " (", sol.length(), " inputs)")
			else:
				soon.append(id)
				bad += 1
				print("UNVERIFIED ", id, " -> coming soon")
		wd.levels = ok
		wd.coming_soon = soon
		wd.id = int(wd.id)
	# Keep worlds in id order so level progression runs world 1 -> 2 -> 3.
	idx.worlds.sort_custom(func(a, b): return int(a.id) < int(b.id))
	var out := FileAccess.open("res://levels/index.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(idx, "  "))
	out.close()
	print("unverified: ", bad)
	quit(0)
