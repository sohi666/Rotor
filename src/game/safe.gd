class_name Safe
extends Node
## Safecracker bonus (1.0 rules): a 40-number combination dial and three tumblers. Turning in
## the required direction across the right number gives a heavy click (sound + haptic + lamp);
## letting go on it engages the tumbler. Misses decide the tier. The door then swings open.

signal opened(tier: String, rewards: Array)
signal progress(step: int, misses: int)

const NUMBERS := 40
const STEP := TAU / NUMBERS
const DIRS := [1, -1, 1]   # +1 right (clockwise), -1 left

var vault: Vault
var dial: Node3D
var combo := []
var step := 0
var misses := 0
var finished := false
var _dragging := false
var _last := 0.0
var _moved := false
var _dir := 0
var _num := 0
var _marker: MeshInstance3D
var _arrows: Node3D
var _arrow_dir := 0


func start(v: Vault, seed: int, font: Font) -> void:
	vault = v
	combo = make_combo(seed)
	step = 0
	misses = 0
	finished = false
	for c in vault.dial_anchor.get_children():
		if not c.name.begins_with("Marker"):
			c.queue_free()
	for c in vault.dial_anchor.get_children():
		c.queue_free()
	vault.close_door()
	dial = Node3D.new()
	vault.dial_anchor.add_child(dial)
	# black enamel face with engraved numbers and ticks
	var face := MeshInstance3D.new()
	face.mesh = Meshes.ring(0.18, 1.0, 0.08, 0.025, 160)
	face.material_override = Mats.metal(Color(0.04, 0.04, 0.045), 0.18)
	dial.add_child(face)
	var rim := MeshInstance3D.new()
	rim.mesh = Meshes.ring(0.94, 1.02, 0.12, 0.02, 160)
	rim.material_override = Mats.brushed(Color(0.86, 0.68, 0.38), 0.2, 0.4)
	dial.add_child(rim)
	for k in NUMBERS:
		var a := PI / 2.0 + k * STEP
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.14 if k % 5 == 0 else 0.07, 0.01)
		t.mesh = bm
		t.position = Vector3(cos(a), sin(a), 0) * (0.86 if k % 5 == 0 else 0.89) + Vector3(0, 0, 0.083)
		t.rotation.z = a - PI / 2.0
		t.material_override = Mats.metal(Color(0.95, 0.92, 0.85), 0.35)
		dial.add_child(t)
		if k % 5 == 0:
			var l := Label3D.new()
			l.text = str(k)
			l.font = font
			l.font_size = 72
			l.pixel_size = 0.0022
			l.modulate = Color(0.96, 0.92, 0.84)
			l.outline_size = 0
			l.position = Vector3(cos(a), sin(a), 0) * 0.68 + Vector3(0, 0, 0.085)
			l.rotation.z = a - PI / 2.0
			dial.add_child(l)
	var knob := MeshInstance3D.new()
	var p := PackedVector2Array()
	for i in 9:
		var tt := float(i) / 8.0
		p.append(Vector2(0.001 + 0.34 * sin(tt * PI / 2.0), 0.2 + 0.12 * cos(tt * PI / 2.0)))
	p.append_array([Vector2(0.38, 0.16), Vector2(0.4, 0.05), Vector2(0.4, -0.02)])
	p.reverse()
	knob.mesh = Meshes.lathe(p, 96, 0.4)
	knob.material_override = Mats.brushed(Color(0.88, 0.7, 0.4), 0.18, 0.4)
	dial.add_child(knob)
	for i in 24:
		var a := TAU * i / 24.0
		var g := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.035, 0.05, 0.16)
		g.mesh = b2
		g.position = Vector3(cos(a), sin(a), 0) * 0.4 + Vector3(0, 0, 0.08)
		g.rotation.z = a
		g.material_override = Mats.metal(Color(0.8, 0.62, 0.34), 0.3)
		dial.add_child(g)
	# the index marker at the top of the bezel (on the door, does not turn)
	_marker = MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.12, 0.11, 0.05)
	_marker.mesh = pm
	_marker.rotation.z = PI
	_marker.position = Vector3(0, 1.12, 0.07)
	_marker.material_override = Mats.glow(Color(1.0, 0.82, 0.45), 1.8)
	vault.dial_anchor.add_child(_marker)
	_build_arrows()
	progress.emit(step, misses)


