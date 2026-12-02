class_name Props3D
extends RefCounted
## Builders for the 3D board's props, creatures and interactive objects.
## Each returns a Node3D; animated sub-parts are stored as metadata so the board
## can drive them (e.g. "lid", "bars", "spikes", "door").

const WALL_H := 0.62


static func boulder(theme: String) -> Node3D:
	var n := Node3D.new()
	var body := Node3D.new()
	body.name = "body"
	body.position = Vector3(0, 0.41, 0)
	n.add_child(body)
	var m := Look3D.mi(Look3D.sphere(0.41, 16, 10), Look3D.tmat(theme + "/rock.png", Color.WHITE, 0.92, Vector3(2, 1, 1)), Vector3.ZERO, body)
	m.scale = Vector3(1.0, 0.96, 1.0)
	# carved spiral glyph band (original motif)
	Look3D.mi(Look3D.torus(0.36, 0.415), Look3D.mat(Color(0, 0, 0, 1).lerp(Look3D.world(theme).accent, 0.25), 0.9), Vector3.ZERO, body).rotation = Vector3(0, 0, PI / 2)
	Look3D.blob_shadow(n, 0.4, 0.55)
	n.set_meta("body", body)
	return n


static func gem(red: bool) -> Node3D:
	var n := Node3D.new()
	var g := Node3D.new()
	g.name = "spin"
	g.position = Vector3(0, 0.34, 0)
	n.add_child(g)
	var c := Color("#ff3d55") if red else Color("#b15cff")
	var mi := Look3D.mi(Look3D.gem_mesh(), Look3D.gem_mat(c), Vector3.ZERO, g)
	mi.scale = Vector3.ONE * (1.25 if red else 1.05)
	mi.rotation.x = deg_to_rad(62)   # stood up so the spin sweeps light across the facets
	Look3D.blob_shadow(n, 0.18, 0.35)
	n.set_meta("spin", g)
	return n


static func key(gold: bool) -> Node3D:
	var n := Node3D.new()
	var g := Node3D.new()
	g.position = Vector3(0, 0.32, 0)
	n.add_child(g)
	var metal := Look3D.mat(Color("#f2b632") if gold else Color("#d3dbe2"), 0.25, 0.9, 0.25, Color("#ffd36a") if gold else Color("#ffffff"))
	Look3D.mi(Look3D.torus(0.05, 0.1), metal, Vector3(-0.12, 0, 0), g).rotation = Vector3(PI / 2, 0, 0)
	Look3D.mi(Look3D.box(Vector3(0.24, 0.04, 0.04)), metal, Vector3(0.06, 0, 0), g)
	Look3D.mi(Look3D.box(Vector3(0.035, 0.08, 0.04)), metal, Vector3(0.15, -0.05, 0), g)
	Look3D.mi(Look3D.box(Vector3(0.035, 0.06, 0.04)), metal, Vector3(0.09, -0.04, 0), g)
	g.rotation = Vector3(0, 0, -0.5)
	Look3D.blob_shadow(n, 0.18, 0.35)
	n.set_meta("spin", g)
	return n


