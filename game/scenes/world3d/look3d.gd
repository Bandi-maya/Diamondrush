class_name Look3D
extends RefCounted
## Shared 3D look: world palettes, cached materials/meshes and mesh builders.
## Everything is created procedurally at runtime from small bundled textures, so
## the APK stays small and the GL Compatibility renderer only sees simple
## StandardMaterial3D / tiny spatial shaders.

const TEX := "res://assets/tex3d/"

## Per-world look. `bush` = colour of the cuttable growth (cobweb, snowdrift ...).
const WORLDS := {
	"jungle": {"bg": Color("#0b1711"), "ambient": Color("#6f8f6a"), "sun": Color("#ffe2b0"), "sun_e": 1.25,
		"bush": [Color("#2f6b28"), Color("#4f9a3a"), Color("#86c95a")], "bush_kind": "leaf", "fog": Color("#0e2418"),
		"accent": Color("#86a845"), "particles": "leaf"},
	"castle": {"bg": Color("#121318"), "ambient": Color("#7d7f8f"), "sun": Color("#ffd9a8"), "sun_e": 1.15,
		"bush": [Color("#d9dde3"), Color("#bfc6cf"), Color("#f4f6f8")], "bush_kind": "web", "fog": Color("#1a1b22"),
		"accent": Color("#c9a35a"), "particles": "dust"},
	"frost": {"bg": Color("#0d1724"), "ambient": Color("#8fb0d0"), "sun": Color("#e6f2ff"), "sun_e": 1.2,
		"bush": [Color("#cfe6f7"), Color("#e6f3fc"), Color("#ffffff")], "bush_kind": "snow", "fog": Color("#13233a"),
		"accent": Color("#8fe3ff"), "particles": "snow"},
	"desert": {"bg": Color("#1d140b"), "ambient": Color("#b39a78"), "sun": Color("#fff0c8"), "sun_e": 1.35,
		"bush": [Color("#7d6a30"), Color("#a08a44"), Color("#c8b26a")], "bush_kind": "scrub", "fog": Color("#2c1f12"),
		"accent": Color("#e0b25e"), "particles": "dust"},
	"volcano": {"bg": Color("#140b09"), "ambient": Color("#8a6a5e"), "sun": Color("#ffc09a"), "sun_e": 1.1,
		"bush": [Color("#3a3330"), Color("#5a504a"), Color("#7a706a")], "bush_kind": "ash", "fog": Color("#2a120a"),
		"accent": Color("#ff8a3d"), "particles": "ember"},
	"abyss": {"bg": Color("#06161c"), "ambient": Color("#5fa3a8"), "sun": Color("#bff5ff"), "sun_e": 1.0,
		"bush": [Color("#1d6b48"), Color("#2f8f5a"), Color("#59b878")], "bush_kind": "kelp", "fog": Color("#0a2a33"),
		"accent": Color("#4fd1c5"), "particles": "bubble"},
}

static var _tex: Dictionary = {}
static var _mat: Dictionary = {}
static var _mesh: Dictionary = {}


static func world(theme: String) -> Dictionary:
	return WORLDS.get(theme, WORLDS.jungle)


static func tex(path: String) -> Texture2D:
	if _tex.has(path):
		return _tex[path]
	var full := TEX + path
	var t: Texture2D = load(full) if ResourceLoader.exists(full) else null
	_tex[path] = t
	return t


## Solid-colour PBR material (cached by parameters).
static func mat(c: Color, rough := 0.8, metal := 0.0, emit := 0.0, emit_col := Color.BLACK) -> StandardMaterial3D:
	var key := "c%s_%.2f_%.2f_%.2f_%s" % [c.to_html(), rough, metal, emit, emit_col.to_html()]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = emit_col if emit_col != Color.BLACK else c
		m.emission_energy_multiplier = emit
	_mat[key] = m
	return m


