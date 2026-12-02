extends ScreenBase
## How to play: illustrated rule cards using the real game sprites.

const ROWS := [
	["player/walk_down_0", "Mira Vale", "Move one tile at a time with the D-pad, swipes, arrow keys/WASD or a gamepad. Hold to keep walking."],
	["common/diamond", "Diamonds", "Collect the number shown in the top bar to open the temple gate, then walk into it."],
	["jungle/exit_open", "Temple gate", "Glows when your diamond quota is met. Reaching it completes the level."],
	["jungle/bush_0", "Brush", "Walk into brush to cut it. Brush holds boulders up - cut it and a boulder may drop."],
	["jungle/boulder", "Boulders", "Fall when nothing is below them and roll off other boulders. A falling boulder crushes you or a creature. One resting on your head is harmless until you step away. Push boulders sideways into empty space."],
	["common/red_gem", "Red gems", "Rare and often hidden inside brush. Find them all for a star and big points."],
	["common/key_gold", "Keys & doors", "Gold keys open gold doors, silver keys open silver doors. Each key is used once."],
	["jungle/spikes_up", "Spike traps", "Rise and fall on a steady beat. Two kinds alternate, so watch the rhythm."],
	["jungle/statue_r", "Fire guardians", "Breathe fire three tiles ahead on a beat; they glow just before. Anything solid blocks the flame."],
	["jungle/snake_r_0", "Snakes", "Slither back and forth. Touching one costs a life. Drop a boulder on them."],
	["jungle/beetle_0", "Scarabs", "Patrol up and down. Same rules as snakes."],
	["jungle/plate_up", "Pressure plates", "While a boulder (or you) presses a plate, the iron gates stay open."],
	["jungle/cracked", "Cracked floor", "Collapses into a pit after you cross it. Push a boulder into a pit to fill it."],
	["jungle/checkpoint_on", "Checkpoints", "Step on a sun disc to save your progress. Stuck? The checkpoint button returns you there for one life."],
	["common/chest", "Chests", "Hold an extra life."],
]


func _ready() -> void:
	build_frame("How to Play")
	for r in ROWS:
		var p := UIKit.panel()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(p)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		p.add_child(hb)
		var icon := TextureRect.new()
		icon.texture = UIKit.tex(r[0] + ".png")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(104, 104)
		hb.add_child(icon)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		vb.add_child(UIKit.label(r[1], 32, "heading", UIKit.GOLD))
		para(vb, r[2], 25)
	var sc := card()
	sc.add_child(UIKit.label("Scoring", 32, "heading", UIKit.GOLD))
	para(sc, "Diamond 100 · Red gem 500 · Gate 1000 · Time bonus 10 per second under par · No lives lost 500.\nStars: finish the level, find every red gem, lose no lives.", 25)
	var k := card()
	k.add_child(UIKit.label("Keyboard / gamepad", 32, "heading", UIKit.GOLD))
	para(k, "Arrows/WASD or D-pad/stick: move · R or Y: return to checkpoint · Esc/P or Start: pause · Back/Select: back.", 25)
