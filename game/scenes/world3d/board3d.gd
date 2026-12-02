class_name Board3D
extends Node3D
## 2.5D presentation of a GridSim: three-quarter orthographic view of real 3D
## tiles, props, creatures and Mira. Pure presentation - it never mutates the
## simulation; it consumes the sim's events (same contract as v1's BoardView).
##
## Draw-call budget: floors and walls are MultiMeshes (one per texture variant),
## everything dynamic is a small node. Particles come from FxPool.

signal chest_opened(tier: String, world_pos: Vector3)

const H := Props3D.WALL_H
const BORDER := 5

var sim: GridSim
var theme_name := "jungle"
var tick_time := 0.13
var checkpoint_cells: Dictionary = {}     # Vector2i -> true once activated
var quality := {"shadows": 1, "particles": 1.0, "ambient": true, "markers": false, "high_contrast": false}

var camera: GameCamera
var mira: MiraModel
var fx: FxPool
var sun: DirectionalLight3D
var env: WorldEnvironment
var chest_light: OmniLight3D

var _static: Node3D
var _dyn: Node3D
var _objs: Node3D
var _floor_mm: Array[MultiMeshInstance3D] = []
var _floor_idx: Dictionary = {}           # cell index -> [mm_index, instance]
var _cell_node: Dictionary = {}           # cell index -> Node3D (dynamic tile visuals)
var _cell_kind: Dictionary = {}           # cell index -> tile id shown
var _obj_nodes: Dictionary = {}           # oid -> Node3D
var _enemy_nodes: Dictionary = {}         # enemy id -> Node3D
var _flames: Array[Sprite3D] = []
var _flame_tex: Array = []
var _anim_t := 0.0
var _hold_player := false                 # chest sequence holds Mira in front of the chest
var _held_cell := Vector2i.ZERO
var _markers: Array = []


func _ready() -> void:
	_static = Node3D.new()
	add_child(_static)
	_dyn = Node3D.new()
	add_child(_dyn)
	_objs = Node3D.new()
	add_child(_objs)
	fx = FxPool.new()
	add_child(fx)
	camera = GameCamera.new()
	add_child(camera)
	camera.current = true
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -32, 0)
	add_child(sun)
	env = WorldEnvironment.new()
	add_child(env)
	chest_light = OmniLight3D.new()
	chest_light.light_color = Color("#ffcf6a")
	chest_light.omni_range = 3.5
	chest_light.light_energy = 0.0
	chest_light.visible = false
	chest_light.shadow_enabled = false
	add_child(chest_light)
	_flame_tex = Props3D.flame_frames()


static func cell_pos(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, 0.0, c.y + 0.5)


func apply_quality(q: Dictionary) -> void:
	var before := quality.duplicate()
	quality.merge(q, true)
	if sim != null and mira != null and is_inside_tree():
		for k in ["particles", "ambient", "markers", "high_contrast", "glow"]:
			if before.get(k) != quality.get(k):
				rebuild.call_deferred(sim)   # presentation-only rebuild from the current sim state
				break
	if sun:
		var sh: int = int(quality.shadows)
		sun.shadow_enabled = sh > 0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 30.0
		sun.shadow_blur = 1.0 if sh >= 2 else 0.4
		sun.shadow_bias = 0.04
		sun.shadow_normal_bias = 1.2
		RenderingServer.directional_shadow_atlas_set_size(4096 if sh >= 2 else 2048, sh >= 2)