## Chest tiers: standard (oak + bronze), rare (dark wood + gold, red jewel), secret (violet wood + jade runes).
static func chest(tier: String) -> Node3D:
	var n := Node3D.new()
	var wood_path := "common/wood_secret.png" if tier == "secret" else "common/wood.png"
	var wood_tint := Color("#5a3a2a") if tier == "rare" else Color.WHITE
	var wood := Look3D.tmat(wood_path, wood_tint, 0.8)
	var band_col: Color = {"standard": Color("#b07a3a"), "rare": Color("#f2c14e"), "secret": Color("#3fd0a0")}[tier]
	var band := Look3D.mat(band_col, 0.3, 0.85, 0.15 if tier != "standard" else 0.0, band_col)
	var body := Node3D.new()
	body.name = "body"
	n.add_child(body)
	Look3D.mi(Look3D.box(Vector3(0.66, 0.34, 0.44)), wood, Vector3(0, 0.17, 0), body)
	for x in [-0.25, 0.25]:
		Look3D.mi(Look3D.box(Vector3(0.05, 0.36, 0.46)), band, Vector3(x, 0.18, 0), body)
	# lid pivots on its back edge
	var lid := Node3D.new()
	lid.name = "lid"
	lid.position = Vector3(0, 0.34, -0.22)
	body.add_child(lid)
	var lid_mesh := Look3D.mi(Look3D.cyl(0.22, 0.22, 0.66, 14), wood, Vector3(0, 0.0, 0.22), lid)
	lid_mesh.rotation = Vector3(0, 0, PI / 2)
	lid_mesh.scale = Vector3(0.55, 1, 1)
	for x in [-0.25, 0.25]:
		var b := Look3D.mi(Look3D.cyl(0.228, 0.228, 0.05, 14), band, Vector3(x, 0.0, 0.22), lid)
		b.rotation = Vector3(0, 0, PI / 2)
		b.scale = Vector3(0.57, 1, 1)
	Look3D.mi(Look3D.box(Vector3(0.1, 0.12, 0.05)), Look3D.mat(Color("#f2c14e"), 0.3, 0.9), Vector3(0, 0.3, 0.235), body)   # lock
	if tier == "rare":
		Look3D.mi(Look3D.sphere(0.035, 8, 4), Look3D.gem_mat(Color("#ff3d55")), Vector3(0, 0.3, 0.26), body)
	elif tier == "secret":
		var rune := Look3D.mi(Look3D.floor_quad(), Look3D.fx_mat("common/glyph.png", Color("#3fffc0", 0.8)), Vector3(0, 0.18, 0.225), body, false)
		rune.rotation = Vector3(PI / 2, 0, 0)
		rune.scale = Vector3(0.28, 1, 0.28)
	# inner glow (hidden until opened)
	var glow := Look3D.mi(Look3D.box(Vector3(0.56, 0.02, 0.34)), Look3D.mat(Color("#ffd36a"), 1.0, 0.0, 3.0, Color("#ffcf6a")), Vector3(0, 0.33, 0), body, false)
	glow.visible = false
	Look3D.blob_shadow(n, 0.42, 0.55)
	n.set_meta("lid", lid)
	n.set_meta("body", body)
	n.set_meta("glow", glow)
	n.set_meta("tier", tier)
	return n


static func bush(theme: String, seed: int) -> Node3D:
	var w := Look3D.world(theme)
	var n := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cols: Array = w.bush
	var kind: String = w.bush_kind
	if kind == "web":
		# cobweb curtain between two posts
		var wm := Look3D.fx_mat("common/glyph.png", Color(0.9, 0.92, 0.95, 0.55), false)
		for i in 3:
			var q := Look3D.mi(Look3D.floor_quad(), wm, Vector3(rng.randf_range(-0.1, 0.1), 0.32, -0.15 + i * 0.15), n, false)
			q.rotation = Vector3(PI / 2, rng.randf_range(-0.3, 0.3), rng.randf() * TAU)
			q.scale = Vector3(0.8, 1, 0.7)
		Look3D.mi(Look3D.sphere(0.18, 8, 4), Look3D.mat(cols[0], 0.95), Vector3(0, 0.05, 0), n).scale = Vector3(2.2, 0.4, 2.0)
		return n
	if kind == "kelp":
		for i in 6:
			var h := rng.randf_range(0.45, 0.8)
			var k := Look3D.mi(Look3D.capsule(0.05, h), Look3D.mat(cols[i % 3], 0.7), Vector3(rng.randf_range(-0.3, 0.3), h * 0.5, rng.randf_range(-0.3, 0.3)), n)
			k.rotation = Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		return n
	var count := 7 if kind == "leaf" else 5
	for i in count:
		var r := rng.randf_range(0.16, 0.26)
		var p := Vector3(rng.randf_range(-0.26, 0.26), r * (0.75 if kind != "snow" else 0.5), rng.randf_range(-0.26, 0.26))
		var mm := Look3D.mi(Look3D.sphere(r, 8, 5), Look3D.mat(cols[i % cols.size()], 0.9 if kind != "snow" else 0.55), p, n)
		mm.scale = Vector3(1.0, 0.8 if kind != "snow" else 0.6, 1.0)
	return n


static func door(gold: bool, theme: String) -> Node3D:
	var n := Node3D.new()
	var slab := Node3D.new()
	slab.name = "slab"
	n.add_child(slab)
	var metal_c := Color("#e0a83b") if gold else Color("#c6d0d9")
	Look3D.mi(Look3D.box(Vector3(0.9, 0.78, 0.5)), Look3D.tmat(theme + "/wall_side_0.png", Color(0.75, 0.75, 0.75), 0.9), Vector3(0, 0.39, 0), slab)
	Look3D.mi(Look3D.box(Vector3(0.6, 0.6, 0.06)), Look3D.mat(metal_c, 0.3, 0.85, 0.2, metal_c), Vector3(0, 0.38, 0.26), slab)
	Look3D.mi(Look3D.cyl(0.05, 0.05, 0.04, 10), Look3D.mat(Color("#1a1208")), Vector3(0, 0.42, 0.3), slab).rotation = Vector3(PI / 2, 0, 0)
	Look3D.mi(Look3D.box(Vector3(0.04, 0.1, 0.02)), Look3D.mat(Color("#1a1208")), Vector3(0, 0.36, 0.3), slab)
	n.set_meta("slab", slab)
	return n


