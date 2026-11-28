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