# ------------------------------------------------------------------ build
func rebuild(s: GridSim) -> void:
	sim = s
	for n in [_static, _dyn, _objs]:
		for c in n.get_children():
			c.queue_free()
	_floor_mm.clear()
	_floor_idx.clear()
	_cell_node.clear()
	_cell_kind.clear()
	_obj_nodes.clear()
	_enemy_nodes.clear()
	_flames.clear()
	_markers.clear()
	_hold_player = false
	var w := Look3D.world(theme_name)
	_build_environment(w)
	_build_static()
	for y in sim.h:
		for x in sim.w:
			_refresh_cell(x, y)
			var o := sim.obj(x, y)
			if o != GridSim.O_NONE:
				_spawn_obj(sim.oid[sim.idx(x, y)], o, Vector2i(x, y))
	for e in sim.enemies:
		if e.alive:
			_spawn_enemy(e)
	mira = MiraModel.new()
	mira.outfit = GameState.setting("outfit") if GameState else "expedition"
	mira.reduced_motion = bool(GameState.setting("reduced_motion")) if GameState else false
	_objs.add_child(mira)
	mira.position = cell_pos(Vector2i(sim.px, sim.py))
	mira.face_dir(sim.facing)
	mira.facing_angle = mira.target_angle
	for i in 14:
		var f := Sprite3D.new()
		f.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		f.pixel_size = 0.0075
		f.shaded = false
		f.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		f.modulate = Color(1, 1, 1, 0.95)
		f.visible = false
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dyn.add_child(f)
		_flames.append(f)
	fx.build(float(quality.particles))
	fx.set_ambient(w.particles, bool(quality.ambient), w.accent.lightened(0.4) if w.particles != "snow" else Color.WHITE)
	camera.bounds = Rect2(0, 0, sim.w, sim.h)
	camera.reduced_motion = bool(GameState.setting("reduced_motion")) if GameState else false
	camera.shake_enabled = bool(GameState.setting("screen_shake")) if GameState else true
	camera.snap_to(mira.position)
	apply_quality({})


func _build_environment(w: Dictionary) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = w.bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = w.ambient
	e.ambient_light_energy = 0.55 if not quality.high_contrast else 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.adjustment_enabled = bool(quality.high_contrast)
	e.adjustment_contrast = 1.25
	e.adjustment_saturation = 1.1
	if bool(quality.get("glow", false)):
		e.glow_enabled = true
		e.glow_intensity = 0.5
		e.glow_bloom = 0.05
		e.glow_hdr_threshold = 1.1
	env.environment = e
	sun.light_color = w.sun
	sun.light_energy = w.sun_e


func _hash(i: int) -> int:
	return absi(hash(i * 7919 + 13)) % 4


func _build_static() -> void:
	var walls_by_var: Array = [[], [], [], []]
	var border_by_var: Array = [[], [], [], []]
	var floors_by_var: Array = [[], [], [], []]
	for y in range(-BORDER, sim.h + BORDER):
		for x in range(-BORDER, sim.w + BORDER):
			var inside := sim.inb(x, y)
			var v := _hash((y + 50) * 211 + x + 50)
			if not inside:
				border_by_var[v].append(Vector2i(x, y))
				continue
			var tl := sim.tile(x, y)
			if tl == GridSim.T_WALL:
				walls_by_var[v].append(Vector2i(x, y))
			elif tl != GridSim.T_PIT:
				floors_by_var[v].append(Vector2i(x, y))
	var side_mat := Look3D.tmat(theme_name + "/wall_side_0.png", Color.WHITE, 0.9, Vector3.ONE, true)
	for v in 4:
		var top_mat := Look3D.tmat(theme_name + "/wall_top_%d.png" % v, Color.WHITE, 0.88, Vector3.ONE, true)
		var cells: Array = walls_by_var[v] + border_by_var[v]
		if cells.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Look3D.wall_block(H)
		mm.instance_count = cells.size()
		for i in cells.size():
			var c: Vector2i = cells[i]
			var border := not sim.inb(c.x, c.y)
			var t := Transform3D(Basis(), cell_pos(c))
			mm.set_instance_transform(i, t)
			var dist := 0.0
			if border:
				dist = maxf(maxf(-c.x, c.x - sim.w + 1), maxf(-c.y, c.y - sim.h + 1))
			var shade := 1.0 - clampf(dist * 0.12, 0.0, 0.55)
			mm.set_instance_color(i, Color(shade, shade, shade))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = null
		_static.add_child(inst)
		# Two surfaces: top / sides
		var m2 := mm.mesh.duplicate() as ArrayMesh
		m2.surface_set_material(0, top_mat)
		m2.surface_set_material(1, side_mat)
		mm.mesh = m2
	for v in 4:
		var cells2: Array = floors_by_var[v]
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = Look3D.floor_quad()
		mm2.instance_count = cells2.size()
		for i in cells2.size():
			var c2: Vector2i = cells2[i]
			mm2.set_instance_transform(i, Transform3D(Basis().rotated(Vector3.UP, PI * 0.5 * _hash(c2.x * 31 + c2.y)), cell_pos(c2)))
			_floor_idx[sim.idx(c2.x, c2.y)] = [v, i]
		var fi := MultiMeshInstance3D.new()
		fi.multimesh = mm2
		fi.material_override = Look3D.tmat(theme_name + "/floor_%d.png" % v, Color(0.92, 0.92, 0.92), 0.95)
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_static.add_child(fi)
		_floor_mm.append(fi)
	# dark void below the board so nothing shows "under" the world
	var under := Look3D.mi(Look3D.floor_quad(), Look3D.mat(Look3D.world(theme_name).bg.darkened(0.4), 1.0), Vector3(sim.w * 0.5, -1.05, sim.h * 0.5), _static, false)
	under.scale = Vector3(sim.w + BORDER * 2 + 20, 1, sim.h + BORDER * 2 + 20)


