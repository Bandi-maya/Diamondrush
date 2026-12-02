extends Node
## Unifies keyboard, gamepad, the virtual joystick and swipe gestures into one
## "current direction" the fixed game tick reads.
## * Taps shorter than a tick are queued (max 3), so no input is lost (buffering).
## * A held direction repeats every tick after `move_repeat_delay` ticks.
## * The joystick reports a single cardinal direction (it does the snapping);
##   switching direction releases the old one, so input can never get stuck.

signal action_pressed(action: String)

const SWIPE_MIN_PX := 30.0

var _held: Array[int] = []        # stack of held directions (most recent last)
var _queued: Array[int] = []      # taps waiting for the next tick
var _swipe_dir := GridSim.NONE
var _touch_start := {}
var _stick_dir := GridSim.NONE
var _hold_ticks := 0
var enabled := true
var repeat_delay := -1            # -1 = read from settings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _delay() -> int:
	if repeat_delay >= 0:
		return repeat_delay
	return int(GameState.setting("move_repeat_delay")) if GameState else 0


func press_dir(dir: int) -> void:
	if not enabled or dir == GridSim.NONE:
		return
	_held.erase(dir)
	_held.append(dir)
	_hold_ticks = 0
	if _queued.size() < 3:
		_queued.append(dir)


func release_dir(dir: int) -> void:
	_held.erase(dir)


## Virtual joystick output (already snapped to a cardinal direction or NONE).
func set_stick_dir(dir: int) -> void:
	if dir == _stick_dir:
		return
	if _stick_dir != GridSim.NONE:
		release_dir(_stick_dir)
	_stick_dir = dir
	if dir != GridSim.NONE:
		press_dir(dir)


func clear() -> void:
	_held.clear()
	_queued.clear()
	_swipe_dir = GridSim.NONE
	_stick_dir = GridSim.NONE
	_touch_start.clear()
	_hold_ticks = 0


func is_holding() -> bool:
	return not _held.is_empty() or _swipe_dir != GridSim.NONE


## Called once per simulation tick.
func consume_dir() -> int:
	if not _queued.is_empty():
		_hold_ticks = 0
		return _queued.pop_front()
	if not _held.is_empty():
		if _hold_ticks >= _delay():
			return _held[-1]
		_hold_ticks += 1
		return GridSim.NONE
	return _swipe_dir


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	for pair in [["move_up", GridSim.UP], ["move_down", GridSim.DOWN], ["move_left", GridSim.LEFT], ["move_right", GridSim.RIGHT]]:
		if event.is_action_pressed(pair[0], false):
			press_dir(pair[1])
		elif event.is_action_released(pair[0]):
			release_dir(pair[1])
	if event.is_action_pressed("checkpoint"):
		action_pressed.emit("checkpoint")
	if event.is_action_pressed("pause"):
		action_pressed.emit("pause")
	if event.is_action_pressed("interact"):
		action_pressed.emit("interact")
	if event.is_action_pressed("overview"):
		action_pressed.emit("overview")


## Swipe handling, fed by the play-area control (so swipes on menus are ignored).
func handle_swipe_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start[event.index] = event.position
		else:
			_touch_start.erase(event.index)
			_swipe_dir = GridSim.NONE
	elif event is InputEventScreenDrag and _touch_start.has(event.index):
		var delta: Vector2 = event.position - _touch_start[event.index]
		if delta.length() < SWIPE_MIN_PX:
			return
		var dir := GridSim.NONE
		if absf(delta.x) > absf(delta.y):
			dir = GridSim.RIGHT if delta.x > 0 else GridSim.LEFT
		else:
			dir = GridSim.DOWN if delta.y > 0 else GridSim.UP
		if dir != _swipe_dir:
			_swipe_dir = dir
			if _queued.size() < 3:
				_queued.append(dir)
		_touch_start[event.index] = event.position - delta.normalized() * SWIPE_MIN_PX * 0.5


func vibrate(ms: int) -> void:
	if GameState.setting("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


## Pure joystick maths, shared by the widget and the unit tests:
## converts an analog vector (-1..1) to a cardinal direction with a dead zone and
## hysteresis (the current axis keeps winning unless the other is clearly larger).
static func snap_cardinal(v: Vector2, current: int, dead_zone: float, hysteresis := 1.3) -> int:
	if v.length() < dead_zone:
		return GridSim.NONE
	var ax := absf(v.x)
	var ay := absf(v.y)
	var horizontal := ax > ay
	if current == GridSim.LEFT or current == GridSim.RIGHT:
		horizontal = ax * hysteresis >= ay
	elif current == GridSim.UP or current == GridSim.DOWN:
		horizontal = ax > ay * hysteresis
	if horizontal:
		return GridSim.RIGHT if v.x > 0 else GridSim.LEFT
	return GridSim.DOWN if v.y > 0 else GridSim.UP
