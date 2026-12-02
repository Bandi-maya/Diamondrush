extends Control
## HUD layout editor: the real gameplay HUD over a sample board backdrop. Drag
## the joystick and the action cluster to move them; sliders set their size and
## the controls' opacity; handedness swaps sides; Reset restores defaults.
## Stored in settings.hud_layout = {joy_x, joy_y, joy_scale, act_x, act_y, act_scale}
## (offsets as fractions of the screen so they survive resolution changes).

var embedded := false
var hud: Hud
var _joy_handle: Control
var _act_handle: Control
var _drag := ""
var _panel: PanelContainer


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := TextureRect.new()
	bg.texture = load("res://assets/tex3d/jungle/floor_0.png")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.6, 0.6, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	hud = Hud.new()
	add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_context(true, true)
	for b in [hud._btn_open, hud._btn_ckpt]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_handle = _handle("JOYSTICK")
	_act_handle = _handle("ACTIONS")
	# settings panel (top centre)
	_panel = PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG, 0.94), UIKit.BRONZE, 2, UIKit.RADIUS, 10, 14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_panel.add_child(vb)
	var title := UIKit.label("Customize HUD", 26, "title", UIKit.GOLD)
	vb.add_child(title)
	vb.add_child(UIKit.label("Drag the joystick or the action buttons to move them.", 15, "body", UIKit.MUTED))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	vb.add_child(g)
	_slider(g, "Joystick size", float(_lay().get("joy_scale", GameState.setting("joy_size"))), 0.6, 1.5, func(v):
		var d := _lay()
		d.erase("joy_scale")
		GameState.set_setting("hud_layout", d)
		GameState.set_setting("joy_size", v))
	_slider(g, "Button size", float(_lay().get("act_scale", 1.0)), 0.7, 1.4, func(v): _set_lay("act_scale", v))
	_slider(g, "Opacity", float(GameState.setting("joy_opacity")), 0.25, 1.0, func(v): GameState.set_setting("joy_opacity", v))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var lh := CheckButton.new()
	lh.text = "Left-handed"
	lh.button_pressed = GameState.setting("left_handed")
	lh.toggled.connect(func(on): GameState.set_setting("left_handed", on))
	hb.add_child(lh)
	var rs := UIKit.secondary("Reset", 120, 50)
	rs.pressed.connect(func():
		GameState.set_setting("hud_layout", {})
		GameState.set_setting("joy_opacity", 0.85)
		GameState.set_setting("left_handed", false)
		GameState.set_setting("joy_size", 1.0)
		_close_and_reopen())
	hb.add_child(rs)
	var done := UIKit.button("Done", 140, 50)
	done.pressed.connect(func(): on_back())
	hb.add_child(done)
	GameState.settings_changed.connect(_sync)
	resized.connect(_sync)
	_sync.call_deferred()


func _handle(text: String) -> Control:
	var h := Panel.new()
	var sb := UIKit.flat(Color(UIKit.GOLD, 0.08), UIKit.GOLD_HI, 2, 16, 0, 0)
	sb.border_blend = true
	h.add_theme_stylebox_override("panel", sb)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var l := UIKit.chip(text, UIKit.GOLD_HI)
	l.position = Vector2(8, -34)
	h.add_child(l)
	h.gui_input.connect(func(e: InputEvent): _drag_input(text, e))
	add_child(h)
	return h


func _lay() -> Dictionary:
	return (GameState.setting("hud_layout") as Dictionary).duplicate()


func _set_lay(k: String, v) -> void:
	var d := _lay()
	d[k] = v
	GameState.set_setting("hud_layout", d)


func _drag_input(which: String, e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch):
		_drag = which if e.pressed else ""
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and _drag == which:
		var rel: Vector2 = e.relative
		var s := size
		var flip := -1.0 if GameState.setting("left_handed") else 1.0
		var d := _lay()
		var kx := "joy_x" if which == "JOYSTICK" else "act_x"
		var ky := "joy_y" if which == "JOYSTICK" else "act_y"
		d[kx] = clampf(float(d.get(kx, 0.0)) + rel.x * flip / s.x, -0.05 if which == "JOYSTICK" else -0.5, 0.5 if which == "JOYSTICK" else 0.02)
		d[ky] = clampf(float(d.get(ky, 0.0)) + rel.y / s.y, -0.45, 0.02)
		GameState.set_setting("hud_layout", d)


func _sync() -> void:
	if hud == null:
		return
	hud.layout()
	var jr: float = hud.joystick.base_size * 0.5 + 10
	var jc: Vector2 = hud.joystick.position + hud.joystick.home
	_joy_handle.position = jc - Vector2(jr, jr)
	_joy_handle.size = Vector2(jr, jr) * 2.0
	var ac: Vector2 = hud._actions.position
	var asz := Vector2(260, 190) * hud._actions.scale.x
	var left_handed: bool = GameState.setting("left_handed")
	_act_handle.size = asz
	_act_handle.position = ac - Vector2(asz.x - 70 * hud._actions.scale.x if not left_handed else 70 * hud._actions.scale.x, asz.y * 0.55)
	_panel.reset_size()
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, 90)


func _slider(parent: Control, text: String, value: float, lo: float, hi: float, setter: Callable) -> void:
	parent.add_child(UIKit.label(text, 17))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(260, 44)
	s.value_changed.connect(func(v): setter.call(v))
	parent.add_child(s)


func _close_and_reopen() -> void:
	if embedded:
		var n: Control = load("res://scenes/ui/hud_editor.gd").new()
		n.set("embedded", true)
		get_parent().add_child(n)
		queue_free()
	else:
		SceneRouter.go("hud_editor")


func on_back() -> bool:
	GameState.flush()
	AudioManager.sfx("back")
	if embedded:
		queue_free()
	else:
		SceneRouter.go("settings", {"page": "Controls"})
	return true
