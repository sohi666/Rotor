class_name Mats
extends RefCounted
## Materials, built once and shared. CC0 textures from Poly Haven (assets/textures), plus a
## brushed-metal shader for the turned dial rings (concentric machining marks, like a real lock).

static var _cache := {}


static func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


## A Poly Haven texture set as a StandardMaterial3D. `uv` repeats the texture.
static func pbr(slug: String, uv := Vector2.ONE, tint := Color.WHITE, metallic := -1.0, rough_mul := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [slug, uv, tint, metallic, rough_mul]
	if _cache.has(key):
		return _cache[key]
	var base := "res://assets/textures/%s/" % slug
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(base + "diff.jpg")
	m.albedo_color = tint
	var n := _tex(base + "nor_gl.jpg")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	var r := _tex(base + "rough.jpg")
	if r:
		m.roughness_texture = r
		m.roughness = rough_mul
	var mt := _tex(base + "metal.jpg")
	if metallic >= 0.0:
		m.metallic = metallic
	elif mt:
		m.metallic_texture = mt
		m.metallic = 1.0
	var ao := _tex(base + "ao.jpg")
	if ao:
		m.ao_enabled = true
		m.ao_texture = ao
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	_cache[key] = m
	return m


static var _brushed: Shader


## Turned metal: UV.x runs around the ring, UV.y across it, so streaks follow the circle.
static func brushed(color: Color, rough := 0.3, streak := 0.6) -> ShaderMaterial:
	var key := "brushed|%s|%s|%s" % [color, rough, streak]
	if _cache.has(key):
		return _cache[key]
	if not _brushed:
		_brushed = Shader.new()
		_brushed.code = """
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.8, 0.62, 0.32, 1.0);
uniform float base_rough = 0.3;
uniform float streak = 0.6;
uniform float dirt = 0.0;
uniform float glow = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.4, 1.0);

float hash(float n) { return fract(sin(n) * 43758.5453123); }
float lines(float y) {
	// many fine concentric machining lines with random strength
	float k = y * 900.0;
	float i = floor(k);
	float f = fract(k);
	return mix(hash(i), hash(i + 1.0), smoothstep(0.0, 1.0, f));
}
void fragment() {
	float l = lines(UV.y + 0.013 * sin(UV.x * 6.2831 * 3.0));
	float l2 = lines(UV.y * 0.37 + 0.5);
	float s = (l * 0.65 + l2 * 0.35 - 0.5) * streak;
	ALBEDO = base_color.rgb * (1.0 + s * 0.08) * (1.0 - dirt * 0.35);
	METALLIC = 1.0;
	ROUGHNESS = clamp(base_rough + s * 0.12 + dirt * 0.25, 0.04, 1.0);
	SPECULAR = 0.6;
	EMISSION = glow_color.rgb * glow;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _brushed
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("base_rough", rough)
	m.set_shader_parameter("streak", streak)
	_cache[key] = m
	return m


## Polished metal without texture (bolts, hinges, trims).
static func metal(color: Color, rough := 0.25) -> StandardMaterial3D:
	var key := "metal|%s|%s" % [color, rough]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 1.0
	m.roughness = rough
	_cache[key] = m
	return m


## Cut gemstone: deep colour, glassy highlights, a little inner glow so it reads on dark metal.
static func gem(color: Color, glow := 0.45) -> StandardMaterial3D:
	var key := "gem|%s|%s" % [color, glow]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.15)
	m.metallic = 0.25
	m.roughness = 0.04
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = glow
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.02
	_cache[key] = m
	return m


static func flat(color: Color, rough := 0.6) -> StandardMaterial3D:
	var key := "flat|%s|%s" % [color, rough]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	_cache[key] = m
	return m


static func glow(color: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "glow|%s|%s" % [color, energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_cache[key] = m
	return m
