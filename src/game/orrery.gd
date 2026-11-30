class_name Orrery
extends Node
## Orrery (Prague): a brass orrery on the vault door. One crank (drag left or right anywhere)
## turns four planet rings through gears at different speeds (Bonus.ORRERY_RATIOS). The
## constellation ray points straight up; each planet glows as it nears it, and when every planet
## is close enough the orrery locks on the ray and the door opens. Fewer crank turns give a better
## tier (Bonus.orrery_tier). It can't be lost.

signal progress(turns: float, near: int)
signal opened(tier: String, rewards: Array)

const RADII := [0.26, 0.4, 0.54, 0.68]
const PLANETS := [Color(0.78, 0.5, 0.32), Color(0.95, 0.85, 0.6), Color(0.3, 0.55, 0.95), Color(0.85, 0.35, 0.22)]
const SIZES := [0.04, 0.05, 0.055, 0.045]
## Screen widths of drag per crank turn (one turn = the slowest planet once round).
const DRAG_PER_TURN := 2.2

var vault: Vault
var body: Node3D
var running := false
var crank := 0.0
var travel := 0.0
var puzzle := {}
var _rng := RandomNumberGenerator.new()
var _rings: Array[Node3D] = []
var _planets: Array[MeshInstance3D] = []
var _halos: Array[MeshInstance3D] = []
var _handle: Node3D
var _stars: Array[MeshInstance3D] = []
var _ray: MeshInstance3D


func start(v: Vault, seed: int) -> void:
	vault = v
	stop()
	for c in vault.dial_anchor.get_children():
		c.queue_free()
	_rng.seed = seed
	puzzle = Bonus.orrery_puzzle(_rng)
	crank = 0.0
	travel = 0.0
	_rings.clear()
	_planets.clear()
	_halos.clear()
	_stars.clear()
	body = Node3D.new()
	body.name = "Orrery"
	vault.dial_anchor.add_child(body)
	var brass := Mats.brushed(Color(0.86, 0.66, 0.36), 0.22, 0.4)
	var dark := Mats.metal(Color(0.05, 0.07, 0.16), 0.4)
	# the star-chart plate: deep blue enamel in a brass bezel
	var plate := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.84
	pc.bottom_radius = 0.84
	pc.height = 0.04
	pc.radial_segments = 64
	plate.mesh = pc
	plate.rotation.x = PI / 2.0
	plate.position.z = 0.04
	plate.material_override = Treasures.enamel(Color(0.04, 0.08, 0.3))
	body.add_child(plate)
	var bezel := MeshInstance3D.new()
	bezel.mesh = Meshes.ring(0.82, 0.9, 0.08, 0.015, 96)
	bezel.position.z = 0.06
	bezel.material_override = brass
	body.add_child(bezel)
	# the constellation ray (straight up) with five stars at its end
	_ray = MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.012, 0.62, 0.01)
	_ray.mesh = rm
	_ray.position = Vector3(0, 0.44, 0.075)
	_ray.material_override = Mats.glow(Color(0.6, 0.8, 1.0), 1.2)
	body.add_child(_ray)
	for q in [[0.0, 0.79], [-0.07, 0.74], [0.08, 0.72], [-0.04, 0.66], [0.05, 0.62]]:
		var st := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.016
		sp.height = 0.032
		st.mesh = sp
		st.position = Vector3(q[0], q[1], 0.09)
		st.material_override = Mats.glow(Color(0.75, 0.88, 1.0), 1.6)
		body.add_child(st)
		_stars.append(st)
	# the sun
	var sun := MeshInstance3D.new()
	var ss := SphereMesh.new()
	ss.radius = 0.09
	ss.height = 0.18
	sun.mesh = ss
	sun.position.z = 0.12
	sun.material_override = Mats.glow(Color(1.0, 0.75, 0.3), 2.4)
	body.add_child(sun)
	# the planet rings: a thin brass track each, an arm and a planet that turn
	for i in RADII.size():
		var track := MeshInstance3D.new()
		track.mesh = Meshes.ring(RADII[i] - 0.006, RADII[i] + 0.006, 0.01, 0.002, 96)
		track.position.z = 0.07
		track.material_override = brass
		body.add_child(track)
		var ring := Node3D.new()
		ring.position.z = 0.08 + 0.008 * i
		body.add_child(ring)
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.012, RADII[i], 0.006)
		arm.mesh = am
		arm.position = Vector3(0, RADII[i] / 2.0, 0)
		arm.material_override = brass
		ring.add_child(arm)
		var pl := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = SIZES[i]
		pm.height = SIZES[i] * 2.0
		pl.mesh = pm
		pl.position = Vector3(0, RADII[i], 0.03)
		pl.material_override = Mats.metal(PLANETS[i], 0.35)
		ring.add_child(pl)
		var halo := MeshInstance3D.new()
		halo.mesh = Meshes.ring(SIZES[i] * 1.25, SIZES[i] * 1.6, 0.004, 0.001, 32)
		halo.position = Vector3(0, RADII[i], 0.035)
		halo.material_override = Mats.glow(Color(0.55, 1.0, 0.7), 2.0)
		halo.visible = false
		ring.add_child(halo)
		_rings.append(ring)
		_planets.append(pl)
		_halos.append(halo)
	# the crank, bottom right of the plate
	_handle = Node3D.new()
	_handle.position = Vector3(0.74, -0.74, 0.1)
	body.add_child(_handle)
	var hub := MeshInstance3D.new()
	hub.mesh = Meshes.ring(0.02, 0.07, 0.04, 0.01, 32)
	hub.material_override = brass
	_handle.add_child(hub)
	var lever := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.03, 0.16, 0.02)
	lever.mesh = lb
	lever.position = Vector3(0, 0.08, 0.02)
	lever.material_override = brass
	_handle.add_child(lever)
	var knob := MeshInstance3D.new()
	var kc := CylinderMesh.new()
	kc.top_radius = 0.025
	kc.bottom_radius = 0.025
	kc.height = 0.07
	knob.mesh = kc
	knob.rotation.x = PI / 2.0
	knob.position = Vector3(0, 0.16, 0.05)
	knob.material_override = dark
	_handle.add_child(knob)
	_place()
	running = true
	progress.emit(0.0, _near())


