class_name UIKit
extends RefCounted
## v2 design system (see docs/STYLE_GUIDE.md): tokens + widget factories so every
## landscape screen shares one visual language. Base canvas 1280x720.

# ---- colour tokens
const BG_DEEP := Color("#0b120e")
const BG := Color("#101a15")
const SURFACE := Color("#16231c")
const SURFACE_HI := Color("#1f3027")
const BRONZE := Color("#b8893a")
const BRONZE_DIM := Color("#6e5427")
const GOLD := Color("#e2b04a")
const GOLD_HI := Color("#f6d27a")
const GOLD_DEEP := Color("#8a5a12")
const CREAM := Color("#f4e9cf")
const MUTED := Color("#a9b8a0")
const JUNGLE := Color("#86a845")
const SANDSTONE := Color("#d9b77c")
const GLACIER := Color("#8fe3ff")
const AMBER := Color("#ff8a3d")
const RED := Color("#ff5a6e")
const PURPLE := Color("#c98bff")
const DARK := Color("#14201a")

# ---- spacing / radius / elevation tokens
const SP_XS := 4
const SP_S := 8
const SP_M := 14
const SP_L := 22
const SP_XL := 34
const RADIUS := 14
const RADIUS_S := 8
const ELEV_SHADOW := 14

# ---- type scale (px at 1280x720)
const T_DISPLAY := 64
const T_H1 := 36
const T_H2 := 26
const T_BODY := 20
const T_SMALL := 16

# ---- motion tokens (seconds)
const MOTION_FAST := 0.12
const MOTION := 0.22
const MOTION_SLOW := 0.4

static var _theme: Theme
static var _fonts: Dictionary = {}
static var high_contrast := false


static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"title":
			f = load("res://assets/fonts/CinzelDecorative-Bold.ttf")
		"heading":
			var v := FontVariation.new()
			v.base_font = load("res://assets/fonts/Cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
			f = v
		_:
			var v2 := FontVariation.new()
			v2.base_font = load("res://assets/fonts/Nunito.ttf")
			v2.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 750}
			f = v2
	_fonts[kind] = f
	return f


static func tex(path: String) -> Texture2D:
	var p := "res://assets/" + path if path.begins_with("ui2/") else "res://assets/sprites/" + path
	return load(p) if ResourceLoader.exists(p) else null


static func flat(bg: Color, border: Color = Color.TRANSPARENT, bw := 0, radius := RADIUS, shadow := 0, pad := SP_M) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, shadow * 0.4)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func panel_style() -> StyleBoxFlat:
	if high_contrast:
		return flat(Color(0, 0, 0, 0.97), Color.WHITE, 3, RADIUS, ELEV_SHADOW, SP_L)
	var s := flat(Color(BG, 0.94), BRONZE, 2, RADIUS, ELEV_SHADOW, SP_L)
	return s


