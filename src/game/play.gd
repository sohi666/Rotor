class_name Play
extends Node
## One lock being played: drag input on the 3D dial, turns, budget, undo, hints, bursts.
## Used by campaign levels and the Grand Vault's three locks.

signal won(turns: int)
signal failed
signal changed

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


func start(v: Vault, level: Dictionary, f: Font) -> void:
	vault = v
	def = level
	font = f
	rules = Rules.from_def(def)
	turns = 0
	history.clear()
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
	turns += 1
	dial.settle(group, n)
	Sfx.play("ratchet", -6.0)
	var popped := dial.apply(res)
	_update_hub()
	changed.emit()
	if not popped.is_empty():
		busy = true
		await get_tree().create_timer(0.16).timeout
		_burst(popped, res["cleared"].size())
		for r in res["unlocked"]:
			dial.unlock_ring(r)
			Sfx.play("key")
			Sfx.buzz("unlock")
		await get_tree().create_timer(0.35).timeout
		busy = false
	if rules.is_won():
		finished = true
		await get_tree().create_timer(0.15).timeout
		won.emit(turns)
	elif budget() > 0 and turns >= budget():
		finished = true
		await get_tree().create_timer(0.5).timeout
		failed.emit()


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


## Rewind to where play left the best path, then light up the next turn. Returns the hint text.
func hint() -> String:
	if busy or finished:
		return ""
	var k := _on_path()
	while history.size() > k:
		var h: Dictionary = history.pop_back()
		rules.restore(h["snap"])
		turns -= 1
	dial.build(rules, font)
	_update_hub()
	changed.emit()
	var sol: Array = def["solution"]
	if k >= sol.size():
		return ""
	var ring := int(sol[k][0])
	var d := posmod(int(sol[k][1]), rules.S)
	var cw := d <= rules.S / 2
	var notches := d if cw else rules.S - d
	_show_hint(ring, cw)
	var key := "hint_cw" if cw else "hint_ccw"
	return ("Turn the glowing ring %d notch%s clockwise" if cw else "Turn the glowing ring %d notch%s counter-clockwise") % [notches, "" if notches == 1 else "es"] if SaveData.setting("lang") != "fr" \
		else ("Tournez la bague lumineuse de %d cran%s vers la droite" if cw else "Tournez la bague lumineuse de %d cran%s vers la gauche") % [notches, "" if notches == 1 else "s"]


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
