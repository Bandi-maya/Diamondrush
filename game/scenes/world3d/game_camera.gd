class_name GameCamera
extends Camera3D
## Three-quarter overhead orthographic camera for the grid board.
## * grid-aligned (no yaw), ~54 deg pitch, orthographic for puzzle readability
## * exponential (critically damped) follow with movement look-ahead -> no jitter
## * focus clamped to the level bounds, automatic framing per aspect ratio
## * cinematic "shots" (intro sweep, rare gem, chest, level complete) blend in/out
##   through a single weight, so ordinary play never snaps.

var pitch_deg := 54.0
var view_rows := 9.5           # ground depth (tiles) visible at normal framing
var follow_speed := 6.0
var lead_amount := 0.9
var reduced_motion := false
var shake_enabled := true

var bounds := Rect2(0, 0, 10, 10)   # x, z extents of the playable ground
var target := Vector3.ZERO           # where the player is (ground)
var lead_dir := Vector3.ZERO         # unit vector of current movement
var overview := false

var _focus := Vector3.ZERO
var _lead := Vector3.ZERO
var _size := 8.0
var _shake := 0.0
var _shake_t := 0.0
var _cine_w := 0.0
var _cine_focus := Vector3.ZERO
var _cine_size := 6.0
var _cine_tween: Tween
var _ov_w := 0.0


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	keep_aspect = KEEP_HEIGHT
	near = 0.05
	far = 80.0
	rotation_degrees = Vector3(-pitch_deg, 0, 0)


func base_size() -> float:
	return view_rows * sin(deg_to_rad(pitch_deg))


func fit_size() -> float:
	## Ortho size that shows the whole level for the current aspect ratio.
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(1.0, vp.y)
	var s_depth := (bounds.size.y + 1.6) * sin(deg_to_rad(pitch_deg))
	var s_width := (bounds.size.x + 1.0) / aspect
	return maxf(s_depth, s_width)


func snap_to(p: Vector3) -> void:
	target = p
	_focus = _clamped(p, base_size())
	_lead = Vector3.ZERO
	_place(_focus, base_size())


func _clamped(p: Vector3, s: float) -> Vector3:
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(1.0, vp.y)
	var half_w := s * aspect * 0.5
	var half_d := s / sin(deg_to_rad(pitch_deg)) * 0.5
	var out := p
	var minx := bounds.position.x - 0.6
	var maxx := bounds.end.x + 0.6
	var minz := bounds.position.y - 0.9
	var maxz := bounds.end.y + 0.5
	if maxx - minx <= half_w * 2.0:
		out.x = (minx + maxx) * 0.5
	else:
		out.x = clampf(p.x, minx + half_w, maxx - half_w)
	if maxz - minz <= half_d * 2.0:
		out.z = (minz + maxz) * 0.5
	else:
		out.z = clampf(p.z, minz + half_d, maxz - half_d)
	return out


func _place(f: Vector3, s: float) -> void:
	size = s
	var back := Vector3(0, sin(deg_to_rad(pitch_deg)), cos(deg_to_rad(pitch_deg))) * 30.0
	var off := Vector3.ZERO
	if _shake > 0.01 and shake_enabled and not reduced_motion:
		off = Vector3(sin(_shake_t * 53.0), 0, cos(_shake_t * 47.0)) * _shake * 0.06
	position = f + back + off


func _process(delta: float) -> void:
	_shake_t += delta
	_shake = maxf(0.0, _shake - delta * 4.0 * maxf(1.0, _shake))
	var la := lead_amount if not reduced_motion else 0.0
	_lead = _lead.lerp(lead_dir * la, 1.0 - exp(-delta * 3.0))
	var base := base_size()
	var want := _clamped(target + _lead, base)
	var k := 1.0 - exp(-delta * follow_speed)
	_focus = _focus.lerp(want, k)
	# overview blend (whole level)
	_ov_w = move_toward(_ov_w, 1.0 if overview else 0.0, delta * 3.0)
	var ov_size := maxf(base, fit_size())
	var ov_focus := _clamped(Vector3(bounds.get_center().x, 0, bounds.get_center().y), ov_size)
	var w := _ov_w * _ov_w * (3.0 - 2.0 * _ov_w)
	var f := _focus.lerp(ov_focus, w)
	var s := lerpf(base, ov_size, w)
	if _cine_w > 0.0:
		f = f.lerp(_cine_focus, _cine_w)
		s = lerpf(s, _cine_size, _cine_w)
	_place(f, s)


func shake(amount: float) -> void:
	if shake_enabled and not reduced_motion:
		_shake = maxf(_shake, amount)


## A cinematic shot: blend to `p` at `size_mul` x normal framing, hold, blend back.
## With reduced motion the shot is skipped (returns immediately).
func shot(p: Vector3, size_mul: float, t_in := 0.45, hold := 0.6, t_out := 0.6) -> Tween:
	if reduced_motion:
		return null
	if _cine_tween and _cine_tween.is_valid():
		_cine_tween.kill()
	_cine_focus = p
	_cine_size = base_size() * size_mul
	_cine_tween = create_tween()
	_cine_tween.tween_property(self, "_cine_w", 1.0, t_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if hold >= 0.0:
		_cine_tween.tween_interval(hold)
		_cine_tween.tween_property(self, "_cine_w", 0.0, t_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _cine_tween


func release(t_out := 0.6) -> void:
	if _cine_tween and _cine_tween.is_valid():
		_cine_tween.kill()
	if reduced_motion:
		_cine_w = 0.0
		return
	_cine_tween = create_tween()
	_cine_tween.tween_property(self, "_cine_w", 0.0, t_out).set_trans(Tween.TRANS_SINE)


## Level-intro sweep: start on the whole level, glide to the exit, then down to the player.
func intro_sweep(exit_pos: Vector3, player_pos: Vector3) -> Tween:
	target = player_pos
	_focus = _clamped(player_pos, base_size())
	if reduced_motion:
		_cine_w = 0.0
		return null
	var ov := maxf(base_size(), fit_size())
	_cine_focus = _clamped(Vector3(bounds.get_center().x, 0, bounds.get_center().y), ov)
	_cine_size = ov
	_cine_w = 1.0
	_place(_cine_focus, ov)
	if _cine_tween and _cine_tween.is_valid():
		_cine_tween.kill()
	_cine_tween = create_tween()
	_cine_tween.tween_interval(0.5)
	_cine_tween.tween_method(func(v: float):
		_cine_focus = _cine_focus.lerp(_clamped(exit_pos, base_size() * 0.8), v * 0.25)
		_cine_size = lerpf(ov, base_size() * 0.85, v * 0.4), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	_cine_tween.tween_interval(0.35)
	_cine_tween.tween_property(self, "_cine_w", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _cine_tween


func skip_cinematic() -> void:
	if _cine_tween and _cine_tween.is_valid():
		_cine_tween.kill()
	_cine_w = 0.0
	_focus = _clamped(target, base_size())


func in_cinematic() -> bool:
	return _cine_w > 0.001