## Portcullis gate; channel "a" bronze, "b" iron with blue enamel.
static func gate(channel: String) -> Node3D:
	var n := Node3D.new()
	var col := Color("#b07a3a") if channel == "a" else Color("#6b8fb0")
	var frame := Look3D.mat(Color("#3a3530"), 0.8, 0.3)
	Look3D.mi(Look3D.box(Vector3(0.1, 0.9, 0.16)), frame, Vector3(-0.45, 0.45, 0), n)
	Look3D.mi(Look3D.box(Vector3(0.1, 0.9, 0.16)), frame, Vector3(0.45, 0.45, 0), n)
	Look3D.mi(Look3D.box(Vector3(1.0, 0.1, 0.18)), frame, Vector3(0, 0.9, 0), n)
	var bars := Node3D.new()
	bars.name = "bars"
	n.add_child(bars)
	var bm := Look3D.mat(col, 0.35, 0.9)
	for i in 5:
		Look3D.mi(Look3D.cyl(0.025, 0.025, 0.84, 6), bm, Vector3(-0.32 + i * 0.16, 0.42, 0), bars)
	for y in [0.2, 0.62]:
		Look3D.mi(Look3D.box(Vector3(0.78, 0.04, 0.05)), bm, Vector3(0, y, 0), bars)
	n.set_meta("bars", bars)
	return n


static func plate(channel: String) -> Node3D:
	var n := Node3D.new()
	var col := Color("#c9902f") if channel == "a" else Color("#5f86ad")
	Look3D.mi(Look3D.box(Vector3(0.8, 0.03, 0.8)), Look3D.mat(Color("#2a2622"), 0.9), Vector3(0, 0.015, 0), n)
	var top := Node3D.new()
	top.name = "top"
	n.add_child(top)
	Look3D.mi(Look3D.box(Vector3(0.68, 0.06, 0.68)), Look3D.mat(col, 0.45, 0.6), Vector3(0, 0.05, 0), top)
	var g := Look3D.mi(Look3D.floor_quad(), Look3D.fx_mat("common/glyph.png", col.lightened(0.3)), Vector3(0, 0.082, 0), top, false)
	g.scale = Vector3(0.5, 1, 0.5)
	n.set_meta("top", top)
	return n


static func spikes(theme: String) -> Node3D:
	var n := Node3D.new()
	Look3D.mi(Look3D.box(Vector3(0.86, 0.04, 0.86)), Look3D.mat(Color("#2a2622"), 0.85), Vector3(0, 0.02, 0), n)
	for x in [-0.25, 0.0, 0.25]:
		for z in [-0.25, 0.0, 0.25]:
			Look3D.mi(Look3D.cyl(0.035, 0.035, 0.01, 6), Look3D.mat(Color("#0c0b0a")), Vector3(x, 0.045, z), n, false)
	var sp := Node3D.new()
	sp.name = "sp"
	n.add_child(sp)
	var metal := Look3D.mat(Color("#cfd4d8"), 0.3, 0.9)
	for x in [-0.25, 0.0, 0.25]:
		for z in [-0.25, 0.0, 0.25]:
			Look3D.mi(Look3D.cyl(0.0, 0.05, 0.36, 6), metal, Vector3(x, 0.18, z), sp)
	n.set_meta("sp", sp)
	return n


## Fire statue head; `dir` is the jet direction.
static func statue(theme: String, dir: Vector2i) -> Node3D:
	var n := Node3D.new()
	var stone := Look3D.tmat(theme + "/wall_side_1.png", Color(0.9, 0.85, 0.8), 0.9)
	Look3D.mi(Look3D.box(Vector3(0.82, 0.5, 0.82)), stone, Vector3(0, 0.25, 0), n)
	var head := Node3D.new()
	n.add_child(head)
	head.position = Vector3(0, 0.5, 0)
	head.rotation.y = atan2(float(dir.x), float(dir.y))
	Look3D.mi(Look3D.box(Vector3(0.62, 0.46, 0.6)), stone, Vector3(0, 0.23, 0), head)
	Look3D.mi(Look3D.box(Vector3(0.34, 0.2, 0.2)), stone, Vector3(0, 0.14, 0.36), head)   # snout
	var eye_m := Look3D.mat(Color("#ff8a3d"), 0.5, 0.0, 1.2, Color("#ff7a2a"))
	for s in [-1.0, 1.0]:
		Look3D.mi(Look3D.box(Vector3(0.1, 0.06, 0.02)), eye_m, Vector3(0.15 * s, 0.32, 0.305), head)
	Look3D.mi(Look3D.box(Vector3(0.22, 0.08, 0.02)), Look3D.mat(Color("#120a06")), Vector3(0, 0.1, 0.465), head)
	n.set_meta("eye", eye_m)
	return n