func _hide_floor(i: int) -> void:
	if _floor_idx.has(i):
		var e: Array = _floor_idx[i]
		var mm: MultiMesh = _floor_mm[e[0]].multimesh
		mm.set_instance_transform(e[1], Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0, -5, 0)))
		_floor_idx.erase(i)


## Builds/updates the dynamic visual for one cell from the sim's current tile.
func _refresh_cell(x: int, y: int) -> void:
	var i := sim.idx(x, y)
	var tl := sim.tile(x, y)
	if _cell_kind.get(i, -1) == tl:
		return
	if _cell_node.has(i):
		var old: Node3D = _cell_node[i]
		if is_instance_valid(old):
			old.queue_free()
		_cell_node.erase(i)
	_cell_kind[i] = tl
	var p := cell_pos(Vector2i(x, y))
	var n: Node3D = null
	match tl:
		GridSim.T_WALL:
			return
		GridSim.T_FLOOR:
			if not _floor_idx.has(i):
				# a filled pit / smashed spot: new floor slab
				n = Node3D.new()
				Look3D.mi(Look3D.floor_quad(), Look3D.tmat(theme_name + "/floor_%d.png" % _hash(i), Color(0.75, 0.72, 0.68), 0.95), Vector3(0, 0.0, 0), n, false)
		GridSim.T_BUSH:
			n = Props3D.bush(theme_name, i)
		GridSim.T_GOLD_DOOR:
			n = Props3D.door(true, theme_name)
		GridSim.T_SILVER_DOOR:
			n = Props3D.door(false, theme_name)
		GridSim.T_CHECKPOINT:
			n = Props3D.checkpoint(theme_name)
			if checkpoint_cells.has(Vector2i(x, y)):
				_set_checkpoint_lit(n, true, false)
		GridSim.T_EXIT:
			n = Props3D.exit_arch(theme_name)
		GridSim.T_SPIKE_A, GridSim.T_SPIKE_B:
			n = Props3D.spikes(theme_name)
		GridSim.T_FIRE_R, GridSim.T_FIRE_L, GridSim.T_FIRE_D, GridSim.T_FIRE_U:
			n = Props3D.statue(theme_name, sim.fire_dir(tl))
		GridSim.T_PLATE:
			n = Props3D.plate("a")
		GridSim.T_PLATE_B:
			n = Props3D.plate("b")
		GridSim.T_GATE:
			n = Props3D.gate("a")
		GridSim.T_GATE_B:
			n = Props3D.gate("b")
		GridSim.T_PIT:
			_hide_floor(i)
			n = Props3D.pit()
		GridSim.T_CRACKED:
			n = Node3D.new()
			var cq := Look3D.mi(Look3D.floor_quad(), Look3D.fx_mat("common/glyph.png", Color(0.05, 0.03, 0.02, 0.55), false), Vector3(0, 0.008, 0), n, false)
			cq.rotation.y = 0.6
			cq.scale = Vector3(0.9, 1, 0.9)
			var cq2 := Look3D.mi(Look3D.box(Vector3(0.9, 0.01, 0.04)), Look3D.mat(Color("#0c0a07")), Vector3(0, 0.006, 0), n, false)
			cq2.rotation.y = -0.7
		GridSim.T_ICE:
			n = Node3D.new()
			var iq := Look3D.mi(Look3D.floor_quad(), Look3D.tmat("common/ice.png", Color(1, 1, 1), 0.08, Vector3.ONE, false, 0.15), Vector3(0, 0.006, 0), n, false)
			iq.scale = Vector3(1.0, 1, 1.0)
		GridSim.T_QUICKSAND:
			_hide_floor(i)
			n = Node3D.new()
			Look3D.mi(Look3D.floor_quad(), Look3D.flow_shader_mat("common/quicksand.png", Vector2.ZERO, 0.6, 0.0, Color(1, 1, 1)), Vector3(0, -0.03, 0), n, false)
		GridSim.T_RUBBLE:
			n = Props3D.rubble(theme_name, i)
		GridSim.T_MAGMA_A, GridSim.T_MAGMA_B:
			n = Node3D.new()
			Look3D.mi(Look3D.floor_quad(), Look3D.tmat("common/vent.png", Color.WHITE, 0.9), Vector3(0, 0.006, 0), n, false)
			var lava := Look3D.mi(Look3D.floor_quad(), Look3D.flow_shader_mat("common/magma.png", Vector2(0.15, 0.1), 0.25, 2.2, Color(1, 1, 1)), Vector3(0, 0.012, 0), n, false)
			lava.scale = Vector3(0.86, 1, 0.86)
			lava.visible = false
			n.set_meta("lava", lava)
		GridSim.T_CUR_U, GridSim.T_CUR_D, GridSim.T_CUR_L, GridSim.T_CUR_R:
			n = Node3D.new()
			var dvec: Vector2i = GridSim.DIRS[sim.current_dir(tl)]
			var wq := Look3D.mi(Look3D.floor_quad(), Look3D.flow_shader_mat("common/current.png", Vector2(0, 1), 0.9, 0.35, Color(0.8, 1, 1)), Vector3(0, 0.007, 0), n, false)
			wq.rotation.y = atan2(float(-dvec.x), float(-dvec.y))
	if n:
		n.position = p
		_dyn.add_child(n)
		_cell_node[i] = n
		if bool(quality.high_contrast) and tl in [GridSim.T_SPIKE_A, GridSim.T_SPIKE_B, GridSim.T_PIT, GridSim.T_QUICKSAND, GridSim.T_MAGMA_A, GridSim.T_MAGMA_B, GridSim.T_CRACKED]:
			var ring := Look3D.mi(Look3D.floor_quad(), Look3D.fx_mat("common/glyph.png", Color(1, 0.2, 0.2, 0.9)), Vector3(0, 0.02, 0), n, false)
			ring.scale = Vector3(1.0, 1, 1.0)


