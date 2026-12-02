class_name MiraModel
extends Node3D
## Mira Vale, the Ruinbound explorer: one procedural low-poly model + rig used
## everywhere (lobby, intro, character screen, gameplay), so she always looks the same.
##
## Rig: a hierarchy of joint Node3Ds (hips > spine > chest > neck > head, shoulders >
## elbows > hands, thighs > knees > feet). Each body part is a mesh parented to a
## joint, which is the rigid-skinning equivalent of a skeleton and costs no skinning
## work on the GPU. Animation is a pose state machine: every state produces a target
## pose (joint Euler angles + root offsets) and the current pose cross-fades towards
## it, so transitions never snap. Locomotion phase is driven by distance travelled,
## which keeps the feet from sliding.
##
## Height: ~1.05 world units (one tile = 1 unit).

signal action_finished(action: String)

## Colour sets. "expedition" is the canonical look (teal head-wrap, amber goggles,
## orange scarf, olive vest); the others are unlockable outfit variants of the same design.
const OUTFITS := {
	"expedition": {"wrap": Color("#1f9e96"), "scarf": Color("#f06a3a"), "vest": Color("#6b7a3a"), "pants": Color("#3a3f52"), "shirt": Color("#f1e3c2"), "name": "Expedition"},
	"highland": {"wrap": Color("#7a2a3a"), "scarf": Color("#d9b23a"), "vest": Color("#3a4a5a"), "pants": Color("#2e2a26"), "shirt": Color("#e8e2d6"), "name": "Highland"},
	"glacier": {"wrap": Color("#e8f2fa"), "scarf": Color("#3b8fd0"), "vest": Color("#4a627b"), "pants": Color("#2b3b4e"), "shirt": Color("#dfe9f2"), "name": "Glacier"},
	"dune": {"wrap": Color("#d9a64a"), "scarf": Color("#b8432a"), "vest": Color("#8a6236"), "pants": Color("#5a4224"), "shirt": Color("#f3e2b8"), "name": "Dune"},
	"ember": {"wrap": Color("#2a2321"), "scarf": Color("#ff7a2a"), "vest": Color("#5a2a1a"), "pants": Color("#241c1a"), "shirt": Color("#e8d8c8"), "name": "Ember"},
	"tide": {"wrap": Color("#2b7a7a"), "scarf": Color("#f2b0a0"), "vest": Color("#18495a"), "pants": Color("#123a44"), "shirt": Color("#e6f4f2"), "name": "Tide"},
}
const SKIN := Color("#9a5b3a")
const SKIN_DARK := Color("#7a4329")
const HAIR := Color("#1d1410")
const BOOT := Color("#4a2e1a")
const LEATHER := Color("#8a5a2b")
const BRASS := Color("#e2b04a")
const GOGGLE := Color("#ffb33b")

enum { IDLE, WALK, PUSH, DRIFT, ACTION, DEAD }

var outfit := "expedition"
var state := IDLE
var action := ""          # current one-shot action name
var action_t := 0.0
var action_len := 0.0
var facing_angle := 0.0   # radians around Y; 0 = facing camera (+Z)
var target_angle := 0.0
var move_speed := 0.0     # world units / s (from position deltas)
var reduced_motion := false
var idle_time := 0.0
var _phase := 0.0
var _t := 0.0
var _last_pos := Vector3.ZERO
var _pose: Dictionary = {}
var _blend_rate := 14.0
var _tail: Array[Node3D] = []

var j: Dictionary = {}    # joint name -> Node3D


func _ready() -> void:
	_build()
	_last_pos = global_position
	_pose = _pose_idle(0.0)
	_apply(_pose)


func set_outfit(o: String) -> void:
	if OUTFITS.has(o) and o != outfit:
		outfit = o
		for c in get_children():
			c.queue_free()
		j.clear()
		_tail.clear()
		_build()


