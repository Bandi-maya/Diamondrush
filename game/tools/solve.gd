extends SceneTree
## Brute-force breadth-first solver used at design time to *prove* each level is
## solvable without dying. Usage:
##   godot --headless --path game --script res://tools/solve.gd -- <level_id> [max_states] [write]
## With "write" the shortest found solution is stored in the level JSON ("solution").
## Optional level key "solver_prefix": a hand-written opening the solver starts from.
## Optional key "solver_goal": "all" also requires every red gem.

const ACTIONS := [GridSim.UP, GridSim.DOWN, GridSim.LEFT, GridSim.RIGHT, GridSim.NONE]
const CH := {GridSim.UP: "U", GridSim.DOWN: "D", GridSim.LEFT: "L", GridSim.RIGHT: "R", GridSim.NONE: "."}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: -- <level_id> [max_states] [write]")
		quit(2)
		return
	var lid: String = args[0]
	var cap := int(args[1]) if args.size() > 1 else 400000
	var write := args.size() > 2 and args[2] == "write"
	var lvl := LevelData.load_level(lid)
	var sim := LevelData.make_sim(lvl)
	var prefix: String = lvl.get("solver_prefix", "")
	for a in LevelData.parse_solution(prefix):
		sim.step(a)
		if not sim.alive:
			print("PREFIX DIES at tick ", sim.t)
			quit(1)
			return
	var settle := sim.clone()
	for _i in 4:
		settle.step(GridSim.NONE)
	if settle.objs != sim.objs:
		for i in sim.objs.size():
			if sim.objs[i] != settle.objs[i]:
				print("WARN unstable cell at ", i % sim.w, ",", i / sim.w)
	var all_mode := args.size() > 4 and args[4] == "all"
	var need_reds: bool = lvl.get("solver_goal", "") == "all" or all_mode
	var timed := sim.enemies.size() > 0
	for tl in sim.tiles:
		if tl in [GridSim.T_SPIKE_A, GridSim.T_SPIKE_B, GridSim.T_FIRE_R, GridSim.T_FIRE_L, GridSim.T_FIRE_D, GridSim.T_FIRE_U, GridSim.T_MAGMA_A, GridSim.T_MAGMA_B, GridSim.T_CUR_U, GridSim.T_CUR_D, GridSim.T_CUR_L, GridSim.T_CUR_R]:
			timed = true
	var t0 := Time.get_ticks_msec()
	var weight := float(args[3]) if args.size() > 3 else 1.0
	# Weighted best-first search (A*-like). Priority = ticks*weight + heuristic.
	var states: Array = [var_to_bytes(sim.save_state())]
	var parent := PackedInt32Array([-1])
	var act := PackedByteArray([0])
	var depth := PackedInt32Array([0])
	var seen := {sim.state_key(): true}
	var heap: Array = []  # entries [priority, idx]
	_hpush(heap, [_heur(sim, need_reds), 0])
	var found := -1
	var probe := GridSim.new()
	var expanded := 0
	var best_d := 0
	while not heap.is_empty():
		var top: Array = _hpop(heap)
		var ci: int = top[1]
		var cur: Dictionary = bytes_to_var(states[ci])
		expanded += 1
		var any_falling := false
		for f in cur.falling:
			if f == 1:
				any_falling = true
				break
		if not any_falling and cur.has("slide"):
			for f in cur.slide:
				if f != 0:
					any_falling = true
					break
		probe.load_state(cur)
		var forced := probe.forced_dir() != GridSim.NONE
		for a in ACTIONS:
			if forced and a != GridSim.NONE:
				continue  # input is ignored while carried by ice/current: expand once
			if a == GridSim.NONE and not (timed or any_falling or forced):
				continue
			probe.load_state(cur)
			probe.step(a)
			if not probe.alive:
				continue
			if probe.won and (not need_reds or probe.reds == probe.total_reds):
				states.append(null)
				parent.append(ci)
				act.append(a)
				depth.append(depth[ci] + 1)
				found = states.size() - 1
				break
			if probe.won:
				continue
			best_d = maxi(best_d, probe.diamonds)
			var k := probe.state_key()
			if seen.has(k):
				continue
			seen[k] = true
			states.append(var_to_bytes(probe.save_state()))
			parent.append(ci)
			act.append(a)
			depth.append(depth[ci] + 1)
			_hpush(heap, [(depth[ci] + 1) * weight + _heur(probe, need_reds), states.size() - 1])
		if ci > 0:
			states[ci] = PackedByteArray()
		if found >= 0 or states.size() > cap:
			break
	var ms := Time.get_ticks_msec() - t0
	if found < 0:
		var best := best_d
		print("expanded ", expanded)
		print("best diamonds reached (frontier only): ", best, " quota ", sim.quota)
		print("NO SOLUTION for %s (explored %d states, %d ms)" % [lid, states.size(), ms])
		quit(1)
		return
	var path := ""
	var n := found
	while parent[n] >= 0:
		path = CH[act[n]] + path
		n = parent[n]
	var full := prefix + path
	print("SOLVED %s in %d ticks (%d states, %d ms)" % [lid, full.length(), states.size(), ms])
	print("SOLUTION ", full)
	if write:
		var p := "res://levels/%s.json" % lid
		var f := FileAccess.open(p, FileAccess.READ)
		var d: Dictionary = JSON.parse_string(f.get_as_text())
		f.close()
		d["solution_all" if all_mode else "solution"] = full
		var out := FileAccess.open(ProjectSettings.globalize_path(p), FileAccess.WRITE)
		out.store_string(_pretty(d))
		out.close()
		print("written")
	quit(0)


