class_name Rules
extends RefCounted
## Rotor's rules, a line-by-line port of 1.0's TypeScript engine (tools/engine/board.ts),
## which also generates and solves every level. tests/test_rules.gd replays each stored
## solution through this file, so the two can never drift apart.
##
## A board is R concentric rings (0 = innermost) with S slots each, addressed by spoke p.
## Turning a ring by d notches moves its pins clockwise. A spoke unlocks when every ring has
## a pin of one colour there (wild pins match any colour); those pins burst. Keyed pins open
## locked rings in `lock_order`. Gears (`links`) turn a follower with its driver.

const EMPTY := 0
const BOLT := 1
const WILD := 2
const COLOR_BASE := 3
const KEY_BASE := 9
const CLOCK_BASE := 15   # Prague: clock marbles step one slot clockwise after every turn
const MIRROR := 21       # Venice: no colour of its own; the colour of the marble opposite it
const SUN_BASE := 22      # Cusco's sun stones: SUN_BASE + colour; match only at spoke 0 (the top)

var R := 0
var S := 0
var cells := PackedByteArray()
var locked := 0
var lock_order: Array = []
var links: Array = []   # [driver, follower, dir]
var sand := false       # Cairo: after a clear, marbles roll down their ring (settle_sand)


static func color_of(v: int) -> int:
	if v >= SUN_BASE:
		return v - SUN_BASE
	if v == MIRROR:
		return -1
	if v >= CLOCK_BASE:
		return v - CLOCK_BASE
	if v >= KEY_BASE:
		return v - KEY_BASE
	if v >= COLOR_BASE:
		return v - COLOR_BASE
	return -1


static func is_pin(v: int) -> bool:
	return v == WILD or v >= COLOR_BASE


static func is_key(v: int) -> bool:
	return v >= KEY_BASE and v < CLOCK_BASE


static func is_sun(v: int) -> bool:
	return v >= SUN_BASE


static func is_clock(v: int) -> bool:
	return v >= CLOCK_BASE and v < MIRROR


## The colour a mirror marble at (ring, spoke) shows: that of the marble opposite it on its ring
## (-1: none, -2: a pearl, which matches anything).
static func mirror_color(c: PackedByteArray, ss: int, r: int, p: int) -> int:
	var o := c[r * ss + (p + ss / 2) % ss]
	if o == WILD:
		return -2
	return color_of(o)


static func char_to_cell(ch: String) -> int:
	match ch:
		".":
			return EMPTY
		"#":
			return BOLT
		"*":
			return WILD
		"@":
			return MIRROR
	var c := ch.unicode_at(0)
	if c >= 97 and c < 103:
		return COLOR_BASE + c - 97
	if c >= 65 and c < 71:
		return KEY_BASE + c - 65
	if c >= 49 and c < 55:   # '1'..'6': clock marble of colour 0..5
		return CLOCK_BASE + c - 49
	if c >= 117 and c < 123:   # 'u'..'z': sun stone of colour 0..5
		return SUN_BASE + c - 117
	push_error("bad cell char " + ch)
	return EMPTY


static func from_def(def: Dictionary) -> Rules:
	var b := Rules.new()
	var rings: Array = def["rings"]
	b.R = rings.size()
	b.S = int(def["spokes"])
	b.cells.resize(b.R * b.S)
	for r in b.R:
		var s: String = rings[r]
		for p in b.S:
			b.cells[r * b.S + p] = char_to_cell(s[p])
	b.lock_order = def.get("locks", []).duplicate()
	for r in b.lock_order:
		b.locked |= 1 << int(r)
	for l in def.get("links", []):
		b.links.append([int(l[0]), int(l[1]), int(l[2])])
	b.sand = bool(def.get("sand", false))
	return b


func copy() -> Rules:
	var b := Rules.new()
	b.R = R
	b.S = S
	b.cells = cells.duplicate()
	b.locked = locked
	b.lock_order = lock_order
	b.links = links
	b.sand = sand
	return b