func _obj_node(o: int) -> Node3D:
	match o:
		GridSim.O_BOULDER: return Props3D.boulder(theme_name)
		GridSim.O_DIAMOND: return Props3D.gem(false)
		GridSim.O_RED: return Props3D.gem(true)
		GridSim.O_GKEY: return Props3D.key(true)
		GridSim.O_SKEY: return Props3D.key(false)
		GridSim.O_CHEST: return Props3D.chest("standard")
		GridSim.O_CHEST_RARE: return Props3D.chest("rare")
		GridSim.O_CHEST_SECRET: return Props3D.chest("secret")
	return Node3D.new()


func _spawn_obj(id: int, o: int, c: Vector2i) -> void:
	var n := _obj_node(o)
	n.position = cell_pos(c)
	n.set_meta("type", o)
	n.set_meta("phase", float(id % 17) * 0.7)
	if (o == GridSim.O_RED or o == GridSim.O_CHEST_SECRET) and sim.tile(c.x, c.y) == GridSim.T_BUSH:
		n.visible = false   # hidden inside brush until revealed
	_objs.add_child(n)
	_obj_nodes[id] = n
	if bool(quality.markers) and o in [GridSim.O_DIAMOND, GridSim.O_RED, GridSim.O_GKEY, GridSim.O_SKEY]:
		_add_marker(n, o)


