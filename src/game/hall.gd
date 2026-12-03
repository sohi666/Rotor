class_name Hall
extends Node3D
## The Treasure Hall: a gallery with one plinth per wing. Opened vaults put their treasure on
## display under a spotlight; the rest stay under velvet. Swipe to walk along the plinths.

signal focus_changed(index: int)

var _exhibits := {}
var _t := 0.0

const WINGS := ["montreal", "cairo", "kyoto", "prague", "venice", "cusco"]
const SPACING := 2.4

var camera: Camera3D
var index := 0
var _spin: Node3D
var _swipe_x := 0.0
var _dragging := false


func build(treasures: Array) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/hdri/brown_photostudio_02.hdr")
	pm.energy_multiplier = 0.8
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.018, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.09, 0.07)
	env.fog_density = 0.02
	we.environment = env
	add_child(we)
	var floor := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(30, 12)
	floor.mesh = fm
	floor.position = Vector3(SPACING * 2.5, -1.1, 0)
	floor.material_override = Mats.pbr("herringbone_parquet", Vector2(10, 4), Color(0.6, 0.48, 0.38), -1.0, 0.7)
	add_child(floor)
	var wall := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(30, 8)
	wm.orientation = PlaneMesh.FACE_Z
	wall.mesh = wm
	wall.position = Vector3(SPACING * 2.5, 2.4, -2.2)
	wall.material_override = Mats.pbr("dark_wood", Vector2(10, 3), Color(0.42, 0.32, 0.26))
	add_child(wall)
	var trim := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(30, 0.06, 0.06)
	trim.mesh = tb
	trim.position = Vector3(SPACING * 2.5, 1.6, -2.15)
	trim.material_override = Mats.metal(Color(0.85, 0.67, 0.38), 0.25)
	add_child(trim)
	for i in WINGS.size() + 1:
		var sx := (i - 0.5) * SPACING
		var sconce := OmniLight3D.new()
		sconce.position = Vector3(sx, 1.9, -1.9)
		sconce.light_color = Color(1.0, 0.8, 0.55)
		sconce.light_energy = 1.4
		sconce.omni_range = 2.6
		add_child(sconce)
		var lamp := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.07
		lm.height = 0.14
		lamp.mesh = lm
		lamp.position = Vector3(sx, 1.9, -2.1)
		lamp.material_override = Mats.glow(Color(1.0, 0.85, 0.6), 3.0)
		add_child(lamp)
	for i in WINGS.size():
		var x := i * SPACING
		var plinth := MeshInstance3D.new()
		var pc := BoxMesh.new()
		pc.size = Vector3(0.9, 1.1, 0.9)
		plinth.mesh = pc
		plinth.position = Vector3(x, -0.55, 0)
		plinth.material_override = Mats.pbr("marble_01", Vector2(1, 1), Color(0.95, 0.93, 0.9), -1.0, 0.5)
		add_child(plinth)
		var cap := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(1.0, 0.06, 1.0)
		cap.mesh = cb
		cap.position = Vector3(x, 0.03, 0)
		cap.material_override = Mats.metal(Color(0.85, 0.67, 0.38), 0.25)
		add_child(cap)
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 3.2, 1.2)
		spot.rotation = Vector3(deg_to_rad(-68), 0, 0)
		spot.spot_angle = 22.0
		spot.spot_range = 7.0
		spot.light_energy = 6.0 if WINGS[i] in treasures else 1.2
		spot.light_color = Color(1.0, 0.9, 0.76)
		spot.shadow_enabled = true
		add_child(spot)
		if WINGS[i] in treasures:
			var kind: String = str(Wings.get_data(WINGS[i])["treasure"]) if WINGS[i] in Wings.DATA else "egg"
			var t := Treasures.make(kind, {"scarab": 1.5, "fan": 1.7, "astrolabe": 1.5, "chandelier": 2.0, "sundisc": 1.5}.get(kind, 1.0))
			t.position = Vector3(x, 0.47, 0)
			add_child(t)
			_exhibits[i] = t
			if i == 0:
				_spin = t
		else:
			# draped velvet over a sealed exhibit
			var cloth := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.36
			sm.height = 0.62
			cloth.mesh = sm
			cloth.scale = Vector3(1.0, 1.0, 1.0)
			cloth.position = Vector3(x, 0.3, 0)
			cloth.material_override = Mats.pbr("velour_velvet", Vector2(1, 1), Color(0.35, 0.08, 0.1), 0.0)
			add_child(cloth)
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.position = Vector3(0, 0.95, 3.6)
	camera.rotation.x = deg_to_rad(-10)
	add_child(camera)
	camera.current = true
	Fit.watch(camera, 50.0)


func _process(delta: float) -> void:
	if _spin:
		# round treasures turn; flat ones (the scarab) sway so they never show their edge
		_t += delta
		if _spin.name in ["ScarabOfThebes", "CraneFan", "Astrolabe", "SunDisc"]:
			_spin.rotation.y = sin(_t * 0.6) * 0.45
		else:
			_spin.rotation.y += delta * 0.35


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_swipe_x = event.position.x
		elif _dragging:
			_dragging = false
			var dx: float = event.position.x - _swipe_x
			if absf(dx) > 60.0:
				go(index + (1 if dx < 0 else -1))


## Renders (ad reel): one smooth pan from the first exhibit to the last; the card under the
## exhibits always names the one nearest the camera.
func tour(seconds: float) -> void:
	camera.position.x = 0.0
	var tw := create_tween()
	tw.tween_method(_tour_step, 0.0, (WINGS.size() - 1) * SPACING, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _tour_step(x: float) -> void:
	camera.position.x = x
	var i := clampi(int(round(x / SPACING)), 0, WINGS.size() - 1)
	if i != index:
		index = i
		_spin = _exhibits.get(index)
		focus_changed.emit(i)


func go(i: int) -> void:
	index = clampi(i, 0, WINGS.size() - 1)
	_spin = _exhibits.get(index)   # the exhibit in front of you turns slowly
	var tw := create_tween()
	tw.tween_property(camera, "position:x", index * SPACING, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	focus_changed.emit(index)
