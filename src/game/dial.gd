class_name Dial
extends Node3D
## The 3D lock: concentric brass rings turning around a hub, polished metal marbles in the slots,
## steel bolts in blocked slots, keyed marbles set in gold crowns, padlocked rings. It only draws and animates; the
## rules live in Rules. Lies in the XY plane facing +Z, spoke 0 at the top, clockwise.

signal turned(ring: int, d: int)

const PIN_COLORS := [Color("#E5483B"), Color("#2F5FD0"), Color("#F2A93B"), Color("#3FA34D"), Color("#9B4DC9"), Color("#F07AA8")]
## Each colour has its own inlaid symbol (1.0's set), so colour is never the only cue:
## red circle, blue triangle, amber square, green diamond, purple plus, pink star.

## Marble finishes: the pin colours tuned for coloured metal (amber goes lemon-gold so it stands
## off the brass rings).
const MARBLE_COLORS := [Color("#E8392C"), Color("#2A63E0"), Color("#F7CF3A"), Color("#2FB35A"), Color("#9A4FE0"), Color("#FF7FB8")]

const RING_COLORS := [Color(0.88, 0.69, 0.38), Color(0.47, 0.36, 0.25), Color(0.86, 0.66, 0.36), Color(0.42, 0.34, 0.27)]

## The wing's ring metals and hub enamel (Wings.DATA), set when the wing changes.
static var palette: Array = RING_COLORS
static var hub_enamel := Color(0.09, 0.24, 0.19)
static var marble_colors: Array = MARBLE_COLORS   # Lockbox marble style (Rewards.marble_colors)

var rules: Rules
var outer := 1.0           # outer radius of the last ring
var hub := 0.26            # hub radius
var band := 0.0
var ring_nodes: Array[Node3D] = []
var pin_nodes := {}        # Vector2i(ring, spoke slot index in ring-local order) -> Node3D
var _slot_of := []         # per ring: Array of nodes indexed by local slot (rotates with the ring)
var _offset := []          # per ring: notches turned so far (visual)
var _locks := {}           # ring -> padlock node
var hub_label: Label3D
var _font: Font


func build(b: Rules, font: Font = null) -> void:
	rules = b
	_font = font
	for c in get_children():
		c.queue_free()
	ring_nodes.clear()
	_slot_of.clear()
	_offset.clear()
	pin_nodes.clear()
	_locks.clear()
	hub = 0.24 if b.R >= 4 else 0.28
	band = (outer - hub) / b.R
	for r in b.R:
		var rn := Node3D.new()
		rn.name = "Ring%d" % r
		add_child(rn)
		ring_nodes.append(rn)
		_offset.append(0)
		var ri := hub + band * r + 0.008
		var ro := hub + band * (r + 1) - 0.008
		var mi := MeshInstance3D.new()
		mi.mesh = Meshes.ring(ri, ro, 0.09, 0.022)
		var col: Color = palette[r % palette.size()]
		mi.material_override = Mats.brushed(col, 0.2 + 0.05 * (r % 2), 0.3)
		rn.add_child(mi)
		# notch ticks between slots, engraved on the ring's top face
		for k in b.S:
			var a := _angle(k) + PI / b.S
			var tick := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.008, band * 0.34, 0.006)
			tick.mesh = bm
			tick.material_override = Mats.metal(col.darkened(0.55), 0.5)
			tick.position = Vector3(cos(a), sin(a), 0) * (ri + ro) * 0.5 + Vector3(0, 0, 0.09)
			tick.rotation.z = a - PI / 2.0
			rn.add_child(tick)
		var slots := []
		for p in b.S:
			slots.append(_make_cell(r, p, b.at(r, p)))
		_slot_of.append(slots)
		if b.is_locked(r):
			_add_lock(r)
	for l in b.links:
		_add_link(int(l[0]), int(l[1]), int(l[2]))
	for v in b.cells:
		if Rules.is_sun(v):
			_add_sun_mark()
			break
	refresh_mirrors()
	_build_hub()


