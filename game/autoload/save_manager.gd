extends Node
## Local persistence: JSON in user:// with schema version, checksum, atomic
## write (temp file + rename), rolling backup and corruption recovery.
## No network access is ever used.

const SCHEMA_VERSION := 3
const SAVE_PATH := "user://save.json"
const BACKUP_PATH := "user://save.bak.json"
const TEMP_PATH := "user://save.tmp"

## Set after load(): "ok", "backup" (main file was corrupt, backup used),
## "reset" (no valid file; defaults created), "new" (first launch).
var last_load_status := "new"


static func default_data() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"lives": 5,
		"progress": {"unlocked": [], "levels": {}},
		"settings": {
			# audio
			"master_volume": 1.0,
			"music_volume": 0.7,
			"sfx_volume": 0.9,
			"ambient_volume": 0.6,
			# controls
			"control_style": "joystick",  # joystick | swipe | both (v1: dpad -> joystick)
			"joy_mode": "fixed",          # fixed | dynamic
			"joy_size": 1.0,
			"joy_opacity": 0.85,
			"joy_deadzone": 0.28,
			"move_repeat_delay": 1,       # ticks before a held direction starts repeating
			"left_handed": false,
			"haptics": true,
			"screen_shake": true,
			"show_hints": true,
			"hud_layout": {},
			# camera
			"camera_framing": "balanced",  # close | balanced | wide
			"reduced_motion": false,
			# graphics
			"graphics_preset": "auto",     # low | medium | high | auto | custom
			"render_scale": 1.0,
			"shadow_quality": 1,           # 0 off, 1 low, 2 high
			"particle_quality": 1,         # 0 low, 1 medium, 2 high
			"ambient_fx": true,
			"fps_cap": 60,
			# accessibility / UI
			"high_contrast": false,
			"colorblind_markers": false,
			"ui_scale": 1.0,
			"show_minimap": true,
			"perf_overlay": false,
			# character
			"outfit": "expedition",
		},
		"achievements": {},
		"stats": {"enemies_crushed": 0, "gems": 0, "deaths": 0, "plays": 0, "chests": 0},
		"resume": {},
		"flags": {"intro_seen": false, "tutorial_done": false},
		"collection": {"relics": {}},
	}


func _checksum(text: String) -> String:
	return text.sha256_text()


## Writes atomically: temp file -> verify -> rotate backup -> rename.
func save(data: Dictionary, path: String = SAVE_PATH) -> bool:
	var payload := data.duplicate(true)
	payload["schema"] = SCHEMA_VERSION
	var data_text := JSON.stringify(payload)
	var wrapper := {"checksum": _checksum(data_text), "data_text": data_text, "saved_at": Time.get_unix_time_from_system()}
	var text := JSON.stringify(wrapper)
	var tmp := path.get_base_dir().path_join(path.get_file() + ".tmp") if path != SAVE_PATH else TEMP_PATH
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: cannot open temp file (%d)" % FileAccess.get_open_error())
		return false
	f.store_string(text)
	f.flush()
	f.close()
	# Verify what actually hit the disk before replacing the good copy.
	if _read_valid(tmp).is_empty():
		push_warning("Save verification failed")
		return false
	var backup := _backup_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		DirAccess.rename_absolute(path, backup)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("Save rename failed: %d" % err)
		return false
	return true


func _backup_path(path: String) -> String:
	return BACKUP_PATH if path == SAVE_PATH else path + ".bak"


## Returns the stored data, or {} when the file is missing/corrupt/tampered.
func _read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var wrapper = json.data
	if typeof(wrapper) != TYPE_DICTIONARY or not wrapper.has("data_text") or not wrapper.has("checksum"):
		return {}
	if typeof(wrapper.data_text) != TYPE_STRING or _checksum(wrapper.data_text) != String(wrapper.checksum):
		return {}
	var inner = JSON.parse_string(wrapper.data_text)
	if typeof(inner) != TYPE_DICTIONARY:
		return {}
	return inner


func load_data(path: String = SAVE_PATH) -> Dictionary:
	var d := _read_valid(path)
	if not d.is_empty():
		last_load_status = "ok"
		return migrate(d)
	var had_main := FileAccess.file_exists(path)
	d = _read_valid(_backup_path(path))
	if not d.is_empty():
		last_load_status = "backup"
		push_warning("Main save unreadable; restored from backup")
		var m := migrate(d)
		save(m, path)
		return m
	last_load_status = "reset" if had_main else "new"
	return default_data()


## Upgrades older schemas and fills any missing keys with defaults.
func migrate(d: Dictionary) -> Dictionary:
	var out := default_data()
	var schema := int(d.get("schema", 1))
	if schema < 2:
		# v1 stored settings at the top level as "music"/"sfx".
		if d.has("music"):
			d["settings"] = d.get("settings", {})
			d.settings["music_volume"] = d.music
		if d.has("sfx"):
			d["settings"] = d.get("settings", {})
			d.settings["sfx_volume"] = d.sfx
	if schema < 3:
		# v2 -> v3 (landscape release): the D-pad became the virtual joystick.
		var st = d.get("settings", {})
		if typeof(st) == TYPE_DICTIONARY and String(st.get("control_style", "dpad")) == "dpad":
			st["control_style"] = "joystick"
	for k in out.keys():
		if d.has(k) and _same_kind(d[k], out[k]):
			if typeof(out[k]) == TYPE_DICTIONARY:
				var merged: Dictionary = out[k].duplicate(true)
				for kk in d[k].keys():
					merged[kk] = d[k][kk]
				out[k] = merged
			else:
				out[k] = d[k]
	out["schema"] = SCHEMA_VERSION
	out["lives"] = clampi(int(out.lives), 1, 9)
	if not String(out.settings.get("control_style", "")) in ["joystick", "swipe", "both"]:
		out.settings["control_style"] = "joystick"
	return out


static func _same_kind(a, b) -> bool:
	var num := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in num and typeof(b) in num:
		return true
	return typeof(a) == typeof(b)


func delete_all(path: String = SAVE_PATH) -> void:
	for p in [path, _backup_path(path)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
