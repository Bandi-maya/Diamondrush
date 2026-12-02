extends ScreenBase
## World map (landscape): world tabs in the header, a winding expedition path of
## level medallions on a themed map, and a stage-info panel for the selected
## level. Unverified designs appear as locked "coming soon" nodes.

var _world: Dictionary
var _map: Control
var _info: VBoxContainer
var _tabs: Array = []
var _selected := ""
var _nodes: Dictionary = {}   # level id -> TextureButton


func _ready() -> void:
	build_frame("World Map", true, "ui2/lobby_bg.jpg", false)
	var wid := int(SceneRouter.params.get("world", -1))
	if wid < 0:
		wid = int(LevelData.world_of(_default_level()).get("id", 1))
	for wd in LevelData.worlds():
		var p := GameState.world_progress(wd)
		var unlocked: bool = wd.levels.size() > 0 and GameState.is_unlocked(wd.levels[0])
		var b := UIKit.secondary("%s  %d/%d" % [wd.name, p.done, p.total] if unlocked else wd.name, 0, 50)
		b.add_theme_font_size_override("font_size", 16)
		b.toggle_mode = true
		b.disabled = not unlocked
		if not unlocked:
			b.icon = UIKit.tex("ui/lock.png")
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 22)
		var w: Dictionary = wd
		b.pressed.connect(func(): _show_world(w))
		header_right.add_child(b)
		_tabs.append([b, wd])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UIKit.SP_L)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.resized.connect(_place_nodes)
	row.add_child(_map)
	var ip := PanelContainer.new()
	ip.custom_minimum_size = Vector2(380, 0)
	row.add_child(ip)
	var isc := ScrollContainer.new()
	isc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ip.add_child(isc)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 8)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	isc.add_child(_info)
	var wd0 := LevelData.world_by_id(wid)
	if wd0.is_empty():
		wd0 = LevelData.worlds()[0]
	_show_world(wd0)
	AudioManager.play_music("menu")


func _default_level() -> String:
	var ids := LevelData.all_ids()
	for id in ids:
		if GameState.is_unlocked(id) and not GameState.is_completed(id):
			return id
	return ids[0]


func _show_world(wd: Dictionary) -> void:
	_world = wd
	for t in _tabs:
		t[0].set_pressed_no_signal(t[1].id == wd.id)
	for c in _map.get_children():
		c.queue_free()
	_nodes.clear()
	var tex: Texture2D = load("res://assets/tex3d/%s/floor_0.png" % wd.theme)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.55, 1)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	_map.add_child(bg)
	var head := VBoxContainer.new()
	head.position = Vector2(22, 14)
	head.add_theme_constant_override("separation", 0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(UIKit.label(String(wd.get("region", "")).to_upper(), 15, "heading", Color(wd.get("accent", "#e2b04a"))))
	head.add_child(UIKit.label(String(wd.name), 30, "title", UIKit.CREAM))
	_map.add_child(head)
	var all: Array = _all_ids(wd)
	for id in all:
		var playable := LevelData.is_playable(id)
		var unlocked := playable and GameState.is_unlocked(id)
		var done := GameState.is_completed(id)
		var b := TextureButton.new()
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(84, 84)
		b.size = Vector2(84, 84)
		b.texture_normal = UIKit.tex("ui/medallion_done.png" if done else ("ui/medallion_open.png" if unlocked else "ui/medallion_locked.png"))
		b.focus_mode = Control.FOCUS_ALL
		var num := UIKit.label(_short(id), 24, "heading", UIKit.CREAM if unlocked else UIKit.MUTED)
		num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if unlocked or done:
			b.add_child(num)
		var cap := UIKit.label(UIKit.stars_text(int(GameState.level_record(id).get("stars", 0))) if done else ("SOON" if not playable else ""), 16, "heading", UIKit.GOLD_HI if done else UIKit.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.position = Vector2(-18, 82)
		cap.size = Vector2(120, 22)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cap)
		var lid: String = id
		b.pressed.connect(func(): _select(lid))
		b.focus_entered.connect(func(): _select(lid, false))
		_map.add_child(b)
		_nodes[id] = b
	_place_nodes()
	var pick: String = _default_level() if wd.levels.has(_default_level()) else (wd.levels[0] if wd.levels.size() > 0 else all[0])
	_select(pick, false)


func _all_ids(wd: Dictionary) -> Array:
	var all: Array = wd.get("levels", []).duplicate()
	all.append_array(LevelData.coming_soon(wd))
	all.sort()
	return all


func _short(id: String) -> String:
	var n := int(id.get_slice("_", 1))
	return "T" if n == 0 else str(n)


func _place_nodes() -> void:
	if _world.is_empty():
		return
	var all: Array = _all_ids(_world)
	var n := all.size()
	var s := _map.size
	if s.x < 10:
		return
	# serpentine path: two rows when many levels, gentle wave otherwise
	var per_row := n if n <= 6 else int(ceil(n / 2.0))
	var rows := int(ceil(float(n) / per_row))
	var top := 110.0
	var usable_h := s.y - top - 40.0
	for i in n:
		var r := i / per_row
		var k := i % per_row
		if r % 2 == 1:
			k = per_row - 1 - k
		var fx := (k + 0.5) / per_row
		var x := 30.0 + fx * (s.x - 60.0)
		var y := top + (r + 0.5) / rows * usable_h + sin(fx * PI * 2.0 + r) * minf(40.0, usable_h * 0.1)
		var b: Control = _nodes[all[i]]
		b.position = Vector2(x, y) - b.size * 0.5
	_map.queue_redraw()


func _draw_map() -> void:
	var all: Array = _all_ids(_world)
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0.03, 0.05, 0.04, 0.35)
	shade.border_color = Color(UIKit.BRONZE, 0.7)
	shade.set_border_width_all(2)
	shade.set_corner_radius_all(UIKit.RADIUS)
	_map.draw_style_box(shade, Rect2(Vector2.ZERO, _map.size))
	for i in all.size() - 1:
		var a: Control = _nodes.get(all[i])
		var b: Control = _nodes.get(all[i + 1])
		if a == null or b == null:
			continue
		var pa := a.position + a.size * 0.5
		var pb := b.position + b.size * 0.5
		var lit := GameState.is_completed(all[i])
		var col := Color(UIKit.GOLD, 0.9) if lit else Color(UIKit.CREAM, 0.35)
		var dist := pa.distance_to(pb)
		var steps := int(dist / 16.0)
		for k in steps:
			if k % 2 == 0:
				var f0 := float(k) / steps
				var f1 := float(k + 1) / steps
				_map.draw_line(pa.lerp(pb, f0), pa.lerp(pb, f1), col, 5.0, true)


