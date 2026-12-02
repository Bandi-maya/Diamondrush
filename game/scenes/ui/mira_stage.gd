class_name MiraStage
extends SubViewportContainer
## Real-time 3D preview of Mira on a stone pedestal (lobby + character screens).
## Own World3D, transparent background, drag to turn her, idle/wave cycle.

var mira: MiraModel
var _vp: SubViewport
var _pivot: Node3D
var _drag := false
var _spin := 0.0
var _t := 0.0
var _next_wave := 4.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X if GraphicsManager.resolved_preset() == "high" else Viewport.MSAA_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#9fb7a0")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -35, 0)
	key.light_energy = 1.25
	key.light_color = Color("#ffe6bf")
	key.shadow_enabled = int(GraphicsManager.current().shadow_quality) > 0
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.6, -1.4)
	rim.light_color = Color("#7fe0c0")
	rim.light_energy = 1.6
	rim.omni_range = 4.0
	_vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.15, 4.3)
	cam.rotation_degrees = Vector3(-10, 0, 0)
	_vp.add_child(cam)
	# pedestal
	var stone := Look3D.tmat("castle/floor_0.png", Color("#c9bfa8"), 0.9)
	var ped := MeshInstance3D.new()
	ped.mesh = Look3D.cyl(0.62, 0.7, 0.22, 28)
	ped.material_override = stone
	ped.position = Vector3(0, -0.11, 0)
	_vp.add_child(ped)
	var ring := MeshInstance3D.new()
	ring.mesh = Look3D.torus(0.6, 0.66)
	ring.material_override = Look3D.mat(Color("#e2b04a"), 0.35, 0.8, 0.4, Color("#e2b04a"))
	ring.position = Vector3(0, 0.005, 0)
	_vp.add_child(ring)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	mira = MiraModel.new()
	mira.outfit = String(GameState.setting("outfit"))
	_pivot.add_child(mira)
	mira.scale = Vector3(1.25, 1.25, 1.25)
	_pivot.rotation.y = -0.35


func set_outfit(o: String) -> void:
	if mira:
		mira.set_outfit(o)
		mira.play("celebrate")


func _process(delta: float) -> void:
	_t += delta
	if not _drag and not GameState.setting("reduced_motion"):
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, -0.35 + sin(_t * 0.4) * 0.35 + _spin, 1.0 - exp(-delta * 2.0))
	if _t > _next_wave and mira.state == MiraModel.IDLE:
		mira.play("wave")
		_next_wave = _t + 9.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		_drag = event.pressed
	elif (event is InputEventScreenDrag or (event is InputEventMouseMotion and _drag)):
		_pivot.rotation.y += event.relative.x * 0.012
		_spin = _pivot.rotation.y + 0.35
