class_name Vault
extends Node3D
## The Montréal wing's room: an Art Deco bank vault. A round steel vault door with a fluted
## brass sunburst bezel around the dial, walnut panelling with brass trims, a marble floor,
## warm sconces. Lit by the ballroom HDRI (reflections in the brass) and three lights.

var camera: Camera3D
var dial_anchor: Node3D
var door: Node3D
var hinge: Node3D
var interior: Node3D
var treasure_spot: Node3D
var inner_light: OmniLight3D
var rim_light: OmniLight3D
var bolts: Array[Node3D] = []
var env: Environment

const DOOR_R := 1.72

var look: Dictionary = Wings.get_data("montreal")


func build(wing := "montreal") -> void:
	look = Wings.get_data(wing)
	var hdri: String = look["hdri"]
	if not ResourceLoader.exists(hdri):
		hdri = "res://assets/hdri/ballroom.hdr"
	_environment(hdri)
	_lights()
	_wall()
	_door()
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.position = Vector3(0, -0.12, 4.6)
	camera.rotation.x = deg_to_rad(1.2)
	add_child(camera)
	camera.current = true
	Fit.watch(camera, 34.0)   # tablets: keep the whole vault in frame


func _environment(hdri: String) -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load(hdri)
	pm.energy_multiplier = 0.9
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.035, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.05
	we.environment = env
	add_child(we)


func _lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.76)
	key.light_energy = 1.15
	key.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-28), 0)
	key.shadow_enabled = true
	key.shadow_blur = 1.5
	add_child(key)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.75, 0.82, 1.0)
	fill.light_energy = 0.6
	fill.omni_range = 9.0
	fill.position = Vector3(2.6, -1.6, 3.6)
	add_child(fill)
	# a warm point near the camera: glints on gems and brass bevels
	rim_light = OmniLight3D.new()
	rim_light.light_color = Color(1.0, 0.86, 0.6)
	rim_light.light_energy = 1.2
	rim_light.omni_range = 6.0
	rim_light.position = Vector3(-1.2, 1.8, 3.2)
	add_child(rim_light)


## A Poly Haven material from a wing's [slug, uv, tint]; falls back to the Montréal one if the
## texture is not in the build yet.
func _pbr(spec: Array, rough := 1.0) -> Material:
	var slug: String = spec[0]
	if not ResourceLoader.exists("res://assets/textures/%s/diff.jpg" % slug):
		return Mats.flat(Color(spec[2]).darkened(0.2), 0.7)
	return Mats.pbr(slug, spec[1], spec[2], -1.0, rough)


func _wall() -> void:
	# walnut panelling behind, with brass pilasters; marble floor at the bottom
	var wall := MeshInstance3D.new()
	wall.mesh = Meshes.plane_with_hole(9, 12, DOOR_R + 0.3, 128, 3.0)
	wall.material_override = _pbr(look["wall"])
	wall.position = Vector3(0, 0, -0.55)
	add_child(wall)
	_interior()
	for x in [-2.35, 2.35]:
		var pil := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 12, 0.12)
		pil.mesh = bm
		pil.position = Vector3(x, 0, -0.45)
		pil.material_override = Mats.brushed(Color(look["trim"]).darkened(0.08), 0.3, 0.4)
		add_child(pil)
	# horizontal brass trims (Art Deco bands)
	for y in [3.05, 3.2, -3.05]:
		var tr := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(9, 0.05, 0.06)
		tr.mesh = bm2
		tr.position = Vector3(0, y, -0.48)
		tr.material_override = Mats.metal(look["trim"], 0.25)
		add_child(tr)
	var floor := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(9, 5)
	floor.mesh = fm
	floor.material_override = _pbr(look["floor"], 0.6)
	floor.position = Vector3(0, -3.2, 1.6)
	add_child(floor)


