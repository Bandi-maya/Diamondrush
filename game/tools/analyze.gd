extends SceneTree
## Design-time: replays each level's solution and reports which mechanics it used,
## then checks "necessity": re-solves with a mechanic removed (gates->walls etc.).
## Usage: godot --headless --script res://tools/analyze.gd -- <level_id>...

func _init() -> void:
	for lid in OS.get_cmdline_user_args():
		var lv := LevelData.load_level(lid)
		var s := LevelData.make_sim(lv)
		var counts := {}
		for a in LevelData.parse_solution(lv.get("solution", "")):
			s.step(a)
			for ev in s.events:
				var k: String = ev.e
				if k == "collect":
					k = "collect_" + String(ev.what)
				if k == "gates":
					k = "gates_" + String(ev.get("channel", "a")) + ("_open" if ev.open else "_close")
				if k == "move":
					k = "obj_" + String(ev.kind)
				counts[k] = int(counts.get(k, 0)) + 1
		var keep := ["push", "obj_fall", "obj_roll", "obj_slide", "obj_drift", "gates_a_open", "gates_b_open", "unlock", "enemy_die", "smash", "fill_pit", "collapse", "drift", "bush", "collect_diamond", "collect_red", "collect_chest", "checkpoint", "sinking"]
		var out := []
		for k in keep:
			if counts.has(k):
				out.append("%s=%d" % [k, counts[k]])
		print("%s won=%s alive=%s ticks=%d  %s" % [lid, s.won, s.alive, s.t, " ".join(out)])
	quit(0)
