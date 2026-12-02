class_name TouchStick
extends Control
## Bottom-left (or bottom-right when left-handed) virtual joystick.
## * fixed: the base stays where it is placed; dynamic: the base appears where the
##   thumb lands inside the activation zone.
## * analog vector -> one cardinal direction (InputManager.snap_cardinal) with a dead
##   zone and hysteresis, so diagonals can never break the grid rules.
## * tracks a single touch index; releasing, cancelling or losing focus always
##   releases the direction (no stuck movement).
## The Control itself is the activation zone; it ignores touches that start in the
## outer 14 px screen-edge band (gesture navigation).

const BASE := 190.0      # px at size 1.0 (1280x720 canvas)
const EDGE_GUARD := 14.0

var base_size := BASE
var opacity := 0.85
var dynamic := false
var dead_zone := 0.28
var home := Vector2.ZERO          # centre of the base when idle (local coords)

var _touch := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _dir := GridSim.NONE
var _base_tex: Texture2D
var _knob_tex: Texture2D
var _arrow_pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_base_tex = UIKit.tex("ui2/joy_base.png")
	_knob_tex = UIKit.tex("ui2/joy_knob.png")
	_center = home
	focus_mode = Control.FOCUS_NONE


func configure(size_mul: float, alpha: float, is_dynamic: bool, dz: float) -> void:
	base_size = BASE * clampf(size_mul, 0.6, 1.5)
	opacity = clampf(alpha, 0.25, 1.0)
	dynamic = is_dynamic
	dead_zone = clampf(dz, 0.1, 0.6)
	queue_redraw()


func current_dir() -> int:
	return _dir


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch < 0:
			var gp: Vector2 = get_global_transform_with_canvas() * event.position
			var vs := get_viewport_rect().size
			if gp.x < EDGE_GUARD or gp.y > vs.y - EDGE_GUARD or gp.x > vs.x - EDGE_GUARD:
				return
			_touch = event.index
			_center = event.position if dynamic else home
			_update(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch:
			_release()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch:
		_update(event.position)
		accept_event()
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		# desktop testing with a mouse (emulate_touch_from_mouse also covers this)
		pass


func _update(p: Vector2) -> void:
	var r := base_size * 0.5
	var v := (p - _center) / r
	if v.length() > 1.0:
		v = v.normalized()
	_knob = v * r * 0.72
	var nd := InputManager.snap_cardinal(v, _dir, dead_zone)
	if nd != _dir:
		_dir = nd
		InputManager.set_stick_dir(nd)
		if nd != GridSim.NONE:
			InputManager.vibrate(6)
	queue_redraw()


func _release() -> void:
	_touch = -1
	_knob = Vector2.ZERO
	_center = home
	if _dir != GridSim.NONE:
		_dir = GridSim.NONE
		InputManager.set_stick_dir(GridSim.NONE)
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		if _touch >= 0 or _dir != GridSim.NONE:
			_release()


func _process(delta: float) -> void:
	_arrow_pulse += delta


func _draw() -> void:
	var c := _center if _touch >= 0 else home
	var a := opacity * (1.0 if _touch >= 0 else 0.8)
	var bs := Vector2(base_size, base_size)
	if _base_tex:
		draw_texture_rect(_base_tex, Rect2(c - bs * 0.5, bs), false, Color(1, 1, 1, a))
	# highlight the active direction wedge
	if _dir != GridSim.NONE:
		var d: Vector2 = Vector2(GridSim.DIRS[_dir])
		draw_circle(c + d * base_size * 0.36, base_size * 0.1, Color(1, 0.85, 0.45, 0.5 * a))
	var ks := Vector2(base_size, base_size) * 0.42
	if _knob_tex:
		draw_texture_rect(_knob_tex, Rect2(c + _knob - ks * 0.5, ks), false, Color(1, 1, 1, minf(1.0, a + 0.1)))
