class_name PuzzleBox
extends Node
## Puzzle Box (Kyoto's himitsu-bako): a black-lacquer secret box on the vault door, its face a
## 3 x 3 grid of inlaid panels. The box shows its secret order (each panel glows and slides out in
## turn), then the player taps the panels in that order. Three layers, each one move longer
## (Bonus.BOX_LAYERS); when a layer opens, its face slides away to show the next. A wrong panel
## rattles the box and the order is shown again (a miss: Bonus.tier_for). It can't be lost.

signal progress(layer: int, step: int, misses: int)
signal opened(tier: String, rewards: Array)

const W := 1.62
const H := 1.62
const GAP := 0.05
const INLAYS := [Color(0.85, 0.66, 0.34), Color(0.13, 0.42, 0.3), Color(0.62, 0.12, 0.1), Color(0.9, 0.84, 0.68)]

var vault: Vault
var body: Node3D
var layer := 0
var step := 0
var misses := 0
var running := false
var showing := false
var seq := []
var _rng := RandomNumberGenerator.new()
var _face: Node3D
var _panels: Array[Node3D] = []
var _glows: Array[MeshInstance3D] = []


func start(v: Vault, seed: int) -> void:
	vault = v
	stop()
	for c in vault.dial_anchor.get_children():
		c.queue_free()
	_rng.seed = seed
	layer = 0
	step = 0
	misses = 0
	body = Node3D.new()
	body.name = "PuzzleBox"
	vault.dial_anchor.add_child(body)
	# the box: black lacquer with a gold rim, standing a little proud of the door
	var lacquer := Mats.metal(Color(0.03, 0.025, 0.025), 0.12)
	var shell := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(W + 0.2, H + 0.2, 0.32)
	shell.mesh = sm
	shell.position.z = 0.04
	shell.material_override = lacquer
	body.add_child(shell)
	var gold := Mats.metal(Color(1.0, 0.8, 0.4), 0.18)
	for side in [[Vector3(0, (H + 0.2) / 2.0, 0.21), Vector3(W + 0.24, 0.04, 0.03)], [Vector3(0, -(H + 0.2) / 2.0, 0.21), Vector3(W + 0.24, 0.04, 0.03)],
			[Vector3((W + 0.2) / 2.0, 0, 0.21), Vector3(0.04, H + 0.24, 0.03)], [Vector3(-(W + 0.2) / 2.0, 0, 0.21), Vector3(0.04, H + 0.24, 0.03)]]:
		var rim := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = side[1]
		rim.mesh = rm
		rim.position = side[0]
		rim.material_override = gold
		body.add_child(rim)
	_build_face()
	running = true
	progress.emit(layer, step, misses)
	_new_layer()


## Leave the round: take the box off the door.
func stop() -> void:
	running = false
	showing = false
	if body and is_instance_valid(body):
		body.queue_free()
	body = null
	_panels.clear()
	_glows.clear()


func _build_face() -> void:
	_face = Node3D.new()
	_face.name = "Face%d" % layer
	body.add_child(_face)
	_panels.clear()
	_glows.clear()
	var pw := (W - GAP * (Bonus.BOX_COLS + 1)) / Bonus.BOX_COLS
	var ph := (H - GAP * (Bonus.BOX_ROWS + 1)) / Bonus.BOX_ROWS
	var wood := Mats.metal(Color(0.32, 0.12, 0.08), 0.3)   # cherry under lacquer
	for i in Bonus.BOX_COLS * Bonus.BOX_ROWS:
		var cx := i % Bonus.BOX_COLS
		var cy := i / Bonus.BOX_COLS
		var p := Node3D.new()
		p.position = Vector3(-W / 2.0 + GAP + pw / 2.0 + cx * (pw + GAP), H / 2.0 - GAP - ph / 2.0 - cy * (ph + GAP), 0.21)
		_face.add_child(p)
		var tile := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(pw, ph, 0.05)
		tile.mesh = tm
		tile.material_override = wood
		p.add_child(tile)
		# a yosegi inlay: a diamond in the layer's colour inside a thin gold square
		var col: Color = INLAYS[(i + layer) % INLAYS.size()]
		var frame := MeshInstance3D.new()
		frame.mesh = Meshes.ring(pw * 0.3, pw * 0.34, 0.01, 0.002, 4)
		frame.rotation.z = PI / 4.0
		frame.position.z = 0.03
		frame.material_override = Mats.metal(Color(1.0, 0.8, 0.4), 0.2)
		p.add_child(frame)
		var dia := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(pw * 0.26, pw * 0.26, 0.012)
		dia.mesh = dm
		dia.rotation.z = PI / 4.0
		dia.position.z = 0.032
		dia.material_override = Mats.metal(col, 0.25)
		p.add_child(dia)
		var g := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(pw * 1.02, ph * 1.02, 0.01)
		g.mesh = gm
		g.position.z = 0.045
		g.material_override = Mats.glow(Color(1.0, 0.82, 0.4), 1.6)
		g.visible = false
		p.add_child(g)
		_panels.append(p)
		_glows.append(g)