## Textured material; `tint` multiplies the texture. `instance_colors` lets MultiMesh colours tint it.
static func tmat(path: String, tint := Color.WHITE, rough := 0.85, uv_scale := Vector3.ONE, instance_colors := false, metal := 0.0) -> StandardMaterial3D:
	var key := "t%s_%s_%.2f_%s_%s_%.2f" % [path, tint.to_html(), rough, str(uv_scale), instance_colors, metal]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(path)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if instance_colors:
		m.vertex_color_use_as_albedo = true
	_mat[key] = m
	return m


## Unshaded additive/alpha material for glows, rays, glyphs, blob shadows.
static func fx_mat(path: String, c: Color, additive := true, billboard := false) -> StandardMaterial3D:
	var key := "fx%s_%s_%s_%s" % [path, c.to_html(), additive, billboard]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = tex(path)
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_receive_shadows = true
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat[key] = m
	return m


static func cached_mesh(key: String, builder: Callable) -> Mesh:
	if not _mesh.has(key):
		_mesh[key] = builder.call()
	return _mesh[key]

# --------------------------------------------------------------- mesh builders

## Horizontal unit quad (1x1) facing +Y, centred.
static func floor_quad() -> Mesh:
	return cached_mesh("floor_quad", func():
		var q := PlaneMesh.new()
		q.size = Vector2(1, 1)
		return q)


## Wall block: width 1, height h, top surface 0 and side surface 1.
static func wall_block(h: float) -> Mesh:
	return cached_mesh("wall_%.2f" % h, func():
		var am := ArrayMesh.new()
		var top := SurfaceTool.new()
		top.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(-0.5, h, -0.5)
		var b := Vector3(0.5, h, -0.5)
		var c := Vector3(0.5, h, 0.5)
		var d := Vector3(-0.5, h, 0.5)
		top.set_normal(Vector3.UP)
		for v in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
			top.set_uv(v[1])
			top.add_vertex(v[0])
		top.commit(am)
		var side := SurfaceTool.new()
		side.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := [
			[Vector3(0, 0, 1), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5)],   # south (towards camera)
			[Vector3(0, 0, -1), Vector3(0.5, 0, -0.5), Vector3(-0.5, 0, -0.5)],
			[Vector3(1, 0, 0), Vector3(0.5, 0, 0.5), Vector3(0.5, 0, -0.5)],
			[Vector3(-1, 0, 0), Vector3(-0.5, 0, -0.5), Vector3(-0.5, 0, 0.5)],
		]
		for f in faces:
			var n: Vector3 = f[0]
			var p0: Vector3 = f[1]
			var p1: Vector3 = f[2]
			var p2: Vector3 = p1 + Vector3(0, h, 0)
			var p3: Vector3 = p0 + Vector3(0, h, 0)
			side.set_normal(n)
			for v in [[p0, Vector2(0, h)], [p1, Vector2(1, h)], [p2, Vector2(1, 0)], [p0, Vector2(0, h)], [p2, Vector2(1, 0)], [p3, Vector2(0, 0)]]:
				side.set_uv(v[1])
				side.add_vertex(v[0])
		side.commit(am)
		return am)


## Faceted "brilliant" gem: 8-sided crown + pavilion, flat shaded.
static func gem_mesh() -> Mesh:
	return cached_mesh("gem", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 8
		var r_table := 0.09
		var r_girdle := 0.17
		var y_table := 0.1
		var y_girdle := 0.03
		var y_tip := -0.17
		var tri := func(p0: Vector3, p1: Vector3, p2: Vector3):
			var nn := (p1 - p0).cross(p2 - p0).normalized()
			st.set_normal(nn)
			st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var t0 := Vector3(cos(a0) * r_table, y_table, sin(a0) * r_table)
			var t1 := Vector3(cos(a1) * r_table, y_table, sin(a1) * r_table)
			var g0 := Vector3(cos(a0) * r_girdle, y_girdle, sin(a0) * r_girdle)
			var g1 := Vector3(cos(a1) * r_girdle, y_girdle, sin(a1) * r_girdle)
			tri.call(Vector3(0, y_table, 0), t1, t0)
			tri.call(t0, t1, g1)
			tri.call(t0, g1, g0)
			tri.call(g0, g1, Vector3(0, y_tip, 0))
		return st.commit())