## Colour-blind markers: distinct shapes + letters floating above collectibles.
func _add_marker(n: Node3D, o: int) -> void:
	var sp := Sprite3D.new()
	var kind: String = {GridSim.O_DIAMOND: "diamond", GridSim.O_RED: "red", GridSim.O_GKEY: "gold", GridSim.O_SKEY: "silver"}[o]
	sp.texture = Look3D.tex("common/marker_%s.png" % kind)
	sp.modulate = {GridSim.O_DIAMOND: Color("#e7c8ff"), GridSim.O_RED: Color("#ffc0c8"), GridSim.O_GKEY: Color("#ffe08a"), GridSim.O_SKEY: Color("#ffffff")}[o]
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.no_depth_test = true
	sp.shaded = false
	sp.pixel_size = 0.0038
	sp.position = Vector3(0, 0.78, 0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(sp)


func _spawn_enemy(e: Dictionary) -> void:
	var n: Node3D
	match int(e.type):
		GridSim.E_SNAKE: n = Props3D.snake(theme_name)
		GridSim.E_BEETLE: n = Props3D.beetle(theme_name)
		_: n = Props3D.spider(theme_name)
	n.position = cell_pos(Vector2i(e.x, e.y))
	n.set_meta("type", e.type)
	n.rotation.y = _dir_angle(int(e.dir))
	_objs.add_child(n)
	_enemy_nodes[e.id] = n


static func _dir_angle(dir: int) -> float:
	match dir:
		GridSim.UP: return PI
		GridSim.LEFT: return -PI / 2
		GridSim.RIGHT: return PI / 2
	return 0.0

# ------------------------------------------------------------------ events
func apply_events(events: Array) -> void:
	for ev in events:
		match ev.e:
			"move":
				_on_obj_move(ev)
			"fill_pit":
				var s: Node3D = _obj_nodes.get(ev.id)
				_obj_nodes.erase(ev.id)
				var c := Vector2i(ev.x, ev.y)
				if s:
					var tw := create_tween()
					tw.tween_interval(tick_time)
					tw.tween_property(s, "position:y", -0.5, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw.tween_callback(s.queue_free)
				fx.burst("dust", cell_pos(c) + Vector3(0, 0.1, 0), Color("#c9b48a"))
				var i := sim.idx(c.x, c.y)
				_cell_kind.erase(i)
				get_tree().create_timer(tick_time + 0.2).timeout.connect(func():
					if sim and is_instance_valid(self):
						_refresh_cell(c.x, c.y))
				camera.shake(0.6)
			"collect":
				_on_collect(ev)
			"bush":
				var bi := sim.idx(ev.x, ev.y)
				var bn: Node3D = _cell_node.get(bi)
				_cell_node.erase(bi)
				_cell_kind[bi] = GridSim.T_FLOOR
				if bn:
					var tw2 := create_tween()
					tw2.tween_property(bn, "scale", Vector3(1.3, 0.05, 1.3), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
					tw2.tween_callback(bn.queue_free)
				var w := Look3D.world(theme_name)
				fx.burst("leaf", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.3, 0), (w.bush[1] as Color))
				for id in _obj_nodes:
					var on: Node3D = _obj_nodes[id]
					if on.position.distance_to(cell_pos(Vector2i(ev.x, ev.y))) < 0.1:
						on.visible = true
			"unlock":
				var ui := sim.idx(ev.x, ev.y)
				var un: Node3D = _cell_node.get(ui)
				_cell_node.erase(ui)
				_cell_kind[ui] = GridSim.T_FLOOR
				if un:
					var slab: Node3D = un.get_meta("slab")
					var tw3 := create_tween()
					tw3.tween_property(slab, "position:y", -0.85, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw3.tween_callback(un.queue_free)
				fx.burst("spark", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.5, 0), Color("#ffd36a") if ev.key == "gold" else Color("#e8f0ff"))
				camera.shake(0.4)
			"collapse":
				var ci := sim.idx(ev.x, ev.y)
				_hide_floor(ci)
				_cell_kind.erase(ci)
				_refresh_cell(ev.x, ev.y)
				fx.burst("crumble", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.05, 0), Color("#8a7a62"))
			"smash":
				var si := sim.idx(ev.x, ev.y)
				var sn: Node3D = _cell_node.get(si)
				_cell_node.erase(si)
				_cell_kind[si] = GridSim.T_FLOOR
				if sn:
					var tw4 := create_tween()
					tw4.tween_property(sn, "scale", Vector3(1.4, 0.1, 1.4), 0.15)
					tw4.tween_callback(sn.queue_free)
				fx.burst("crumble", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.3, 0), Color("#9a8f84"))
				fx.burst("dust", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.2, 0), Color("#b0a596"))
				camera.shake(1.0)
			"tile":
				pass
			"land":
				fx.burst("dust", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.05, 0.25), Color("#cfc3a5"))
				camera.shake(0.5)
			"enemy_move":
				var es: Node3D = _enemy_nodes.get(ev.id)
				if es:
					var to := cell_pos(Vector2i(ev.x, ev.y))
					var d := to - es.position
					if d.length() > 0.01:
						es.rotation.y = atan2(d.x, d.z)
					create_tween().tween_property(es, "position", to, tick_time * 2.0)
			"enemy_turn":
				var es2: Node3D = _enemy_nodes.get(ev.id)
				if es2:
					create_tween().tween_property(es2, "rotation:y", es2.rotation.y + angle_difference(es2.rotation.y, _dir_angle(int(ev.dir))), tick_time * 1.5)
			"enemy_die":
				var es3: Node3D = _enemy_nodes.get(ev.id)
				if es3:
					_enemy_nodes.erase(ev.id)
					var tw5 := create_tween()
					tw5.tween_property(es3, "scale", Vector3(1.4, 0.15, 1.4), 0.15)
					tw5.tween_property(es3, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
					tw5.tween_callback(es3.queue_free)
				fx.burst("dust", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.2, 0), Color("#9ad16a"))
				camera.shake(0.8)
			"player_move":
				_on_player_move(ev)
			"push":
				mira.set_locomotion(MiraModel.PUSH)
			"drift":
				mira.set_locomotion(MiraModel.DRIFT)
			"sinking":
				fx.burst("dust", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.05, 0), Color("#d2a660"))
				create_tween().tween_property(mira, "position:y", -0.08, tick_time)
			"player_die":
				_on_player_die(ev)
			"checkpoint":
				checkpoint_cells[Vector2i(ev.x, ev.y)] = true
				var cn: Node3D = _cell_node.get(sim.idx(ev.x, ev.y))
				if cn:
					_set_checkpoint_lit(cn, true, true)
				fx.burst("gold", cell_pos(Vector2i(ev.x, ev.y)) + Vector3(0, 0.2, 0), Color("#ffe39a"))
			"exit_open":
				_open_exit()
			"win":
				mira.play("victory")
				fx.burst("gold", mira.position + Vector3(0, 0.6, 0), Color("#fff0b0"))
				camera.shot(mira.position, 0.55, 0.8, -1.0)


