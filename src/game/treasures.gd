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
	return scarab(scale) if kind == "scarab" else egg(scale)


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