# ------------------------------------------------------------------ construction
func _joint(name: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = pos
	parent.add_child(n)
	j[name] = n
	return n


func _part(mesh: Mesh, m: Material, parent: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var p := Look3D.mi(mesh, m, pos, parent)
	p.rotation = rot
	p.scale = scl
	return p


func _build() -> void:
	var o: Dictionary = OUTFITS[outfit]
	var skin := Look3D.mat(SKIN, 0.75)
	var skin_d := Look3D.mat(SKIN_DARK, 0.8)
	var hair := Look3D.mat(HAIR, 0.6)
	var wrap := Look3D.mat(o.wrap, 0.85)
	var scarf := Look3D.mat(o.scarf, 0.85)
	var vest := Look3D.mat(o.vest, 0.9)
	var shirt := Look3D.mat(o.shirt, 0.9)
	var pants := Look3D.mat(o.pants, 0.9)
	var boot := Look3D.mat(BOOT, 0.7)
	var leather := Look3D.mat(LEATHER, 0.65)
	var brass := Look3D.mat(BRASS, 0.35, 0.8)
	var goggle := Look3D.mat(GOGGLE, 0.15, 0.2, 0.25, GOGGLE)
	var eye := Look3D.mat(Color("#1a1210"), 0.2)
	var eye_w := Look3D.mat(Color("#fff8ee"), 0.3, 0.0, 0.3, Color("#ffffff"))
	var canvas := Look3D.mat(Color("#d8c9a2"), 0.95)

	var root := _joint("root", self, Vector3.ZERO)
	var hips := _joint("hips", root, Vector3(0, 0.50, 0))
	# pelvis / trousers top + belt
	_part(Look3D.sphere(0.1, 10, 5), pants, hips, Vector3(0, -0.01, 0), Vector3.ZERO, Vector3(1.25, 0.8, 0.95))
	_part(Look3D.cyl(0.118, 0.118, 0.04, 14), leather, hips, Vector3(0, 0.05, 0))
	_part(Look3D.box(Vector3(0.05, 0.04, 0.02)), brass, hips, Vector3(0, 0.05, 0.115))
	_part(Look3D.box(Vector3(0.06, 0.07, 0.05)), leather, hips, Vector3(0.1, 0.0, 0.05))       # compass pouch
	_part(Look3D.cyl(0.022, 0.022, 0.012, 10), brass, hips, Vector3(0.1, 0.0, 0.078), Vector3(PI / 2, 0, 0))
	var spine := _joint("spine", hips, Vector3(0, 0.07, 0))
	var chest := _joint("chest", spine, Vector3(0, 0.15, 0))
	# torso: shirt core + vest shell
	_part(Look3D.capsule(0.105, 0.3), shirt, spine, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(1.05, 1.0, 0.78))
	_part(Look3D.capsule(0.112, 0.25), vest, spine, Vector3(0, 0.08, -0.004), Vector3.ZERO, Vector3(1.06, 1.0, 0.8))
	_part(Look3D.box(Vector3(0.05, 0.2, 0.01)), shirt, chest, Vector3(0, -0.06, 0.092))        # open vest front
	# satchel strap (diagonal) + satchel on the hip
	_part(Look3D.box(Vector3(0.028, 0.36, 0.012)), leather, spine, Vector3(0.0, 0.09, 0.09), Vector3(0, 0, 0.62))
	_part(Look3D.box(Vector3(0.11, 0.09, 0.05)), leather, hips, Vector3(-0.13, 0.0, 0.03), Vector3(0, 0.2, 0))
	# backpack with bedroll and rope coil
	_part(Look3D.box(Vector3(0.18, 0.2, 0.09)), leather, chest, Vector3(0, -0.04, -0.12))
	_part(Look3D.cyl(0.04, 0.04, 0.2, 10), canvas, chest, Vector3(0, 0.08, -0.12), Vector3(0, 0, PI / 2))
	_part(Look3D.torus(0.03, 0.055), Look3D.mat(Color("#c9a86a"), 0.9), chest, Vector3(0.1, -0.06, -0.13), Vector3(0, PI / 2, 0))
	# scarf: neck ring + tail on the chest
	_part(Look3D.torus(0.045, 0.085), scarf, chest, Vector3(0, 0.07, 0), Vector3(0.15, 0, 0))
	_part(Look3D.box(Vector3(0.05, 0.12, 0.02)), scarf, chest, Vector3(-0.04, -0.01, 0.085), Vector3(0.1, 0, -0.15))
	# head
	var neck := _joint("neck", chest, Vector3(0, 0.08, 0))
	_part(Look3D.cyl(0.035, 0.04, 0.06, 8), skin, neck, Vector3(0, 0.02, 0))
	var head := _joint("head", neck, Vector3(0, 0.06, 0))
	_part(Look3D.sphere(0.098, 14, 8), skin, head, Vector3(0, 0.085, 0), Vector3.ZERO, Vector3(0.95, 1.06, 1.0))
	_part(Look3D.sphere(0.03, 8, 4), skin, head, Vector3(0, 0.02, 0.06), Vector3.ZERO, Vector3(1.2, 0.8, 1.0))   # jaw/chin
	# face
	for s in [-1.0, 1.0]:
		_part(Look3D.sphere(0.017, 8, 4), eye_w, head, Vector3(0.036 * s, 0.093, 0.083), Vector3.ZERO, Vector3(1.1, 1.0, 0.6))
		_part(Look3D.sphere(0.011, 8, 4), eye, head, Vector3(0.036 * s, 0.092, 0.092))
		_part(Look3D.box(Vector3(0.035, 0.008, 0.01)), hair, head, Vector3(0.037 * s, 0.123, 0.088), Vector3(0, 0, -0.18 * s))  # brows
		_part(Look3D.sphere(0.012, 6, 3), skin_d, head, Vector3(0.098 * s, 0.085, 0.0))       # ears
	_part(Look3D.sphere(0.013, 6, 3), skin_d, head, Vector3(0, 0.072, 0.097))                   # nose
	_part(Look3D.box(Vector3(0.028, 0.006, 0.006)), Look3D.mat(Color("#5a2a1e"), 0.6), head, Vector3(0, 0.043, 0.09))
	# hair fringe + head-wrap (hemisphere) + goggles + trailing wrap tail
	_part(Look3D.sphere(0.1, 12, 6), hair, head, Vector3(0, 0.105, -0.008), Vector3(-0.25, 0, 0), Vector3(1.02, 0.75, 1.0))
	var wrap_mesh := SphereMesh.new()
	wrap_mesh.radius = 0.108
	wrap_mesh.height = 0.108
	wrap_mesh.is_hemisphere = true
	wrap_mesh.radial_segments = 14
	wrap_mesh.rings = 5
	_part(wrap_mesh, wrap, head, Vector3(0, 0.118, -0.012), Vector3(-0.35, 0, 0), Vector3(1.04, 1.1, 1.06))
	_part(Look3D.torus(0.095, 0.112), wrap, head, Vector3(0, 0.128, -0.005), Vector3(-0.35, 0, 0), Vector3(1.0, 1.6, 1.0))
	for s in [-1.0, 1.0]:
		_part(Look3D.cyl(0.024, 0.024, 0.02, 12), goggle, head, Vector3(0.032 * s, 0.168, 0.075), Vector3(-0.9, 0, 0))
		_part(Look3D.torus(0.022, 0.03), brass, head, Vector3(0.032 * s, 0.168, 0.076), Vector3(-0.9 + PI / 2, 0, 0))
	var tail_root := _joint("tail", head, Vector3(0, 0.13, -0.1))
	var prev := tail_root
	for i in 3:
		var seg := Node3D.new()
		seg.position = Vector3(0, -0.02, -0.045) if i > 0 else Vector3.ZERO
		prev.add_child(seg)
		_part(Look3D.box(Vector3(0.05 - i * 0.008, 0.016, 0.06)), wrap, seg, Vector3(0, 0, -0.025))
		_tail.append(seg)
		prev = seg
	# arms
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		var sh := _joint("shoulder_" + side, chest, Vector3(0.125 * s, 0.035, 0))
		_part(Look3D.sphere(0.042, 8, 4), vest, sh)
		_part(Look3D.capsule(0.036, 0.17), shirt, sh, Vector3(0, -0.08, 0))
		var el := _joint("elbow_" + side, sh, Vector3(0, -0.165, 0))
		_part(Look3D.capsule(0.03, 0.15), skin, el, Vector3(0, -0.07, 0))
		_part(Look3D.cyl(0.034, 0.034, 0.03, 8), Look3D.mat(Color("#5a3a20"), 0.7), el, Vector3(0, -0.11, 0))   # bracer
		var hand := _joint("hand_" + side, el, Vector3(0, -0.15, 0))
		_part(Look3D.sphere(0.034, 8, 4), skin, hand, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.85, 1.1, 0.75))
	# legs
	for side in ["l", "r"]:
		var s2 := -1.0 if side == "l" else 1.0
		var th := _joint("thigh_" + side, hips, Vector3(0.062 * s2, -0.03, 0))
		_part(Look3D.capsule(0.048, 0.23), pants, th, Vector3(0, -0.1, 0))
		var kn := _joint("knee_" + side, th, Vector3(0, -0.21, 0))
		_part(Look3D.capsule(0.04, 0.2), pants, kn, Vector3(0, -0.085, 0))
		_part(Look3D.cyl(0.046, 0.044, 0.1, 10), boot, kn, Vector3(0, -0.16, 0))      # boot shaft
		var ft := _joint("foot_" + side, kn, Vector3(0, -0.21, 0))
		_part(Look3D.box(Vector3(0.075, 0.05, 0.14)), boot, ft, Vector3(0, -0.015, 0.025))
		_part(Look3D.box(Vector3(0.08, 0.015, 0.15)), Look3D.mat(Color("#2a1a10"), 0.8), ft, Vector3(0, -0.04, 0.025))
	Look3D.blob_shadow(self, 0.22, 0.5)


# ------------------------------------------------------------------ public API
## Face a grid direction (GridSim.UP/DOWN/LEFT/RIGHT). Turning is smoothed.
func face_dir(dir: int) -> void:
	match dir:
		GridSim.UP: target_angle = PI
		GridSim.DOWN: target_angle = 0.0
		GridSim.LEFT: target_angle = -PI / 2
		GridSim.RIGHT: target_angle = PI / 2


func set_locomotion(s: int) -> void:
	if state == DEAD:
		return
	if state == ACTION and s != ACTION:
		return
	state = s


## One-shot actions: collect, pick_key, open_chest, checkpoint, hit, victory, celebrate, fall, death, cheer.
func play(a: String) -> void:
	action = a
	action_t = 0.0
	action_len = {"collect": 0.35, "pick_key": 0.7, "open_chest": 1.6, "checkpoint": 0.9, "hit": 0.35,
		"victory": 1.6, "celebrate": 1.2, "fall": 0.9, "death": 1.0, "cheer": 0.9, "wave": 1.4}.get(a, 0.6)
	if a in ["death", "fall"]:
		state = DEAD
	else:
		state = ACTION


func reset_pose() -> void:
	state = IDLE
	action = ""
	idle_time = 0.0
	scale = Vector3.ONE
	_pose = _pose_idle(0.0)
	_apply(_pose)


# ------------------------------------------------------------------ animation
func _process(delta: float) -> void:
	_t += delta
	var gp := global_position
	var moved := Vector2(gp.x - _last_pos.x, gp.z - _last_pos.z).length()
	_last_pos = gp
	move_speed = lerpf(move_speed, moved / maxf(delta, 0.0001), 1.0 - exp(-delta * 18.0))
	# stride: one step per tile -> a full gait cycle every 2 tiles
	_phase += moved * PI
	facing_angle = lerp_angle(facing_angle, target_angle, 1.0 - exp(-delta * 20.0))
	rotation.y = facing_angle
	var target: Dictionary
	if state == ACTION or state == DEAD:
		action_t += delta
		var k := clampf(action_t / action_len, 0.0, 1.0)
		target = _pose_action(action, k)
		if action_t >= action_len and state == ACTION:
			var done := action
			state = IDLE
			action = ""
			action_finished.emit(done)
	elif move_speed > 0.4:
		idle_time = 0.0
		target = _pose_push(_phase) if state == PUSH else (_pose_drift() if state == DRIFT else _pose_walk(_phase, clampf(move_speed / 7.0, 0.35, 1.0)))
	else:
		idle_time += delta
		target = _pose_idle(idle_time)
	var rate := 1.0 - exp(-delta * _blend_rate)
	for k2 in target:
		var cur = _pose.get(k2, target[k2])
		if cur is Vector3:
			_pose[k2] = (cur as Vector3).lerp(target[k2], rate)
		else:
			_pose[k2] = lerpf(cur, target[k2], rate)
	_apply(_pose)
	# wrap tail secondary motion
	for i in _tail.size():
		var sway := sin(_t * 3.0 - i * 0.8) * (0.15 + move_speed * 0.04)
		_tail[i].rotation = Vector3(-0.35 - move_speed * 0.05 + 0.1 * i, sway, 0)


func _apply(p: Dictionary) -> void:
	for k in p:
		if k == "root_y":
			j.root.position.y = p[k]
		elif k == "root_z":
			j.root.position.z = p[k]
		elif j.has(k):
			j[k].rotation = p[k]


static func _v(x := 0.0, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


func _base() -> Dictionary:
	return {"root_y": 0.0, "root_z": 0.0, "hips": _v(), "spine": _v(), "chest": _v(), "neck": _v(), "head": _v(),
		"shoulder_l": _v(0, 0, -0.12), "shoulder_r": _v(0, 0, 0.12), "elbow_l": _v(-0.15), "elbow_r": _v(-0.15),
		"hand_l": _v(), "hand_r": _v(), "thigh_l": _v(), "thigh_r": _v(), "knee_l": _v(), "knee_r": _v(),
		"foot_l": _v(), "foot_r": _v()}


func _pose_idle(t: float) -> Dictionary:
	var p := _base()
	var br := 0.0 if reduced_motion else sin(_t * 2.2)
	p.chest = _v(-0.03 * br, 0, 0)
	p.spine = _v(0.02, 0, 0.015 * sin(_t * 0.7))
	p.shoulder_l = _v(0.03 * br, 0, -0.12 - 0.02 * br)
	p.shoulder_r = _v(0.03 * br, 0, 0.12 + 0.02 * br)
	p.root_y = -0.004 * (br + 1.0)
	# weight on one leg
	p.thigh_l = _v(-0.04, 0, -0.03)
	p.knee_l = _v(0.08)
	p.hips = _v(0, 0, 0.03)
	# look around after a few idle seconds
	if t > 3.5 and not reduced_motion:
		var lt := fmod(t - 3.5, 7.0)
		if lt < 3.2:
			var k := sin(lt / 3.2 * TAU)
			p.head = _v(-0.05, 0.75 * k, 0)
			p.neck = _v(0, 0.25 * k, 0)
			p.chest = _v(0, 0.12 * k, 0)
			p.hand_r = _v(0, 0, 0)
			p.shoulder_r = _v(-0.4 * absf(k), 0, 0.35 * absf(k))
			p.elbow_r = _v(-1.8 * absf(k), 0, 0)
	return p


func _pose_walk(ph: float, amt: float) -> Dictionary:
	var p := _base()
	var s := sin(ph)
	var c := cos(ph)
	p.thigh_l = _v(-0.75 * s * amt, 0, 0)
	p.thigh_r = _v(0.75 * s * amt, 0, 0)
	p.knee_l = _v(maxf(0.0, -c) * 1.1 * amt + 0.1, 0, 0)
	p.knee_r = _v(maxf(0.0, c) * 1.1 * amt + 0.1, 0, 0)
	p.foot_l = _v(0.2 * s * amt)
	p.foot_r = _v(-0.2 * s * amt)
	p.shoulder_l = _v(0.65 * s * amt, 0, -0.14)
	p.shoulder_r = _v(-0.65 * s * amt, 0, 0.14)
	p.elbow_l = _v(-0.55 - 0.3 * amt)
	p.elbow_r = _v(-0.55 - 0.3 * amt)
	p.spine = _v(0.12 * amt, 0.12 * s * amt, 0)
	p.chest = _v(0, -0.1 * s * amt, 0)
	p.head = _v(-0.06 * amt, 0.04 * s, 0)
	p.root_y = -0.012 + 0.025 * absf(c) * amt if not reduced_motion else 0.0
	return p


func _pose_push(ph: float) -> Dictionary:
	var p := _pose_walk(ph, 0.55)
	p.spine = _v(0.42, 0, 0)
	p.chest = _v(0.12, 0, 0)
	p.head = _v(-0.35, 0, 0)
	p.shoulder_l = _v(-1.35, 0, -0.1)
	p.shoulder_r = _v(-1.35, 0, 0.1)
	p.elbow_l = _v(-0.25)
	p.elbow_r = _v(-0.25)
	p.root_z = -0.05
	return p


func _pose_drift() -> Dictionary:
	var p := _base()
	p.shoulder_l = _v(-0.2, 0, -1.2)
	p.shoulder_r = _v(-0.2, 0, 1.2)
	p.elbow_l = _v(-0.2)
	p.elbow_r = _v(-0.2)
	p.thigh_l = _v(-0.3, 0, -0.08)
	p.thigh_r = _v(0.25, 0, 0.08)
	p.knee_l = _v(0.4)
	p.spine = _v(-0.08, 0, 0.05 * sin(_t * 6.0))
	return p


func _pose_action(a: String, k: float) -> Dictionary:
	var p := _base()
	var bell := sin(k * PI)
	match a:
		"collect":
			p.spine = _v(0.35 * bell)
			p.shoulder_r = _v(-1.2 * bell, 0, 0.2)
			p.elbow_r = _v(-0.3)
			p.knee_l = _v(0.5 * bell)
			p.knee_r = _v(0.5 * bell)
			p.thigh_l = _v(-0.35 * bell)
			p.thigh_r = _v(-0.35 * bell)
			p.root_y = -0.05 * bell
		"pick_key", "cheer":
			var up := clampf(k * 3.0, 0.0, 1.0)
			p.shoulder_r = _v(-2.9 * up, 0, 0.25)
			p.elbow_r = _v(-0.2)
			p.head = _v(-0.25 * up, 0.15, 0)
			p.chest = _v(-0.1 * up)
			p.root_y = 0.03 * sin(k * PI * 2.0) * up
		"open_chest":
			# kneel, reach forward, lift the lid, rise with a reaction
			var kneel := clampf(k / 0.25, 0.0, 1.0) * (1.0 - clampf((k - 0.75) / 0.25, 0.0, 1.0))
			var lift := clampf((k - 0.25) / 0.3, 0.0, 1.0)
			p.root_y = -0.16 * kneel
			p.thigh_l = _v(-1.3 * kneel)
			p.knee_l = _v(1.3 * kneel)
			p.thigh_r = _v(-0.2 * kneel)
			p.knee_r = _v(1.9 * kneel)
			p.foot_r = _v(0.6 * kneel)
			p.spine = _v(0.3 * kneel - 0.15 * lift * (1.0 - kneel))
			p.shoulder_l = _v(-1.0 * kneel - 1.4 * lift * (1.0 - kneel * 0.4), 0, -0.2)
			p.shoulder_r = _v(-1.0 * kneel - 1.4 * lift * (1.0 - kneel * 0.4), 0, 0.2)
			p.elbow_l = _v(-0.5 + 0.3 * lift)
			p.elbow_r = _v(-0.5 + 0.3 * lift)
			p.head = _v(0.2 * kneel - 0.2 * lift)
		"checkpoint":
			p.shoulder_r = _v(-0.9 * bell, 0.4, 0.2)
			p.elbow_r = _v(-1.9 * bell)
			p.head = _v(0.25 * bell)
			p.spine = _v(0.1 * bell)
		"hit":
			p.spine = _v(-0.35 * bell)
			p.head = _v(-0.3 * bell)
			p.shoulder_l = _v(-0.6 * bell, 0, -0.6 * bell)
			p.shoulder_r = _v(-0.6 * bell, 0, 0.6 * bell)
			p.root_z = -0.08 * bell
		"death":
			var f := clampf(k * 1.6, 0.0, 1.0)
			p.root_y = -0.38 * f
			p.knee_l = _v(1.6 * f)
			p.knee_r = _v(1.4 * f)
			p.thigh_l = _v(-1.2 * f)
			p.thigh_r = _v(-1.0 * f)
			p.spine = _v(-0.9 * f)
			p.head = _v(-0.4 * f, 0.3 * f, 0)
			p.shoulder_l = _v(-0.4 * f, 0, -1.3 * f)
			p.shoulder_r = _v(-0.4 * f, 0, 1.3 * f)
		"fall":
			p.root_y = -0.9 * k * k
			p.shoulder_l = _v(-2.8 * minf(1.0, k * 3.0), 0, -0.3)
			p.shoulder_r = _v(-2.8 * minf(1.0, k * 3.0), 0, 0.3)
			p.head = _v(-0.4)
		"victory", "celebrate":
			var up2 := clampf(k * 4.0, 0.0, 1.0)
			var hop := absf(sin(k * PI * (3.0 if a == "victory" else 2.0)))
			p.root_y = 0.12 * hop * up2
			p.shoulder_l = _v(-2.8 * up2, 0, -0.35)
			p.shoulder_r = _v(-2.8 * up2, 0, 0.35)
			p.elbow_l = _v(-0.15)
			p.elbow_r = _v(-0.15)
			p.knee_l = _v(0.5 * (1.0 - hop))
			p.knee_r = _v(0.5 * (1.0 - hop))
			p.head = _v(-0.3 * up2)
		"wave":
			p.shoulder_r = _v(-2.6, 0, 0.5 + 0.35 * sin(k * TAU * 2.0))
			p.elbow_r = _v(-0.5)
			p.head = _v(0, 0.1, 0.08)
	return p
