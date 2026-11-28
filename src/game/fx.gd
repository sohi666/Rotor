class_name Fx
extends RefCounted
## Small effects (from Cargo Swing), all CPU particles so they look the same on every renderer:
## gem bursts, sparkles, coin showers, fireworks and text pop-ups.

static var _soft: Texture2D
static var _star: Texture2D


## A four-pointed sparkle drawn in code.
static func star_texture() -> Texture2D:
	if _star:
		return _star
	if ResourceLoader.exists("res://assets/fx/star.png"):
		_star = load("res://assets/fx/star.png")
		return _star
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x - n / 2.0 + 0.5) / (n / 2.0)
			var v := (y - n / 2.0 + 0.5) / (n / 2.0)
			var r := sqrt(u * u + v * v)
			var arms := maxf(exp(-abs(u) * 14.0) * exp(-abs(v) * 1.6), exp(-abs(v) * 14.0) * exp(-abs(u) * 1.6))
			var a := clampf(arms + exp(-r * r * 18.0), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_star = ImageTexture.create_from_image(img)
	return _star
static var _mats := {}


## A soft round dot, white in the middle, transparent at the edge.
static func soft_texture() -> Texture2D:
	if _soft:
		return _soft
	if ResourceLoader.exists("res://assets/fx/soft.png"):
		_soft = load("res://assets/fx/soft.png")
		return _soft
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_soft = t
	return t


## Built-in billboard material (vertex colour x texture). A custom particle shader showed plain
## squares for its first frames on the Compatibility renderer (Android, test renders).
static func _material(kind: String, glow := false) -> Material:
	var key := kind + ("+" if glow else "")
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = star_texture() if kind == "star" else soft_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.shadow_to_opacity = false
	_mats[key] = m
	return m


## A tiny particle system on a MultiMesh: billboards in world space, sized and faded
## over their life. (Engine particles drew stray black quads on some renderers.)
class Burst extends MultiMeshInstance3D:
	var emitting := false
	var rate := 0.0              # particles per second while emitting
	var emitter: Node3D          # follow this node (with `offset`) when set
	var offset := Vector3.ZERO
	var shape := "point"         # point, ring, sphere, box
	var extent := Vector3.ZERO
	var dir := Vector3.UP
	var spread := 0.0            # degrees
	var speed := Vector2(1, 1)
	var gravity := Vector3.ZERO
	var damping := 0.0
	var life := 1.0
	var size := Vector2(0.3, 0.3)  # start, end
	var color := Color.WHITE
	var fade_in := 0.12
	var auto_free := false
	var spin := 0.0              # radians/s tumble for mesh particles (0 = billboard quad)
	var _axis: PackedVector3Array
	var _pos: PackedVector3Array
	var _vel: PackedVector3Array
	var _age: PackedFloat32Array
	var _alive: PackedByteArray
	var _acc := 0.0
	var _next := 0

	func setup(count: int, mat: Material, mesh: Mesh = null) -> void:
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		if mesh:
			mm.mesh = mesh
			material_override = mat
		else:
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			q.material = mat
			mm.mesh = q
		mm.instance_count = count
		multimesh = mm
		_pos.resize(count)
		_axis.resize(count)
		_vel.resize(count)
		_age.resize(count)
		_alive.resize(count)
		for i in count:
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3.ZERO))
		custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))

	func origin() -> Vector3:
		return (emitter.global_transform * offset) if emitter and is_instance_valid(emitter) else global_position

	func burst(n: int) -> void:
		for k in n:
			_spawn()

	func _spawn() -> void:
		var i := _next
		_next = (_next + 1) % _alive.size()
		var p := origin()
		match shape:
			"ring":
				var a := randf() * TAU
				var r := randf_range(extent.y, extent.x)
				p += Vector3(cos(a) * r, 0, sin(a) * r)
			"sphere":
				p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf() * extent.x
			"box":
				p += Vector3(randf_range(-extent.x, extent.x), randf_range(-extent.y, extent.y), randf_range(-extent.z, extent.z))
		var d := dir.normalized()
		if spread > 0.0:
			var axis := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
			d = d.rotated(axis, deg_to_rad(randf() * spread)).rotated(dir.normalized(), randf() * TAU)
		_pos[i] = p
		_axis[i] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		_vel[i] = d * randf_range(speed.x, speed.y)
		_age[i] = 0.0
		_alive[i] = 1

	func _process(delta: float) -> void:
		if emitting and rate > 0.0:
			_acc += delta * rate
			while _acc >= 1.0:
				_acc -= 1.0
				_spawn()
		var any := false
		var mm := multimesh
		for i in _alive.size():
			if _alive[i] == 0:
				continue
			_age[i] += delta
			var k := _age[i] / life
			if k >= 1.0:
				_alive[i] = 0
				mm.set_instance_color(i, Color(0, 0, 0, 0))
				continue
			any = true
			_vel[i] += gravity * delta
			_vel[i] *= maxf(0.0, 1.0 - damping * delta)
			_pos[i] += _vel[i] * delta
			var sz := lerpf(size.x, size.y, k)
			var basis := Basis().scaled(Vector3.ONE * sz)
			if spin > 0.0:
				basis = Basis(_axis[i], _age[i] * spin + float(i)) * basis
			mm.set_instance_transform(i, Transform3D(basis, _pos[i]))
			var a := color.a * minf(1.0, k / fade_in) * (1.0 - k)
			mm.set_instance_color(i, Color(color, a))
		if auto_free and not any and not emitting:
			queue_free()