## Linked rings (Kyoto; 1.0's links): glowing chevrons on both rings at the same angles, pointing
## the way each moves when the driver turns clockwise. Jade = same way, gold = geared (opposite).
## They ride on their rings, between the slots, so no marble ever covers them.
func _add_link(driver: int, follower: int, dir: int) -> void:
	var col := Color(0.35, 1.0, 0.62) if dir > 0 else Color(1.0, 0.72, 0.25)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for pair in [[driver, 1], [follower, dir]]:
		var r: int = pair[0]
		var way: int = pair[1]
		var rad := hub + band * (r + 0.5)
		var size := clampf(band * 0.34, 0.045, 0.08)
		for k in 3:
			var slot := 1 + k * rules.S / 3
			var a := _angle(slot) - PI / rules.S
			var m := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(size, size * 0.8, 0.012)
			m.mesh = pm
			m.material_override = mat
			m.position = Vector3(cos(a) * rad, sin(a) * rad, 0.1)
			# a prism points +Y; clockwise along the ring is (sin a, -cos a)
			var tangent := Vector2(sin(a), -cos(a)) * way
			m.rotation.z = atan2(tangent.y, tangent.x) - PI / 2.0
			ring_nodes[r].add_child(m)


func _angle(p: int) -> float:
	return PI / 2.0 - TAU * p / rules.S


func _slot_pos(r: int, p: int) -> Vector3:
	var a := _angle(p)
	var rad := hub + band * (r + 0.5)
	return Vector3(cos(a) * rad, sin(a) * rad, 0.095)


## Marble radius for a ring: as big as the band and the spacing allow, never reaching the hub.
## One size for every ring (as 1.0 did), so the inner marbles read as well as the outer ones.
func marble_size(_r := 0) -> float:
	var inner := hub + band * 0.5
	var size := minf(minf(band * 0.43, TAU * inner / rules.S * 0.42), 0.12)
	return minf(size, band * 0.5 - 0.012)


func _make_cell(r: int, p: int, v: int) -> Node3D:
	if v == Rules.EMPTY:
		return null
	var n := Node3D.new()
	n.position = _slot_pos(r, p)
	ring_nodes[r].add_child(n)
	var size := marble_size(r)
	if v == Rules.BOLT:
		var m := MeshInstance3D.new()
		m.mesh = Meshes.bolt(size * 0.95)
		m.material_override = Mats.metal(Color(0.62, 0.64, 0.68), 0.32)
		n.add_child(m)
		return n
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 40
	sm.rings = 20
	ball.mesh = sm
	ball.position.z = size * 0.32
	n.add_child(ball)
	if v == Rules.MIRROR:
		# Venice: chrome, tinted with the colour it copies (refresh_mirrors), with a silver bezel
		var mm: ShaderMaterial = Mats.marble(Color(0.8, 0.82, 0.86), -1, size).duplicate()
		ball.material_override = mm
		n.set_meta("mirror", mm)
		var bez := MeshInstance3D.new()
		bez.mesh = Meshes.ring(size * 0.94, size * 1.34, 0.05, 0.012, 48)
		bez.position.z = size * 0.3
		bez.material_override = Mats.metal(Color(0.97, 0.98, 1.0), 0.04)
		n.add_child(bez)
		# a four-point glint on the glass, so a mirror reads at a glance
		for k in 2:
			var g := MeshInstance3D.new()
			var gb := BoxMesh.new()
			gb.size = Vector3(size * 0.07, size * (0.62 if k == 0 else 0.36), 0.004)
			g.mesh = gb
			g.rotation.z = k * PI / 2.0
			g.position = Vector3(-size * 0.34, size * 0.36, size * 1.28)
			g.material_override = Mats.glow(Color(1, 1, 1), 3.0)
			n.add_child(g)
		return n
	if v == Rules.WILD:
		ball.material_override = Mats.marble(Color(0.92, 0.92, 0.95), 5, size, true)
		_socket(n, size, Color(0.85, 0.87, 0.9))
		return n
	var c := Rules.color_of(v)
	if Rules.is_clock(v):
		_clock_face(n, size)
	# colours only by default; Settings > Colour symbols inlays 1.0's symbols
	ball.material_override = Mats.marble(marble_colors[c], c if SaveData.setting("color_symbols") else -1, size)
	if Rules.is_sun(v):
		# Cusco: a gold sun crown; the stone glows when it faces the sun at the top (refresh_mirrors)
		var sm2: ShaderMaterial = Mats.marble(marble_colors[c].darkened(0.25), c if SaveData.setting("color_symbols") else -1, size).duplicate()
		ball.material_override = sm2
		n.set_meta("sun", sm2)
		n.set_meta("sun_color", marble_colors[c])
		_sun_crown(n, size)
		return n
	if Rules.is_key(v):
		_socket(n, size * 1.08, Color(1.0, 0.82, 0.38), true)
	else:
		_socket(n, size, palette[r % palette.size()].darkened(0.45))
	return n


