class_name FxPool
extends Node3D
## Pooled one-shot particle bursts + one ambient emitter per world.
## Emitters are allocated once (ring buffer per kind) and only re-positioned and
## restarted, so collecting gems or opening chests never allocates nodes.

const KINDS := {
	"spark": {"tex": "common/soft_dot.png", "add": true, "grav": 0.6, "vel": [1.0, 2.6], "life": 0.6, "size": 0.09, "n": 18},
	"gold": {"tex": "common/soft_dot.png", "add": true, "grav": -0.4, "vel": [0.6, 1.8], "life": 1.2, "size": 0.07, "n": 28},
	"dust": {"tex": "common/soft_dot.png", "add": false, "grav": -0.2, "vel": [0.4, 1.2], "life": 0.8, "size": 0.18, "n": 14},
	"leaf": {"tex": "common/soft_dot.png", "add": false, "grav": 2.5, "vel": [1.0, 2.2], "life": 0.7, "size": 0.08, "n": 14},
	"ember": {"tex": "common/soft_dot.png", "add": true, "grav": -1.2, "vel": [0.6, 1.6], "life": 0.9, "size": 0.06, "n": 16},
	"crumble": {"tex": "common/soft_dot.png", "add": false, "grav": 6.0, "vel": [0.8, 2.0], "life": 0.6, "size": 0.12, "n": 16},
}
const PER_KIND := 5

var quality := 1.0   # 0.4 .. 1.0, scales particle counts (set before build)
var _pools: Dictionary = {}
var _next: Dictionary = {}
var _ambient: CPUParticles3D


func build(q: float) -> void:
	quality = q
	for c in get_children():
		c.queue_free()
	_pools.clear()
	_next.clear()
	for k in KINDS:
		var arr: Array = []
		for i in PER_KIND:
			arr.append(_make(k))
		_pools[k] = arr
		_next[k] = 0


func _quad_mat(path: String, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Look3D.tex(path)
	m.disable_receive_shadows = true
	return m


func _make(kind: String) -> CPUParticles3D:
	var d: Dictionary = KINDS[kind]
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(d.size, d.size) * 2.0
	q.material = _quad_mat(d.tex, d.add)
	p.mesh = q
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(2, int(d.n * quality))
	p.lifetime = d.life
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = d.vel[0]
	p.initial_velocity_max = d.vel[1]
	p.gravity = Vector3(0, -9.8 * d.grav * 0.25, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func burst(kind: String, pos: Vector3, color: Color = Color.WHITE) -> void:
	if not _pools.has(kind):
		return
	var arr: Array = _pools[kind]
	var i: int = _next[kind]
	_next[kind] = (i + 1) % arr.size()
	var p: CPUParticles3D = arr[i]
	p.global_position = pos
	p.color = color
	p.restart()
	p.emitting = true


## World ambience: falling leaves / dust motes / snow / embers / bubbles around the camera.
func set_ambient(kind: String, enabled: bool, col: Color) -> void:
	if _ambient:
		_ambient.queue_free()
		_ambient = null
	if not enabled:
		return
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	var sz: float = {"leaf": 0.09, "dust": 0.05, "snow": 0.07, "ember": 0.05, "bubble": 0.07}.get(kind, 0.06)
	q.size = Vector2(sz, sz)
	q.material = _quad_mat("common/soft_dot.png", kind in ["ember", "dust"])
	p.mesh = q
	p.amount = maxi(8, int(60 * quality))
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 0.5, 8)
	var rising := kind in ["ember", "bubble"]
	p.position = Vector3(0, 0.3 if rising else 3.0, 0)
	p.direction = Vector3(0.3, 1.0 if rising else -1.0, 0.1)
	p.spread = 25.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.05 if rising else -0.08, 0)
	p.color = col
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.add_point(0.2, Color(1, 1, 1, 1))
	grad.add_point(0.8, Color(1, 1, 1, 1))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	_ambient = p


func follow(center: Vector3) -> void:
	if _ambient:
		_ambient.global_position = Vector3(center.x, _ambient.global_position.y, center.z)