static func _burst(parent: Node, pos: Vector3, kind: String, count: int, life: float, glow := false) -> Burst:
	var b := Burst.new()
	b.setup(count, _material(kind, glow))
	b.life = life
	parent.add_child(b)
	b.position = pos  # top-level: this is a world position
	return b


static func _grow(a: float, b: float) -> Vector2:
	return Vector2(a, b)


## Dust kicked up where a container lands.
static func puff(parent: Node, pos: Vector3, color := Color(0.96, 0.92, 0.84, 0.8)) -> void:
	var b := _burst(parent, pos, "soft", 12, 0.6)
	b.shape = "ring"
	b.extent = Vector3(0.5, 0.32, 0)
	b.dir = Vector3.UP
	b.spread = 70.0
	b.speed = Vector2(0.5, 1.1)
	b.gravity = Vector3(0, -0.5, 0)
	b.damping = 2.5
	b.size = Vector2(0.28, 0.62)
	b.color = color
	b.auto_free = true
	b.burst(12)


## Little stars bursting up, for a ship filled or a level won.
static func sparkles(parent: Node, pos: Vector3, color: Color, amount := 16) -> void:
	var b := _burst(parent, pos, "star", amount, 0.9, true)
	b.dir = Vector3.UP
	b.spread = 55.0
	b.speed = Vector2(2.0, 3.6)
	b.gravity = Vector3(0, -5.0, 0)
	b.size = Vector2(0.3, 0.1)
	b.color = Color(color.lightened(0.3), 1.0)
	b.auto_free = true
	b.burst(amount)


## White water around a hull or a splash on the sea.
static func splash(parent: Node, pos: Vector3, amount := 14) -> void:
	var b := _burst(parent, pos, "soft", amount, 0.7)
	b.shape = "sphere"
	b.extent = Vector3(0.25, 0, 0)
	b.dir = Vector3.UP
	b.spread = 35.0
	b.speed = Vector2(1.4, 2.6)
	b.gravity = Vector3(0, -7.0, 0)
	b.size = Vector2(0.3, 0.15)
	b.color = Color(0.95, 0.99, 1.0, 0.95)
	b.auto_free = true
	b.burst(amount)


## A firework shell bursting in the sky.
static func firework(parent: Node, pos: Vector3, color: Color, scale := 1.0) -> void:
	var b := _burst(parent, pos, "star", 46, 1.3, true)
	b.shape = "sphere"
	b.extent = Vector3(0.1, 0, 0)
	b.dir = Vector3.UP
	b.spread = 180.0
	b.speed = Vector2(3.2, 4.2) * scale
	b.gravity = Vector3(0, -2.2, 0) * scale
	b.damping = 1.6
	b.size = Vector2(0.26, 0.06) * scale
	b.color = Color(color.lightened(0.2), 1.0)
	b.auto_free = true
	b.burst(46)