func _on_obj_move(ev: Dictionary) -> void:
	var s: Node3D = _obj_nodes.get(ev.id)
	if s == null:
		return
	var to := cell_pos(ev.to)
	var from := cell_pos(ev.from)
	var tw := create_tween()
	var kind: String = ev.kind
	var dur := tick_time
	tw.tween_property(s, "position", to, dur).set_trans(Tween.TRANS_SINE if kind == "push" else Tween.TRANS_LINEAR)
	if ev.type == GridSim.O_BOULDER and s.has_meta("body"):
		var body: Node3D = s.get_meta("body")
		var dv := to - from
		# rolling without slipping: angle = distance / radius
		if absf(dv.x) > 0.01:
			tw.parallel().tween_property(body, "rotation:z", body.rotation.z - dv.x / 0.41, dur)
		elif absf(dv.z) > 0.01:
			tw.parallel().tween_property(body, "rotation:x", body.rotation.x + dv.z / 0.41, dur)


func _on_collect(ev: Dictionary) -> void:
	var n: Node3D = _obj_nodes.get(ev.id)
	_obj_nodes.erase(ev.id)
	var p := cell_pos(Vector2i(ev.x, ev.y))
	match String(ev.what):
		"chest":
			if n:
				_hold_player = true
				_held_cell = Vector2i(ev.x, ev.y) - Vector2i(GridSim.DIRS[int(ev.get("dir", GridSim.DOWN))])
				chest_opened.emit(String(ev.get("tier", "standard")), p)
				n.set_meta("cell", Vector2i(ev.x, ev.y))
				_pending_chest = n
			return
		"diamond":
			mira.play("collect")
			fx.burst("spark", p + Vector3(0, 0.35, 0), Color("#d9a6ff"))
		"red":
			mira.play("cheer")
			fx.burst("gold", p + Vector3(0, 0.35, 0), Color("#ff7a88"))
			camera.shot(p, 0.7, 0.3, 0.35, 0.5)
		"gold_key", "silver_key":
			mira.play("pick_key")
			fx.burst("spark", p + Vector3(0, 0.35, 0), Color("#ffd36a") if ev.what == "gold_key" else Color("#e8f0ff"))
	if n:
		n.visible = true
		var tw := create_tween()
		tw.tween_property(n, "position:y", 0.55, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "scale", Vector3(1.4, 1.4, 1.4), 0.18)
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.15)
		tw.tween_callback(n.queue_free)


