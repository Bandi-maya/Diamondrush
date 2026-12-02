class_name LevelData
extends RefCounted
## Loads level definitions (JSON files under res://levels) and the world index.

const INDEX_PATH := "res://levels/index.json"

static var _index_cache: Dictionary = {}


static func index() -> Dictionary:
	if _index_cache.is_empty():
		var f := FileAccess.open(INDEX_PATH, FileAccess.READ)
		if f == null:
			push_error("Missing level index")
			return {}
		_index_cache = JSON.parse_string(f.get_as_text())
	return _index_cache


## Flat ordered list of level ids across all worlds.
static func all_ids() -> Array:
	var out: Array = []
	for wd in index().worlds:
		for id in wd.levels:
			out.append(id)
	return out


static func worlds() -> Array:
	return index().worlds


## Only levels whose recorded solution was verified are listed in "levels";
## unverified designs sit in "coming_soon" and are never playable.
static func is_playable(level_id: String) -> bool:
	return all_ids().has(level_id)


static func coming_soon(wd: Dictionary) -> Array:
	return wd.get("coming_soon", [])


static func world_by_id(wid: int) -> Dictionary:
	for wd in index().worlds:
		if int(wd.id) == wid:
			return wd
	return {}


static func world_of(level_id: String) -> Dictionary:
	for wd in index().worlds:
		if wd.levels.has(level_id):
			return wd
	return {}


static func load_level(level_id: String) -> Dictionary:
	var path := "res://levels/%s.json" % level_id
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Missing level " + path)
		return {}
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	d["id"] = level_id
	return d


static func make_sim(level: Dictionary) -> GridSim:
	return GridSim.from_rows(level.map, int(level.get("quota", 0)))


## Converts a solution string (U/D/L/R and '.' for wait) to input codes.
static func parse_solution(s: String) -> Array:
	var out: Array = []
	for ch in s:
		match ch:
			"U": out.append(GridSim.UP)
			"D": out.append(GridSim.DOWN)
			"L": out.append(GridSim.LEFT)
			"R": out.append(GridSim.RIGHT)
			".": out.append(GridSim.NONE)
	return out
