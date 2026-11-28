class_name Levels
extends RefCounted
## data/levels.json, written by tools/gen_levels.ts (never hand-edited).

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
		_data = JSON.parse_string(f.get_as_text())
	return _data


static func wing(id: String) -> Dictionary:
	for w in data()["wings"]:
		if w["id"] == id:
			return w
	return {}


static func wings() -> Array:
	return data()["wings"]


static func level(wing_id: String, n: int) -> Dictionary:
	var lv: Array = wing(wing_id)["levels"]
	return lv[clampi(n - 1, 0, lv.size() - 1)]


static func count(wing_id: String) -> int:
	return wing(wing_id)["levels"].size()


static func finale(wing_id: String, k: int) -> Dictionary:
	return wing(wing_id)["finale"][k]
