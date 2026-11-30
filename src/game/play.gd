class_name Play
extends Node
## One lock being played: drag input on the 3D dial, turns, budget, undo, hints, bursts.
## Used by campaign levels and the Grand Vault's three locks.

signal won(turns: int)
signal failed
signal changed
signal rush_paid(coins: int, spokes: int, total: int)
signal rush_over(total: int)

var vault: Vault
var dial: Dial
var rules: Rules
var def: Dictionary
var turns := 0
var history := []          # [{snap, move}]
var busy := false
var finished := false
var font: Font

var _drag_ring := -1
var _drag_group := []
var _drag_last := 0.0
var _drag_total := 0.0
var _drag_notch := 0
var _hint_mat: ShaderMaterial
var _hint_ring := -1
var rush := false          # Golden Rush: clears pay and refill, the round ends after its turns
var rush_total := 0
var _rush_rng: RandomNumberGenerator
var _plan := []           # repair plan the hints are following
var _plan_at := 0


func start(v: Vault, level: Dictionary, f: Font) -> void:
	rush = false
	_setup(v, level, f, Rules.from_def(level))


## Golden Rush (1.0's rules): a refilling 3-ring board, Bonus.RUSH_TURNS turns, every clear pays.
func start_rush(v: Vault, f: Font, seed: int) -> void:
	rush = true
	rush_total = 0
	_rush_rng = RandomNumberGenerator.new()
	_rush_rng.seed = seed * 3266489917
	_setup(v, {"id": "rush", "budget": Bonus.RUSH_TURNS, "par": 0, "solution": []}, f, Bonus.rush_start(_rush_rng))


func _setup(v: Vault, level: Dictionary, f: Font, r: Rules) -> void:
	vault = v
	def = level
	font = f
	rules = r
	turns = 0
	history.clear()
	_plan = []
	finished = false
	busy = false
	if dial and is_instance_valid(dial):
		dial.queue_free()
	dial = Dial.new()
	vault.dial_anchor.add_child(dial)
	dial.build(rules, font)
	vault.set_spokes(rules.S)
	vault.reset_bolts()
	_update_hub()
	changed.emit()


func budget() -> int:
	return int(def.get("budget", 0))


func turns_left() -> int:
	return budget() - turns if budget() > 0 else -1


func _update_hub() -> void:
	dial.set_hub_text(str(turns_left()) if budget() > 0 else str(turns))


# ------------------------------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if finished or busy:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.position)
		else:
			_end()
	elif event is InputEventScreenDrag and _drag_ring >= 0:
		_move(event.position)


func _dial_point(screen: Vector2) -> Variant:
	var cam := vault.camera
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	var plane := Plane(Vector3(0, 0, 1), dial.global_position.z + 0.09)
	var hit = plane.intersects_ray(o, n)
	if hit == null:
		return null
	var l := dial.to_local(hit)
	return Vector2(l.x, l.y)


func _begin(pos: Vector2) -> void:
	var p = _dial_point(pos)
	if p == null:
		return
	var r := dial.ring_at(p)
	if r < 0:
		return
	_clear_hint()
	var g := rules.group_mult(r)
	if g.is_empty():
		dial.shake_ring(r)
		Sfx.play("deny")
		Sfx.buzz("deny")
		get_parent().call("toast", T.s("locked_ring"))
		return
	_drag_ring = r
	_drag_group = g
	_drag_last = p.angle()
	_drag_total = 0.0
	_drag_notch = 0


func _move(pos: Vector2) -> void:
	var p = _dial_point(pos)
	if p == null:
		return
	var a: float = p.angle()
	_drag_total += wrapf(a - _drag_last, -PI, PI)
	_drag_last = a
	dial.set_drag(_drag_ring, _drag_total, _drag_group)
	var step := TAU / rules.S
	var notch := int(round(-_drag_total / step))
	if notch != _drag_notch:
		_drag_notch = notch
		Sfx.play("notch", -8.0, randf_range(0.95, 1.05))
		Sfx.buzz("tick")


