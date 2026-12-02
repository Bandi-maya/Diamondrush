extends Node
## Global game state: progress, lives, settings, achievements, scoring rules.
## Persistence is delegated to SaveManager; UI listens to signals.

signal settings_changed
signal progress_changed
signal achievement_unlocked(id: String, title: String)

const MAX_LIVES := 9
const START_LIVES := 5

const ACHIEVEMENTS := {
	"first_gem": "First Glimmer: collect your first diamond",
	"tutorial": "Map Reader: finish the tutorial",
	"world1": "Sanctum Cleared: finish every jungle level",
	"world3": "Keep Breaker: finish every Greywald Keep level",
	"world2": "Frostbound: finish every frost cave level",
	"world4": "Dune Walker: finish every Sunken Dunes level",
	"world5": "Forge Tempered: finish every Emberfall Forge level",
	"world6": "Deep Diver: finish every Abyssal Halls level",
	"crusher": "Rockfall Ally: crush 5 creatures with boulders",
	"flawless": "Untouched: finish a level without losing a life",
	"red_hunter": "Red Hunter: find 10 hidden red gems",
	"treasure": "Treasure Seeker: open 10 chests",
	"relic": "Curator: recover a relic from a rare or secret chest",
}

## Outfits unlock as the adventure progresses (same character, different gear).
const OUTFIT_UNLOCK := {
	"expedition": "", "highland": "world1", "glacier": "world3", "dune": "world2", "ember": "world4", "tide": "world5",
}

var _save_pending := false

var data: Dictionary = {}
var current_level_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	data = SaveManager.load_data()
	_ensure_first_unlocked()
	_repair_progression()


## Keeps the unlock chain consistent with completed levels. Needed when a content
## update inserts a world (v2 added Greywald Keep after the jungle): a player who had
## finished the jungle must find the keep unlocked, without losing anything.
func _repair_progression() -> void:
	var unlocked: Array = data.progress.unlocked
	var changed := false
	for id in data.progress.levels.keys():
		if is_completed(id):
			var nxt := next_level_id(id)
			if nxt != "" and not unlocked.has(nxt):
				unlocked.append(nxt)
				changed = true
	if changed:
		save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PREDELETE]:
		flush()


## Writes any pending (debounced) settings change now.
func flush() -> void:
	if _save_pending:
		_save_pending = false
		save()


func _ensure_first_unlocked() -> void:
	var ids := LevelData.all_ids()
	if ids.is_empty():
		return
	var unlocked: Array = data.progress.unlocked
	if not unlocked.has(ids[0]):
		unlocked.append(ids[0])
	if ids.size() > 1 and not unlocked.has(ids[1]):
		unlocked.append(ids[1])  # the first real level is open next to the tutorial


func save() -> void:
	SaveManager.save(data)

# --- Settings ----------------------------------------------------------------
func setting(key: String):
	return data.settings.get(key, SaveManager.default_data().settings.get(key))


func set_setting(key: String, value) -> void:
	if data.settings.get(key) == value:
		return
	data.settings[key] = value
	# Debounced: sliders emit many values; one atomic write 0.4 s after the last change.
	if not _save_pending:
		_save_pending = true
		get_tree().create_timer(0.4, true, false, true).timeout.connect(flush)
	settings_changed.emit()


func flag(key: String) -> bool:
	return bool(data.get("flags", {}).get(key, false))


func set_flag(key: String, v: bool) -> void:
	data.flags[key] = v
	save()


func outfit_unlocked(o: String) -> bool:
	var req: String = OUTFIT_UNLOCK.get(o, "x")
	return req == "" or data.achievements.has(req)


func record_relic(level_id: String, tier: String) -> void:
	var rel: Dictionary = data.collection.relics
	if not rel.has(level_id):
		rel[level_id] = tier
		unlock_achievement("relic")
		save()


func total_relics() -> int:
	return data.collection.relics.size()


func world_progress(wd: Dictionary) -> Dictionary:
	var done := 0
	var stars := 0
	for id in wd.levels:
		if is_completed(id):
			done += 1
		stars += int(level_record(id).get("stars", 0))
	return {"done": done, "total": wd.levels.size(), "stars": stars, "max_stars": wd.levels.size() * 3}

# --- Lives -------------------------------------------------------------------
func lives() -> int:
	return int(data.lives)


func add_lives(n: int) -> void:
	data.lives = clampi(int(data.lives) + n, 0, MAX_LIVES)
	save()


func reset_lives() -> void:
	data.lives = START_LIVES
	save()

# --- Progress ----------------------------------------------------------------
func is_unlocked(level_id: String) -> bool:
	return data.progress.unlocked.has(level_id)


func level_record(level_id: String) -> Dictionary:
	return data.progress.levels.get(level_id, {})


func is_completed(level_id: String) -> bool:
	return level_record(level_id).get("completed", false)