## JSON writer that keeps map rows one per line for readability.
func _pretty(d: Dictionary) -> String:
	var keys := ["name", "subtitle", "world", "quota", "par_seconds", "hint", "solver_prefix", "solver_goal", "map", "solution", "solution_all"]
	var lines: Array = []
	for k in keys:
		if not d.has(k):
			continue
		if k == "map":
			var rows: Array = []
			for r in d.map:
				rows.append("    " + JSON.stringify(r))
			lines.append("  \"map\": [\n" + ",\n".join(rows) + "\n  ]")
		else:
			lines.append("  %s: %s" % [JSON.stringify(k), JSON.stringify(d[k])])
	for k in d.keys():
		if not keys.has(k) and k != "id":
			lines.append("  %s: %s" % [JSON.stringify(k), JSON.stringify(d[k])])
	return "{\n" + ",\n".join(lines) + "\n}\n"


## Heuristic: distance to nearest still-needed target plus a large cost per
## missing diamond (key/door order is left to the search).
func _heur(s: GridSim, need_reds: bool) -> float:
	var missing := maxi(0, s.quota - s.diamonds)
	var miss_red := (s.total_reds - s.reds) if need_reds else 0
	var best := 9999
	var want_exit := missing == 0 and miss_red == 0
	for i in s.objs.size():
		var o := s.objs[i]
		if (not want_exit and (o == GridSim.O_DIAMOND or (need_reds and o == GridSim.O_RED))) or (want_exit and s.tiles[i] == GridSim.T_EXIT):
			var d: int = absi(i % s.w - s.px) + absi(i / s.w - s.py)
			best = mini(best, d)
	if want_exit:
		for i in s.tiles.size():
			if s.tiles[i] == GridSim.T_EXIT:
				best = absi(i % s.w - s.px) + absi(i / s.w - s.py)
	if best == 9999:
		best = 0
	return float(best) + 40.0 * float(missing + miss_red)


func _hpush(hp: Array, item: Array) -> void:
	hp.append(item)
	var i := hp.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if hp[p][0] <= hp[i][0]:
			break
		var tmp = hp[p]; hp[p] = hp[i]; hp[i] = tmp
		i = p


func _hpop(hp: Array) -> Array:
	var top: Array = hp[0]
	var last: Array = hp.pop_back()
	if hp.is_empty():
		return top
	hp[0] = last
	var i := 0
	var n := hp.size()
	while true:
		var l := 2 * i + 1
		var r := l + 1
		var m := i
		if l < n and hp[l][0] < hp[m][0]:
			m = l
		if r < n and hp[r][0] < hp[m][0]:
			m = r
		if m == i:
			break
		var tmp = hp[m]; hp[m] = hp[i]; hp[i] = tmp
		i = m
	return top