func at(ring: int, spoke: int) -> int:
	return cells[ring * S + posmod(spoke, S)]


func is_locked(ring: int) -> bool:
	return locked & (1 << ring) != 0


## Rings that move when `ring` turns by `d`, as [[ring, notches 0..S-1], ...] following gear
## chains driver -> follower. Empty if any ring in the group is locked (it jams the driver).
func turn_group(ring: int, d: int) -> Array:
	var mult := {ring: 1}
	var queue := [ring]
	var order := [ring]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		var m: int = mult[r]
		for l in links:
			if l[0] != r or mult.has(l[1]):
				continue
			mult[l[1]] = m * l[2]
			queue.append(l[1])
			order.append(l[1])
	var moves := []
	for r in order:
		if is_locked(r):
			return []
		moves.append([r, posmod(d * int(mult[r]), S)])
	return moves


## For animation: [[ring, +1 or -1], ...] that move with `ring`, or [] when locked.
func group_mult(ring: int) -> Array:
	var mult := {ring: 1}
	var queue := [ring]
	var order := [ring]
	while not queue.is_empty():
		var r: int = queue.pop_front()
		for l in links:
			if l[0] != r or mult.has(l[1]):
				continue
			mult[l[1]] = int(mult[r]) * int(l[2])
			queue.append(l[1])
			order.append(l[1])
	var out := []
	for r in order:
		if is_locked(r):
			return []
		out.append([r, mult[r]])
	return out


func can_turn(ring: int) -> bool:
	return not turn_group(ring, 1).is_empty()


static func find_clears(c: PackedByteArray, rr: int, ss: int) -> Array:
	var out := []
	for p in ss:
		var color := -1
		var ok := true
		for r in rr:
			var v := c[r * ss + p]
			if v == EMPTY or v == BOLT:
				ok = false
				break
			if v == WILD:
				continue
			if v >= SUN_BASE and p != 0:   # Cusco: a sun stone counts only at the top, facing the sun
				ok = false
				break
			var col := color_of(v)
			if v == MIRROR:
				col = mirror_color(c, ss, r, p)
				if col == -2:
					continue
				if col < 0:
					ok = false
					break
			if color == -1:
				color = col
			elif col != color:
				ok = false
				break
		if ok and color != -1:
			out.append(p)
	return out


## Turn `ring` by `d` notches (clockwise). Returns {} when it is locked, else
## {moved: [[ring, d]...], cleared: [spokes], unlocked: [rings], burst: [[ring, spoke, cell]...]}
## and updates this board.
func turn(ring: int, d: int) -> Dictionary:
	var moved := turn_group(ring, d)
	if moved.is_empty():
		return {}
	var next := cells.duplicate()
	for m in moved:
		if m[1] == 0:
			continue
		var base: int = m[0] * S
		for p in S:
			next[base + (p + m[1]) % S] = cells[base + p]
	# clear; with sand the marbles then roll down and new lines clear too (a cascade).
	# "burst" is the first wave; "steps" are the later ones, each {falls, burst}.
	var cleared := []
	var keys := 0
	var burst := []
	var steps := []
	for wave in 16:
		var now := find_clears(next, R, S)
		var wave_burst := []
		for p in now:
			cleared.append(p)
			for r in R:
				var i: int = r * S + p
				if is_key(next[i]):
					keys += 1
				wave_burst.append([r, p, next[i]])
				next[i] = EMPTY
		if wave == 0:
			burst = wave_burst
		elif not steps.is_empty():
			steps[-1]["burst"] = wave_burst
		if now.is_empty() or not sand:
			break
		var falls := settle_sand(next, R, S)
		if falls.is_empty():
			break
		steps.append({"falls": falls, "burst": []})
	# Prague: every clock marble steps one slot clockwise, then any line it completes clears
	var ticks := clock_step(next, R, S)
	if not ticks.is_empty():
		var tick_burst := []
		for p in find_clears(next, R, S):
			cleared.append(p)
			for r in R:
				var i: int = r * S + p
				if is_key(next[i]):
					keys += 1
				tick_burst.append([r, p, next[i]])
				next[i] = EMPTY
		steps.append({"falls": ticks, "burst": tick_burst, "tick": true})
	var unlocked := []
	for r in lock_order:
		if keys == 0:
			break
		if is_locked(r):
			locked &= ~(1 << int(r))
			unlocked.append(r)
			keys -= 1
	cells = next
	return {"moved": moved, "cleared": cleared, "unlocked": unlocked, "burst": burst, "steps": steps}