static func exit_arch(theme: String) -> Node3D:
	var n := Node3D.new()
	var stone := Look3D.tmat(theme + "/wall_side_0.png", Color(1, 0.96, 0.9), 0.85)
	var accent: Color = Look3D.world(theme).accent
	Look3D.mi(Look3D.box(Vector3(0.18, 1.0, 0.3)), stone, Vector3(-0.42, 0.5, -0.1), n)
	Look3D.mi(Look3D.box(Vector3(0.18, 1.0, 0.3)), stone, Vector3(0.42, 0.5, -0.1), n)
	Look3D.mi(Look3D.box(Vector3(1.06, 0.18, 0.34)), stone, Vector3(0, 1.05, -0.1), n)
	Look3D.mi(Look3D.box(Vector3(0.3, 0.12, 0.05)), Look3D.mat(accent, 0.4, 0.6, 0.6, accent), Vector3(0, 1.05, 0.08), n)
	var door := Node3D.new()
	door.name = "door"
	n.add_child(door)
	Look3D.mi(Look3D.box(Vector3(0.66, 0.96, 0.14)), Look3D.tmat(theme + "/wall_top_1.png", Color(0.7, 0.66, 0.6), 0.9), Vector3(0, 0.48, -0.1), door)
	var portal := Look3D.mi(Look3D.box(Vector3(0.66, 0.96, 0.02)), Look3D.mat(Color("#ffcf6a"), 1.0, 0.0, 0.9, Color("#ffb347")), Vector3(0, 0.48, -0.16), n, false)
	portal.visible = false
	n.set_meta("door", door)
	n.set_meta("portal", portal)
	return n


static func checkpoint(theme: String) -> Node3D:
	var n := Node3D.new()
	Look3D.mi(Look3D.cyl(0.42, 0.45, 0.06, 18), Look3D.tmat(theme + "/wall_top_2.png", Color(0.85, 0.85, 0.85), 0.8), Vector3(0, 0.03, 0), n)
	var g := Look3D.mi(Look3D.floor_quad(), Look3D.fx_mat("common/glyph.png", Color(1, 0.85, 0.5, 0.35)), Vector3(0, 0.065, 0), n, false)
	g.scale = Vector3(0.78, 1, 0.78)
	var ray := Look3D.mi(Look3D.box(Vector3(0.5, 1.6, 0.0)), Look3D.fx_mat("common/ray.png", Color(1, 0.85, 0.5, 0.0), true, true), Vector3(0, 0.8, 0), n, false)
	ray.mesh = QuadMesh.new()
	(ray.mesh as QuadMesh).size = Vector2(0.7, 1.8)
	ray.visible = false
	n.set_meta("glyph", g)
	n.set_meta("ray", ray)
	return n


static func pit() -> Node3D:
	var n := Node3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.98, 1.2, 0.98)
	b.flip_faces = true
	var m := Look3D.mi(b, Look3D.mat(Color("#0a0806"), 1.0), Vector3(0, -0.6, 0), n, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look3D.mi(Look3D.floor_quad(), Look3D.mat(Color("#020202"), 1.0), Vector3(0, -1.0, 0), n, false)
	return n


static func rubble(theme: String, seed: int) -> Node3D:
	var n := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var m := Look3D.tmat("common/rubble.png", Color.WHITE, 0.95)
	for i in 7:
		var s := rng.randf_range(0.16, 0.3)
		var mm := Look3D.mi(Look3D.box(Vector3(s, s * 0.8, s)), m, Vector3(rng.randf_range(-0.28, 0.28), s * 0.4 + (0.18 if i > 4 else 0.0), rng.randf_range(-0.28, 0.28)), n)
		mm.rotation = Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)
	Look3D.mi(Look3D.sphere(0.36, 8, 4), Look3D.tmat("common/rubble.png", Color(0.8, 0.78, 0.74), 0.95), Vector3(0, 0.05, 0), n).scale = Vector3(1.2, 0.45, 1.2)
	return n

