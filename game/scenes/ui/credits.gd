extends ScreenBase
## Credits and licences.


func _ready() -> void:
	build_frame("Credits")
	var a := card()
	a.add_child(UIKit.label("Ruinbound: Temple of Gems", 36, "heading", UIKit.GOLD))
	para(a, "An original grid puzzle-adventure. Design, code, levels, art, music and sound effects were all created for this project.", 26)
	var b := card()
	b.add_child(UIKit.label("Made with", 32, "heading", UIKit.GOLD))
	para(b, "Godot Engine 4.7 (MIT licence) - godotengine.org\nArt generated with Python + Pillow scripts.\nMusic and SFX synthesized with Python + NumPy.", 25)
	var c := card()
	c.add_child(UIKit.label("Fonts (SIL Open Font License 1.1)", 32, "heading", UIKit.GOLD))
	para(c, "Cinzel & Cinzel Decorative - Natanael Gama / The Cinzel Project Authors\nNunito - The Nunito Project Authors", 25)
	var d := card()
	d.add_child(UIKit.label("Inspiration", 32, "heading", UIKit.GOLD))
	para(d, "A love letter to the boulder-and-gem puzzle games of the feature-phone era. No original assets, code or levels from any other game are used. All trademarks belong to their owners.", 25)
	var e := card()
	e.add_child(UIKit.label("Privacy", 32, "heading", UIKit.GOLD))
	para(e, "No accounts, no ads, no tracking, no internet permission. Your progress never leaves this device.", 25)