var _pending_chest: Node3D = null


## Chest presentation, driven by the game's ChestSequence. Returns the chest node.
func take_pending_chest() -> Node3D:
	var c := _pending_chest
	_pending_chest = null
	return c


func release_player_hold() -> void:
	_hold_player = false
	if mira and sim:
		create_tween().tween_property(mira, "position", cell_pos(Vector2i(sim.px, sim.py)), tick_time * 1.6)


func _on_player_move(ev: Dictionary) -> void:
	var to := cell_pos(Vector2i(ev.x, ev.y))
	mira.face_dir(int(ev.dir))
	if mira.state == MiraModel.ACTION and mira.action in ["collect", "pick_key", "checkpoint", "cheer"]:
		mira.state = MiraModel.IDLE
		mira.action = ""
	if mira.state != MiraModel.PUSH and mira.state != MiraModel.DRIFT:
		mira.set_locomotion(MiraModel.WALK)
	if _hold_player:
		# stop in front of the chest; the sequence moves her in afterwards
		create_tween().tween_property(mira, "position", cell_pos(_held_cell), tick_time * 0.6)
		return
	var tw := create_tween()
	tw.tween_property(mira, "position", to, tick_time)
	tw.tween_callback(func():
		if mira.state in [MiraModel.PUSH, MiraModel.DRIFT, MiraModel.WALK]:
			mira.state = MiraModel.IDLE)
	camera.lead_dir = Vector3(GridSim.DIRS[int(ev.dir)].x, 0, GridSim.DIRS[int(ev.dir)].y)


func _on_player_die(ev: Dictionary) -> void:
	var cause: String = ev.cause
	camera.lead_dir = Vector3.ZERO
	match cause:
		"sank":
			mira.play("fall")
			fx.burst("dust", mira.position + Vector3(0, 0.1, 0), Color("#d2a660"))
		"crushed":
			mira.play("death")
			var tw := create_tween()
			tw.tween_property(mira, "scale", Vector3(1.3, 0.35, 1.3), 0.1)
		"fire", "lava":
			mira.play("death")
			fx.burst("ember", mira.position + Vector3(0, 0.5, 0), Color("#ff8a3d"))
		"rewind":
			mira.play("hit")
		_:
			mira.play("death")
	fx.burst("spark", mira.position + Vector3(0, 0.5, 0), Color("#ffcf6a"))
	camera.shake(1.6)