func _end() -> void:
	if _drag_ring < 0:
		return
	var ring := _drag_ring
	var group := _drag_group
	_drag_ring = -1
	var step := TAU / rules.S
	var n := int(round(-_drag_total / step))
	if posmod(n, rules.S) == 0:
		dial.settle(group, n)
		return
	turn(ring, n, group)


## Turn `ring` by n notches (signed: + clockwise). Used by input, hints and autoplay.
func turn(ring: int, n: int, group := []) -> void:
	if group.is_empty():
		group = rules.group_mult(ring)
		if group.is_empty():
			return
	var snap := rules.snapshot()
	var d := posmod(n, rules.S)
	var res := rules.turn(ring, d)
	if res.is_empty():
		dial.spring_back(group)
		return
	history.append({"snap": snap, "move": [ring, d], "offsets": dial._offset.duplicate()})
	history[-1]["clears"] = res["cleared"].size()   # for the Daily Lock's share marks
	turns += 1
	dial.settle(group, n)
	Sfx.play("ratchet", -6.0)
	var popped := dial.apply(res)
	dial.refresh_mirrors()
	_update_hub()
	changed.emit()
	var steps: Array = res.get("steps", [])
	if not popped.is_empty() or not steps.is_empty():
		busy = true
		if not popped.is_empty():
			await get_tree().create_timer(0.16).timeout
			_burst(popped, res["burst"].size() / maxi(1, rules.R))
		# Cairo's sand rolls marbles down and Prague's clock marbles tick one slot after every
		# turn; any lines they complete burst in turn
		for st in steps:
			await get_tree().create_timer(0.3 if not popped.is_empty() else 0.12).timeout
			var t := dial.roll(st["falls"])
			if st.get("tick", false):
				Sfx.play("notch", -2.0, 1.5)
			else:
				Sfx.play("ratchet", -10.0, 1.4)
			Sfx.buzz("tick")
			await get_tree().create_timer(t + 0.05).timeout
			var more := []
			for b in st["burst"]:
				var mn: Node3D = dial._slot_of[b[0]][b[1]]
				dial._slot_of[b[0]][b[1]] = null
				if mn:
					more.append([mn, b[2]])
			if not more.is_empty():
				Sfx.play("combo2")
				_burst(more, st["burst"].size() / maxi(1, rules.R))
		for r in res["unlocked"]:
			dial.unlock_ring(r)
			Sfx.play("key")
			Sfx.buzz("unlock")
		await get_tree().create_timer(0.35 if not popped.is_empty() or not res["unlocked"].is_empty() else 0.05).timeout
		busy = false
	if rush:
		await _rush_after(res["cleared"].size())
		return
	if rules.is_won():
		finished = true
		await get_tree().create_timer(0.15).timeout
		won.emit(turns)
	elif budget() > 0 and turns >= budget():
		finished = true
		await get_tree().create_timer(0.5).timeout
		failed.emit()


## After a Golden Rush turn: pay the clears, refill the empty slots, end after the last turn.
func _rush_after(spokes: int) -> void:
	if spokes > 0:
		var coins := Bonus.rush_payout(spokes)
		rush_total += coins
		Fx.coin_shower(vault, Vector3(0, 0, 0.8), 6 * spokes * spokes)
		rush_paid.emit(coins, spokes, rush_total)
		busy = true
		await get_tree().create_timer(0.25).timeout
		Bonus.rush_refill(rules, _rush_rng)
		dial.build(rules, font)
		Sfx.play("coin4", -4.0)
		busy = false
	if turns >= budget():
		finished = true
		await get_tree().create_timer(0.6).timeout
		rush_over.emit(rush_total)


func _burst(popped: Array, spokes: int) -> void:
	Sfx.play("unlock")
	if spokes >= 3:
		Sfx.play("combo3")
	elif spokes == 2:
		Sfx.play("combo2")
	Sfx.buzz("click")
	for pc in popped:
		var n: Node3D = pc[0]
		var col := dial.color_of_cell(pc[1])
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE * 1.5, 0.1).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "position:z", n.position.z + 0.15, 0.1)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.14).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.queue_free)
		Fx.gem_burst(vault, n.global_position + Vector3(0, 0, 0.1), col)


# ------------------------------------------------------------------------------------- tools

