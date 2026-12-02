extends ScreenBase
## Settings (landscape): category rail on the left, rows on the right.
## Every control writes through GameState.set_setting (debounced save) and the
## owning system applies it immediately: AudioManager (buses), GraphicsManager
## (render scale, MSAA, FPS cap, UI scale, overlay, high contrast), the HUD
## (joystick/handedness/minimap) and the game camera/board (framing, shake,
## reduced motion, particles, markers). Can be embedded over the game (pause).

signal closed

var embedded := false
var _page: VBoxContainer
var _rail: VBoxContainer
var _current := "Audio"
var _confirm: Control
var _refreshing := false

const PAGES := ["Audio", "Controls", "Graphics", "Gameplay", "Accessibility"]


func _ready() -> void:
	build_frame("Settings", true, "ui2/lobby_bg.jpg", false)
	if embedded:
		_bg.modulate.a = 0.0
		var dim := UIKit.dim(0.88)
		add_child(dim)
		move_child(dim, 0)
	if SceneRouter.params.has("page"):
		_current = SceneRouter.params.page
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UIKit.SP_L)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	_rail = VBoxContainer.new()
	_rail.add_theme_constant_override("separation", UIKit.SP_S)
	_rail.custom_minimum_size = Vector2(230, 0)
	row.add_child(_rail)
	var group := ButtonGroup.new()
	for p in PAGES:
		var b := UIKit.secondary(p, 230, 56)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = p == _current
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var pn: String = p
		b.pressed.connect(func(): _show(pn))
		_rail.add_child(b)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(panel)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 6)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_page)
	_show(_current)
	GameState.settings_changed.connect(_on_settings_changed)


func _on_settings_changed() -> void:
	# high contrast swaps the whole theme: rebuild the visible page with it
	if theme != UIKit.theme():
		theme = UIKit.theme()
		_show(_current)


func _show(p: String) -> void:
	_current = p
	for c in _page.get_children():
		c.queue_free()
	match p:
		"Audio":
			_slider("Master volume", "master_volume", 0.0, 1.0, 0.05, "%d%%", 100.0)
			_slider("Music", "music_volume", 0.0, 1.0, 0.05, "%d%%", 100.0)
			_slider("Sound effects", "sfx_volume", 0.0, 1.0, 0.05, "%d%%", 100.0, func(): AudioManager.sfx("diamond"))
			_slider("Ambience", "ambient_volume", 0.0, 1.0, 0.05, "%d%%", 100.0)
		"Controls":
			_choice("Movement input", "control_style", [["Joystick", "joystick"], ["Swipe", "swipe"], ["Both", "both"]],
				"Swipe: drag anywhere on the play field and keep holding to keep walking.")
			_choice("Joystick type", "joy_mode", [["Fixed", "fixed"], ["Floating", "dynamic"]], "Floating: the stick appears where your thumb lands.")
			_slider("Joystick size", "joy_size", 0.6, 1.5, 0.05, "%d%%", 100.0)
			_slider("Joystick opacity", "joy_opacity", 0.25, 1.0, 0.05, "%d%%", 100.0)
			_slider("Dead zone", "joy_deadzone", 0.1, 0.6, 0.02, "%d%%", 100.0)
			_slider("Hold-to-repeat delay", "move_repeat_delay", 0, 4, 1, "%d ticks", 1.0)
			_toggle("Left-handed layout", "left_handed", "Joystick on the right, actions on the left.")
			_toggle("Vibration", "haptics", "")
			var hb := UIKit.button("Customize HUD layout", 360, 58)
			hb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			hb.pressed.connect(func(): _open_hud_editor())
			_page.add_child(hb)
		"Graphics":
			var opts := [["Auto", "auto"], ["Low", "low"], ["Medium", "medium"], ["High", "high"]]
			if GameState.setting("graphics_preset") == "custom":
				opts.append(["Custom", "custom"])
			_choice("Quality preset", "graphics_preset", opts, "Auto starts at Medium and steps down if frames run slow (currently %s)." % GraphicsManager.auto_level.capitalize(),
				func(v): GraphicsManager.select_preset(v))
			var c := GraphicsManager.current()
			_slider_custom("Render scale", c.render_scale, 0.5, 1.0, 0.05, "%d%%", 100.0, func(v): GraphicsManager.set_custom("render_scale", v))
			_choice_custom("Shadows", int(c.shadow_quality), [["Off", 0], ["Low", 1], ["High", 2]], func(v): GraphicsManager.set_custom("shadow_quality", v))
			_choice_custom("Particles", int(c.particle_quality), [["Low", 0], ["Medium", 1], ["High", 2]], func(v): GraphicsManager.set_custom("particle_quality", v))
			_choice_custom("Ambient effects", 1 if c.ambient_fx else 0, [["Off", 0], ["On", 1]], func(v): GraphicsManager.set_custom("ambient_fx", v == 1))
			var fps: Array = []
			for f in GraphicsManager.supported_fps():
				fps.append(["%d FPS" % f, f])
			_choice("Frame-rate cap", "fps_cap", fps, "Only rates your display supports are offered (%.0f Hz)." % GraphicsManager.refresh_rate())
			_toggle("Performance overlay", "perf_overlay", "FPS, frame time, memory and draw calls; also logs to perf_log.csv.")
		"Gameplay":
			_choice("Camera framing", "camera_framing", [["Close", "close"], ["Balanced", "balanced"], ["Wide", "wide"]], "How much of the level the camera shows around Mira.")
			_toggle("Screen shake", "screen_shake", "")
			_toggle("Tutorial hints", "show_hints", "One tip at a time when something new appears.")
			_toggle("Minimap", "show_minimap", "Explored-area map in the top-right corner.")
			var rh := UIKit.secondary("Show tutorial hints again", 360, 52)
			rh.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			rh.pressed.connect(func():
				for k in GameState.data.flags.keys():
					if String(k).begins_with("hint_"):
						GameState.data.flags.erase(k)
				GameState.save()
				rh.text = "Hints reset")
			_page.add_child(rh)
			var reset := UIKit.secondary("Reset progress...", 360, 52)
			reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			reset.pressed.connect(_ask_reset)
			_page.add_child(reset)
		"Accessibility":
			_toggle("High contrast", "high_contrast", "Stronger outlines and panels; hazards outlined on the board.")
			_toggle("Colour-blind markers", "colorblind_markers", "Shapes + letters above diamonds, red gems and keys.")
			_toggle("Reduced motion", "reduced_motion", "No camera sweeps, shakes or bouncy menu animations.")
			_slider("Interface scale", "ui_scale", 0.8, 1.3, 0.05, "%d%%", 100.0)


