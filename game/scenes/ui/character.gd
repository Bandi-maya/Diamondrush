extends ScreenBase
## Character: Mira Vale in 3D (drag to turn) with her expedition outfits.
## Outfits are gear for the same original character and unlock with progress.

var _stage: MiraStage
var _list: VBoxContainer
var _desc: Label

const REQ_TEXT := {"world1": "Clear Verdant Sanctum", "world3": "Clear Greywald Keep", "world2": "Clear Frostfang Caves",
	"world4": "Clear the Sunken Dunes", "world5": "Clear Emberfall Forge"}


func _ready() -> void:
	build_frame("Character", true, "ui2/lobby_bg.jpg", false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UIKit.SP_L)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(440, 0)
	left.add_theme_constant_override("separation", UIKit.SP_S)
	row.add_child(left)
	left.add_child(UIKit.label("MIRA VALE", 34, "title", UIKit.CREAM))
	_desc = para(left, "Cartographer and ruin-runner. She maps the forgotten temples - and carries out what the temples forgot.", 17, UIKit.MUTED)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	_stage = MiraStage.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_stage)
	_fill()


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	var cur: String = GameState.setting("outfit")
	for o in MiraModel.OUTFITS:
		var od: Dictionary = MiraModel.OUTFITS[o]
		var unlocked := GameState.outfit_unlocked(o)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var sw := ColorRect.new()
		sw.color = od.wrap if unlocked else Color(0.25, 0.27, 0.25)
		sw.custom_minimum_size = Vector2(16, 52)
		hb.add_child(sw)
		var sw2 := ColorRect.new()
		sw2.color = od.scarf if unlocked else Color(0.2, 0.22, 0.2)
		sw2.custom_minimum_size = Vector2(16, 52)
		hb.add_child(sw2)
		var label := String(od.name) + ("" if unlocked else "  -  " + String(REQ_TEXT.get(GameState.OUTFIT_UNLOCK.get(o, ""), "Locked")))
		var b := UIKit.secondary(label, 0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.disabled = not unlocked
		b.toggle_mode = true
		b.button_pressed = o == cur
		var oid: String = o
		b.pressed.connect(func():
			GameState.set_setting("outfit", oid)
			_stage.set_outfit(oid)
			_fill())
		hb.add_child(b)
		_list.add_child(hb)
