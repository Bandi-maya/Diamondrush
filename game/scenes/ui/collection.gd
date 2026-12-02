extends ScreenBase
## Collection: relics recovered from rare and secret chests, plus treasure stats.

func _ready() -> void:
	build_frame("Collection")
	var cat := Relics.catalog()
	header_right.add_child(UIKit.chip("%d / %d relics" % [GameState.total_relics(), cat.size()], UIKit.GOLD_HI))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", UIKit.SP_M)
	content.add_child(stats)
	var st: Dictionary = GameState.data.stats
	for s in [["ui/hud_diamond.png", "Diamonds", str(int(st.get("gems", 0)))], ["ui/hud_red.png", "Red gems", str(GameState.total_reds_found())],
			["ui2/heart.png", "Chests opened", str(int(st.get("chests", 0)))], ["ui/star_full.png", "Stars", str(GameState.total_stars())]]:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		p.add_child(hb)
		hb.add_child(UIKit.icon(s[0], 40))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -2)
		vb.add_child(UIKit.label(s[2], 26, "heading", UIKit.CREAM))
		vb.add_child(UIKit.label(s[1], 15, "body", UIKit.MUTED))
		hb.add_child(vb)
		stats.add_child(p)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", UIKit.SP_M)
	grid.add_theme_constant_override("v_separation", UIKit.SP_M)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(grid)
	for r in cat:
		var have: bool = GameState.data.collection.relics.has(r.level_id)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, 120)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		p.add_child(hb)
		var ic := UIKit.icon(r.icon, 84)
		if not have:
			ic.modulate = Color(0.08, 0.1, 0.09, 0.9)
		hb.add_child(ic)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		var lv := LevelData.load_level(r.level_id)
		vb.add_child(UIKit.label(String(r.name) if have else "Undiscovered relic", 19, "heading", UIKit.GOLD_HI if have else UIKit.MUTED))
		var d := UIKit.label(String(r.desc) if have else "Hidden in a %s chest in %s." % [r.tier, lv.get("name", "")], 15, "body", UIKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(200, 0)
		vb.add_child(d)
		vb.add_child(UIKit.label(String(r.tier).to_upper() + " CHEST", 13, "heading", UIKit.RED if r.tier == "rare" else Color("#5affc8")))
		grid.add_child(p)
