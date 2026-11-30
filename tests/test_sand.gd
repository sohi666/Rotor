extends SceneTree
## godot --headless --script tests/test_sand.gd
## Cairo's sand and Prague's clock marbles must behave the same in the game (rules.gd) as in the
## level factory (TS engine):
## replays tests/data/sand_cases.json (tools/sand_fixture.ts) and compares every board.

func _init() -> void:
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/sand_cases.json"))
	var fails := 0
	var turns := 0
	for c in cases:
		var b := Rules.from_def({"spokes": c["spokes"], "rings": c["rings"], "sand": c.get("sand", true)})
		for i in c["moves"].size():
			var mv: Array = c["moves"][i]
			b.turn(int(mv[0]), int(mv[1]))
			turns += 1
			var want: Array = c["after"][i]
			for r in b.R:
				var got := ""
				for p in b.S:
					got += _ch(b.at(r, p))
				if got != want[r]:
					fails += 1
					if fails < 6:
						printerr("case %s turn %d ring %d: got %s want %s" % [c["rings"], i, r, got, want[r]])
	print("sand: %d turns compared, %d mismatches" % [turns, fails])
	quit(1 if fails > 0 else 0)


func _ch(v: int) -> String:
	if v == Rules.EMPTY:
		return "."
	if v == Rules.BOLT:
		return "#"
	if v == Rules.WILD:
		return "*"
	if v == Rules.MIRROR:
		return "@"
	if Rules.is_sun(v):
		return "uvwxyz"[Rules.color_of(v)]
	if Rules.is_clock(v):
		return str(Rules.color_of(v) + 1)
	var c := "abcdef"[Rules.color_of(v)]
	return c.to_upper() if Rules.is_key(v) else c
