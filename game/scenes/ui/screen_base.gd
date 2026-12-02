class_name ScreenBase
extends Control
## Common landscape menu frame: illustrated backdrop + vignette, a header bar
## (back button, title, optional right-hand widgets), and a safe-area aware
## content area. Subclasses fill `content` (and optionally `header_right`).

var content: VBoxContainer
var header_right: HBoxContainer
var scroll: ScrollContainer
var _margin: MarginContainer
var _bg: TextureRect
var _back_target := "menu"


func build_frame(title: String, with_back := true, backdrop := "ui2/lobby_bg.jpg", scrolling := true) -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.texture = UIKit.tex(backdrop)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.035, 0.25 if title == "" else 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", UIKit.SP_M)
	_margin.add_child(outer)
	if title != "":
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", UIKit.SP_M)
		if with_back:
			var b := UIKit.icon_button("back", 60)
			b.pressed.connect(on_back)
			b.tooltip_text = "Back"
			head.add_child(b)
		var tl := UIKit.label(title, UIKit.T_H1 + 4, "title", UIKit.GOLD)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.add_child(tl)
		header_right = HBoxContainer.new()
		header_right.add_theme_constant_override("separation", UIKit.SP_S)
		header_right.alignment = BoxContainer.ALIGNMENT_END
		head.add_child(header_right)
		outer.add_child(head)
		var rule := ColorRect.new()
		rule.color = Color(UIKit.BRONZE, 0.4)
		rule.custom_minimum_size = Vector2(0, 2)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outer.add_child(rule)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", UIKit.SP_M)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scrolling:
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer.add_child(scroll)
		scroll.add_child(content)
	else:
		outer.add_child(content)
	resized.connect(_apply_safe)
	_apply_safe()


func _apply_safe() -> void:
	var s := UIKit.safe_margins(self)
	_margin.add_theme_constant_override("margin_left", int(36 + s.left))
	_margin.add_theme_constant_override("margin_right", int(36 + s.right))
	_margin.add_theme_constant_override("margin_top", int(20 + s.top))
	_margin.add_theme_constant_override("margin_bottom", int(18 + s.bottom))


func on_back() -> bool:
	AudioManager.sfx("back")
	SceneRouter.go(_back_target)
	return true


func card(parent: Control = null) -> VBoxContainer:
	var p := UIKit.panel()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent else content).add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	return vb


func para(parent: Control, text: String, size: int = UIKit.T_BODY, color: Color = UIKit.CREAM) -> Label:
	var l := UIKit.label(text, size, "body", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(200, 0)
	parent.add_child(l)
	return l
