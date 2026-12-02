extends CanvasLayer
## Scene transitions with a fade, scene parameters, and Android Back routing.
## A scene may implement `on_back() -> bool` to consume the Back button.

const SCENES := {
	"menu": "res://scenes/ui/main_menu.tscn",
	"levels": "res://scenes/ui/level_select.tscn",
	"settings": "res://scenes/ui/settings.tscn",
	"howto": "res://scenes/ui/instructions.tscn",
	"credits": "res://scenes/ui/credits.tscn",
	"scores": "res://scenes/ui/high_scores.tscn",
	"game": "res://scenes/game/game.tscn",
	"character": "res://scenes/ui/character.tscn",
	"collection": "res://scenes/ui/collection.tscn",
	"achievements": "res://scenes/ui/achievements.tscn",
	"hud_editor": "res://scenes/ui/hud_editor.tscn",
}

var params: Dictionary = {}
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.04, 0.035, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	get_tree().set_auto_accept_quit(true)


func go(scene_key: String, p: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	params = p
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.22)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENES[scene_key])
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, 0.28)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _unhandled_input(event: InputEvent) -> void:
	# Gamepad "Back/Select" behaves like Android Back.
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK:
		_handle_back()


func _handle_back() -> void:
	if _busy:
		return
	var cur := get_tree().current_scene
	if cur and cur.has_method("on_back") and cur.on_back():
		return
	if cur and cur.scene_file_path == SCENES.menu:
		get_tree().quit()
	else:
		go("menu")
