class_name PauseMenu
extends Control
## Landscape pause panel: actions on the left, level status + quick audio on
## the right. Emits `action` and frees itself.

signal action(what: String)

var level: Dictionary = {}
var sim: GridSim
var _panel: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UIKit.theme()
	add_child(UIKit.dim(0.7))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG, 0.96), UIKit.BRONZE, 2, UIKit.RADIUS, UIKit.ELEV_SHADOW, UIKit.SP_L)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	_panel.add_child(cols)
	# left: actions
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var t := UIKit.label("Paused", 44, "title", UIKit.GOLD)
	left.add_child(t)
	for item in [["Resume", "resume"], ["Restart Level", "restart"], ["Settings", "settings"], ["World Map", "levels"], ["Main Menu", "menu"]]:
		var what: String = item[1]
		var b := UIKit.button(item[0], 300, 58) if what == "resume" else UIKit.secondary(item[0], 300, 54)
		b.pressed.connect(func(): close(what))
		left.add_child(b)
		if what == "resume":
			b.call_deferred("grab_focus")
	var sep := ColorRect.new()
	sep.color = Color(UIKit.BRONZE, 0.35)
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)
	# right: status + audio
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(380, 0)
	cols.add_child(right)
	right.add_child(UIKit.label(String(level.get("subtitle", "")).to_upper(), 16, "heading", UIKit.MUTED))
	right.add_child(UIKit.label(String(level.get("name", "")), 28, "heading", UIKit.CREAM))
	if sim:
		right.add_child(_stat("ui/hud_diamond.png", "Diamonds", "%d / %d" % [sim.diamonds, sim.quota]))
		right.add_child(_stat("ui/hud_red.png", "Red gems", "%d / %d" % [sim.reds, sim.total_reds]))
		right.add_child(_stat("ui2/heart.png", "Lives", str(GameState.lives())))
	if GameState.setting("show_hints") and level.has("hint"):
		var h := UIKit.label(String(level.hint), 16, "body", UIKit.MUTED)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.custom_minimum_size = Vector2(380, 0)
		right.add_child(h)
	right.add_child(_slider("Music", "music_volume"))
	right.add_child(_slider("Sound", "sfx_volume"))
	if not GameState.setting("reduced_motion"):
		_panel.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_panel, "modulate:a", 1.0, 0.18)


func _stat(icon: String, text: String, value: String) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.add_child(UIKit.icon(icon, 28))
	var l := UIKit.label(text, 19, "body", UIKit.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	hb.add_child(UIKit.label(value, 21, "heading"))
	return hb


func _slider(text: String, key: String) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := UIKit.label(text, 19)
	l.custom_minimum_size = Vector2(80, 0)
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = GameState.setting(key)
	s.custom_minimum_size = Vector2(260, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v): GameState.set_setting(key, v))
	hb.add_child(s)
	return hb


func close(what: String) -> void:
	action.emit(what)
	queue_free()