## Cusco's sun stone: a ring of twelve gold rays round its waist.
func _sun_crown(parent: Node3D, size: float) -> void:
	var gold := Mats.metal(Color(1.0, 0.8, 0.36), 0.15)
	var disc := MeshInstance3D.new()
	disc.mesh = Meshes.ring(size * 0.94, size * 1.12, 0.04, 0.01, 40)
	disc.position.z = size * 0.3
	disc.material_override = gold
	parent.add_child(disc)
	for k in 12:
		var a := TAU * k / 12.0
		var ray := MeshInstance3D.new()
		var pm := PrismMesh.new()
		var long := k % 2 == 0
		pm.size = Vector3(size * 0.2, size * (0.34 if long else 0.22), 0.03)
		ray.mesh = pm
		var rr := size * (1.12 + (0.17 if long else 0.11))
		ray.position = Vector3(cos(a) * rr, sin(a) * rr, size * 0.3)
		ray.rotation.z = a - PI / 2.0
		ray.material_override = gold
		parent.add_child(ray)


## Cusco: the sun at the top of the dial (spoke 0), where sun stones count.
func _add_sun_mark() -> void:
	var root := Node3D.new()
	root.name = "SunMark"
	var a := _angle(0)
	var rr := outer + 0.1
	root.position = Vector3(cos(a) * rr, sin(a) * rr, 0.08)
	root.scale = Vector3.ONE * 1.6
	add_child(root)
	var gold := Mats.glow(Color(1.0, 0.78, 0.3), 2.2)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.045
	cm.height = 0.01
	cm.radial_segments = 32
	disc.mesh = cm
	disc.rotation.x = PI / 2.0
	disc.material_override = gold
	root.add_child(disc)
	for k in 12:
		var t := TAU * k / 12.0
		var ray := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.02, 0.035 if k % 2 == 0 else 0.024, 0.008)
		ray.mesh = pm
		var r2 := 0.045 + (0.026 if k % 2 == 0 else 0.02)
		ray.position = Vector3(cos(t) * r2, sin(t) * r2, 0)
		ray.rotation.z = t - PI / 2.0
		ray.material_override = gold
		root.add_child(ray)


## Prague's clock marble: a brass bezel round its waist and a dark clock hand on top, pointing
## clockwise (the way it steps after every turn).
func _clock_face(parent: Node3D, size: float) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.4)
	gold.metallic = 0.9
	gold.roughness = 0.18
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.75, 0.35)
	gold.emission_energy_multiplier = 0.45
	var bezel := MeshInstance3D.new()
	bezel.mesh = Meshes.ring(size * 0.96, size * 1.3, 0.04, 0.01, 40)
	bezel.position.z = size * 0.3
	bezel.material_override = gold
	parent.add_child(bezel)
	# hour and minute hands on the marble's face (pointing to 2 and 12: "time moves on")
	var ink := Mats.metal(Color(0.05, 0.04, 0.035), 0.35)
	for h in [[PI / 3.0, 0.62, 0.2], [0.0, 0.88, 0.14]]:
		var hand := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size * float(h[2]), size * float(h[1]), size * 0.05)
		hand.mesh = bm
		hand.material_override = ink
		var a: float = h[0]
		hand.rotation.z = -a
		hand.position = Vector3(sin(a), cos(a), 0) * size * float(h[1]) * 0.5 + Vector3(0, 0, size * 1.36)
		parent.add_child(hand)
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size * 0.14
	sm.height = size * 0.28
	cap.mesh = sm
	cap.position.z = size * 1.38
	cap.material_override = gold
	parent.add_child(cap)


## The cup a marble sits in; keyed marbles get a raised gold crown with six prongs.
func _socket(parent: Node3D, size: float, col: Color, key := false) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Meshes.ring(size * 0.86, size * (1.24 if key else 1.12), 0.05 if key else 0.03, 0.01, 40)
	m.position.z = -0.004
	m.material_override = Mats.metal(col, 0.22 if key else 0.4)
	parent.add_child(m)
	if key:
		for i in 6:
			var prong := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = size * 0.14
			pm.height = size * 0.28
			prong.mesh = pm
			var a := TAU * i / 6.0 + PI / 6.0
			prong.position = Vector3(cos(a), sin(a), 0) * size * 1.02 + Vector3(0, 0, size * 0.5)
			prong.material_override = Mats.metal(col, 0.15)
			parent.add_child(prong)


