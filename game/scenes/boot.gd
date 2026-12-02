extends Control
## Boot / splash. First launch: a short skippable story intro (3 cards, ~7 s);
## later launches: a 1-second title card (tap skips). Then the lobby.
## Command line `-- --autoplay=<level_id>` jumps straight into a solution replay
## (used for recordings); `--screens` runs the screenshot tour.

const STORY := [
	["The jungle swallowed the old temples a thousand years ago.", "jungle"],
	["Cartographer Mira Vale has their map - and a very good rope.", "castle"],
	["Gems, relics, boulders and traps. Mind your step.", "frost"],
]

static var _tour_started := false
var _done := false
var _cards: Control
var _title: Label


func _ready() -> void:
	get_tree().root.theme = UIKit.theme()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autoplay="):
			SceneRouter.go("game", {"level_id": a.split("=")[1], "autoplay": true})
			return
		if a == "--screens" and not _tour_started:
			_tour_started = true
			var tour = load("res://tools/screenshot_tour.gd").new()
			get_tree().root.add_child.call_deferred(tour)
			return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := TextureRect.new()
	bg.texture = UIKit.tex("ui2/lobby_bg.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.025, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vb)
	_title = UIKit.label("RUINBOUND", 84, "title", UIKit.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 12)
	_title.add_theme_color_override("font_outline_color", Color("#2a1806"))
	vb.add_child(_title)
	var sub := UIKit.label("TEMPLE OF GEMS", 26, "heading", UIKit.CREAM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_cards = VBoxContainer.new()
	_cards.custom_minimum_size = Vector2(0, 90)
	vb.add_child(_cards)
	var skip := UIKit.chip("Tap to skip", UIKit.MUTED)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.anchor_top = 1.0
	skip.anchor_bottom = 1.0
	skip.offset_left = -170
	skip.offset_top = -64
	skip.offset_right = -28
	skip.offset_bottom = -28
	add_child(skip)
	AudioManager.play_music("menu")
	vb.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(vb, "modulate:a", 1.0, 0.5)
	if GameState.flag("intro_seen"):
		tw.tween_interval(0.7)
		tw.tween_callback(_finish)
	else:
		for i in STORY.size():
			var line: String = STORY[i][0]
			tw.tween_callback(func(): _show_line(line))
			tw.tween_interval(2.3)
		tw.tween_callback(_finish)


func _show_line(text: String) -> void:
	for c in _cards.get_children():
		c.queue_free()
	var l := UIKit.label(text, 24, "body", UIKit.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_cards.add_child(l)
	create_tween().tween_property(l, "modulate:a", 1.0, 0.4)


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_finish()


func on_back() -> bool:
	_finish()
	return true


func _finish() -> void:
	if _done:
		return
	_done = true
	if not GameState.flag("intro_seen"):
		GameState.set_flag("intro_seen", true)
	SceneRouter.go("menu")