static func reset_theme() -> void:
	_theme = null


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = T_BODY
	# Primary button = gold; "secondary" variation = dark with bronze rim.
	var gold := GOLD if not high_contrast else Color("#ffd75a")
	var normal := flat(gold, GOLD_DEEP, 0, RADIUS_S, 6, SP_M)
	normal.border_width_bottom = 4
	normal.content_margin_left = SP_L
	normal.content_margin_right = SP_L
	var hover := normal.duplicate()
	hover.bg_color = GOLD_HI
	var pressed := normal.duplicate()
	pressed.bg_color = GOLD.darkened(0.12)
	pressed.border_width_bottom = 1
	pressed.content_margin_top = SP_M + 3
	pressed.shadow_size = 2
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#6b6256")
	disabled.border_color = Color("#3a352e")
	var focus := flat(Color.TRANSPARENT, CREAM, 3, RADIUS_S + 2, 0, 0)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", focus)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color("#24160a"))
	t.set_color("font_pressed_color", "Button", Color("#1a1004"))
	t.set_color("font_disabled_color", "Button", Color("#2b2820"))
	t.set_font("font", "Button", font("heading"))
	t.set_font_size("font_size", "Button", T_H2 - 4)
	# secondary
	t.add_type("SecondaryButton")
	t.set_type_variation("SecondaryButton", "Button")
	var sn := flat(Color(SURFACE, 0.95), BRONZE_DIM if not high_contrast else Color.WHITE, 2, RADIUS_S, 4, SP_M)
	sn.content_margin_left = SP_L
	sn.content_margin_right = SP_L
	var sh := sn.duplicate()
	sh.bg_color = SURFACE_HI
	sh.border_color = BRONZE
	var sp := sn.duplicate()
	sp.bg_color = BG_DEEP
	sp.content_margin_top = SP_M + 2
	var ssel := sn.duplicate()
	ssel.border_color = GOLD
	ssel.bg_color = Color("#2a3a24")
	t.set_stylebox("normal", "SecondaryButton", sn)
	t.set_stylebox("hover", "SecondaryButton", sh)
	# a toggled (selected) secondary button reads as "selected": gold rim
	t.set_stylebox("pressed", "SecondaryButton", ssel)
	t.set_stylebox("hover_pressed", "SecondaryButton", ssel)
	t.set_stylebox("disabled", "SecondaryButton", sn)
	t.set_stylebox("focus", "SecondaryButton", focus)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, "SecondaryButton", CREAM)
	t.set_color("font_disabled_color", "SecondaryButton", Color("#6a7266"))
	t.set_font_size("font_size", "SecondaryButton", T_BODY)
	t.set_font("font", "SecondaryButton", font("heading"))
	# Panels
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	# Labels
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 4 if not high_contrast else 7)
	# Sliders
	var track := flat(Color("#2a3a30"), Color.TRANSPARENT, 0, 8, 0, 0)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	var fill := track.duplicate()
	fill.bg_color = GOLD
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(GOLD))
	t.set_icon("grabber_highlight", "HSlider", _knob(GOLD_HI))
	t.set_color("font_color", "CheckButton", CREAM)
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckButton", empty)
	t.set_stylebox("focus", "CheckButton", focus)
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	t.set_icon("checked_disabled", "CheckButton", _switch(true))
	t.set_icon("unchecked_disabled", "CheckButton", _switch(false))
	t.set_font_size("font_size", "CheckButton", T_BODY)
	# Scroll
	var sc := flat(Color(1, 1, 1, 0.06), Color.TRANSPARENT, 0, 6, 0, 0)
	t.set_stylebox("scroll", "VScrollBar", sc)
	var gr := flat(Color(GOLD, 0.8), Color.TRANSPARENT, 0, 6, 0, 0)
	gr.content_margin_left = 5
	gr.content_margin_right = 5
	t.set_stylebox("grabber", "VScrollBar", gr)
	t.set_stylebox("grabber_highlight", "VScrollBar", gr)
	t.set_stylebox("grabber_pressed", "VScrollBar", gr)
	# Tabs
	var tab_sel := flat(SURFACE_HI, GOLD, 0, RADIUS_S, 0, SP_M)
	tab_sel.border_width_bottom = 3
	var tab_un := flat(Color(SURFACE, 0.6), Color.TRANSPARENT, 0, RADIUS_S, 0, SP_M)
	t.set_stylebox("tab_selected", "TabBar", tab_sel)
	t.set_stylebox("tab_unselected", "TabBar", tab_un)
	t.set_stylebox("tab_hovered", "TabBar", tab_un)
	t.set_font("font", "TabBar", font("heading"))
	t.set_font_size("font_size", "TabBar", T_BODY)
	t.set_color("font_selected_color", "TabBar", GOLD_HI)
	t.set_color("font_unselected_color", "TabBar", MUTED)
	_theme = t
	return t