## Cairo's sand (tools/engine/board.ts settleSand, line for line): every marble rolls along its
## ring toward the bottom spoke S/2 until the next slot is taken or a bolt; the top spoke is the
## crest. Marbles nearest the bottom move first. Changes `c`; returns [[ring, from, to], ...].
static func settle_sand(c: PackedByteArray, rr: int, ss: int) -> Array:
	var out := []
	var half := ss / 2
	for r in rr:
		var base := r * ss
		for side in [1, -1]:
			var order := []
			if side == 1:
				for p in range(half - 1, 0, -1):
					order.append(p)
			else:
				for p in range(half + 1, ss):
					order.append(p)
			for p in order:
				var v := c[base + p]
				if v == EMPTY or v == BOLT:
					continue
				var q: int = p
				while q != half and c[base + q + side] == EMPTY:
					q += side
				if q != p:
					c[base + q] = v
					c[base + p] = EMPTY
					out.append([r, p, q])
	return out


## Prague (tools/engine/board.ts clockStep): each clock marble steps p -> p+1 if that slot was
## empty before the step (a snapshot: no chaining). Changes `c`; returns [[ring, from, to], ...].
static func clock_step(c: PackedByteArray, rr: int, ss: int) -> Array:
	var before := c.duplicate()
	var out := []
	for r in rr:
		for p in ss:
			var v := before[r * ss + p]
			if not is_clock(v):
				continue
			var q := (p + 1) % ss
			if before[r * ss + q] != EMPTY:
				continue
			c[r * ss + q] = v
			c[r * ss + p] = EMPTY
			out.append([r, p, q])
	return out


func pins_left() -> int:
	var n := 0
	for v in cells:
		if is_pin(v):
			n += 1
	return n


func is_won() -> bool:
	return pins_left() == 0


## 1.0's hint solver (tools/engine/solver.ts): a layered breadth-first search for the fewest
## turns from this position. Returns the first move [ring, d] of a shortest solution, [] when
## already won, or null when none was found within max_depth turns / max_states / max_ms.
func solve_first(max_depth: int, max_states := 20000, max_ms := 500) -> Variant:
	if is_won():
		return []
	var t0 := Time.get_ticks_msec()
	var seen := {_key(): true}
	var layer := [[copy(), null]]
	for depth in max_depth:
		var next := []
		for node in layer:
			var b: Rules = node[0]
			for ring in R:
				if b.turn_group(ring, 1).is_empty():
					continue
				for d in range(1, S):
					var c := b.copy()
					c.turn(ring, d)
					var k := c._key()
					if seen.has(k):
						continue
					seen[k] = true
					var first: Variant = node[1] if node[1] != null else [ring, d]
					if c.is_won():
						return first
					next.append([c, first])
			if seen.size() > max_states or Time.get_ticks_msec() - t0 > max_ms:
				return null
		layer = next
		if layer.is_empty():
			break
	return null


func _key() -> String:
	return cells.hex_encode() + ":" + str(locked)


## Undo / restart support: the whole state is three values.
func snapshot() -> Array:
	return [cells.duplicate(), locked]


func restore(snap: Array) -> void:
	cells = snap[0].duplicate()
	locked = snap[1]


## 3 stars at par, 2 within par + 2, else 1 (same as 1.0).
static func stars_for(turns: int, par: int) -> int:
	if turns <= par:
		return 3
	if turns <= par + 2:
		return 2
	return 1