func _open_exit() -> void:
	for i in _cell_node:
		if _cell_kind.get(i, -1) == GridSim.T_EXIT:
			var n: Node3D = _cell_node[i]
			var door: Node3D = n.get_meta("door")
			var portal: MeshInstance3D = n.get_meta("portal")
			portal.visible = true
			portal.scale = Vector3(1, 0.01, 1)
			var tw := create_tween()
			tw.tween_property(door, "position:y", -1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(portal, "scale", Vector3.ONE, 0.6)
			fx.burst("gold", n.position + Vector3(0, 0.6, 0), Color("#fff0b0"))


func _set_checkpoint_lit(n: Node3D, lit: bool, animate: bool) -> void:
	var g: MeshInstance3D = n.get_meta("glyph")
	var ray: MeshInstance3D = n.get_meta("ray")
	g.material_override = Look3D.fx_mat("common/glyph.png", Color(1, 0.85, 0.45, 1.0) if lit else Color(1, 0.85, 0.5, 0.35))
	ray.visible = lit
	var rm := Look3D.fx_mat("common/ray.png", Color(1, 0.85, 0.5, 0.55), true, true)
	ray.material_override = rm
	if animate:
		ray.scale = Vector3(1, 0.01, 1)
		create_tween().tween_property(ray, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK)

# ------------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	if sim == null or mira == null:
		return
	_anim_t += delta
	# collectibles spin and bob
	for id in _obj_nodes:
		var n: Node3D = _obj_nodes[id]
		if n.has_meta("spin"):
			var g: Node3D = n.get_meta("spin")
			var ph: float = n.get_meta("phase")
			g.rotation.y += delta * 1.6
			g.position.y = 0.34 + sin(_anim_t * 2.6 + ph) * 0.04
	# creatures idle animation
	for id in _enemy_nodes:
		var e: Node3D = _enemy_nodes[id]
		var ty: int = e.get_meta("type")
		if ty == GridSim.E_SNAKE:
			var segs: Array = e.get_meta("segs")
			for k in segs.size():
				var sg: Node3D = segs[k]
				sg.position = Vector3(sin(_anim_t * 9.0 - k * 0.9) * 0.06 * k * 0.5, 0, -k * 0.1)
		else:
			var legs: Array = e.get_meta("legs")
			for k in legs.size():
				var lg: Node3D = legs[k]
				lg.rotation.x = sin(_anim_t * 18.0 + k * 1.7) * 0.35
	# spikes / statues / plates / gates / magma reflect the sim state
	var fire_warn := sim.fire_warning() or sim.fire_active()
	for i in _cell_node:
		var tl: int = _cell_kind.get(i, -1)
		var n2: Node3D = _cell_node[i]
		match tl:
			GridSim.T_SPIKE_A, GridSim.T_SPIKE_B:
				var sp: Node3D = n2.get_meta("sp")
				var want := 0.0 if sim.spikes_up(tl) else -0.34
				sp.position.y = move_toward(sp.position.y, want, delta * 4.0)
			GridSim.T_PLATE, GridSim.T_PLATE_B:
				var x: int = i % sim.w
				var y: int = i / sim.w
				var pressed: bool = sim.objs[i] != GridSim.O_NONE or (sim.px == x and sim.py == y and sim.alive) or sim.enemy_at(x, y) >= 0
				var top: Node3D = n2.get_meta("top")
				top.position.y = move_toward(top.position.y, -0.035 if pressed else 0.0, delta * 0.5)
			GridSim.T_GATE, GridSim.T_GATE_B:
				var open := sim.gates_open if tl == GridSim.T_GATE else sim.gates_open_b
				var bars: Node3D = n2.get_meta("bars")
				bars.position.y = move_toward(bars.position.y, -0.8 if open else 0.0, delta * 4.0)
			GridSim.T_MAGMA_A, GridSim.T_MAGMA_B:
				var lava: MeshInstance3D = n2.get_meta("lava")
				var hot := sim.magma_hot(tl)
				lava.visible = hot or sim.magma_warning(tl)
				var target_s := 0.92 if hot else 0.35
				lava.scale = lava.scale.lerp(Vector3(target_s, 1, target_s), 1.0 - exp(-delta * 10.0))
				if hot and fmod(_anim_t + float(i) * 0.13, 0.4) < delta:
					fx.burst("ember", n2.position + Vector3(0, 0.15, 0), Color("#ff9a3d"))
			GridSim.T_FIRE_R, GridSim.T_FIRE_L, GridSim.T_FIRE_D, GridSim.T_FIRE_U:
				var em: StandardMaterial3D = n2.get_meta("eye")
				em.emission_energy_multiplier = 3.0 if fire_warn else 1.0
	# flames
	var cells: Array = sim.flame_cells()
	for k in _flames.size():
		var f := _flames[k]
		if k < cells.size():
			f.visible = true
			f.position = cell_pos(cells[k]) + Vector3(0, 0.38, 0)
			f.texture = _flame_tex[int(_anim_t * 14.0 + k) % 4]
		else:
			f.visible = false
	# camera
	if not _hold_player:
		camera.target = Vector3(mira.position.x, 0, mira.position.z)
	if mira.state == MiraModel.IDLE:
		camera.lead_dir = camera.lead_dir.lerp(Vector3.ZERO, 1.0 - exp(-delta * 2.0))
	fx.follow(camera.target)


## Screen position of a world point (for HUD reward fly-outs).
func screen_pos(p: Vector3) -> Vector2:
	return camera.unproject_position(p)