func _new_layer() -> void:
	seq = Bonus.box_sequence(_rng, int(Bonus.BOX_LAYERS[layer]))
	step = 0
	progress.emit(layer, step, misses)
	await get_tree().create_timer(0.6).timeout
	_show_sequence()


## Light the panels in the secret order (each glows and slides out a little, with a tick).
func _show_sequence() -> void:
	if not running:
		return
	showing = true
	for k in seq:
		if not running or not body:
			return
		var i := int(k)
		_glows[i].visible = true
		var p := _panels[i]
		var tw := p.create_tween()
		tw.tween_property(p, "position:z", 0.29, 0.14)
		tw.tween_property(p, "position:z", 0.21, 0.18)
		Sfx.play("notch2", 0.0)
		await get_tree().create_timer(0.42).timeout
		if not running or not body:
			return
		_glows[i].visible = false
		await get_tree().create_timer(0.12).timeout
	showing = false


func _unhandled_input(event: InputEvent) -> void:
	if not running or showing:
		return
	if event is InputEventScreenTouch and event.pressed:
		var i := _panel_at(event.position)
		if i >= 0:
			tap(i)


## The panel under a screen point (nearest panel centre, within a panel's reach).
func _panel_at(pos: Vector2) -> int:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return -1
	var best := -1
	var best_d := INF
	var reach := 0.0
	if _panels.size() >= 2:
		reach = cam.unproject_position(_panels[0].global_position).distance_to(cam.unproject_position(_panels[1].global_position)) * 0.6
	for i in _panels.size():
		var d := cam.unproject_position(_panels[i].global_position).distance_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return best if best_d <= reach else -1


## Slide panel `i`: right if it is the next in the secret order, else a rattle and a re-show.
func tap(i: int) -> bool:
	if not running or showing or i < 0 or i >= _panels.size():
		return false
	if i == int(seq[step]):
		var p := _panels[i]
		_glows[i].visible = true
		var tw := p.create_tween()
		tw.tween_property(p, "position:x", p.position.x + 0.06, 0.08)
		tw.tween_property(p, "position:x", p.position.x, 0.12)
		tw.tween_callback(func(): if is_instance_valid(_glows[i]): _glows[i].visible = false)
		Sfx.play("tumbler", 2.0)
		Sfx.buzz("click")
		step += 1
		progress.emit(layer, step, misses)
		if step >= seq.size():
			_layer_done()
		return true
	misses += 1
	Sfx.play("deny", -4.0)
	Sfx.buzz("deny")
	var tw2 := body.create_tween()
	for k in 4:
		tw2.tween_property(body, "position:x", 0.025 if k % 2 == 0 else -0.025, 0.04)
	tw2.tween_property(body, "position:x", 0.0, 0.04)
	step = 0
	progress.emit(layer, step, misses)
	showing = true
	await get_tree().create_timer(0.7).timeout
	_show_sequence()
	return false


func _layer_done() -> void:
	showing = true
	Sfx.play("unlock")
	Sfx.buzz("unlock")
	await get_tree().create_timer(0.25).timeout
	if not running or not _face:
		return
	# the face slides up and out, the next one is under it
	var old := _face
	var tw := old.create_tween()
	tw.tween_property(old, "position", Vector3(0, H + 0.4, 0.4), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(old.queue_free)
	layer += 1
	if layer >= Bonus.BOX_LAYERS.size():
		_open()
		return
	_build_face()
	_face.position.z = -0.1
	_face.create_tween().tween_property(_face, "position:z", 0.0, 0.3)
	showing = false
	_new_layer()


func _open() -> void:
	running = false
	await get_tree().create_timer(0.5).timeout
	if not body or not is_instance_valid(body):
		return
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(1.3)
	await get_tree().create_timer(1.6).timeout
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 60)
	Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 30)
	Sfx.play("win")
	var t := Bonus.tier_for(misses)
	if t == "gold":
		Sfx.play("jackpot")
	await get_tree().create_timer(0.8).timeout
	opened.emit(t, Bonus.tier_rewards(t))


## Test hook: after each showing, tap the order (with `miss` wrong taps first).
func autoplay(secs: float, miss := 0) -> void:
	var missed := 0
	while running:
		await get_tree().create_timer(secs).timeout
		if not running or showing:
			continue
		if missed < miss:
			missed += 1
			tap((int(seq[step]) + 1) % _panels.size())
			continue
		tap(int(seq[step]))
