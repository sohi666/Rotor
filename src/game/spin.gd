class_name Spin
extends Node
## Ring Rush (Sohrab's idea): four rings carrying the same pattern of colour pairs spin wildly
## in alternating directions; each tap (or STOP) freezes the outermost ring still spinning, snapped
## to its nearest notch. When all four stand still, every spoke that lines up in one colour pays
## (Bonus.spin_payout); all eight is the jackpot. Three spins, each faster. It can't be lost.

signal stopped(spin: int, matches: int, coins: int, total: int)
signal finished_all(total: int)
signal changed(spin: int, rings_left: int)

var vault: Vault
var dial: Dial
var rules: Rules
var spin := 0
var total := 0
var running := false
var _speed := []      # rad/s per ring, 0 = stopped
var _next := 0        # next ring to stop (outer first)
var _busy := false


func start(v: Vault, font: Font, seed: int) -> void:
	vault = v
	stop()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 2246822519
	seed(rng.randi())
	rules = Bonus.spin_board(rng)
	for c in vault.dial_anchor.get_children():
		if not String(c.name).begins_with("Marker"):
			c.queue_free()
	vault.set_spokes(rules.S)
	dial = Dial.new()
	vault.dial_anchor.add_child(dial)
	dial.build(rules, font)
	spin = 0
	total = 0
	running = true
	_begin_spin()


## Leave the round: take its dial off the door.
func stop() -> void:
	running = false
	_busy = false
	if dial and is_instance_valid(dial):
		dial.queue_free()
	dial = null


func _begin_spin() -> void:
	spin += 1
	_next = rules.R - 1
	_speed.clear()
	var base := 1.9 + 0.55 * (spin - 1)   # rad/s: a notch passes in ~0.4 s, then faster
	for r in rules.R:
		var dir := 1.0 if r % 2 == 0 else -1.0
		_speed.append(dir * base * randf_range(0.85, 1.2))
	dial.set_hub_text("%d/%d" % [spin, Bonus.SPINS])
	Sfx.play("ratchet", -4.0, 1.3)
	changed.emit(spin, rules.R)


func _process(delta: float) -> void:
	if not running or not dial or not is_instance_valid(dial):
		return
	for r in rules.R:
		if _speed[r] != 0.0:
			dial.ring_nodes[r].rotation.z += _speed[r] * delta


func _unhandled_input(event: InputEvent) -> void:
	if running and event is InputEventScreenTouch and event.pressed:
		stop_next()


## Freeze the outermost ring still spinning on its nearest notch.
func stop_next() -> void:
	if not running or _busy or _next < 0:
		return
	var r := _next
	_next -= 1
	var step := TAU / rules.S
	var node := dial.ring_nodes[r]
	var snapped: float = round(node.rotation.z / step) * step
	_speed[r] = 0.0
	create_tween().tween_property(node, "rotation:z", snapped, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("tumbler", -2.0, 0.9 + 0.08 * r)
	Sfx.buzz("click")
	changed.emit(spin, _next + 1)
	if _next < 0:
		_score()


## Notches each ring sits at (clockwise), from its rotation.
func offsets() -> Array:
	var step := TAU / rules.S
	var out := []
	for r in rules.R:
		out.append(posmod(int(round(-dial.ring_nodes[r].rotation.z / step)), rules.S))
	return out


func _score() -> void:
	_busy = true
	await get_tree().create_timer(0.25).timeout
	var off := offsets()
	var hits := Bonus.spin_matches(rules, off)
	var coins := Bonus.spin_payout(hits.size())
	total += coins
	for p in hits:
		for r in rules.R:
			var n: Node3D = dial._slot_of[r][posmod(p - int(off[r]), rules.S)]
			if n:
				var tw := n.create_tween()
				tw.tween_property(n, "scale", Vector3.ONE * 1.45, 0.12)
				tw.tween_property(n, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
				Fx.gem_burst(vault, n.global_position + Vector3(0, 0, 0.1), dial.color_of_cell(rules.cells[r * rules.S + posmod(p - int(off[r]), rules.S)]))
	if hits.size() >= rules.S:
		Sfx.play("jackpot")
		Fx.coin_shower(vault, Vector3(0, 0, 0.8), 50)
	elif hits.size() > 0:
		Sfx.play("combo3" if hits.size() >= 4 else ("combo2" if hits.size() >= 2 else "unlock"))
		Fx.coin_shower(vault, Vector3(0, 0, 0.8), 8 + 3 * hits.size())
	else:
		Sfx.play("deny", -6.0)
	Sfx.buzz("win" if hits.size() >= 4 else "click")
	stopped.emit(spin, hits.size(), coins, total)
	await get_tree().create_timer(1.6).timeout
	if not running:
		return
	_busy = false
	if spin >= Bonus.SPINS:
		running = false
		vault.open_door(1.2)
		Sfx.play("safeopen")
		Sfx.buzz("win")
		await get_tree().create_timer(1.6).timeout
		# the coins pour out of the open vault, as after the Safecracker
		# the coins burst out of the open vault towards the player
		Fx.coin_shower(vault, Vector3(0, 0, 0.8), clampi(30 + total / 4, 40, 90))
		Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 30)
		Sfx.play("win")
		if total >= Bonus.SPIN_JACKPOT:
			Sfx.play("jackpot")
		await get_tree().create_timer(0.8).timeout
		finished_all.emit(total)
	else:
		_begin_spin()


## Test hook: stop each ring after `secs`, with a perfect alignment on the last spin.
func autoplay(secs: float) -> void:
	while running:
		await get_tree().create_timer(secs).timeout
		if not running:
			return
		if spin == Bonus.SPINS and _next >= 0 and not _busy:
			var r := _next
			var step := TAU / rules.S
			var target: float = dial.ring_nodes[rules.R - 1].rotation.z if r < rules.R - 1 else dial.ring_nodes[r].rotation.z
			dial.ring_nodes[r].rotation.z = round(target / step) * step
		stop_next()
