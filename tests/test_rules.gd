extends SceneTree
## godot --headless --script tests/test_rules.gd
## Replays every stored solution (levels and finale locks) through the GDScript rules: each
## must win in exactly `par` turns, never start solved, and never jam on a locked ring.

func _init() -> void:
	var fails := 0
	var n := 0
	for w in Levels.wings():
		var defs: Array = w["levels"] + w["finale"]
		for def in defs:
			n += 1
			var b := Rules.from_def(def)
			if not Rules.find_clears(b.cells, b.R, b.S).is_empty():
				printerr("%s starts with a free clear" % def["id"])
				fails += 1
			var turns := 0
			for mv in def["solution"]:
				var res := b.turn(int(mv[0]), int(mv[1]))
				if res.is_empty():
					printerr("%s: move %s hit a locked ring" % [def["id"], mv])
					fails += 1
					break
				turns += 1
			if not b.is_won():
				printerr("%s: solution does not win (%d pins left)" % [def["id"], b.pins_left()])
				fails += 1
			if turns != int(def["par"]):
				printerr("%s: %d turns, par %d" % [def["id"], turns, def["par"]])
				fails += 1
			if int(def["budget"]) > 0 and int(def["budget"]) < int(def["par"]):
				printerr("%s: budget below par" % def["id"])
				fails += 1
	# Undo round-trip and locks
	var t := Rules.from_def({"spokes": 6, "rings": ["aA....", "a.b...", ".b.a.."], "locks": [2]})
	var snap := t.snapshot()
	if not t.turn(2, 1).is_empty():
		printerr("locked ring turned")
		fails += 1
	t.restore(snap)
	if t.cells != snap[0]:
		printerr("restore failed")
		fails += 1
	# the Daily Lock puzzles (1.0's data/daily.json, same rules)
	var daily: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/daily.json"))
	for date in daily:
		var dd: Dictionary = daily[date]
		n += 1
		var bd := Rules.from_def(dd)
		var dt := 0
		for mv in dd["solution"]:
			if bd.turn(int(mv[0]), posmod(int(mv[1]), bd.S)).is_empty():
				printerr("daily %s: move %s hit a locked ring" % [date, mv])
				fails += 1
				break
			dt += 1
		if not bd.is_won() or dt != int(dd["par"]):
			printerr("daily %s: solution does not win in par" % date)
			fails += 1
	print("rules: %d boards replayed, %d failures" % [n, fails])
	quit(1 if fails else 0)