func next_level_id(level_id: String) -> String:
	var ids := LevelData.all_ids()
	var i := ids.find(level_id)
	if i >= 0 and i + 1 < ids.size():
		return ids[i + 1]
	return ""


## Score rules (see GAME_DESIGN.md).
static func compute_score(diamonds: int, reds: int, seconds: float, par_seconds: int, deaths: int) -> Dictionary:
	var gem_pts := diamonds * 100 + reds * 500
	var time_bonus := maxi(0, int(par_seconds - seconds)) * 10
	var flawless := 500 if deaths == 0 else 0
	return {"gems": gem_pts, "time": time_bonus, "flawless": flawless, "clear": 1000,
		"total": gem_pts + time_bonus + flawless + 1000}


static func compute_stars(reds: int, total_reds: int, deaths: int) -> int:
	var s := 1
	if total_reds == 0 or reds >= total_reds:
		s += 1
	if deaths == 0:
		s += 1
	return s


## Records a finished level; returns {"new_best": bool, "unlocked": next_id}.
func record_result(level_id: String, score: int, seconds: float, stars: int, reds: int, deaths: int) -> Dictionary:
	var rec: Dictionary = data.progress.levels.get(level_id, {})
	var new_best := score > int(rec.get("best_score", -1))
	rec["completed"] = true
	rec["best_score"] = maxi(score, int(rec.get("best_score", 0)))
	rec["best_time"] = seconds if not rec.has("best_time") else minf(seconds, float(rec.best_time))
	rec["stars"] = maxi(stars, int(rec.get("stars", 0)))
	rec["reds"] = maxi(reds, int(rec.get("reds", 0)))
	rec["plays"] = int(rec.get("plays", 0)) + 1
	data.progress.levels[level_id] = rec
	var nxt := next_level_id(level_id)
	if nxt != "" and not data.progress.unlocked.has(nxt):
		data.progress.unlocked.append(nxt)
	if data.resume.get("level_id", "") == level_id:
		data.resume = {}
	_check_achievements(level_id, deaths)
	save()
	progress_changed.emit()
	return {"new_best": new_best, "unlocked": nxt}


func total_stars() -> int:
	var s := 0
	for k in data.progress.levels.keys():
		s += int(data.progress.levels[k].get("stars", 0))
	return s


func total_reds_found() -> int:
	var s := 0
	for k in data.progress.levels.keys():
		s += int(data.progress.levels[k].get("reds", 0))
	return s

# --- Stats & achievements ----------------------------------------------------
func bump_stat(key: String, n: int = 1) -> void:
	data.stats[key] = int(data.stats.get(key, 0)) + n
	if key == "enemies_crushed" and int(data.stats[key]) >= 5:
		unlock_achievement("crusher")
	if key == "gems" and int(data.stats[key]) >= 1:
		unlock_achievement("first_gem")
	if key == "chests" and int(data.stats[key]) >= 10:
		unlock_achievement("treasure")


func unlock_achievement(id: String) -> void:
	if data.achievements.has(id) or not ACHIEVEMENTS.has(id):
		return
	data.achievements[id] = Time.get_unix_time_from_system()
	save()
	achievement_unlocked.emit(id, ACHIEVEMENTS[id].split(":")[0])


func _check_achievements(level_id: String, deaths: int) -> void:
	if deaths == 0:
		unlock_achievement("flawless")
	if level_id == LevelData.all_ids()[0]:
		unlock_achievement("tutorial")
	for wd in LevelData.worlds():
		var done := true
		for id in wd.levels:
			if not is_completed(id):
				done = false
		if done and wd.has("achievement"):
			unlock_achievement(wd.achievement)
	if total_reds_found() >= 10:
		unlock_achievement("red_hunter")

# --- Mid-level resume (checkpoint persisted across app restarts) -------------
func store_resume(level_id: String, sim_state: Dictionary, extra: Dictionary) -> void:
	data.resume = {"level_id": level_id, "state": Marshalls.raw_to_base64(var_to_bytes(sim_state)), "extra": extra}
	save()


func get_resume(level_id: String) -> Dictionary:
	if data.resume.get("level_id", "") != level_id:
		return {}
	var raw := Marshalls.base64_to_raw(String(data.resume.state))
	var st = bytes_to_var(raw)
	if typeof(st) != TYPE_DICTIONARY:
		return {}
	return {"state": st, "extra": data.resume.get("extra", {})}


func clear_resume() -> void:
	if not data.resume.is_empty():
		data.resume = {}
		save()


func reset_progress() -> void:
	var keep: Dictionary = data.settings.duplicate(true)
	var flags: Dictionary = data.get("flags", {}).duplicate(true)
	data = SaveManager.default_data()
	data.settings = keep
	data.flags = flags
	_ensure_first_unlocked()
	save()
	progress_changed.emit()