## Spokes cleared on each turn so far (Daily Lock share marks).
func clears_log() -> Array:
	return history.map(func(h): return int(h.get("clears", 0)))


func undo() -> bool:
	if history.is_empty() or busy or finished:
		return false
	var h: Dictionary = history.pop_back()
	rules.restore(h["snap"])
	turns -= 1
	dial.build(rules, font)
	_update_hub()
	changed.emit()
	Sfx.play("ratchet", -8.0, 0.8)
	return true


func restart() -> void:
	start(vault, def, font)


## Longest prefix of history that follows the stored optimal solution.
func _on_path() -> int:
	var sol: Array = def["solution"]
	var k := 0
	while k < history.size() and k < sol.size():
		var m: Array = history[k]["move"]
		if int(m[0]) != int(sol[k][0]) or posmod(int(m[1]), rules.S) != posmod(int(sol[k][1]), rules.S):
			break
		k += 1
	return k


## Light up the next turn from where the player is (1.0 searched from the current position too).
## 1) still on the stored best path: its next turn. 2) strayed without clearing anything: turn
## the strayed rings back, then follow the path (checked by simulation). 3) otherwise a bounded
## breadth-first search on a worker thread. 4) only if none of that fits the turns left: rewind
## to where the path was left, and say so. Returns the hint text ("" = no hint given).
func hint() -> String:
	if busy or finished:
		return ""
	busy = true
	var sol: Array = def["solution"]
	var k := _on_path()
	var left := turns_left() if budget() > 0 else 99
	var move: Variant = quick_move(left)
	var rewound := 0
	if move == null:
		var depth := mini(left, int(def["par"]) + 4)
		var b := rules.copy()
		var out := []
		var task := WorkerThreadPool.add_task(func(): out.append(b.solve_first(depth, 60000, 1500)))
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		if not out.is_empty() and out[0] is Array and not (out[0] as Array).is_empty():
			move = out[0]
	if move == null and k < sol.size():
		rewound = history.size() - k
		while history.size() > k:
			var h: Dictionary = history.pop_back()
			rules.restore(h["snap"])
			turns -= 1
		dial.build(rules, font)
		_update_hub()
		changed.emit()
		move = [int(sol[k][0]), posmod(int(sol[k][1]), rules.S)]
	busy = false
	if move == null:
		return ""
	var ring := int(move[0])
	var d := posmod(int(move[1]), rules.S)
	var cw := d <= rules.S / 2
	var notches := d if cw else rules.S - d
	_show_hint(ring, cw)
	var fr: bool = SaveData.setting("lang") == "fr"
	var text := ("Tournez la bague lumineuse de %d cran%s vers la droite" if cw else "Tournez la bague lumineuse de %d cran%s vers la gauche") % [notches, "" if notches == 1 else "s"] if fr \
		else ("Turn the glowing ring %d notch%s clockwise" if cw else "Turn the glowing ring %d notch%s counter-clockwise") % [notches, "" if notches == 1 else "es"]
	if rewound > 0:
		text = ("Retour de %d tour%s, là où le meilleur chemin a été quitté. " % [rewound, "" if rewound == 1 else "s"] if fr \
			else "Went back %d turn%s, to where the best path was left. " % [rewound, "" if rewound == 1 else "s"]) + text
	return text


## The next turn without searching: the stored path, a repair plan made earlier that the player
## has kept to, or a new repair plan (stored so it survives the clears it leads to). Or null.
func quick_move(left: int) -> Variant:
	var sol: Array = def["solution"]
	var k := _on_path()
	if k == history.size() and k < sol.size():
		return [int(sol[k][0]), posmod(int(sol[k][1]), rules.S)]
	if not _plan.is_empty() and _plan_at <= history.size():
		var done := history.size() - _plan_at
		var kept := done < _plan.size()
		for i in done:
			if not kept:
				break
			var m: Array = history[_plan_at + i]["move"]
			kept = int(m[0]) == int(_plan[i][0]) and posmod(int(m[1]), rules.S) == int(_plan[i][1])
		if kept:
			return _plan[done]
	_plan = []
	return _repair(k, left)


