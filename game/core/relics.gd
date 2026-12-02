class_name Relics
extends RefCounted
## Relic catalogue. Every level that hides a rare (H) or secret (G) chest owns
## exactly one relic; the catalogue is derived from the shipped level maps, so a
## new level automatically adds its relic to the Collection screen.

const NAMES := [
	["Sunstone Idol", "A palm-sized idol that stays warm in the dark."],
	["Verdant Mask", "Carved jade mask of the sanctum's gardeners."],
	["Keeper's Seal", "Bronze seal that once locked the keep's treasury."],
	["Frost Lantern", "A lantern whose flame burns cold and blue."],
	["Ember Crown", "A circlet forged where the lava never cools."],
	["Tide Compass", "Its needle points toward hidden water."],
]

static var _cache: Array = []


## [{level_id, tier, name, desc, icon}] in campaign order.
static func catalog() -> Array:
	if not _cache.is_empty():
		return _cache
	var n := 0
	for id in LevelData.all_ids():
		var lv := LevelData.load_level(id)
		var tier := ""
		for row in lv.get("map", []):
			if String(row).contains("G"):
				tier = "secret"
			elif String(row).contains("H") and tier == "":
				tier = "rare"
		if tier == "":
			continue
		var k := n % NAMES.size()
		_cache.append({"level_id": id, "tier": tier, "name": NAMES[k][0], "desc": NAMES[k][1], "icon": "ui2/relic_%d.png" % k})
		n += 1
	return _cache


static func for_level(level_id: String) -> Dictionary:
	for r in catalog():
		if r.level_id == level_id:
			return r
	return {}