func _select(id: String, play_sfx := true) -> void:
	if play_sfx and id == _selected and LevelData.is_playable(id) and GameState.is_unlocked(id):
		SceneRouter.go("game", {"level_id": id})
		return
	_selected = id
	for k in _nodes:
		var b: Control = _nodes[k]
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(1.18, 1.18) if k == id else Vector2.ONE
	for c in _info.get_children():
		c.queue_free()
	var lv := LevelData.load_level(id)
	var playable := LevelData.is_playable(id)
	var unlocked := playable and GameState.is_unlocked(id)
	var rec := GameState.level_record(id)
	_info.add_child(UIKit.label(String(lv.get("subtitle", "")).to_upper(), 15, "heading", UIKit.MUTED))
	var nm := UIKit.label(String(lv.get("name", "")), 30, "heading", UIKit.GOLD)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(nm)
	if not playable:
		para(_info, "This chamber is still being charted. Coming soon.", 19, UIKit.MUTED)
		return
	_info.add_child(_kv("Diamonds needed", str(int(lv.get("quota", 0)))))
	var reds := 0
	var chest := ""
	for row in lv.map:
		reds += String(row).count("r")
		if String(row).contains("G"):
			chest = "Secret chest"
		elif String(row).contains("H") and chest == "":
			chest = "Rare chest"
	_info.add_child(_kv("Red gems", "%d / %d" % [int(rec.get("reds", 0)), reds] if reds > 0 else "none"))
	if chest != "":
		var rel := Relics.for_level(id)
		var have: bool = GameState.data.collection.relics.has(id)
		_info.add_child(_kv(chest, String(rel.get("name", "Relic")) if have else "relic hidden"))
	if rec.get("completed", false):
		_info.add_child(_kv("Best score", str(int(rec.get("best_score", 0)))))
		var bt := float(rec.get("best_time", 0.0))
		_info.add_child(_kv("Best time", "%d:%02d" % [int(bt) / 60, int(bt) % 60]))
		_info.add_child(_kv("Stars", UIKit.stars_text(int(rec.get("stars", 0)))))
	if GameState.setting("show_hints") and lv.has("hint") and unlocked:
		para(_info, String(lv.hint), 16, UIKit.MUTED)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	_info.add_child(sp)
	if unlocked:
		var pb := UIKit.button("PLAY", 340, 64)
		pb.pressed.connect(func(): SceneRouter.go("game", {"level_id": id}))
		_info.add_child(pb)
		var resume_id: String = GameState.data.resume.get("level_id", "")
		if resume_id == id:
			var cb := UIKit.secondary("Continue from checkpoint", 340, 52)
			cb.pressed.connect(func(): SceneRouter.go("game", {"level_id": id, "resume": true}))
			_info.add_child(cb)
	else:
		para(_info, "Finish the previous level to unlock.", 17, UIKit.MUTED)


func _kv(k: String, v: String) -> Control:
	var hb := HBoxContainer.new()
	var a := UIKit.label(k, 17, "body", UIKit.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(a)
	hb.add_child(UIKit.label(v, 18, "heading", UIKit.CREAM))
	return hb