## Strayed from the best path at turn k without clearing anything since: the pins only moved
## with their rings, so turning those rings back and then following the path still wins.
## Returns the first move of the shortest such plan that fits `left` turns, or null.
func _repair(k: int, left: int) -> Variant:
	var sol: Array = def["solution"]
	if k >= sol.size() or k >= history.size():
		return null
	var snap: Array = history[k]["snap"]
	var pins_then := 0
	for v in snap[0]:
		if Rules.is_pin(v):
			pins_then += 1
	if pins_then != rules.pins_left() or int(snap[1]) != rules.locked:
		return null
	var off := []
	off.resize(rules.R)
	off.fill(0)
	for i in range(k, history.size()):
		var m: Array = history[i]["move"]
		for g in rules.group_mult(int(m[0])):
			off[g[0]] = posmod(off[g[0]] + int(m[1]) * int(g[1]), rules.S)
	var rest := []
	for i in range(k, sol.size()):
		rest.append([int(sol[i][0]), posmod(int(sol[i][1]), rules.S)])
	var plans := []
	# merged: the path's next ring absorbs its own stray turn
	var first: Array = rest[0]
	var mr := _restore(off, int(first[0]))
	var merged: Array = mr[0]
	var fd := posmod(int(first[1]) - int(mr[1][first[0]]), rules.S)
	if fd != 0:
		merged.append([first[0], fd])
	merged.append_array(rest.slice(1))
	plans.append(merged)
	var plain: Array = _restore(off)[0]
	plain.append_array(rest)
	plans.append(plain)
	for plan in plans:
		if plan.is_empty() or plan.size() > left:
			continue
		var b := rules.copy()
		var ok := true
		for mv in plan:
			if b.turn(int(mv[0]), int(mv[1])).is_empty():
				ok = false
				break
		if ok and b.is_won():
			_plan = plan
			_plan_at = history.size()
			return plan[0]
	return null


## Turns that put strayed rings back, inner ring first. A linked ring drags its partner along
## (Kyoto), so each turn's effect on the others is carried forward. Returns [moves, offsets left].
func _restore(off_in: Array, skip := -1) -> Array:
	var off := off_in.duplicate()
	var out := []
	for r in rules.R:
		if r == skip or int(off[r]) == 0:
			continue
		var d := posmod(-int(off[r]), rules.S)
		out.append([r, d])
		for g in rules.group_mult(r):
			off[g[0]] = posmod(int(off[g[0]]) + d * int(g[1]), rules.S)
	return [out, off]


func _show_hint(ring: int, cw: bool) -> void:
	_clear_hint()
	var mi: MeshInstance3D = dial.ring_nodes[ring].get_child(0)
	_hint_mat = (mi.material_override as ShaderMaterial).duplicate()
	_hint_mat.set_shader_parameter("glow", 0.0)
	mi.material_override = _hint_mat
	_hint_ring = ring
	var tw := create_tween().set_loops(6)
	tw.tween_method(func(x): _hint_mat.set_shader_parameter("glow", x), 0.0, 0.9, 0.45)
	tw.tween_method(func(x): _hint_mat.set_shader_parameter("glow", x), 0.9, 0.0, 0.45)
	var node := dial.ring_nodes[ring]
	var base := node.rotation.z
	var t2 := create_tween().set_loops(3)
	t2.tween_property(node, "rotation:z", base + (-0.12 if cw else 0.12), 0.35).set_trans(Tween.TRANS_SINE)
	t2.tween_property(node, "rotation:z", base, 0.35).set_trans(Tween.TRANS_SINE)


func _clear_hint() -> void:
	if _hint_ring >= 0 and _hint_mat and dial and is_instance_valid(dial) and _hint_ring < dial.ring_nodes.size():
		_hint_mat.set_shader_parameter("glow", 0.0)
	_hint_ring = -1


## Test hook: play the stored solution, one turn every `secs`.
func autoplay(secs: float) -> void:
	for mv in def["solution"]:
		await get_tree().create_timer(secs).timeout
		while busy:
			await get_tree().process_frame
		var d := int(mv[1])
		turn(int(mv[0]), d if d <= rules.S / 2 else d - rules.S)