## Leave the round: take the orrery off the door.
func stop() -> void:
	running = false
	if body and is_instance_valid(body):
		body.queue_free()
	body = null
	_rings.clear()
	_planets.clear()
	_halos.clear()
	_stars.clear()


func _place() -> void:
	var angles := Bonus.orrery_angles(puzzle, crank)
	var errs := Bonus.orrery_errors(puzzle, crank)
	for i in _rings.size():
		# a planet at angle a (radians, 0 = right, counter-clockwise) sits on its arm, which points up at 0
		_rings[i].rotation.z = float(angles[i]) - PI / 2.0
		_halos[i].visible = float(errs[i]) <= Bonus.ORRERY_SNAP
	if _handle:
		_handle.rotation.z = -crank


func _near() -> int:
	var n := 0
	for e in Bonus.orrery_errors(puzzle, crank):
		if float(e) <= Bonus.ORRERY_SNAP:
			n += 1
	return n


## Turn the crank by `d` radians (positive = clockwise on screen, as the drag goes right).
func turn(d: float) -> void:
	if not running:
		return
	var before := _near()
	crank -= d
	travel += absf(d)
	_place()
	var n := _near()
	if n > before:
		Sfx.play("notch2", -6.0)
		Sfx.buzz("tick")
	progress.emit(turns(), n)
	if Bonus.orrery_aligned(puzzle, crank):
		_lock()


func turns() -> float:
	return travel / TAU


func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventScreenDrag:
		var w := get_viewport().get_visible_rect().size.x
		turn(event.relative.x / (w * DRAG_PER_TURN) * TAU)


## Everything lines up: snap onto the ray, light the constellation, open the door.
func _lock() -> void:
	running = false
	var target := float(puzzle["target"])
	# the nearest crank angle that lines everything up exactly
	target += round((crank - target) / TAU) * TAU
	var tw := body.create_tween()
	tw.tween_method(func(c: float):
		crank = c
		_place(), crank, target, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play("unlock")
	Sfx.buzz("unlock")
	await tw.finished
	for st in _stars:
		if is_instance_valid(st):
			st.material_override = Mats.glow(Color(1.0, 0.85, 0.45), 3.2)
	if _ray and is_instance_valid(_ray):
		_ray.material_override = Mats.glow(Color(1.0, 0.85, 0.45), 2.6)
	Sfx.play("sparkle")
	await get_tree().create_timer(0.6).timeout
	if not body or not is_instance_valid(body):
		return
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(1.3)
	await get_tree().create_timer(1.6).timeout
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 60)
	Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 30)
	Sfx.play("win")
	var t := Bonus.orrery_tier(turns())
	if t == "gold":
		Sfx.play("jackpot")
	await get_tree().create_timer(0.8).timeout
	opened.emit(t, Bonus.tier_rewards(t))


## Test hook: crank steadily the short way to the alignment (with `extra` turns of searching first).
func autoplay(secs: float, extra := 0.0) -> void:
	var goal := -float(puzzle["target"]) + extra * TAU   # turn() subtracts
	var steps := 40
	var done := 0.0
	var total := goal - (-crank)
	for i in steps:
		if not running:
			return
		await get_tree().create_timer(secs / steps).timeout
		turn(total / steps)
		done += total / steps