# ------------------------------------------------------------------ row builders
func _row(title: String, desc: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UIKit.SP_M)
	hb.custom_minimum_size = Vector2(0, 60)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(UIKit.label(title, 20, "heading", UIKit.CREAM))
	if desc != "":
		var d := UIKit.label(desc, 15, "body", UIKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(240, 0)
		vb.add_child(d)
	hb.add_child(vb)
	_page.add_child(hb)
	var rule := ColorRect.new()
	rule.color = Color(UIKit.BRONZE, 0.18)
	rule.custom_minimum_size = Vector2(0, 1)
	_page.add_child(rule)
	return hb


func _slider(title: String, key: String, lo: float, hi: float, step: float, fmt: String, mul: float, on_change := Callable()) -> void:
	_slider_custom(title, float(GameState.setting(key)), lo, hi, step, fmt, mul, func(v):
		GameState.set_setting(key, int(v) if step >= 1.0 else v)
		if on_change.is_valid():
			on_change.call())


func _slider_custom(title: String, value: float, lo: float, hi: float, step: float, fmt: String, mul: float, setter: Callable) -> void:
	var hb := _row(title, "")
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(300, 48)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(s)
	var vl := UIKit.label(fmt % int(round(value * mul)), 18, "heading", UIKit.GOLD_HI)
	vl.custom_minimum_size = Vector2(90, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(vl)
	s.value_changed.connect(func(v):
		vl.text = fmt % int(round(v * mul))
		setter.call(v))


func _choice(title: String, key: String, opts: Array, desc := "", setter := Callable()) -> void:
	_choice_custom(title, GameState.setting(key), opts, func(v):
		if setter.is_valid():
			setter.call(v)
		else:
			GameState.set_setting(key, v)
		if key == "graphics_preset":
			_show.call_deferred(_current), desc)


func _choice_custom(title: String, current, opts: Array, setter: Callable, desc := "") -> void:
	var hb := _row(title, desc)
	var seg := HBoxContainer.new()
	seg.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for o in opts:
		var b := UIKit.secondary(String(o[0]), 104, 50)
		b.add_theme_font_size_override("font_size", 16)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = current == o[1]
		var v = o[1]
		b.pressed.connect(func(): setter.call(v))
		seg.add_child(b)
	hb.add_child(seg)


func _toggle(title: String, key: String, desc: String) -> void:
	var hb := _row(title, desc)
	var cb := CheckButton.new()
	cb.button_pressed = bool(GameState.setting(key))
	cb.custom_minimum_size = Vector2(80, 48)
	cb.toggled.connect(func(on):
		GameState.set_setting(key, on)
		if key == "haptics" and on:
			InputManager.vibrate(40))
	hb.add_child(cb)


func _open_hud_editor() -> void:
	if embedded:
		var ed: Control = load("res://scenes/ui/hud_editor.gd").new()
		ed.set("embedded", true)
		add_child(ed)
	else:
		SceneRouter.go("hud_editor")


func _ask_reset() -> void:
	_confirm = ConfirmDialog.make("Reset all progress?", "Unlocked levels, scores, stars, relics and achievements will be erased. Settings are kept. This cannot be undone.",
		"Erase", "Cancel", func():
			GameState.reset_progress()
			_confirm = null, func(): _confirm = null)
	add_child(_confirm)


func on_back() -> bool:
	if is_instance_valid(_confirm):
		_confirm.queue_free()
		_confirm = null
		return true
	for c in get_children():
		if c.has_method("on_back") and c != self and c.get("embedded") == true:
			return c.on_back()
	if embedded:
		AudioManager.sfx("back")
		GameState.flush()
		closed.emit()
		queue_free()
		return true
	GameState.flush()
	return super.on_back()
