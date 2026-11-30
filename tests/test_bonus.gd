extends SceneTree
## godot --headless --script tests/test_bonus.gd
## Bonus rounds: the rotation after every 5th level; Ring Rush pays 8 spokes when all rings stop
## on the same notch and never on a pattern that only half lines up by chance at the start; the
## Golden Rush board refills without free clears and always has a clearing turn; every Tumbler
## Pick pin reaches the shear-line window and dwells there long enough to tap (>= 0.2 s).

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAIL: " + what)
		fails += 1


func _init() -> void:
	# rotation
	check(Bonus.kind_for(5) == "safe" and Bonus.kind_for(10) == "spin" and Bonus.kind_for(15) == "rush"
		and Bonus.kind_for(20) == "pick" and Bonus.kind_for(25) == "box" and Bonus.kind_for(30) == "orrery"
		and Bonus.kind_for(35) == "safe" and Bonus.kind_for(7) == "", "rotation")
	# Puzzle Box: orders of the right length, never the same panel twice in a row
	var brng := RandomNumberGenerator.new()
	for k in 200:
		brng.seed = k
		for n in Bonus.BOX_LAYERS:
			var sq := Bonus.box_sequence(brng, int(n))
			check(sq.size() == int(n), "box: layer of %d has %d moves" % [n, sq.size()])
			for j in range(1, sq.size()):
				check(sq[j] != sq[j - 1], "box: panel %d twice in a row" % sq[j])
	# Orrery: every puzzle lines up exactly at its target, nowhere near the start, and only in one
	# window per crank turn (so the slowest planet leads the search)
	var orng := RandomNumberGenerator.new()
	for k in 200:
		orng.seed = k
		var pz := Bonus.orrery_puzzle(orng)
		var tgt := float(pz["target"])
		for e in Bonus.orrery_errors(pz, tgt):
			check(float(e) < 0.01, "orrery %d: a planet is %.2f deg off at the target" % [k, e])
		check(not Bonus.orrery_aligned(pz, 0.0), "orrery %d: already lined up at the start" % k)
		var windows := 0
		var was := false
		for st in 3600:
			var on := Bonus.orrery_aligned(pz, TAU * st / 3600.0)
			if on and not was:
				windows += 1
			was = on
		check(windows == 1, "orrery %d: %d alignment windows per turn" % [k, windows])
		# the window is wide enough to hit with a finger: at least 1.5 deg of crank
		var width := 0
		for st in range(-400, 401):
			if Bonus.orrery_aligned(pz, tgt + deg_to_rad(st * 0.01)):
				width += 1
		check(width * 0.01 >= 1.5, "orrery %d: window only %.2f deg of crank" % [k, width * 0.01])
	check(Bonus.kind_for(100) != "", "level 100 has a bonus before the Grand Vault")
	# Ring Rush
	var rng := RandomNumberGenerator.new()
	for k in 50:
		rng.seed = k
		var b := Bonus.spin_board(rng)
		for o in 8:
			check(Bonus.spin_matches(b, [o, o, o, o]).size() == 8, "spin: equal offsets line up all 8")
		var one := Bonus.spin_matches(b, [0, 0, 0, 1]).size()
		check(one == 4, "spin: one ring a notch off lines up 4 (got %d)" % one)
	check(Bonus.spin_payout(8) == Bonus.SPIN_JACKPOT and Bonus.spin_payout(0) == 5 and Bonus.spin_payout(3) == 18, "spin payouts")
	# Golden Rush
	for k in 200:
		rng.seed = 1000 + k
		var b := Bonus.rush_start(rng)
		check(Rules.find_clears(b.cells, b.R, b.S).is_empty(), "rush: no free clear at start")
		check(Bonus._has_move(b), "rush: a clearing turn exists at start")
		for t in Bonus.RUSH_TURNS:
			var moved := false
			for r in b.R:
				for d in range(1, b.S):
					var c := b.copy()
					var res := c.turn(r, d)
					if not res["cleared"].is_empty():
						b = c
						moved = true
						break
				if moved:
					break
			check(moved, "rush: a clearing turn exists on turn %d (seed %d)" % [t, k])
			if not moved:
				break
			Bonus.rush_refill(b, rng)
			check(b.pins_left() == b.R * b.S, "rush: refill fills every slot")
			check(Rules.find_clears(b.cells, b.R, b.S).is_empty(), "rush: refill makes no free clear")
	# Tumbler Pick: time per period spent inside the window
	for i in Bonus.PICK_PINS:
		var p := Pick.new()
		var period := 1.7 - 0.2 * i
		var inside := 0
		var steps := 2000
		for s in steps:
			if absf(p.gap_at(i, period * s / steps)) <= Bonus.PICK_WINDOW:
				inside += 1
		var secs := period * inside / steps
		check(secs >= 0.2, "pick: pin %d gives %.2f s in the window per bob" % [i, secs])
		print("pick pin %d: %.2f s of %.2f s in the window" % [i, secs, period])
		p.free()
	print("bonus: %d failures" % fails)
	quit(1 if fails > 0 else 0)