static func gem_mat(c: Color) -> StandardMaterial3D:
	var key := "gem_" + c.to_html()
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.55
	m.roughness = 0.08
	m.metallic_specular = 0.9
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.28
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.2
	_mat[key] = m
	return m


static func sphere(r: float, radial := 12, rings := 6) -> SphereMesh:
	var key := "sph_%.3f_%d_%d" % [r, radial, rings]
	return cached_mesh(key, func():
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = radial
		s.rings = rings
		return s)


static func box(sz: Vector3) -> BoxMesh:
	return cached_mesh("box_" + str(sz), func():
		var b := BoxMesh.new()
		b.size = sz
		return b)


static func cyl(r_top: float, r_bot: float, h: float, seg := 12) -> CylinderMesh:
	return cached_mesh("cyl_%.3f_%.3f_%.3f_%d" % [r_top, r_bot, h, seg], func():
		var c := CylinderMesh.new()
		c.top_radius = r_top
		c.bottom_radius = r_bot
		c.height = h
		c.radial_segments = seg
		c.rings = 1
		return c)


static func capsule(r: float, h: float) -> CapsuleMesh:
	return cached_mesh("cap_%.3f_%.3f" % [r, h], func():
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = maxf(h, r * 2.0 + 0.001)
		c.radial_segments = 10
		c.rings = 3
		return c)


static func torus(inner: float, outer: float) -> TorusMesh:
	return cached_mesh("tor_%.3f_%.3f" % [inner, outer], func():
		var t := TorusMesh.new()
		t.inner_radius = inner
		t.outer_radius = outer
		t.rings = 16
		t.ring_segments = 6
		return t)


static func mi(mesh: Mesh, material: Material, pos := Vector3.ZERO, parent: Node3D = null, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:
		parent.add_child(m)
	return m


## Soft blob shadow quad (always on; real shadows are optional).
static func blob_shadow(parent: Node3D, radius := 0.38, alpha := 0.45) -> MeshInstance3D:
	var q := mi(floor_quad(), fx_mat("common/soft_dot.png", Color(0, 0, 0, alpha), false), Vector3(0, 0.012, 0), parent, false)
	q.scale = Vector3(radius * 2.4, 1, radius * 2.4)
	return q


## Animated surface shader for water currents, magma and quicksand.
static func flow_shader_mat(path: String, dir: Vector2, speed: float, emit: float, tint: Color) -> ShaderMaterial:
	var key := "flow%s_%s_%.2f_%.2f_%s" % [path, str(dir), speed, emit, tint.to_html()]
	if _mat.has(key):
		return _mat[key]
	var sh: Shader = cached_shader("flow", """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 flow = vec2(0.0, -1.0);
uniform float speed = 0.5;
uniform float emit = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float swirl = 0.0;
void fragment() {
	vec2 uv = UV;
	if (swirl > 0.0) {
		vec2 c = uv - 0.5;
		float a = TIME * speed * swirl;
		uv = vec2(c.x * cos(a) - c.y * sin(a), c.x * sin(a) + c.y * cos(a)) + 0.5;
	} else {
		uv += flow * TIME * speed;
	}
	vec4 t = texture(tex, uv) * tint;
	ALBEDO = t.rgb;
	ROUGHNESS = 0.35;
	EMISSION = t.rgb * emit * (0.85 + 0.15 * sin(TIME * 3.0));
}
""")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex(path))
	m.set_shader_parameter("flow", dir)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("emit", emit)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("swirl", 1.0 if dir == Vector2.ZERO else 0.0)
	_mat[key] = m
	return m


static var _shaders: Dictionary = {}


static func cached_shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = code
		_shaders[key] = s
	return _shaders[key]
