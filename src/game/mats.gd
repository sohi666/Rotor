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


static var _marble: Shader


## Polished metal marble in a pin colour, with the colour's symbol (1.0's set: circle, triangle,
## square, diamond, plus, star) inlaid in ivory enamel on its face. The symbol stays upright on
## screen while the ring turns. symbol -1 = none; wild = iridescent pearl with a gold star.
static func marble(color: Color, symbol: int, radius: float, wild := false) -> ShaderMaterial:
	var key := "marble|%s|%d|%s|%s" % [color, symbol, snappedf(radius, 0.001), wild]
	if _cache.has(key):
		return _cache[key]
	if not _marble:
		_marble = Shader.new()
		_marble.code = """
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.9, 0.3, 0.25, 1.0);
uniform vec4 inlay : source_color = vec4(0.97, 0.94, 0.86, 1.0);
uniform int symbol = 0;
uniform float radius = 0.08;
uniform bool wild = false;
uniform float glow = 0.0;
varying vec3 lp;
varying float ang;

void vertex() {
	lp = VERTEX;
	ang = atan(MODEL_MATRIX[0].y, MODEL_MATRIX[0].x);
}
float sd_box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sd_tri(vec2 p, float r) {
	const float k = sqrt(3.0);
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}
float sd_star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
float sym(vec2 p) {
	if (symbol == 0) return length(p) - 0.37;
	if (symbol == 1) return sd_tri(p + vec2(0.0, 0.08), 0.58);
	if (symbol == 2) return sd_box(p, vec2(0.32)) - 0.03;
	if (symbol == 3) { vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678; return sd_box(q, vec2(0.34)) - 0.01; }
	if (symbol == 4) return min(sd_box(p, vec2(0.5, 0.14)), sd_box(p, vec2(0.14, 0.5))) - 0.01;
	return sd_star(p + vec2(0.0, 0.03), 0.62, 0.45);
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void fragment() {
	float c = cos(ang), s = sin(ang);
	vec2 q = vec2(c * lp.x - s * lp.y, s * lp.x + c * lp.y) / radius;
	float front = lp.z / radius;
	vec3 col = base_color.rgb;
	float metal = 0.85;
	float rough = 0.13;
	if (wild) {
		col = mix(vec3(0.93, 0.92, 0.95), hue(atan(q.y, q.x) / 6.2831 + front * 0.3), 0.35);
		metal = 0.6;
		rough = 0.1;
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.7;
	RIM = 0.35;
	RIM_TINT = 0.6;
	EMISSION = col * (0.1 + glow);
	if (symbol >= 0 && front > 0.2) {
		float d = sym(q);
		float w = fwidth(d) * 0.75;
		float body = 1.0 - smoothstep(-w, w, d);
		float groove = (1.0 - smoothstep(-w, w, d - 0.06)) - body;
		ALBEDO = mix(ALBEDO, col * 0.25, groove * 0.8);
		ROUGHNESS = mix(ROUGHNESS, 0.45, groove);
		ALBEDO = mix(ALBEDO, inlay.rgb, body);
		METALLIC = mix(METALLIC, wild ? 1.0 : 0.0, body);
		ROUGHNESS = mix(ROUGHNESS, 0.28, body);
		EMISSION = mix(EMISSION, inlay.rgb * 0.12, body);
	}
}
"""
	var m := ShaderMaterial.new()
	m.shader = _marble
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("symbol", symbol)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("wild", wild)
	# amber is light: its symbol is inked dark (as in 1.0); the pearl's star is gold
	if wild:
		m.set_shader_parameter("inlay", Color(0.95, 0.74, 0.32))
	elif symbol == 2:
		m.set_shader_parameter("inlay", Color(0.22, 0.13, 0.03))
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
