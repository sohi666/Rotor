class_name Bonus
extends RefCounted
## The bonus rounds after every 5th level (first clear), in rotation: Safecracker, Ring Rush,
## Golden Rush, Tumbler Pick. None can be lost; rewards are shown before they are given.
## Cleared rounds can be replayed from the level map for a smaller reward (REPLAY_SHARE).

const KINDS := ["safe", "spin", "rush", "pick"]
const REPLAY_SHARE := 0.3

## Golden Rush (1.0's rules, game/rush.ts): 3 rings x 8 spokes, three colours, ten turns.
## Each turn's cleared spokes pay 5 x spokes² coins and refill at once, so it never runs dry.
const RUSH_TURNS := 10
const RUSH_RINGS := 3
const RUSH_SPOKES := 8
const RUSH_COLORS := 3

## Ring Rush: three spins of four rings.
const SPINS := 3
const SPIN_JACKPOT := 100

## Tumbler Pick: five pins, faster each time; a tap sets the pin when its gap is this close to
## the shear line (in lock units, the pin travel is 0.5).
const PICK_PINS := 5
const PICK_WINDOW := 0.05


static func kind_for(level: int) -> String:
	if level % 5 != 0:
		return ""
	return KINDS[(level / 5 - 1) % KINDS.size()]


static func rush_payout(spokes: int) -> int:
	return 5 * spokes * spokes


static func rush_start(rng: RandomNumberGenerator) -> Rules:
	var b := Rules.new()
	b.R = RUSH_RINGS
	b.S = RUSH_SPOKES
	b.cells.resize(b.R * b.S)
	b.cells.fill(Rules.EMPTY)
	rush_refill(b, rng)
	return b


## Fill the empty cells, re-rolling any spoke that would match by itself (matches are earned),
## and make sure at least one single turn clears a spoke.
static func rush_refill(b: Rules, rng: RandomNumberGenerator) -> Array:
	var before := b.cells.duplicate()
	for tries in 40:
		var cells := _fill(before, rng)
		var t := b.copy()
		t.cells = cells
		if tries > 20 and not _has_move(t):
			var p := rng.randi_range(0, RUSH_SPOKES - 1)
			for r in RUSH_RINGS:
				before[r * RUSH_SPOKES + p] = Rules.EMPTY
			continue
		if _has_move(t) or tries == 39:
			var fresh := []
			for i in cells.size():
				if cells[i] != b.cells[i]:
					fresh.append(Vector2i(i / RUSH_SPOKES, i % RUSH_SPOKES))
			b.cells = cells
			return fresh
	return []


static func _fill(cells: PackedByteArray, rng: RandomNumberGenerator) -> PackedByteArray:
	var out := cells.duplicate()
	for p in RUSH_SPOKES:
		var empties := []
		for r in RUSH_RINGS:
			if out[r * RUSH_SPOKES + p] == Rules.EMPTY:
				empties.append(r * RUSH_SPOKES + p)
		if empties.is_empty():
			continue
		for tries in 30:
			for i in empties:
				out[i] = Rules.COLOR_BASE + rng.randi_range(0, RUSH_COLORS - 1)
			if not p in Rules.find_clears(out, RUSH_RINGS, RUSH_SPOKES):
				break
	return out


static func _has_move(b: Rules) -> bool:
	for r in b.R:
		for d in range(1, b.S):
			var c := b.cells.duplicate()
			for p in b.S:
				c[r * b.S + (p + d) % b.S] = b.cells[r * b.S + p]
			if not Rules.find_clears(c, b.R, b.S).is_empty():
				return true
	return false


## Ring Rush: every ring carries the same 8-slot pattern of colour pairs, so stopping them all
## on the same notch lines up all 8 spokes; one notch off still lines up half of them.
static func spin_board(rng: RandomNumberGenerator, rings := 4) -> Rules:
	var colors := [0, 1, 2, 3]
	colors.shuffle()
	var pattern := []
	for c in colors:
		pattern.append(c)
		pattern.append(c)
	var b := Rules.new()
	b.R = rings
	b.S = 8
	b.cells.resize(b.R * b.S)
	for r in b.R:
		for p in b.S:
			b.cells[r * b.S + p] = Rules.COLOR_BASE + int(pattern[p])
	return b


## Spokes where every ring shows the same colour, given each ring's notch offset (clockwise).
static func spin_matches(b: Rules, offsets: Array) -> Array:
	var c := PackedByteArray()
	c.resize(b.cells.size())
	for r in b.R:
		for p in b.S:
			c[r * b.S + posmod(p + int(offsets[r]), b.S)] = b.cells[r * b.S + p]
	return Rules.find_clears(c, b.R, b.S)


## Coins for one spin: 6 a matched spoke, 100 for all eight (the jackpot), 5 for nothing.
static func spin_payout(matches: int) -> int:
	if matches >= 8:
		return SPIN_JACKPOT
	return maxi(5, matches * 6)


## Tier rewards [coins, hints, undos] for the timing rounds (Safecracker, Tumbler Pick).
static func tier_rewards(tier: String) -> Array:
	return {"gold": [150, 1, 1], "silver": [100, 1, 0], "bronze": [60, 0, 1]}[tier]


## Misses -> tier, as 1.0's Safecracker.
static func tier_for(misses: int) -> String:
	return "gold" if misses <= 2 else ("silver" if misses <= 6 else "bronze")


## A replay pays REPLAY_SHARE of the coins and no hints or undos.
static func replay_rewards(r: Array) -> Array:
	return [maxi(5, int(round(r[0] * REPLAY_SHARE))), 0, 0]