func _door() -> void:
	hinge = Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(DOOR_R + 0.06, 0, 0)
	add_child(hinge)
	door = Node3D.new()
	door.name = "Door"
	door.position = Vector3(-DOOR_R - 0.06, 0, 0)
	hinge.add_child(door)
	# hinge barrels on the frame
	for y in [-1.0, 1.0]:
		var hb := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.09
		cm2.bottom_radius = 0.09
		cm2.height = 0.5
		hb.mesh = cm2
		hb.position = Vector3(DOOR_R + 0.06, y * 0.9, -0.12)
		hb.material_override = Mats.brushed(Color(0.84, 0.66, 0.36), 0.25, 0.4)
		add_child(hb)
	# frame: a thick steel collar set into the wall
	var collar := MeshInstance3D.new()
	collar.mesh = Meshes.ring(DOOR_R - 0.02, DOOR_R + 0.28, 0.28, 0.05, 160)
	collar.position.z = -0.42
	collar.material_override = Mats.brushed(Color(0.3, 0.31, 0.34), 0.4, 0.3)
	add_child(collar)
	# the door slab
	var slab := MeshInstance3D.new()
	var p := PackedVector2Array([
		Vector2(0.001, -0.2), Vector2(DOOR_R - 0.04, -0.2), Vector2(DOOR_R, -0.16),
		Vector2(DOOR_R, -0.1), Vector2(DOOR_R - 0.05, -0.06), Vector2(0.001, -0.06)])
	slab.mesh = Meshes.lathe(p, 160, DOOR_R)
	slab.material_override = Mats.brushed(look["slab"], 0.34, 0.25)
	door.add_child(slab)
	# engraved Art Deco circles on the door face
	for rr in [1.36, 1.52, 1.56]:
		var g := MeshInstance3D.new()
		g.mesh = Meshes.ring(rr, rr + 0.012, 0.012, 0.004, 160)
		g.position.z = -0.065
		g.material_override = Mats.metal(Color(0.8, 0.63, 0.36), 0.3)
		door.add_child(g)
	# rivets around the door rim
	for i in 32:
		var a := TAU * i / 32.0
		var rv := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.04
		rv.mesh = sm
		rv.position = Vector3(cos(a), sin(a), 0) * (DOOR_R - 0.13) + Vector3(0, 0, -0.055)
		rv.material_override = Mats.metal(Color(0.7, 0.72, 0.76), 0.3)
		door.add_child(rv)
	# Art Deco sunburst bezel around the dial
	var bez := MeshInstance3D.new()
	bez.mesh = Meshes.ring(1.05, 1.3, 0.11, 0.03, 160)
	bez.position.z = -0.05
	bez.material_override = Mats.brushed(look["trim"], 0.22, 0.8)
	door.add_child(bez)
	for i in 48:
		var a := TAU * i / 48.0
		var ray := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var long := i % 2 == 0
		bm.size = Vector3(0.022, 0.26 if long else 0.16, 0.025)
		ray.mesh = bm
		var rr := 1.44 if long else 1.39
		ray.position = Vector3(cos(a), sin(a), 0) * rr + Vector3(0, 0, -0.055)
		ray.rotation.z = a - PI / 2.0
		ray.material_override = Mats.metal(Color(0.84, 0.66, 0.36), 0.28)
		door.add_child(ray)
	# spoke markers on the bezel: where a lined-up spoke opens
	dial_anchor = Node3D.new()
	dial_anchor.name = "DialAnchor"
	door.add_child(dial_anchor)
	# locking bolts that slide out of the rim when a lock opens (win animation)
	for i in 8:
		var a := TAU * i / 8.0 + TAU / 16.0
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.07
		cm.height = 0.34
		b.mesh = cm
		b.rotation.z = a - PI / 2.0
		b.position = Vector3(cos(a), sin(a), 0) * (DOOR_R - 0.05) + Vector3(0, 0, -0.13)
		b.material_override = Mats.brushed(Color(0.8, 0.82, 0.86), 0.2, 0.5)
		door.add_child(b)
		bolts.append(b)


## Spoke markers (small brass arrows) on the bezel for an S-spoke board.
func set_spokes(s: int) -> void:
	for c in dial_anchor.get_children():
		if c.name.begins_with("Marker"):
			c.queue_free()
	for p in s:
		var a := PI / 2.0 - TAU * p / s
		var m := MeshInstance3D.new()
		m.name = "Marker%d" % p
		var pm := PrismMesh.new()
		pm.size = Vector3(0.09, 0.08, 0.04)
		m.mesh = pm
		m.rotation.z = a + PI / 2.0
		m.position = Vector3(cos(a), sin(a), 0) * 1.1 + Vector3(0, 0, 0.07)
		m.material_override = Mats.glow(Color(1.0, 0.82, 0.45), 1.6)
		dial_anchor.add_child(m)


