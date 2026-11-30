extends SceneTree
## godot --headless --script tests/test_migrate.gd
## Rotor 1.0 -> 2.0 progress: SqliteLite reads expo-sqlite's kv table from real SQLite files
## (tests/data/v1_*.db, made by Python's sqlite3: 4 KB pages, 1 KB pages with deep trees and long
## overflow chains, and a database whose newest write is still in its -wal file), and
## MigrateV1.apply maps 1.0's 200 levels onto Montréal and Cairo.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAIL: " + what)
		fails += 1


func _init() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/v1_expected.json"))
	for f in expected:
		var path := ProjectSettings.globalize_path("res://tests/data/" + f)
		var got := MigrateV1.read_progress(path)
		check(JSON.stringify(got, "", true) == JSON.stringify(expected[f], "", true), "%s reads back exactly" % f)
		var db := SqliteLite.open(path)
		check(db != null and db.rows("storage").size() == 41, "%s has 41 rows" % f)
	check(MigrateV1.read_progress("/nonexistent/db").is_empty(), "no database -> nothing")
	# mapping: 1.0 unlocked 196 (level 195 cleared)
	var p: Dictionary = expected["v1_page4096.db"]
	var d := SaveData.defaults()
	var s := MigrateV1.apply(p, d)
	check(int(d["unlocked"]["montreal"]) == 101, "Montréal fully open")
	check(int(d["unlocked"]["cairo"]) == 96, "Cairo open to level 96 (got %s)" % d["unlocked"].get("cairo"))
	check(int(d["stars"]["montreal-001"]) == int(p["stars"]["L001"]) and int(d["stars"]["cairo-095"]) == int(p["stars"]["L195"]), "stars mapped")
	check(int(s["levels"]) == 195, "195 levels counted")
	check(int(d["coins"]) == 100 + 2487 + MigrateV1.GIFT and int(d["hints"]) == 3 + 4 and int(d["undos"]) == 5 + 7, "coins and boosters")
	check(d["settings"]["lang"] == "fr" and d["settings"]["haptics"] == false and d["settings"]["color_symbols"] == true, "settings")
	check("montreal-005" in d["bonus_done"] and "cairo-090" in d["bonus_done"] and not "cairo-100" in d["bonus_done"], "old bonuses not offered again")
	check(int(d["streak"]["best"]) == 30, "streak kept")
	var small := SaveData.defaults()
	MigrateV1.apply(expected["v1_page1024.db"], small)
	check(int(small["unlocked"]["montreal"]) == 101 and int(small["unlocked"].get("cairo", 1)) == 21, "1.0 unlocked 121 -> Cairo 21 next")
	print("migrate: %d failures" % fails)
	quit(1 if fails > 0 else 0)
