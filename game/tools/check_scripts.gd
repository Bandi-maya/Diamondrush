extends Node
## Loads every script so parse errors surface in one pass.
func _ready() -> void:
	var bad := 0
	for p in _walk("res://"):
		var s = load(p)
		if s == null or (s is GDScript and not s.can_instantiate() and not p.ends_with("check_scripts.gd")):
			print("FAILED: ", p)
			bad += 1
	print("checked, failures: ", bad)
	get_tree().quit(bad)

func _walk(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "android":
			out.append_array(_walk(dir.path_join(d)))
	return out
