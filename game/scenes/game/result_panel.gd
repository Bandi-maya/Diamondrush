class_name ResultPanel
extends Control
## Level-complete and game-over screens (landscape): a wide two-column card,
## left = verdict / stars, right = score breakdown, actions along the bottom.

signal action(what: String)

var _panel: PanelContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _buttons: HBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UIKit.dim(0.72))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG, 0.96), UIKit.BRONZE, 2, UIKit.RADIUS, UIKit.ELEV_SHADOW, UIKit.SP_L)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UIKit.SP_L)
	_panel.add_child(vb)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	vb.add_child(cols)
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 8)
	_left.custom_minimum_size = Vector2(360, 0)
	_left.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_child(_left)
	var sep := ColorRect.new()
	sep.color = Color(UIKit.BRONZE, 0.35)
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 6)
	_right.custom_minimum_size = Vector2(380, 0)
	_right.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_child(_right)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", UIKit.SP_M)
	vb.add_child(_buttons)


func _ready() -> void:
	modulate.a = 0.0
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)


func _center_label(parent: Control, text: String, size: int, kind: String, color: Color) -> Label:
	var l := UIKit.label(text, size, kind, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	parent.add_child(l)
	return l


func _line(left: String, right: String, color: Color = UIKit.CREAM, big := false) -> void:
	var hb := HBoxContainer.new()
	var a := UIKit.label(left, 22 if big else 19, "heading" if big else "body", UIKit.GOLD if big else UIKit.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(a)
	hb.add_child(UIKit.label(right, 30 if big else 21, "heading", color))
	_right.add_child(hb)


func _button(text: String, what: String, primary := false) -> void:
	var b := UIKit.button(text, 220, 60) if primary else UIKit.secondary(text, 200, 60)
	b.pressed.connect(func():
		action.emit(what)
		queue_free())
	_buttons.add_child(b)
	if primary:
		b.call_deferred("grab_focus")


func _stars(n: int) -> void:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	for i in 3:
		var tr := TextureRect.new()
		tr.texture = UIKit.tex("ui/star_full.png" if i < n else "ui/star_empty.png")
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(84, 84)
		tr.pivot_offset = Vector2(42, 42)
		hb.add_child(tr)
		if i < n and not GameState.setting("reduced_motion"):
			tr.scale = Vector2.ZERO
			var tw := tr.create_tween()
			tw.tween_interval(0.35 + i * 0.25)
			tw.tween_property(tr, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
			tw.tween_callback(func(): AudioManager.sfx("diamond", -4.0))
	_left.add_child(hb)


func setup_win(level: Dictionary, sc: Dictionary, stars: int, secs: float, new_best: bool, unlocked: String, sim: GridSim) -> void:
	_center_label(_left, "LEVEL COMPLETE", 18, "heading", UIKit.MUTED)
	_center_label(_left, "Gate Reached!", 44, "title", UIKit.GOLD)
	_center_label(_left, level.get("name", ""), 22, "heading", UIKit.CREAM)
	_stars(stars)
	if new_best:
		_center_label(_left, "New best score!", 20, "heading", UIKit.PURPLE)
	if sim.relics > 0:
		var r: Dictionary = Relics.for_level(level.id)
		if not r.is_empty():
			_center_label(_left, "Relic: " + String(r.name), 18, "heading", UIKit.GOLD_HI)
	_line("Diamonds  %d" % sim.diamonds, "+%d" % (sim.diamonds * 100))
	_line("Red gems  %d/%d" % [sim.reds, sim.total_reds], "+%d" % (sim.reds * 500), UIKit.RED if sim.reds > 0 else UIKit.CREAM)
	_line("Time  %d:%02d" % [int(secs) / 60, int(secs) % 60], "+%d" % sc.time)
	_line("No lives lost", "+%d" % sc.flawless)
	_line("Gate bonus", "+%d" % sc.clear)
	_line("SCORE", str(sc.total), UIKit.GOLD_HI, true)
	_button("World Map", "levels")
	_button("Replay", "retry", unlocked == "" or not LevelData.is_playable(unlocked))
	if unlocked != "" and LevelData.is_playable(unlocked):
		_button("Next Level", "next", true)


func setup_game_over(level: Dictionary) -> void:
	_center_label(_left, "OUT OF LIVES", 18, "heading", UIKit.MUTED)
	_center_label(_left, "Game Over", 48, "title", UIKit.RED)
	_center_label(_left, level.get("name", ""), 22, "heading", UIKit.CREAM)
	_center_label(_right, "The temple keeps its secrets... for now.", 22, "body", UIKit.MUTED)
	_center_label(_right, "Trying again restores %d lives." % GameState.START_LIVES, 20, "body", UIKit.CREAM)
	_button("Main Menu", "menu")
	_button("World Map", "levels")
	_button("Try Again", "retry", true)
