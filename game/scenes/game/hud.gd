class_name Hud
extends Control
## Landscape gameplay HUD. Everything floats inside the safe area so the board
## gets the whole screen:
##   top-left  : Mira portrait + lives, diamond quota bar, red gems, keys
##   top-right : overview + pause, optional minimap
##   bottom-L/R: joystick + contextual actions (swapped when left-handed),
##               positions/size/opacity from the HUD layout editor.

signal pause_pressed
signal overview_pressed
signal action_pressed(what: String)

var joystick: TouchStick
var minimap: Minimap
var _stats: HBoxContainer
var _lives: Label
var _dia: Label
var _dia_bar: ProgressBar
var _red: Label
var _gk: Label
var _sk: Label
var _gk_box: Control
var _sk_box: Control
var _dia_icon: TextureRect
var _life_icon: TextureRect
var _top_right: HBoxContainer
var _actions: Control
var _btn_open: TextureButton
var _btn_ckpt: TextureButton
var _lbl_open: Label
var _lbl_ckpt: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_tw: Tween
var _hint: PanelContainer
var _hint_label: Label
var _safe := {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
var _shown_lives := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.theme()
	# ---- stats cluster
	var sp := PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG_DEEP, 0.72), Color(UIKit.BRONZE, 0.6), 1, 22, 8, 6)
	sb.content_margin_left = 10
	sb.content_margin_right = 16
	sp.add_theme_stylebox_override("panel", sb)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.name = "Stats"
	add_child(sp)
	_stats = HBoxContainer.new()
	_stats.add_theme_constant_override("separation", 8)
	sp.add_child(_stats)
	_life_icon = UIKit.icon("ui/life.png", 40)
	_stats.add_child(_life_icon)
	_lives = _num("5")
	_stats.add_child(_sep())
	_dia_icon = UIKit.icon("ui/hud_diamond.png", 34)
	_stats.add_child(_dia_icon)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 0)
	_stats.add_child(dv)
	_dia = UIKit.label("0/0", 22, "heading")
	dv.add_child(_dia)
	_dia_bar = ProgressBar.new()
	_dia_bar.show_percentage = false
	_dia_bar.custom_minimum_size = Vector2(70, 6)
	var bg := UIKit.flat(Color(1, 1, 1, 0.12), Color.TRANSPARENT, 0, 3, 0, 0)
	var fg := UIKit.flat(UIKit.PURPLE, Color.TRANSPARENT, 0, 3, 0, 0)
	_dia_bar.add_theme_stylebox_override("background", bg)
	_dia_bar.add_theme_stylebox_override("fill", fg)
	dv.add_child(_dia_bar)
	_stats.add_child(_sep())
	_stats.add_child(UIKit.icon("ui/hud_red.png", 30))
	_red = _num("0")
	_gk_box = _key_box("ui/hud_key_gold.png")
	_gk = _gk_box.get_child(1)
	_sk_box = _key_box("ui/hud_key_silver.png")
	_sk = _sk_box.get_child(1)
	# ---- top right
	_top_right = HBoxContainer.new()
	_top_right.add_theme_constant_override("separation", 10)
	add_child(_top_right)
	var ov := UIKit.icon_button("map", 60)
	ov.pressed.connect(func(): overview_pressed.emit())
	ov.tooltip_text = "Overview"
	_top_right.add_child(ov)
	var pb := UIKit.icon_button("pause", 60)
	pb.pressed.connect(func(): pause_pressed.emit())
	_top_right.add_child(pb)
	minimap = Minimap.new()
	add_child(minimap)
	# ---- controls
	joystick = TouchStick.new()
	add_child(joystick)
	_actions = Control.new()
	_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_actions)
	_btn_open = UIKit.icon_button("open", 104)
	_btn_open.pressed.connect(func(): action_pressed.emit("interact"))
	_actions.add_child(_btn_open)
	_lbl_open = UIKit.label("OPEN", 16, "heading", UIKit.GOLD_HI)
	_lbl_open.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_actions.add_child(_lbl_open)
	_btn_ckpt = UIKit.icon_button("checkpoint", 76)
	_btn_ckpt.pressed.connect(func(): action_pressed.emit("checkpoint"))
	_actions.add_child(_btn_ckpt)
	_lbl_ckpt = UIKit.label("CHECKPOINT  -1", 13, "heading", UIKit.MUTED)
	_lbl_ckpt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_actions.add_child(_lbl_ckpt)
	set_context(false, false)
	# ---- toast + hint
	_toast = UIKit.chip("", UIKit.GOLD_HI)
	_toast_label = _toast.get_child(0)
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast.modulate.a = 0.0
	add_child(_toast)
	_hint = PanelContainer.new()
	var hs := UIKit.flat(Color(UIKit.BG_DEEP, 0.88), UIKit.GOLD, 2, 12, 10, 10)
	hs.content_margin_left = 16
	hs.content_margin_right = 16
	_hint.add_theme_stylebox_override("panel", hs)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label = UIKit.label("", 19)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(320, 0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_child(_hint_label)
	_hint.visible = false
	add_child(_hint)
	resized.connect(layout)
	GameState.settings_changed.connect(layout)
	layout()


func _num(t: String) -> Label:
	var l := UIKit.label(t, 22, "heading")
	_stats.add_child(l)
	return l


func _sep() -> Control:
	var c := ColorRect.new()
	c.color = Color(UIKit.BRONZE, 0.35)
	c.custom_minimum_size = Vector2(1, 26)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _key_box(icon: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	hb.add_child(UIKit.icon(icon, 30))
	hb.add_child(UIKit.label("0", 22, "heading"))
	_stats.add_child(hb)
	return hb


## Applies safe area, handedness and the saved HUD layout.
func layout() -> void:
	if not is_inside_tree():
		return
	_safe = UIKit.safe_margins(self)
	var s := size
	var m := 14.0
	var L: float = _safe.left + m
	var R: float = s.x - _safe.right - m
	var T: float = _safe.top + m
	var B: float = s.y - _safe.bottom - m
	var st: Control = get_node("Stats")
	st.position = Vector2(L, T)
	_top_right.position = Vector2(R - _top_right.get_combined_minimum_size().x, T)
	minimap.visible = bool(GameState.setting("show_minimap"))
	minimap.position = Vector2(R - minimap.size.x, T + 72)
	var lay: Dictionary = GameState.setting("hud_layout")
	var left_handed: bool = GameState.setting("left_handed")
	var style: String = GameState.setting("control_style")
	var jscale := float(lay.get("joy_scale", GameState.setting("joy_size")))
	var ascale := float(lay.get("act_scale", 1.0))
	var alpha := float(GameState.setting("joy_opacity"))
	joystick.configure(jscale, alpha, GameState.setting("joy_mode") == "dynamic", float(GameState.setting("joy_deadzone")))
	joystick.visible = style != "swipe"
	# joystick zone: lower-left 42% x 60% of the screen (mirrored when left-handed)
	var zone := Vector2(s.x * 0.42, s.y * 0.62)
	var jx_frac := float(lay.get("joy_x", 0.0))
	var jy_frac := float(lay.get("joy_y", 0.0))
	var jr: float = joystick.base_size * 0.5
	var jhome := Vector2(L + jr + 26 + jx_frac * s.x, B - jr - 18 + jy_frac * s.y)
	var ahome := Vector2(R - 70 + float(lay.get("act_x", 0.0)) * s.x, B - 96 + float(lay.get("act_y", 0.0)) * s.y)
	if left_handed:
		jhome.x = s.x - jhome.x
		ahome.x = s.x - ahome.x
	jhome = jhome.clamp(Vector2(L + jr, T + 120 + jr), Vector2(R - jr, B - jr))
	if left_handed:
		joystick.position = Vector2(s.x - zone.x, s.y - zone.y)
	else:
		joystick.position = Vector2(0, s.y - zone.y)
	joystick.size = zone
	joystick.home = jhome - joystick.position
	joystick.queue_redraw()
	_actions.position = ahome
	_actions.scale = Vector2(ascale, ascale)
	_actions.modulate.a = clampf(alpha + 0.1, 0.4, 1.0)
	var flip := -1.0 if left_handed else 1.0
	_btn_open.position = Vector2(-52, -52)
	_lbl_open.position = Vector2(-60, 50)
	_lbl_open.size = Vector2(120, 20)
	_btn_ckpt.position = Vector2(-38 - 118 * flip, -10)
	_lbl_ckpt.position = _btn_ckpt.position + Vector2(-32, 76)
	_lbl_ckpt.size = Vector2(140, 18)
	_toast.position = Vector2((s.x - _toast.get_combined_minimum_size().x) * 0.5, T + 4)
	_place_hint()


func _place_hint() -> void:
	var s := size
	var ms := _hint.get_combined_minimum_size()
	_hint.size = ms
	_hint.position = Vector2((s.x - ms.x) * 0.5, s.y - _safe.bottom - ms.y - 26)


func refresh(sim: GridSim, lives: int) -> void:
	if lives != _shown_lives and _shown_lives >= 0 and not GameState.setting("reduced_motion"):
		_pulse(_life_icon, 1.4)
	_shown_lives = lives
	_lives.text = "%d" % lives
	_dia.text = "%d/%d" % [sim.diamonds, sim.quota]
	_dia.add_theme_color_override("font_color", UIKit.GOLD_HI if sim.exit_open() else UIKit.CREAM)
	_dia_bar.max_value = maxi(1, sim.quota)
	_dia_bar.value = mini(sim.diamonds, sim.quota)
	_red.text = "%d/%d" % [sim.reds, sim.total_reds] if sim.total_reds > 0 else "0"
	_gk.text = "%d" % sim.gold_keys
	_sk.text = "%d" % sim.silver_keys
	_gk_box.visible = sim.gold_keys > 0 or _has_tile(sim, GridSim.T_GOLD_DOOR)
	_sk_box.visible = sim.silver_keys > 0 or _has_tile(sim, GridSim.T_SILVER_DOOR)
	minimap.update_from(sim)


func _has_tile(sim: GridSim, t: int) -> bool:
	return sim.tiles.has(t)


## Contextual actions: OPEN only next to a chest, CHECKPOINT only once one is active.
func set_context(can_open: bool, has_checkpoint: bool) -> void:
	_btn_open.visible = can_open
	_lbl_open.visible = can_open
	_btn_ckpt.visible = has_checkpoint
	_lbl_ckpt.visible = has_checkpoint


func pulse_diamond() -> void:
	_pulse(_dia_icon, 1.35)


func pulse_lives() -> void:
	_pulse(_life_icon, 1.5)


func lives_icon_center() -> Vector2:
	return _life_icon.get_global_rect().get_center()


func _pulse(c: Control, s: float) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(s, s), 0.08)
	tw.tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func toast(text: String, color: Color = UIKit.GOLD_HI) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	(_toast.get_theme_stylebox("panel") as StyleBoxFlat).border_color = color
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.get_combined_minimum_size().x) * 0.5, _safe.top + 18)
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.4)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.35)


func show_hint(text: String) -> void:
	if text == "":
		if _hint.visible:
			var tw := create_tween()
			tw.tween_property(_hint, "modulate:a", 0.0, 0.2)
			tw.tween_callback(func(): _hint.visible = false)
		return
	if _hint.visible and _hint_label.text == text:
		return
	_hint_label.text = text
	_hint.visible = true
	_hint.modulate.a = 0.0
	_hint.reset_size()
	_place_hint()
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.25)


func hint_text() -> String:
	return _hint_label.text if _hint.visible else ""


## Flies a reward icon from a screen point to the lives counter (chest rewards).
func fly_reward(from: Vector2, icon_path: String, on_arrive: Callable) -> void:
	var ic := UIKit.icon(icon_path, 56)
	ic.position = from - Vector2(28, 28)
	add_child(ic)
	var to := lives_icon_center() - Vector2(28, 28)
	var tw := create_tween()
	tw.tween_property(ic, "position", to, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(ic, "scale", Vector2(0.6, 0.6), 0.45)
	tw.tween_callback(func():
		ic.queue_free()
		on_arrive.call())


func set_controls_visible(on: bool) -> void:
	joystick.visible = on and GameState.setting("control_style") != "swipe"
	_actions.visible = on