## Three glowing green arrows that circle the dial in the direction to turn now (1.0 drew an
## arc arrow round its dial). They reverse when the next number needs the other way.
func _build_arrows() -> void:
	_arrows = Node3D.new()
	_arrows.name = "Arrows"
	vault.dial_anchor.add_child(_arrows)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.5, 1.0, 0.68, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 1.0, 0.6)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 3:
		var seg := Node3D.new()
		seg.rotation.z = TAU * i / 3.0
		_arrows.add_child(seg)
		var arc := MeshInstance3D.new()
		arc.mesh = Meshes.lathe(PackedVector2Array([Vector2(1.1, 0.12), Vector2(1.1, 0.15), Vector2(1.14, 0.15), Vector2(1.14, 0.12)]), 24, 1.0, deg_to_rad(42), deg_to_rad(4))
		arc.material_override = mat
		seg.add_child(arc)
		var head := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.12, 0.1, 0.03)
		head.mesh = pm
		head.rotation.z = PI
		head.position = Vector3(1.12, 0.03, 0.135)
		head.material_override = mat
		seg.add_child(head)
	_arrow_dir = 0


func _process(delta: float) -> void:
	if not _arrows or not is_instance_valid(_arrows):
		return
	var d: int = DIRS[step] if step < 3 and not finished else 0
	_arrows.visible = d != 0
	if d == 0:
		return
	if d != _arrow_dir:
		_arrow_dir = d
		# clockwise arrows as built; mirrored for counter-clockwise
		for seg in _arrows.get_children():
			seg.scale.x = 1.0 if d > 0 else -1.0
	_arrows.rotation.z -= d * delta * 1.1


static func make_combo(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 2654435761
	var out := []
	var prev := 0
	while out.size() < 3:
		var n := rng.randi_range(0, NUMBERS - 1)
		var d := posmod(n - prev, NUMBERS)
		if mini(d, NUMBERS - d) < 9 or n in out:
			continue
		out.append(n)
		prev = n
	return out


func number_now() -> int:
	return posmod(int(round(-dial.rotation.z / STEP)), NUMBERS)


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_moved = false
			_last = _angle(event.position)
			_num = number_now()
		else:
			if _dragging:
				_release()
			_dragging = false
	elif event is InputEventScreenDrag and _dragging:
		var a := _angle(event.position)
		var da := wrapf(a - _last, -PI, PI)
		_last = a
		if absf(da) < 1e-4:
			return
		dial.rotation.z += da
		_moved = true
		_dir = 1 if da < 0.0 else -1   # clockwise on screen = negative angle = right
		var n := number_now()
		if n != _num:
			_num = n
			if step < 3 and n == combo[step] and _dir == DIRS[step]:
				Sfx.play("tumbler", 2.0)
				Sfx.buzz("click")
				var tw := create_tween()
				tw.tween_property(_marker, "scale", Vector3.ONE * 1.6, 0.06)
				tw.tween_property(_marker, "scale", Vector3.ONE, 0.18)
			else:
				Sfx.play("notch", -12.0, randf_range(0.9, 1.1))
				Sfx.buzz("tick")


func _angle(screen: Vector2) -> float:
	var cam := vault.camera
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	var hit = Plane(Vector3(0, 0, 1), 0.1).intersects_ray(o, n)
	if hit == null:
		return _last
	var l := vault.dial_anchor.to_local(hit)
	return atan2(l.y, l.x)


func _release() -> void:
	if not _moved or step >= 3:
		return
	# snap to the nearest number
	var target := -number_now() * STEP
	var near := dial.rotation.z + wrapf(target - dial.rotation.z, -PI, PI)
	create_tween().tween_property(dial, "rotation:z", near, 0.08)
	if number_now() == combo[step] and _dir == DIRS[step]:
		step += 1
		Sfx.play("unlock")
		Sfx.buzz("unlock")
		progress.emit(step, misses)
		if step == 3:
			_open()
	else:
		misses += 1
		progress.emit(step, misses)


func tier() -> String:
	return "gold" if misses <= 2 else ("silver" if misses <= 6 else "bronze")


func _open() -> void:
	finished = true
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(1.3)
	await get_tree().create_timer(1.6).timeout
	Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 60)
	Sfx.play("win")
	if tier() == "gold":
		Sfx.play("jackpot")
	var t := tier()
	var rewards: Array = {"gold": [150, 1, 1], "silver": [100, 1, 0], "bronze": [60, 0, 1]}[t]
	await get_tree().create_timer(0.8).timeout
	opened.emit(t, rewards)


## Test hook: crack it with the given number of misses.
func autoplay(secs: float, miss := 0) -> void:
	for i in miss:
		await get_tree().create_timer(secs * 0.5).timeout
		misses += 1
		progress.emit(step, misses)
	for k in 3:
		await get_tree().create_timer(secs).timeout
		var target := -float(combo[k]) * STEP
		var tw := create_tween()
		tw.tween_property(dial, "rotation:z", dial.rotation.z + wrapf(target - dial.rotation.z, -PI, PI) - TAU * DIRS[k], secs * 0.8)
		await tw.finished
		step += 1
		Sfx.play("unlock")
		progress.emit(step, misses)
	_open()