## Floating text ("Nice!") that pops, rises and fades.
static func popup(parent: Node, pos: Vector3, text: String, color: Color, font: Font, size := 1.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 120
	l.outline_size = 30
	l.modulate = color
	l.outline_modulate = color.darkened(0.55)
	l.pixel_size = 0.0045 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	parent.add_child(l)
	l.global_position = pos
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position", l.position + Vector3(0, 1.1, 0), 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


static var _coin_mesh: Mesh
static var _shard_mesh: Mesh


static func _mesh_burst(parent: Node, pos: Vector3, kind: String, count: int, life: float) -> Burst:
	var b := Burst.new()
	var mat: Material
	var mesh: Mesh
	if kind == "coin":
		if not _coin_mesh:
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 0.12
			c.radial_segments = 20
			c.rings = 1
			_coin_mesh = c
		mesh = _coin_mesh
		if not _mats.has("coin"):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.78, 0.32)
			m.metallic = 1.0
			m.roughness = 0.22
			m.emission_enabled = true
			m.emission = Color(0.6, 0.4, 0.1)
			m.emission_energy_multiplier = 0.4
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = false
			_mats["coin"] = m
		mat = _mats["coin"]
	else:
		if not _shard_mesh:
			_shard_mesh = Meshes.gem(4, 0.5, 0.5, 0.9, 0.2)
		mesh = _shard_mesh
		if not _mats.has("shard"):
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.vertex_color_use_as_albedo = true
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_mats["shard"] = m
		mat = _mats["shard"]
	b.setup(count, mat, mesh)
	b.life = life
	parent.add_child(b)
	b.position = pos
	return b


## Gems shattering into glinting shards when a spoke opens.
static func gem_burst(parent: Node, pos: Vector3, color: Color) -> void:
	var b := _mesh_burst(parent, pos, "shard", 14, 0.75)
	b.shape = "sphere"
	b.extent = Vector3(0.03, 0, 0)
	b.dir = Vector3(0, 0, 1)
	b.spread = 85.0
	b.speed = Vector2(0.9, 2.0)
	b.gravity = Vector3(0, -3.0, 0)
	b.damping = 1.5
	b.size = Vector2(0.13, 0.04)
	b.spin = 14.0
	b.color = Color(color.lightened(0.12) * 1.6, 1.0)
	b.fade_in = 0.01
	b.auto_free = true
	b.burst(14)


## Gold coins tumbling out of an opened lock.
static func coin_shower(parent: Node, pos: Vector3, amount := 40) -> void:
	var b := _mesh_burst(parent, pos, "coin", amount, 1.7)
	b.shape = "sphere"
	b.extent = Vector3(0.2, 0, 0)
	b.dir = Vector3(0, 1, 0.5)
	b.spread = 55.0
	b.speed = Vector2(2.6, 4.6)
	b.gravity = Vector3(0, -7.0, 0)
	b.size = Vector2(0.17, 0.17)
	b.spin = 9.0
	b.color = Color(1, 1, 1, 1)
	b.fade_in = 0.01
	b.auto_free = true
	b.burst(amount)


## A burst of coloured shards high on the door (replaces sparkle fireworks in the vault).
static func shard_firework(parent: Node, pos: Vector3, color: Color, scale := 1.0) -> void:
	var b := _mesh_burst(parent, pos, "shard", 30, 1.2)
	b.shape = "sphere"
	b.extent = Vector3(0.05, 0, 0)
	b.dir = Vector3.UP
	b.spread = 180.0
	b.speed = Vector2(2.4, 3.4) * scale
	b.gravity = Vector3(0, -2.4, 0) * scale
	b.damping = 1.4
	b.size = Vector2(0.11, 0.03) * scale
	b.spin = 10.0
	b.color = Color(color.lightened(0.1) * 1.6, 1.0)
	b.fade_in = 0.01
	b.auto_free = true
	b.burst(30)