func _add_lock(r: int) -> void:
	# padlock badge at the top of the ring (on the dial, not the ring, so it stays put),
	# and the ring itself goes dark like oxidised bronze
	var mi: MeshInstance3D = ring_nodes[r].get_child(0)
	mi.material_override = Mats.brushed(Color(0.38, 0.3, 0.22), 0.55, 0.3)
	# in the gap between the top two slots (as 1.0 drew it), so a marble never sits on it; scaled
	# to the gap, and above the marbles that pass under it while the ring turns
	var rad := hub + band * (r + 0.5)
	var a := _angle(0) - PI / rules.S
	var lock := Node3D.new()
	lock.position = Vector3(cos(a) * rad, sin(a) * rad, 0.22)
	lock.rotation.z = a - PI / 2.0
	lock.scale = Vector3.ONE * clampf((TAU * rad / rules.S - 2.0 * marble_size()) / 0.13, 0.55, 1.0)
	add_child(lock)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.11, 0.09, 0.04)
	body.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.8, 0.4)
	bmat.metallic = 0.85
	bmat.roughness = 0.25
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.75, 0.35)
	bmat.emission_energy_multiplier = 0.35
	body.material_override = bmat
	lock.add_child(body)
	var shackle := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.028
	tm.outer_radius = 0.04
	shackle.mesh = tm
	shackle.rotation.x = PI / 2.0
	shackle.position = Vector3(0, 0.055, 0)
	shackle.material_override = Mats.metal(Color(0.75, 0.76, 0.8), 0.2)
	shackle.name = "Shackle"
	lock.add_child(shackle)
	_locks[r] = lock


## A low hub that never rises above the rings (so the inner marbles stay in view): a knurled
## brass collar around a green enamel face that shows the turns left in ivory numerals.
func _build_hub() -> void:
	var collar := MeshInstance3D.new()
	var p := PackedVector2Array([Vector2(hub * 0.7, 0.088), Vector2(hub * 0.78, 0.095), Vector2(hub - 0.03, 0.088),
		Vector2(hub - 0.018, 0.07), Vector2(hub - 0.018, -0.03)])
	p.reverse()
	collar.mesh = Meshes.lathe(p, 96, hub)
	collar.material_override = Mats.brushed(Color(0.9, 0.72, 0.4), 0.18, 0.35)
	add_child(collar)
	for i in 48:   # knurled edge
		var a := TAU * i / 48.0
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.014, 0.05)
		t.mesh = bm
		t.position = Vector3(cos(a), sin(a), 0) * (hub - 0.017) + Vector3(0, 0, 0.045)
		t.rotation.z = a
		t.material_override = Mats.metal(Color(0.62, 0.47, 0.24), 0.35)
		add_child(t)
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = hub * 0.7
	cm.bottom_radius = hub * 0.7
	cm.height = 0.02
	cm.radial_segments = 64
	face.mesh = cm
	face.rotation.x = PI / 2.0
	face.position.z = 0.082
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = hub_enamel
	enamel.roughness = 0.12
	enamel.clearcoat_enabled = true
	enamel.clearcoat = 1.0
	face.material_override = enamel
	add_child(face)
	hub_label = Label3D.new()
	hub_label.font = _font
	hub_label.font_size = 96
	hub_label.pixel_size = 0.0019
	hub_label.position = Vector3(0, -0.004, 0.094)
	hub_label.modulate = Color(0.98, 0.93, 0.8)
	hub_label.outline_size = 0
	hub_label.shaded = false
	add_child(hub_label)


func set_hub_text(t: String) -> void:
	if hub_label:
		hub_label.text = t


## Which ring is under a point on the dial plane (local XY), or -1.
func ring_at(local: Vector2) -> int:
	var d := local.length()
	if d < hub or d > outer + 0.06:
		return -1
	return clampi(int((d - hub) / band), 0, rules.R - 1)


## Live rotation while dragging (radians, positive = counter-clockwise on screen).
func set_drag(ring: int, angle: float, group: Array) -> void:
	for g in group:
		var r: int = g[0]
		var m: int = g[1]
		ring_nodes[r].rotation.z = -TAU * _offset[r] / rules.S + angle * m


