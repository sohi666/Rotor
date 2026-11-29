class_name Pick
extends Node
## Tumbler Pick: a brass lock cylinder on the vault door, cut open to show five pin stacks
## (brass key pin under a steel driver pin, a spring above). The active pin bobs up and down;
## tap when the line between its two pins meets the glowing shear line and the pin sets with a
## click. A miss counts against the tier (Bonus.tier_for), as in the Safecracker. Each pin is
## quicker than the last. It can't be lost: the lock always opens.

signal progress(pin: int, misses: int)
signal opened(tier: String, rewards: Array)

const XS := [-0.72, -0.36, 0.0, 0.36, 0.72]
const KEY_H := 0.28
const DRIVER_H := 0.3

var vault: Vault
var body: Node3D
var pin := 0
var misses := 0
var running := false
var _t := 0.0
var _key: Array[MeshInstance3D] = []
var _driver: Array[MeshInstance3D] = []
var _spring: Array[MeshInstance3D] = []
var _gap := []          # current gap height per pin (0 = shear line)
var _set: Array[bool] = []
var _line: MeshInstance3D
var _glow: Array[MeshInstance3D] = []


func start(v: Vault) -> void:
	vault = v
	stop()
	for c in vault.dial_anchor.get_children():
		c.queue_free()
	pin = 0
	misses = 0
	_t = 0.0
	_key.clear()
	_driver.clear()
	_spring.clear()
	_glow.clear()
	_gap.clear()
	_set.clear()
	body = Node3D.new()
	body.name = "PickLock"
	vault.dial_anchor.add_child(body)
	# the cylinder housing: brass frame around a dark cut-away face
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.95, 1.5, 0.16)
	frame.mesh = fm
	frame.position.z = 0.02
	frame.material_override = Mats.brushed(Color(0.86, 0.68, 0.38), 0.22, 0.4)
	body.add_child(frame)
	var face := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.78, 1.32, 0.02)
	face.mesh = bm
	face.position.z = 0.105
	face.material_override = Mats.metal(Color(0.1, 0.085, 0.07), 0.5)
	body.add_child(face)
	# the plug (lower half, turns when all pins are set)
	var plug := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.78, 0.5, 0.03)
	plug.mesh = pm
	plug.position = Vector3(0, -0.36, 0.11)
	plug.material_override = Mats.brushed(Color(0.62, 0.48, 0.26), 0.3, 0.5)
	body.add_child(plug)
	# the shear line
	_line = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.78, 0.014, 0.02)
	_line.mesh = lm
	_line.position = Vector3(0, -0.11, 0.135)
	_line.material_override = Mats.glow(Color(0.45, 1.0, 0.65), 2.4)
	body.add_child(_line)
	for i in XS.size():
		var x: float = XS[i]
		var chan := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.2, 1.24, 0.01)
		chan.mesh = cm
		chan.position = Vector3(x, 0.0, 0.12)
		chan.material_override = Mats.metal(Color(0.03, 0.03, 0.035), 0.6)
		body.add_child(chan)
		var key := _cyl(0.07, KEY_H, Mats.brushed(Color(0.9, 0.72, 0.4), 0.18, 0.3))
		var drv := _cyl(0.07, DRIVER_H, Mats.metal(Color(0.78, 0.8, 0.84), 0.22))
		var spr := _cyl(0.045, 0.3, Mats.metal(Color(0.45, 0.46, 0.5), 0.45))
		for n in [key, drv, spr]:
			n.position.x = x
			body.add_child(n)
		# a set pin's slot lights up along the shear line
		var g := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.24, 0.05, 0.02)
		g.mesh = gm
		g.position = Vector3(x, -0.11, 0.24)
		g.material_override = Mats.glow(Color(0.45, 1.0, 0.65), 2.0)
		g.visible = false
		body.add_child(g)
		_key.append(key)
		_driver.append(drv)
		_spring.append(spr)
		_glow.append(g)
		_gap.append(-0.3)
		_set.append(false)
	_place_all()
	running = true
	progress.emit(pin, misses)


func _cyl(r: float, h: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	m.mesh = c
	m.material_override = mat
	m.position.z = 0.15
	return m


## Leave the round: take the lock off the door.
func stop() -> void:
	running = false
	if body and is_instance_valid(body):
		body.queue_free()
	body = null


## Gap height of pin i at time t, relative to the shear line: it rises to just past the line and
## dwells near the top, so a calm tap at the top of the bob sets it.
func gap_at(i: int, t: float) -> float:
	var period := 1.7 - 0.2 * i
	var centre := -0.13 - 0.01 * i
	var amp := 0.17 + 0.012 * i
	return centre + amp * sin(TAU * t / period)


func _place(i: int) -> void:
	var g: float = _gap[i]
	var y := -0.11 + g   # the shear line sits at y = -0.11 on the lock face
	_key[i].position.y = y - KEY_H / 2.0
	_driver[i].position.y = y + DRIVER_H / 2.0
	var top := 0.62
	var sb := y + DRIVER_H
	_spring[i].position.y = (top + sb) / 2.0
	_spring[i].scale.y = maxf(0.1, (top - sb) / 0.3)


func _place_all() -> void:
	for i in XS.size():
		_place(i)


func _process(delta: float) -> void:
	if not running or not body or not is_instance_valid(body):
		return
	_t += delta
	if pin < XS.size():
		_gap[pin] = gap_at(pin, _t)
		_place(pin)


func _unhandled_input(event: InputEvent) -> void:
	if running and event is InputEventScreenTouch and event.pressed:
		try_set()


## A tap: sets the active pin if its gap is within the window of the shear line.
func try_set() -> bool:
	if not running or pin >= XS.size():
		return false
	if absf(float(_gap[pin])) <= Bonus.PICK_WINDOW:
		_set[pin] = true
		_gap[pin] = 0.0
		_place(pin)
		_glow[pin].visible = true
		Sfx.play("tumbler", 2.0)
		Sfx.buzz("unlock")
		pin += 1
		_t = 0.0
		progress.emit(pin, misses)
		if pin >= XS.size():
			_open()
		return true
	misses += 1
	Sfx.play("deny", -4.0)
	Sfx.buzz("deny")
	var tw := create_tween()
	var x0: float = XS[pin]
	for k in 3:
		tw.tween_property(_key[pin], "position:x", x0 + (0.02 if k % 2 == 0 else -0.02), 0.04)
	tw.tween_property(_key[pin], "position:x", x0, 0.04)
	progress.emit(pin, misses)
	return false


func _open() -> void:
	running = false
	await get_tree().create_timer(0.3).timeout
	# the plug turns: everything below the shear line slides a little and the lock glows
	var tw := create_tween()
	tw.tween_property(body, "rotation:z", deg_to_rad(-8), 0.35).set_trans(Tween.TRANS_BACK)
	Sfx.play("unlock")
	await tw.finished
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(1.3)
	await get_tree().create_timer(1.6).timeout
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 60)   # bursting out towards the player
	Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 30)
	Sfx.play("win")
	var t := Bonus.tier_for(misses)
	if t == "gold":
		Sfx.play("jackpot")
	await get_tree().create_timer(0.8).timeout
	opened.emit(t, Bonus.tier_rewards(t))


## Test hook: tap at the top of each bob (after `miss` early misses).
func autoplay(secs: float, miss := 0) -> void:
	for i in miss:
		await get_tree().create_timer(secs * 0.4).timeout
		_gap[pin] = -0.3
		try_set()
	while running and pin < XS.size():
		await get_tree().create_timer(secs).timeout
		_gap[pin] = 0.0
		try_set()