## Toggle switch drawn in code (72x40): gold track + knob right when on.
static func _switch(on: bool) -> ImageTexture:
	var w := 72
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := GOLD if on else Color("#2a3a30")
	var rim := GOLD_DEEP if on else BRONZE_DIM
	var r := h * 0.5 - 2.0
	var kx := w - h * 0.5 if on else h * 0.5
	for y in h:
		for x in w:
			var cx := clampf(x, h * 0.5, w - h * 0.5)
			var d := Vector2(x - cx, y - h * 0.5 + 0.5).length()
			var col := Color(0, 0, 0, 0)
			if d < r + 2.0:
				col = rim
			if d < r:
				col = track
			var kd := Vector2(x - kx + 0.5, y - h * 0.5 + 0.5).length()
			if kd < r - 3.0:
				col = CREAM if on else Color("#a9b8a0")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _knob(c: Color) -> ImageTexture:
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 30:
			var d := Vector2(x - 14.5, y - 14.5).length()
			if d < 14:
				img.set_pixel(x, y, c if d < 11 else c.darkened(0.45))
	return ImageTexture.create_from_image(img)


static func label(text: String, size: int = T_BODY, kind: String = "body", color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func _feedback(b: BaseButton) -> void:
	b.pressed.connect(func(): AudioManager.sfx("click"))
	b.button_down.connect(func():
		InputManager.vibrate(8)
		if not GameState.setting("reduced_motion"):
			b.pivot_offset = b.size * 0.5
			b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), MOTION_FAST))
	b.button_up.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, MOTION_FAST))


## Primary (gold) button. Min height 56 px (> 48 dp touch target at 1280x720 on phones).
static func button(text: String, min_w: int = 260, min_h: int = 60) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.focus_mode = Control.FOCUS_ALL
	_feedback(b)
	return b


static func secondary(text: String, min_w: int = 220, min_h: int = 56) -> Button:
	var b := button(text, min_w, min_h)
	b.theme_type_variation = "SecondaryButton"
	return b


static func icon_button(icon_name: String, size: int = 64) -> TextureButton:
	var b := TextureButton.new()
	var t := tex("ui2/act_%s.png" % icon_name)
	if t == null:
		t = tex("ui/icon_%s.png" % icon_name)
	b.texture_normal = t
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_ALL
	_feedback(b)
	return b


static func panel() -> PanelContainer:
	return PanelContainer.new()


static func chip(text: String, color: Color = GOLD) -> PanelContainer:
	var p := PanelContainer.new()
	var s := flat(Color(BG_DEEP, 0.85), color, 2, 20, 6, SP_S)
	s.content_margin_left = SP_M
	s.content_margin_right = SP_M
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, T_SMALL, "heading", color))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Full-screen dim layer used behind modal panels.
static func dim(alpha: float = 0.65) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.03, 0.025, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


static func safe_margins(root: Control) -> Dictionary:
	## Safe-area insets (canvas units) for cutouts / gesture bars, in either landscape.
	var vp_size := root.get_viewport_rect().size
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	if not OS.has_feature("mobile") or screen.x <= 0 or safe.size.x <= 0:
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var sx := vp_size.x / float(screen.x)
	var sy := vp_size.y / float(screen.y)
	return {
		"top": safe.position.y * sy,
		"bottom": maxf(0.0, (screen.y - safe.end.y) * sy),
		"left": safe.position.x * sx,
		"right": maxf(0.0, (screen.x - safe.end.x) * sx),
	}


static func stars_text(n: int, total: int = 3) -> String:
	var s := ""
	for i in total:
		s += "★" if i < n else "☆"
	return s


static func icon(path: String, size: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size, size)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Slide+fade entrance shared by every screen (respects reduced motion).
static func enter(c: Control, from := Vector2(0, 18), delay := 0.0) -> void:
	if GameState.setting("reduced_motion"):
		return
	c.modulate.a = 0.0
	if c.get_parent() is Container:
		# containers own their children's positions: fade only
		c.create_tween().tween_property(c, "modulate:a", 1.0, MOTION).set_delay(delay)
		return
	var to := c.position
	c.position = to + from
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, MOTION).set_delay(delay)
	tw.tween_property(c, "position", to, MOTION_SLOW).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