## The lock opens: bolts retract into the door, rim light flares.
func open_bolts() -> void:
	for i in bolts.size():
		var b := bolts[i]
		var a := TAU * i / 8.0 + TAU / 16.0
		var tw := create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(b, "position", Vector3(cos(a), sin(a), 0) * (DOOR_R - 0.32) + Vector3(0, 0, -0.13), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func reset_bolts() -> void:
	for i in bolts.size():
		var a := TAU * i / 8.0 + TAU / 16.0
		bolts[i].position = Vector3(cos(a), sin(a), 0) * (DOOR_R - 0.05) + Vector3(0, 0, -0.13)


## Behind the door: a short steel tunnel, warm light, shelves of gold, a plinth for treasure.
func _interior() -> void:
	interior = Node3D.new()
	interior.name = "Interior"
	add_child(interior)
	var tunnel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = DOOR_R + 0.28
	cm.bottom_radius = DOOR_R + 0.28
	cm.height = 3.2
	cm.cap_top = false
	cm.cap_bottom = false
	cm.flip_faces = true
	tunnel.mesh = cm
	tunnel.rotation.x = PI / 2.0
	tunnel.position = Vector3(0, 0, -2.15)
	tunnel.material_override = Mats.brushed(Color(0.33, 0.33, 0.36), 0.4, 0.3)
	interior.add_child(tunnel)
	var back := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.5, 4.5)
	pm.orientation = PlaneMesh.FACE_Z
	back.mesh = pm
	back.position = Vector3(0, 0, -3.7)
	back.material_override = Mats.pbr("dark_wood", Vector2(2, 2), Color(0.55, 0.42, 0.32))
	interior.add_child(back)
	# shelves with gold bars
	for sy in [-0.55, 0.45]:
		var shelf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.2, 0.06, 0.6)
		shelf.mesh = bm
		shelf.position = Vector3(0, sy, -3.4)
		shelf.material_override = Mats.brushed(Color(0.85, 0.67, 0.37), 0.3, 0.4)
		interior.add_child(shelf)
		for i in 9:
			var bar := MeshInstance3D.new()
			var b2 := BoxMesh.new()
			b2.size = Vector3(0.28, 0.12, 0.42)
			bar.mesh = b2
			var col := i % 3
			bar.position = Vector3(-1.2 + i * 0.3, sy + 0.09 + 0.13 * (1 if (i % 4 == 1) else 0), -3.4 + 0.04 * (col - 1))
			bar.material_override = Mats.metal(Color(1.0, 0.78, 0.34), 0.18)
			interior.add_child(bar)
	# a plinth in the middle for the wing's treasure
	var plinth := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.42
	pc.bottom_radius = 0.5
	pc.height = 1.1
	plinth.mesh = pc
	plinth.position = Vector3(0, -1.25, -2.2)
	plinth.material_override = Mats.pbr("marble_01", Vector2(1, 1), Color(0.95, 0.93, 0.9), -1.0, 0.5)
	interior.add_child(plinth)
	var cushion := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.38
	cc.bottom_radius = 0.4
	cc.height = 0.08
	cushion.mesh = cc
	cushion.position = Vector3(0, -0.66, -2.2)
	cushion.material_override = Mats.pbr("velour_velvet", Vector2(1, 1), Color(0.55, 0.12, 0.16), 0.0)
	interior.add_child(cushion)
	treasure_spot = Node3D.new()
	treasure_spot.position = Vector3(0, -0.3, -2.2)
	interior.add_child(treasure_spot)
	inner_light = OmniLight3D.new()
	inner_light.light_color = Color(1.0, 0.78, 0.45)
	inner_light.light_energy = 0.0
	inner_light.omni_range = 5.0
	inner_light.position = Vector3(0, 0.9, -1.6)
	inner_light.shadow_enabled = true
	interior.add_child(inner_light)


## Swing the whole door open on its hinge (Safecracker and the Grand Vault).
func open_door(dur := 1.6) -> void:
	open_bolts()
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(hinge, "rotation:y", deg_to_rad(112), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(inner_light, "light_energy", 2.6, dur * 0.8)


func close_door() -> void:
	hinge.rotation.y = 0.0
	inner_light.light_energy = 0.0
	reset_bolts()


## Glide the camera into the vault (after it opens).
func push_in(dur := 2.0) -> void:
	var tw := create_tween()
	tw.tween_property(camera, "position", Vector3(0, -0.25, 0.9), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
