extends SceneTree
## godot --headless --script tests/test_hints.gd
## A player who strays from the best path must still get a hint that leads somewhere: for every
## level, every point on the path and every single stray turn that clears nothing, following the
## quick hints (Play.quick_move: stored path, repair plans) must win within the level's turn budget,
## without rewinding. Fails if any such case gets no repair plan.

func _init() -> void:
	var cases := 0
	var fails := 0
	var no_plan := 0
	for w in Levels.wings():
		for def in w["levels"] + w["finale"]:
			# Prague's clock marbles move on every turn, so a stray turn can't be undone by turning
			# rings back: those levels' hints search (Play.hint) or rewind instead of a quick plan
			if "clock" in def.get("twists", []):
				continue
			var sol: Array = def["solution"]
			var budget := int(def.get("budget", 0))
			var cap := budget if budget > 0 else int(def["par"]) + 6
			var probe := Rules.from_def(def)
			for k in sol.size():
				for ring in probe.R:
					for d in range(1, probe.S):
						var p := Play.new()
						p.def = def
						p.rules = Rules.from_def(def)
						p.history = []
						var ok := true
						for i in k:
							_play(p, int(sol[i][0]), posmod(int(sol[i][1]), p.rules.S))
						if int(sol[k][0]) == ring and posmod(int(sol[k][1]), p.rules.S) == d:
							p.free()
							continue
						var before := p.rules.pins_left()
						if not _play(p, ring, d) or p.rules.pins_left() != before:
							p.free()
							continue   # locked ring, or the stray turn cleared something
						cases += 1
						# follow hints until won
						var guard := 0
						while not p.rules.is_won() and guard < 40:
							guard += 1
							var mv: Variant = p.quick_move(cap - p.history.size())
							if mv == null:
								ok = false
								break
							_play(p, int(mv[0]), int(mv[1]))
						if not ok:
							no_plan += 1
						elif not p.rules.is_won() or p.history.size() > cap:
							printerr("%s k=%d stray (%d,%d): hints took %d turns (cap %d)" % [def["id"], k, ring, d, p.history.size(), cap])
							fails += 1
						p.free()
	print("hints: %d stray positions, %d needed the search or a rewind, %d failures" % [cases, no_plan, fails])
	quit(1 if fails + no_plan > 0 else 0)


func _play(p: Play, ring: int, d: int) -> bool:
	var snap := p.rules.snapshot()
	if p.rules.turn(ring, d).is_empty():
		return false
	p.history.append({"snap": snap, "move": [ring, d]})
	return true
