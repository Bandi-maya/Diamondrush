extends ScreenBase
## Records: per-level best score/time/stars and achievements.


func _ready() -> void:
	build_frame("Records")
	for wd in LevelData.worlds():
		var c := card()
		c.add_child(UIKit.label(wd.name, 36, "heading", UIKit.GOLD))
		for id in wd.levels:
			var lv := LevelData.load_level(id)
			var rec := GameState.level_record(id)
			var hb := HBoxContainer.new()
			var nm := UIKit.label(lv.get("name", id), 25, "body", UIKit.CREAM if rec.get("completed", false) else UIKit.MUTED)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.clip_text = true
			hb.add_child(nm)
			if rec.get("completed", false):
				var t: float = rec.get("best_time", 0.0)
				hb.add_child(UIKit.label("%d:%02d" % [int(t) / 60, int(t) % 60], 25, "body", UIKit.MUTED))
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(18, 0)
				hb.add_child(sp)
				for i in 3:
					var s := TextureRect.new()
					s.texture = UIKit.tex("ui/star_full.png" if i < int(rec.get("stars", 0)) else "ui/star_empty.png")
					s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					s.custom_minimum_size = Vector2(28, 28)
					s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					hb.add_child(s)
				var sc := UIKit.label(str(rec.get("best_score", 0)), 26, "heading", UIKit.GOLD)
				sc.custom_minimum_size = Vector2(110, 0)
				sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				hb.add_child(sc)
			else:
				hb.add_child(UIKit.label("-", 25, "body", UIKit.MUTED))
			c.add_child(hb)
	var a := card()
	a.add_child(UIKit.label("Achievements", 36, "heading", UIKit.GOLD))
	for id in GameState.ACHIEVEMENTS:
		var parts: PackedStringArray = GameState.ACHIEVEMENTS[id].split(": ")
		var got: bool = GameState.data.achievements.has(id)
		var vb := VBoxContainer.new()
		vb.add_child(UIKit.label(parts[0], 28, "heading", UIKit.GOLD if got else UIKit.MUTED))
		para(vb, parts[1], 23, UIKit.CREAM if got else UIKit.MUTED)
		a.add_child(vb)
	var st := card()
	st.add_child(UIKit.label("Statistics", 36, "heading", UIKit.GOLD))
	var s: Dictionary = GameState.data.stats
	para(st, "Diamonds collected: %d\nCreatures crushed: %d\nLives lost: %d\nTotal stars: %d" % [int(s.get("gems", 0)), int(s.get("enemies_crushed", 0)), int(s.get("deaths", 0)), GameState.total_stars()], 26)
