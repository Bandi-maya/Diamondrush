class_name ConfirmDialog
extends Control
## Small modal confirmation (exit, reset progress, reset HUD...).

var _on_yes: Callable
var _on_no: Callable


static func make(title: String, body: String, yes: String, no: String, on_yes: Callable, on_no: Callable) -> ConfirmDialog:
	var d := ConfirmDialog.new()
	d._on_yes = on_yes
	d._on_no = on_no
	d.theme = UIKit.theme()
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	d.add_child(UIKit.dim(0.7))
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.add_child(c)
	var p := PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG, 0.97), UIKit.BRONZE, 2, UIKit.RADIUS, UIKit.ELEV_SHADOW, UIKit.SP_L)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	p.add_theme_stylebox_override("panel", sb)
	c.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UIKit.SP_M)
	p.add_child(vb)
	var t := UIKit.label(title, 34, "title", UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var b := UIKit.label(body, 20, "body", UIKit.CREAM)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(460, 0)
	vb.add_child(b)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", UIKit.SP_M)
	vb.add_child(hb)
	var nb := UIKit.secondary(no, 200, 58)
	nb.pressed.connect(func():
		d.queue_free()
		d._on_no.call())
	hb.add_child(nb)
	var yb := UIKit.button(yes, 200, 58)
	yb.pressed.connect(func():
		d.queue_free()
		d._on_yes.call())
	hb.add_child(yb)
	nb.call_deferred("grab_focus")
	return d
