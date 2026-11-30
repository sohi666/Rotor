class_name Treasures
extends RefCounted
## The wings' treasures, built in code. Montréal: the Mount Royal Egg.

static var _enamel: Shader


## Guilloché enamel: engine-turned waves under a deep translucent glaze.
static func enamel(color: Color) -> ShaderMaterial:
	if not _enamel:
		_enamel = Shader.new()
		_enamel.code = """
shader_type spatial;
uniform vec4 glaze : source_color = vec4(0.1, 0.22, 0.6, 1.0);
void fragment() {
	float waves = sin(UV.y * 180.0 + sin(UV.x * 6.2831 * 12.0) * 2.2);
	float rings = sin(UV.x * 6.2831 * 48.0) * 0.5 + 0.5;
	float pat = smoothstep(-0.2, 0.9, waves) * 0.6 + rings * 0.15;
	ALBEDO = glaze.rgb * (0.55 + pat * 0.55);
	METALLIC = 0.35;
	ROUGHNESS = 0.06;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.02;
	EMISSION = glaze.rgb * pat * 0.08;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _enamel
	m.set_shader_parameter("glaze", color)
	return m


static func egg(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "MountRoyalEgg"
	var h := 0.62 * scale
	var w := 0.4 * scale
	# egg profile, standing on its blunt end (Y up): lathe makes it around Z, so rotate
	var p := PackedVector2Array()
	for i in 33:
		var t := float(i) / 32.0           # 0 bottom .. 1 top
		var z := -h * 0.5 + h * t
		var r := w * sqrt(maxf(0.0, sin(t * PI))) * (1.0 - 0.18 * t)
		p.append(Vector2(maxf(r, 0.001), z))
	var shell := MeshInstance3D.new()
	shell.mesh = Meshes.lathe(p, 96, w)
	shell.material_override = enamel(Color(0.08, 0.2, 0.62))
	shell.rotation.x = -PI / 2.0
	root.add_child(shell)
	var gold := Mats.metal(Color(1.0, 0.79, 0.38), 0.14)
	# vertical gold bands (meridians) and gem studs
	for k in 8:
		var band := MeshInstance3D.new()
		var bp := PackedVector2Array()
		for i in 33:
			var t := float(i) / 32.0
			var z := -h * 0.5 + h * t
			var r := w * sqrt(maxf(0.0, sin(t * PI))) * (1.0 - 0.18 * t) + 0.004 * scale
			bp.append(Vector2(maxf(r, 0.001), z))
		band.mesh = Meshes.lathe(bp, 1, w, 0.035, TAU * k / 8.0)
		band.material_override = gold
		band.rotation.x = -PI / 2.0
		root.add_child(band)
	for row in [0.3, 0.5, 0.7]:
		var z: float = -h * 0.5 + h * row
		var r: float = w * sqrt(sin(row * PI)) * (1.0 - 0.18 * row) + 0.01 * scale
		# horizontal gold ring
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.006 * scale
		tm.outer_radius = r + 0.008 * scale
		tm.rings = 64
		ring.mesh = tm
		ring.position.y = z
		ring.material_override = gold
		root.add_child(ring)
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			var g := MeshInstance3D.new()
			g.mesh = Meshes.gem(16, 0.022 * scale, 0.5, 0.6, 0.5)
			g.material_override = Mats.gem(Color("#E5483B") if int(row * 10) % 2 == 1 else Color(0.92, 0.95, 1.0), 0.5)
			g.position = Vector3(cos(a) * r, z, sin(a) * r)
			g.look_at_from_position(g.position, g.position * 2.0, Vector3.UP)
			g.rotate_object_local(Vector3.UP, PI)
			root.add_child(g)
	# crown with a ruby
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045 * scale
	cm.bottom_radius = 0.07 * scale
	cm.height = 0.05 * scale
	crown.mesh = cm
	crown.position.y = h * 0.5 + 0.005 * scale
	crown.material_override = gold
	root.add_child(crown)
	var ruby := MeshInstance3D.new()
	ruby.mesh = Meshes.gem(24, 0.05 * scale, 0.5, 0.8, 0.55)
	ruby.material_override = Mats.gem(Color("#E5483B"), 0.6)
	ruby.rotation.x = -PI / 2.0
	ruby.position.y = h * 0.5 + 0.06 * scale
	root.add_child(ruby)
	# stand: three gold legs on a round base
	var base := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.16 * scale
	bc.bottom_radius = 0.19 * scale
	bc.height = 0.04 * scale
	base.mesh = bc
	base.position.y = -h * 0.5 - 0.09 * scale
	base.material_override = gold
	root.add_child(base)
	for k in 3:
		var a := TAU * k / 3.0
		var leg := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.012 * scale
		lc.bottom_radius = 0.016 * scale
		lc.height = 0.12 * scale
		leg.mesh = lc
		leg.position = Vector3(cos(a) * 0.1 * scale, -h * 0.5 - 0.035 * scale, sin(a) * 0.1 * scale)
		leg.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
		leg.material_override = gold
		root.add_child(leg)
	return root


## The treasure of a wing (Wings.DATA "treasure").
static func make(kind: String, scale := 1.0) -> Node3D:
	if kind == "scarab":
		return scarab(scale)
	if kind == "fan":
		return fan(scale)
	if kind == "astrolabe":
		return astrolabe(scale)
	if kind == "chandelier":
		return chandelier(scale)
	if kind == "sundisc":
		return sundisc(scale)
	return egg(scale)


static func _ellipsoid(size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 32
	sm.rings = 16
	m.mesh = sm
	m.scale = size
	m.position = pos
	m.rotation = rot
	m.material_override = mat
	return m


## Cairo's treasure: a pectoral scarab facing the viewer (head up), gold body with lapis wing
## cases, spread wings in bands of gold, turquoise and lapis, raising a carnelian sun disc; on a
## gold stand with a lapis band.
static func scarab(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "ScarabOfThebes"
	var s := scale
	var gold := Mats.metal(Color(1.0, 0.8, 0.38), 0.16)
	var lapis := enamel(Color(0.1, 0.2, 0.62))
	var turq := enamel(Color(0.18, 0.66, 0.66))
	var carnelian := Mats.gem(Color("#D2462A"), 0.5)
	# body and head
	root.add_child(_ellipsoid(Vector3(0.24, 0.3, 0.14) * s, gold, Vector3(0, 0, 0)))
	root.add_child(_ellipsoid(Vector3(0.115, 0.27, 0.08) * s, lapis, Vector3(-0.058 * s, -0.02 * s, 0.045 * s)))
	root.add_child(_ellipsoid(Vector3(0.115, 0.27, 0.08) * s, lapis, Vector3(0.058 * s, -0.02 * s, 0.045 * s)))
	root.add_child(_ellipsoid(Vector3(0.14, 0.09, 0.08) * s, gold, Vector3(0, 0.17 * s, 0.02 * s)))
	root.add_child(_ellipsoid(Vector3(0.18, 0.05, 0.05) * s, gold, Vector3(0, 0.215 * s, 0.03 * s)))
	# spread wings: a fan of feathers each side, lapis / turquoise / gold, gold coverts at the root
	var root_mat := gold
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.09 * s, 0.03 * s, 0.0)
		root.add_child(wing)
		for k in 9:
			var t := float(k) / 8.0
			var ang := deg_to_rad(lerpf(28.0, -34.0, t))
			var length := lerpf(0.44, 0.24, absf(t - 0.25) / 0.75) * s
			var mats := [lapis, turq, gold]
			var f := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(length, 0.05 * s, 0.022 * s)
			f.mesh = fb
			f.material_override = mats[k % 3]
			f.position = Vector3(side * cos(ang) * length * 0.5, sin(ang) * length * 0.5, 0.004 * k * s)
			f.rotation.z = side * ang if side > 0 else -ang
			wing.add_child(f)
		var cov := _ellipsoid(Vector3(0.16, 0.12, 0.05) * s, root_mat, Vector3(side * 0.06 * s, 0.0, 0.05 * s))
		wing.add_child(cov)
	for side in [-1.0, 1.0]:
		# legs reaching up to the sun disc
		var leg := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.012 * s
		lc.bottom_radius = 0.016 * s
		lc.height = 0.16 * s
		leg.mesh = lc
		leg.position = Vector3(side * 0.07 * s, 0.25 * s, 0.03 * s)
		leg.rotation.z = -side * 0.5
		leg.material_override = gold
		root.add_child(leg)
	# the sun disc, carnelian in a gold rim
	var disc := MeshInstance3D.new()
	var dc := CylinderMesh.new()
	dc.top_radius = 0.1 * s
	dc.bottom_radius = 0.1 * s
	dc.height = 0.035 * s
	disc.mesh = dc
	disc.rotation.x = PI / 2.0
	disc.position = Vector3(0, 0.38 * s, 0.03 * s)
	disc.material_override = carnelian
	root.add_child(disc)
	var rim := MeshInstance3D.new()
	rim.mesh = Meshes.ring(0.1 * s, 0.12 * s, 0.04 * s, 0.006 * s, 48)
	rim.position = Vector3(0, 0.38 * s, 0.015 * s)
	rim.material_override = gold
	root.add_child(rim)
	# stand: gold block with a lapis band
	for k in 2:
		var st := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.34 * s, (0.05 if k == 0 else 0.018) * s, 0.16 * s)
		st.mesh = sb
		st.position = Vector3(0, (-0.3 if k == 0 else -0.265) * s, 0)
		st.material_override = gold if k == 0 else lapis
		root.add_child(st)
	var post := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.02 * s
	pc.bottom_radius = 0.03 * s
	pc.height = 0.14 * s
	post.mesh = pc
	post.position.y = -0.2 * s
	post.material_override = gold
	root.add_child(post)
	return root


## Kyoto's treasure: a folding fan of gold leaf on black-lacquer ribs, with a jade rivet and
## tassel and a red-lacquer sun, standing open on a small lacquered stand (faces the viewer).
static func fan(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "CraneFan"
	var s := scale
	var gold := Mats.metal(Color(1.0, 0.82, 0.42), 0.22)
	var lacquer := StandardMaterial3D.new()
	lacquer.albedo_color = Color(0.04, 0.03, 0.03)
	lacquer.roughness = 0.12
	lacquer.clearcoat_enabled = true
	lacquer.clearcoat = 1.0
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.72, 0.08, 0.06)
	red.roughness = 0.15
	red.clearcoat_enabled = true
	red.clearcoat = 1.0
	var jade := enamel(Color(0.2, 0.62, 0.42))
	var pivot := Vector3(0, -0.2 * s, 0)
	var spread := deg_to_rad(150.0)
	var ribs := 15
	var inner := 0.12 * s
	var outer := 0.48 * s
	# gold leaf: one panel per gap between ribs, pleated (alternately tilted)
	for i in ribs - 1:
		var a0 := PI / 2.0 - spread / 2.0 + spread * i / (ribs - 1)
		var a1 := PI / 2.0 - spread / 2.0 + spread * (i + 1) / (ribs - 1)
		var am := (a0 + a1) / 2.0
		var leaf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := 2.0 * outer * sin((a1 - a0) / 2.0)
		bm.size = Vector3(w * 1.02, outer - inner, 0.006 * s)
		leaf.mesh = bm
		leaf.material_override = gold
		var mid := (inner + outer) / 2.0
		leaf.position = pivot + Vector3(cos(am) * mid, sin(am) * mid, 0.004 * s)
		leaf.rotation.z = am - PI / 2.0
		leaf.rotation.y = 0.18 if i % 2 == 0 else -0.18
		root.add_child(leaf)
	# the red sun on the leaf
	var sun := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.075 * s
	sc.bottom_radius = 0.075 * s
	sc.height = 0.01 * s
	sun.mesh = sc
	sun.rotation.x = PI / 2.0
	sun.position = pivot + Vector3(0.12 * s, 0.33 * s, 0.03 * s)
	sun.material_override = red
	root.add_child(sun)
	# black-lacquer ribs from the rivet to the rim
	for i in ribs:
		var a := PI / 2.0 - spread / 2.0 + spread * i / (ribs - 1)
		var rib := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.014 * s, outer + 0.02 * s, 0.012 * s)
		rib.mesh = rb
		rib.material_override = lacquer
		rib.position = pivot + Vector3(cos(a), sin(a), 0) * (outer / 2.0) + Vector3(0, 0, 0.012 * s)
		rib.rotation.z = a - PI / 2.0
		root.add_child(rib)
	# jade rivet and tassel
	var rivet := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.03 * s
	rc.bottom_radius = 0.03 * s
	rc.height = 0.03 * s
	rivet.mesh = rc
	rivet.rotation.x = PI / 2.0
	rivet.position = pivot + Vector3(0, 0, 0.02 * s)
	rivet.material_override = jade
	root.add_child(rivet)
	var tassel := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.01 * s
	tc.bottom_radius = 0.025 * s
	tc.height = 0.12 * s
	tassel.mesh = tc
	tassel.position = pivot + Vector3(0, -0.08 * s, 0.02 * s)
	tassel.material_override = jade
	root.add_child(tassel)
	# lacquered stand
	var stand := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.36 * s, 0.05 * s, 0.14 * s)
	stand.mesh = sb
	stand.position = pivot + Vector3(0, -0.15 * s, 0)
	stand.material_override = lacquer
	root.add_child(stand)
	return root


## Prague's treasure: an astrolabe standing upright: a gilded mater with a blue-enamel plate and
## engraved circles, a pierced rete with star pointers, an alidade across, and the throne and
## ring it hangs from, on a small gilt stand (faces the viewer).
static func astrolabe(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Astrolabe"
	var s := scale
	var gold := Mats.metal(Color(1.0, 0.8, 0.4), 0.2)
	var dark := Mats.metal(Color(0.62, 0.47, 0.24), 0.35)
	var blue := enamel(Color(0.08, 0.16, 0.5))
	var c := Vector3(0, 0.05 * s, 0)
	# mater (rim) and plate
	var rim := MeshInstance3D.new()
	rim.mesh = Meshes.ring(0.27 * s, 0.32 * s, 0.04 * s, 0.008 * s, 64)
	rim.position = c
	rim.material_override = gold
	root.add_child(rim)
	var plate := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.27 * s
	pc.bottom_radius = 0.27 * s
	pc.height = 0.02 * s
	pc.radial_segments = 64
	plate.mesh = pc
	plate.rotation.x = PI / 2.0
	plate.position = c
	plate.material_override = blue
	root.add_child(plate)
	# engraved circles (almucantars) and the tropic rings
	for k in 4:
		var e := MeshInstance3D.new()
		var rr := (0.07 + 0.05 * k) * s
		e.mesh = Meshes.ring(rr, rr + 0.006 * s, 0.004 * s, 0.002 * s, 48)
		e.position = c + Vector3(0, (0.02 * k - 0.02) * s, 0.012 * s)
		e.material_override = gold
		root.add_child(e)
	# hour ticks on the rim
	for k in 24:
		var a := TAU * k / 24.0
		var t := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.006 * s, (0.03 if k % 6 == 0 else 0.018) * s, 0.01 * s)
		t.mesh = tb
		t.position = c + Vector3(cos(a), sin(a), 0) * 0.29 * s + Vector3(0, 0, 0.025 * s)
		t.rotation.z = a - PI / 2.0
		t.material_override = dark
		root.add_child(t)
	# rete: an off-centre ecliptic ring with flame-shaped star pointers
	var ecl := MeshInstance3D.new()
	ecl.mesh = Meshes.ring(0.15 * s, 0.17 * s, 0.01 * s, 0.003 * s, 48)
	ecl.position = c + Vector3(0, 0.06 * s, 0.03 * s)
	ecl.material_override = gold
	root.add_child(ecl)
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var star := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.03 * s, 0.07 * s, 0.008 * s)
		star.mesh = pm
		star.position = c + Vector3(cos(a), sin(a), 0) * 0.2 * s + Vector3(0, 0, 0.032 * s)
		star.rotation.z = a - PI / 2.0
		star.material_override = gold
		root.add_child(star)
	# alidade across the face, with a pin
	var ali := MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(0.6 * s, 0.025 * s, 0.01 * s)
	ali.mesh = ab
	ali.rotation.z = 0.5
	ali.position = c + Vector3(0, 0, 0.042 * s)
	ali.material_override = dark
	root.add_child(ali)
	var pin := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.022 * s
	sp.height = 0.044 * s
	pin.mesh = sp
	pin.position = c + Vector3(0, 0, 0.05 * s)
	pin.material_override = gold
	root.add_child(pin)
	# throne and hanging ring on top
	var throne := MeshInstance3D.new()
	var thb := BoxMesh.new()
	thb.size = Vector3(0.1 * s, 0.07 * s, 0.03 * s)
	throne.mesh = thb
	throne.position = c + Vector3(0, 0.34 * s, 0)
	throne.material_override = gold
	root.add_child(throne)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.03 * s
	tm.outer_radius = 0.042 * s
	ring.mesh = tm
	ring.rotation.x = PI / 2.0
	ring.position = c + Vector3(0, 0.41 * s, 0)
	ring.material_override = gold
	root.add_child(ring)
	# stand
	var post := MeshInstance3D.new()
	var pcy := CylinderMesh.new()
	pcy.top_radius = 0.02 * s
	pcy.bottom_radius = 0.03 * s
	pcy.height = 0.08 * s
	post.mesh = pcy
	post.position = c + Vector3(0, -0.36 * s, 0)
	post.material_override = gold
	root.add_child(post)
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.3 * s, 0.04 * s, 0.14 * s)
	base.mesh = bb
	base.position = c + Vector3(0, -0.41 * s, 0)
	base.material_override = dark
	root.add_child(base)
	return root


## Venice's treasure: a small Murano glass chandelier: a stacked column of clear and rose glass
## bulbs on a gilt stem, six curling glass arms each holding a cup and a candle flame, glass drops
## hanging below and a crown of glass leaves (it hangs from a gilt hook; the hall sways it).
static func chandelier(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Chandelier"
	var s := scale
	var gold := Mats.metal(Color(1.0, 0.8, 0.42), 0.18)
	var clear := _glass(Color(0.85, 0.93, 1.0, 0.42), 0.15)
	var rose := _glass(Color(1.0, 0.45, 0.55, 0.6), 0.35)
	var amber := _glass(Color(1.0, 0.66, 0.25, 0.6), 0.35)
	var flame := Mats.glow(Color(1.0, 0.78, 0.4), 2.6)
	# the column: a lathe of bulbs, standing up
	var prof := PackedVector2Array()
	var pts := [[0.0, -0.3], [0.035, -0.29], [0.05, -0.25], [0.02, -0.21], [0.075, -0.15], [0.09, -0.09],
		[0.06, -0.04], [0.025, -0.02], [0.06, 0.03], [0.07, 0.08], [0.03, 0.12], [0.02, 0.2], [0.04, 0.24],
		[0.012, 0.3], [0.0, 0.31]]
	for q in pts:
		prof.append(Vector2(q[0] * s, q[1] * s))
	var col := MeshInstance3D.new()
	col.mesh = Meshes.lathe(prof, 32)
	col.rotation.x = -PI / 2.0
	col.material_override = clear
	root.add_child(col)
	# rose glass collar and gilt bobeches on the column
	for y in [-0.09, 0.08]:
		var c := MeshInstance3D.new()
		c.mesh = Meshes.ring(0.04 * s, (0.1 if y < 0 else 0.08) * s, 0.02 * s, 0.006 * s, 40)
		c.rotation.x = -PI / 2.0
		c.position.y = y * s
		c.material_override = rose if y < 0 else gold
		root.add_child(c)
	# six arms: curling glass tubes out and up to a cup with a candle
	for k in 6:
		var a := TAU * k / 6.0
		var dir := Vector3(cos(a), 0, sin(a))
		var arm := Node3D.new()
		root.add_child(arm)
		# a continuous glass tube: overlapping beads along an S-curve, with a coloured knot halfway
		var steps := 18
		for i in steps:
			var t := float(i) / (steps - 1)
			var rr := (0.05 + 0.2 * t) * s
			var yy := (-0.1 - 0.08 * sin(t * PI) + 0.06 * t) * s
			var b := MeshInstance3D.new()
			var sp := SphereMesh.new()
			var knot := i == steps / 2
			sp.radius = (0.03 if knot else 0.016 - 0.004 * t) * s
			sp.height = sp.radius * 2.0
			sp.radial_segments = 12
			sp.rings = 6
			b.mesh = sp
			b.position = dir * rr + Vector3(0, yy, 0)
			b.material_override = (amber if k % 2 == 0 else rose) if knot else clear
			arm.add_child(b)
		var tip := dir * 0.25 * s + Vector3(0, -0.04 * s, 0)
		var cup := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045 * s
		cm.bottom_radius = 0.015 * s
		cm.height = 0.04 * s
		cm.radial_segments = 16
		cup.mesh = cm
		cup.position = tip + Vector3(0, 0.02 * s, 0)
		cup.material_override = rose if k % 2 == 0 else amber
		root.add_child(cup)
		var candle := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.012 * s
		cc.bottom_radius = 0.012 * s
		cc.height = 0.07 * s
		candle.mesh = cc
		candle.position = tip + Vector3(0, 0.07 * s, 0)
		candle.material_override = Mats.flat(Color(0.97, 0.94, 0.86), 0.5)
		root.add_child(candle)
		var f := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.013 * s
		fm.height = 0.04 * s
		f.mesh = fm
		f.position = tip + Vector3(0, 0.12 * s, 0)
		f.material_override = flame
		root.add_child(f)
		# a glass drop under each arm's elbow
		var drop := MeshInstance3D.new()
		drop.mesh = Meshes.gem(8, 0.02 * s, 0.4, 1.4)
		drop.position = dir * 0.15 * s + Vector3(0, -0.2 * s, 0)
		drop.rotation.x = PI / 2.0
		drop.material_override = clear
		root.add_child(drop)
		# crown leaf
		var leaf := MeshInstance3D.new()
		leaf.mesh = Meshes.gem(6, 0.018 * s, 0.4, 2.2)
		leaf.position = dir * 0.055 * s + Vector3(0, 0.2 * s, 0)
		leaf.rotation = Vector3(-PI / 2.0, 0, 0)
		leaf.rotate(Vector3(-dir.z, 0, dir.x).normalized(), -0.45)
		leaf.material_override = amber if k % 2 == 0 else rose
		root.add_child(leaf)
	# hook and ring on top
	var hook := MeshInstance3D.new()
	hook.mesh = Meshes.ring(0.025 * s, 0.035 * s, 0.01 * s, 0.003 * s, 32)
	hook.position.y = 0.34 * s
	hook.material_override = gold
	root.add_child(hook)
	return root


## Blown glass: see-through, glossy, with a faint glow in its own colour (alpha = how clear).
static func _glass(color: Color, glow := 0.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.0
	m.roughness = 0.03
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.8
	m.rim_tint = 0.5
	m.emission_enabled = true
	m.emission = Color(color.r, color.g, color.b)
	m.emission_energy_multiplier = glow
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.01
	return m


## Cusco's treasure: the sun disc of the Coricancha: a hammered gold disc with a raised boss, a
## turquoise ring, and a crown of rays (straight and wavy, alternating), upright on a stone base.
static func sundisc(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "SunDisc"
	var s := scale
	var gold := Mats.metal(Color(1.0, 0.76, 0.3), 0.3).duplicate()
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.28)
	gold.emission_energy_multiplier = 0.35
	var bright := Mats.metal(Color(1.0, 0.86, 0.48), 0.1).duplicate()
	bright.emission_enabled = true
	bright.emission = Color(1.0, 0.8, 0.4)
	bright.emission_energy_multiplier = 0.4
	var turq := enamel(Color(0.05, 0.55, 0.55))
	var c := Vector3(0, 0.1 * s, 0)
	# the disc (a lathe profile facing the viewer: rim, dished field, raised boss)
	var prof := PackedVector2Array()
	for q in [[0.0, 0.05], [0.06, 0.048], [0.08, 0.035], [0.1, 0.02], [0.13, 0.018], [0.15, 0.024], [0.16, 0.012], [0.2, 0.01], [0.215, 0.02], [0.225, 0.0]]:
		prof.append(Vector2(q[0] * s, q[1] * s))
	var disc := MeshInstance3D.new()
	disc.mesh = Meshes.lathe(prof, 64)
	disc.position = c
	disc.material_override = gold
	root.add_child(disc)
	var back := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.225 * s
	bc.bottom_radius = 0.225 * s
	bc.height = 0.012 * s
	bc.radial_segments = 64
	back.mesh = bc
	back.rotation.x = PI / 2.0
	back.position = c + Vector3(0, 0, -0.006 * s)
	back.material_override = gold
	root.add_child(back)
	var boss := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.07 * s
	bsm.height = 0.14 * s
	boss.mesh = bsm
	boss.scale = Vector3(1, 1, 0.35)
	boss.position = c + Vector3(0, 0, 0.03 * s)
	boss.material_override = bright
	root.add_child(boss)
	# turquoise ring and dotted gold beads
	var ring := MeshInstance3D.new()
	ring.mesh = Meshes.ring(0.165 * s, 0.195 * s, 0.012 * s, 0.003 * s, 64)
	ring.position = c + Vector3(0, 0, 0.012 * s)
	ring.material_override = turq
	root.add_child(ring)
	for k in 24:
		var a := TAU * k / 24.0
		var bead := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.008 * s
		sp.height = 0.016 * s
		bead.mesh = sp
		bead.position = c + Vector3(cos(a), sin(a), 0) * 0.21 * s + Vector3(0, 0, 0.018 * s)
		bead.material_override = bright
		root.add_child(bead)
	# rays: 16, straight (long) and wavy (three short segments) in turn
	for k in 16:
		var a := TAU * k / 16.0
		var dir := Vector3(cos(a), sin(a), 0)
		if k % 2 == 0:
			var ray := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.05 * s, 0.16 * s, 0.012 * s)
			ray.mesh = pm
			ray.position = c + dir * 0.3 * s
			ray.rotation.z = a - PI / 2.0
			ray.material_override = gold
			root.add_child(ray)
		else:
			var ray := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.034 * s, 0.09 * s, 0.01 * s)
			ray.mesh = pm
			ray.position = c + dir * 0.265 * s
			ray.rotation.z = a - PI / 2.0
			ray.material_override = bright
			root.add_child(ray)
	# stone base
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.22 * s, 0.07 * s, 0.1 * s)
	base.mesh = bb
	base.position = c + Vector3(0, -0.4 * s, 0)
	base.material_override = Mats.flat(Color(0.18, 0.16, 0.15), 0.5)
	root.add_child(base)
	var post := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(0.04 * s, 0.1 * s, 0.03 * s)
	post.mesh = pb
	post.position = c + Vector3(0, -0.32 * s, -0.01 * s)
	post.material_override = bright
	root.add_child(post)
	return root
