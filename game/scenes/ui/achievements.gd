extends ScreenBase
## Achievements: every badge with its condition, unlocked ones highlighted.

func _ready() -> void:
	build_frame("Achievements")
	var got: Dictionary = GameState.data.achievements
	header_right.add_child(UIKit.chip("%d / %d unlocked" % [got.size(), GameState.ACHIEVEMENTS.size()], UIKit.GOLD_HI))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UIKit.SP_M)
	grid.add_theme_constant_override("v_separation", UIKit.SP_S)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(grid)
	for id in GameState.ACHIEVEMENTS:
		var parts: PackedStringArray = String(GameState.ACHIEVEMENTS[id]).split(":", true, 1)
		var have := got.has(id)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := UIKit.flat(Color(UIKit.SURFACE, 0.92) if have else Color(UIKit.BG_DEEP, 0.8), UIKit.GOLD if have else Color(UIKit.BRONZE_DIM, 0.6), 2, UIKit.RADIUS_S, 0, 12)
		p.add_theme_stylebox_override("panel", sb)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		p.add_child(hb)
		var ic := UIKit.icon("ui/star_full.png" if have else "ui/star_empty.png", 44)
		hb.add_child(ic)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		vb.add_child(UIKit.label(parts[0], 20, "heading", UIKit.GOLD_HI if have else UIKit.CREAM))
		var d := UIKit.label(parts[1].strip_edges() if parts.size() > 1 else "", 15, "body", UIKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(200, 0)
		vb.add_child(d)
		grid.add_child(p)