# ------------------------------------------------------------------ creatures
static func snake(theme: String) -> Node3D:
	var n := Node3D.new()
	var green := Color("#5fae3b") if theme in ["jungle", "abyss", "desert"] else Color("#6fb6e8")
	if theme == "volcano":
		green = Color("#d9572a")
	var segs: Array = []
	for i in 6:
		var s := Node3D.new()
		n.add_child(s)
		var r := 0.11 - i * 0.012
		Look3D.mi(Look3D.sphere(r, 10, 5), Look3D.mat(green.darkened(0.08 * (i % 2)), 0.5), Vector3(0, r, 0), s)
		segs.append(s)
	var head: Node3D = segs[0]
	for sx in [-1.0, 1.0]:
		Look3D.mi(Look3D.sphere(0.025, 6, 3), Look3D.mat(Color("#ffe14a"), 0.3, 0.0, 0.6), Vector3(0.05 * sx, 0.16, 0.07), head)
	Look3D.mi(Look3D.box(Vector3(0.02, 0.005, 0.08)), Look3D.mat(Color("#d02a3a")), Vector3(0, 0.08, 0.13), head)
	Look3D.blob_shadow(n, 0.3, 0.35)
	n.set_meta("segs", segs)
	return n


static func beetle(theme: String) -> Node3D:
	var n := Node3D.new()
	var shell := Color("#2a8c8a") if theme != "frost" else Color("#8a7be0")
	var body := Node3D.new()
	n.add_child(body)
	Look3D.mi(Look3D.sphere(0.22, 12, 6), Look3D.mat(shell, 0.25, 0.5), Vector3(0, 0.14, 0), body).scale = Vector3(1.0, 0.6, 1.25)
	Look3D.mi(Look3D.sphere(0.09, 8, 4), Look3D.mat(Color("#1a2a2a"), 0.4), Vector3(0, 0.11, 0.26), body)
	var legs: Array = []
	for s in [-1.0, 1.0]:
		for k in 3:
			var l := Look3D.mi(Look3D.box(Vector3(0.18, 0.025, 0.025)), Look3D.mat(Color("#101818")), Vector3(0.2 * s, 0.05, -0.1 + k * 0.1), body)
			legs.append(l)
	Look3D.blob_shadow(n, 0.3, 0.4)
	n.set_meta("legs", legs)
	return n


static func spider(theme: String) -> Node3D:
	var n := Node3D.new()
	var body := Node3D.new()
	n.add_child(body)
	var dark := Look3D.mat(Color("#2a2228"), 0.6)
	Look3D.mi(Look3D.sphere(0.17, 10, 6), dark, Vector3(0, 0.2, -0.1), body).scale = Vector3(1.0, 0.85, 1.2)
	Look3D.mi(Look3D.sphere(0.1, 8, 4), dark, Vector3(0, 0.17, 0.14), body)
	Look3D.mi(Look3D.box(Vector3(0.12, 0.02, 0.08)), Look3D.mat(Color("#c22a3a"), 0.5, 0.0, 0.4), Vector3(0, 0.33, -0.1), body)
	for s in [-1.0, 1.0]:
		Look3D.mi(Look3D.sphere(0.02, 6, 3), Look3D.mat(Color("#ff3040"), 0.3, 0.0, 1.2), Vector3(0.04 * s, 0.21, 0.22), body)
	var legs: Array = []
	var lm := Look3D.mat(Color("#1a1418"), 0.7)
	for s in [-1.0, 1.0]:
		for k in 4:
			var hip := Node3D.new()
			hip.position = Vector3(0.08 * s, 0.2, 0.08 - k * 0.07)
			hip.rotation = Vector3(0, s * (0.5 - k * 0.33), 0)
			body.add_child(hip)
			var upper := Look3D.mi(Look3D.box(Vector3(0.22, 0.02, 0.02)), lm, Vector3(0.1 * s, 0.05, 0), hip)
			upper.rotation = Vector3(0, 0, 0.5 * s)
			var lower := Look3D.mi(Look3D.box(Vector3(0.02, 0.2, 0.02)), lm, Vector3(0.2 * s, -0.02, 0), hip)
			legs.append(hip)
	Look3D.blob_shadow(n, 0.32, 0.45)
	n.set_meta("legs", legs)
	return n


## A "frozen" overlay for ice tiles etc. is drawn by the board; flame sprite frames:
static func flame_frames() -> Array:
	var out: Array = []
	for i in 4:
		out.append(load("res://assets/sprites/common/flame_%d.png" % i))
	return out