## Snap rings to their notches after a turn; `group` = [[ring, multiplier]...].
func settle(group: Array, d: int, dur := 0.16) -> void:
	for g in group:
		var r: int = g[0]
		_offset[r] = _offset[r] + d * int(g[1])
		var target: float = -TAU * _offset[r] / rules.S
		var tw := create_tween()
		tw.tween_property(ring_nodes[r], "rotation:z", target, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func spring_back(group: Array) -> void:
	settle(group, 0, 0.22)


## Apply a turn result: re-map slot nodes to their new spokes, then burst cleared pins.
func apply(res: Dictionary) -> Array:
	for m in res["moved"]:
		var r: int = m[0]
		var d: int = m[1]
		var old: Array = _slot_of[r]
		var nw := []
		nw.resize(rules.S)
		for p in rules.S:
			nw[(p + d) % rules.S] = old[p]
		_slot_of[r] = nw
	var popped := []
	for b in res["burst"]:
		var n: Node3D = _slot_of[b[0]][b[1]]
		_slot_of[b[0]][b[1]] = null
		if n:
			popped.append([n, b[2]])
	return popped


## Cairo's sand: roll marbles along their rings ([[ring, from spoke, to spoke], ...], in the
## order Rules.settle_sand moved them), remapping the slots. Returns the longest roll in seconds.
func roll(falls: Array) -> float:
	var longest := 0.0
	for f in falls:
		var r: int = f[0]
		var from: int = f[1]
		var to: int = f[2]
		var n: Node3D = _slot_of[r][from]
		_slot_of[r][from] = null
		_slot_of[r][to] = n
		if not n:
			continue
		var a0 := float(posmod(from - int(_offset[r]), rules.S))
		var delta := to - from
		if absi(delta) > rules.S / 2:   # a clock marble stepping past slot 0 goes the short way
			delta -= signi(delta) * rules.S
		var steps := absi(delta)
		var a1 := a0 + float(delta)
		var dur := 0.12 + 0.07 * steps
		longest = maxf(longest, dur)
		var rad := hub + band * (r + 0.5)
		var z := n.position.z
		var tw := n.create_tween()
		tw.tween_method(func(k: float):
			var a := PI / 2.0 - TAU * k / rules.S
			n.position = Vector3(cos(a) * rad, sin(a) * rad, z), a0, a1, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return longest


## Venice: each mirror marble shows the colour of the marble opposite it on its ring (silver glass
## when there is none). Call after anything moves or clears.
func refresh_mirrors() -> void:
	if not rules:
		return
	for r in rules.R:
		for p in rules.S:
			var n: Node3D = _slot_of[r][p]
			if not n or not is_instance_valid(n):
				continue
			if n.has_meta("sun"):
				# Cusco: a sun stone lights up at the top, where it counts
				var sm: ShaderMaterial = n.get_meta("sun")
				var sc: Color = n.get_meta("sun_color")
				sm.set_shader_parameter("base_color", sc if p == 0 else sc.darkened(0.3))
				sm.set_shader_parameter("glow", 0.55 if p == 0 else 0.0)
				continue
			if not n.has_meta("mirror"):
				continue
			var mm: ShaderMaterial = n.get_meta("mirror")
			var c := Rules.mirror_color(rules.cells, rules.S, r, p)
			var col := Color(0.74, 0.76, 0.8)
			if c >= 0:
				col = Color(0.85, 0.87, 0.9).lerp(marble_colors[c], 0.72)
			elif c == -2:
				col = Color(0.92, 0.92, 0.96)
			mm.set_shader_parameter("base_color", col)
			mm.set_shader_parameter("glow", 0.12 if c != -1 else 0.0)


func unlock_ring(r: int) -> void:
	if not _locks.has(r):
		return
	var lock: Node3D = _locks[r]
	_locks.erase(r)
	var mi: MeshInstance3D = ring_nodes[r].get_child(0)
	mi.material_override = Mats.brushed(palette[r % palette.size()], 0.28, 0.7)
	var tw := create_tween()
	var sh: Node3D = lock.get_node("Shackle")
	tw.tween_property(sh, "position:y", 0.09, 0.18)
	tw.tween_property(lock, "position:z", 0.6, 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lock, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(lock.queue_free)


func shake_ring(r: int) -> void:
	var n := ring_nodes[r]
	var base := n.rotation.z
	var tw := create_tween()
	for i in 4:
		tw.tween_property(n, "rotation:z", base + (0.03 if i % 2 == 0 else -0.03), 0.04)
	tw.tween_property(n, "rotation:z", base, 0.04)
	if _locks.has(r):
		var lk: Node3D = _locks[r]
		var t2 := create_tween()
		t2.tween_property(lk, "scale", Vector3.ONE * 1.3, 0.08)
		t2.tween_property(lk, "scale", Vector3.ONE, 0.12)


func color_of_cell(v: int) -> Color:
	if v == Rules.WILD:
		return Color(0.9, 0.95, 1.0)
	var c := Rules.color_of(v)
	return PIN_COLORS[c] if c >= 0 else Color.WHITE
