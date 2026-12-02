extends Control
## Landscape lobby: 3D Mira on her pedestal (right), primary PLAY + menu grid
## (left), progress chips (top). Android Back asks for exit confirmation.

var _stage: MiraStage
var _confirm: Control
var _first: Button


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = UIKit.tex("ui2/lobby_bg.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.04, 0.03, 0.88))
	g.set_color(1, Color(0.02, 0.04, 0.03, 0.0))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	grad.anchor_bottom = 1.0
	grad.anchor_right = 0.62
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad)
	# 3D hero
	_stage = MiraStage.new()
	_stage.anchor_left = 0.46
	_stage.anchor_right = 1.0
	_stage.anchor_top = 0.08
	_stage.anchor_bottom = 1.0
	add_child(_stage)
	var name_chip := UIKit.chip("MIRA VALE  ·  " + String(MiraModel.OUTFITS.get(GameState.setting("outfit"), {}).get("name", "Expedition")).to_upper(), UIKit.GOLD_HI)
	name_chip.anchor_left = 0.73
	name_chip.anchor_right = 0.73
	name_chip.anchor_top = 0.92
	name_chip.anchor_bottom = 0.92
	name_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	name_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(name_chip)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UIKit.safe_margins(self)
	m.add_theme_constant_override("margin_left", int(44 + s.left))
	m.add_theme_constant_override("margin_right", int(32 + s.right))
	m.add_theme_constant_override("margin_top", int(24 + s.top))
	m.add_theme_constant_override("margin_bottom", int(22 + s.bottom))
	add_child(m)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", UIKit.SP_M)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(root)
	# --- top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UIKit.SP_S)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -6)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UIKit.label("RUINBOUND", 56, "title", UIKit.GOLD)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color("#2a1806"))
	logo.add_child(t)
	logo.add_child(UIKit.label("TEMPLE OF GEMS", 20, "heading", UIKit.CREAM))
	top.add_child(logo)
	top.add_child(_stat_chip("ui2/heart.png", str(GameState.lives())))
	var max_stars := LevelData.all_ids().size() * 3
	top.add_child(_stat_chip("ui/star_full.png", "%d/%d" % [GameState.total_stars(), max_stars]))
	top.add_child(_stat_chip("ui2/relic_0.png", "%d/%d" % [GameState.total_relics(), Relics.catalog().size()]))
	var gear := UIKit.icon_button("gear", 56)
	gear.tooltip_text = "Settings"
	gear.pressed.connect(func(): SceneRouter.go("settings"))
	top.add_child(gear)
	# --- left column
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(spacer)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UIKit.SP_M)
	col.custom_minimum_size = Vector2(520, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	root.add_child(col)
	var resume_id: String = GameState.data.resume.get("level_id", "")
	if resume_id != "" and LevelData.is_playable(resume_id) and GameState.is_unlocked(resume_id):
		var lv := LevelData.load_level(resume_id)
		var cb := UIKit.secondary("Continue  ·  " + String(lv.get("name", "")), 520, 58)
		cb.pressed.connect(func(): SceneRouter.go("game", {"level_id": resume_id, "resume": true}))
		col.add_child(cb)
		_first = cb
	var next_id := _next_level()
	var play := UIKit.button("PLAY", 520, 84)
	play.add_theme_font_size_override("font_size", 34)
	play.pressed.connect(func(): SceneRouter.go("game", {"level_id": next_id}))
	col.add_child(play)
	if _first == null:
		_first = play
	var nl := LevelData.load_level(next_id)
	var sub := UIKit.label("%s  ·  %s" % [String(nl.get("subtitle", "")), String(nl.get("name", ""))], 17, "heading", UIKit.MUTED)
	col.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", UIKit.SP_S)
	grid.add_theme_constant_override("v_separation", UIKit.SP_S)
	col.add_child(grid)
	for item in [["World Map", "levels"], ["Character", "character"], ["Collection", "collection"],
			["Achievements", "achievements"], ["Records", "scores"], ["How to Play", "howto"]]:
		var key: String = item[1]
		var b := UIKit.secondary(item[0], 168, 54)
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func(): SceneRouter.go(key))
		grid.add_child(b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UIKit.SP_M)
	col.add_child(foot)
	var cr := UIKit.secondary("Credits", 120, 44)
	cr.add_theme_font_size_override("font_size", 15)
	cr.pressed.connect(func(): SceneRouter.go("credits"))
	foot.add_child(cr)
	var ver := UIKit.label("v%s  ·  fully offline  ·  no ads" % ProjectSettings.get_setting("application/config/version"), 15, "body", UIKit.MUTED)
	ver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(ver)
	if SaveManager.last_load_status == "backup":
		var w := UIKit.label("Your save was damaged and has been restored from backup.", 16, "body", UIKit.GOLD)
		col.add_child(w)
		SaveManager.last_load_status = "ok"
	AudioManager.play_music("menu")
	AudioManager.play_ambient("")
	_first.call_deferred("grab_focus")
	UIKit.enter(col, Vector2(-30, 0))


func _stat_chip(icon: String, text: String) -> Control:
	var p := PanelContainer.new()
	var sb := UIKit.flat(Color(UIKit.BG_DEEP, 0.75), Color(UIKit.BRONZE, 0.6), 1, 22, 0, 6)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	hb.add_child(UIKit.icon(icon, 30))
	hb.add_child(UIKit.label(text, 20, "heading"))
	return p


## First unlocked, playable, not yet completed level; else the last playable one.
func _next_level() -> String:
	var ids := LevelData.all_ids()
	for id in ids:
		if GameState.is_unlocked(id) and not GameState.is_completed(id):
			return id
	var last: String = ids[0]
	for id in ids:
		if GameState.is_unlocked(id):
			last = id
	return last


func on_back() -> bool:
	if is_instance_valid(_confirm):
		_confirm.queue_free()
		return true
	_confirm = ConfirmDialog.make("Leave the ruins?", "Your progress is saved. Quit Ruinbound?", "Quit", "Stay",
		func(): get_tree().quit(), func(): pass)
	add_child(_confirm)
	return true
