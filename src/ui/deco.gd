class_name Deco
extends RefCounted
## The Art Deco UI kit, drawn as SVG so it stays sharp at any screen density (DPITexture
## re-rasterises for the display scale): polished brass medallions and pills, ivory enamel cards
## in a brass frame with stepped corners, banker's-green enamel buttons, enamel switches.

const INK := "#2B1A0A"
const BRASS_GRAD := '<linearGradient id="br" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FCE8AE"/><stop offset=".42" stop-color="#DDB062"/><stop offset=".58" stop-color="#C38F3F"/><stop offset="1" stop-color="#7E5A22"/></linearGradient>'
const BRASS_DOWN := '<linearGradient id="br" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9A7232"/><stop offset=".5" stop-color="#C08C3E"/><stop offset="1" stop-color="#E2B86B"/></linearGradient>'
const GREEN_GRAD := '<linearGradient id="gr" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3B7D63"/><stop offset=".5" stop-color="#245A47"/><stop offset="1" stop-color="#143B2E"/></linearGradient>'
const IVORY_GRAD := '<linearGradient id="iv" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FCF6E6"/><stop offset="1" stop-color="#EEE0C0"/></linearGradient>'

static var _tex := {}


static func svg(src: String) -> Texture2D:
	if _tex.has(src):
		return _tex[src]
	var t: Texture2D = DPITexture.create_from_string(src)
	_tex[src] = t
	return t


static func _doc(w: int, h: int, body: String, defs := "") -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % [w, h, w, h, defs, body]


static func _box(src: String, margin: Vector4, content: Vector4) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = svg(src)
	s.texture_margin_left = margin.x
	s.texture_margin_top = margin.y
	s.texture_margin_right = margin.z
	s.texture_margin_bottom = margin.w
	s.content_margin_left = content.x
	s.content_margin_top = content.y
	s.content_margin_right = content.z
	s.content_margin_bottom = content.w
	return s


## Pill buttons, 92 px tall. kind: brass (primary), green (secondary). `down` = pressed.
static func pill(kind: String, down := false) -> StyleBoxTexture:
	var body := ""
	var defs := ""
	if kind == "brass":
		defs = BRASS_DOWN if down else BRASS_GRAD
		body = '<rect x="3" y="6" width="154" height="84" rx="42" fill="#000" opacity=".32"/>' \
			+ '<rect x="3" y="2" width="154" height="84" rx="42" fill="url(#br)" stroke="#5E4318" stroke-width="2.5"/>' \
			+ '<rect x="9" y="8" width="142" height="72" rx="36" fill="none" stroke="#FFF4D0" stroke-opacity=".7" stroke-width="1.6"/>'
	else:
		defs = GREEN_GRAD + BRASS_GRAD
		body = '<rect x="3" y="6" width="154" height="84" rx="42" fill="#000" opacity=".32"/>' \
			+ '<rect x="3" y="2" width="154" height="84" rx="42" fill="url(#br)"/>' \
			+ '<rect x="8" y="7" width="144" height="74" rx="37" fill="url(#gr)"/>' \
			+ '<rect x="11" y="10" width="138" height="68" rx="34" fill="none" stroke="#E9C97F" stroke-opacity=".45" stroke-width="1.4"/>'
		if down:
			body += '<rect x="8" y="7" width="144" height="74" rx="37" fill="#000" opacity=".25"/>'
	var s := _box(_doc(160, 92, body, defs), Vector4(46, 44, 46, 44), Vector4(40, 14, 40, 18))
	return s


## Small enamel chip (52 px tall): ivory with a brass edge, green (selected) or red (warnings).
static func chip(kind := "ivory") -> StyleBoxTexture:
	var fill: String = {"ivory": "url(#iv)", "green": "url(#gr)"}.get(kind, "#B23A28")
	var body := '<rect x="2" y="4" width="116" height="46" rx="23" fill="#000" opacity=".28"/>' \
		+ '<rect x="2" y="2" width="116" height="46" rx="23" fill="%s" stroke="#B8873C" stroke-width="2.5"/>' % fill
	return _box(_doc(120, 52, body, IVORY_GRAD + GREEN_GRAD), Vector4(25, 24, 25, 26), Vector4(22, 6, 22, 9))


## Ivory enamel card in a polished brass frame with Art Deco stepped corners.
static func card() -> StyleBoxTexture:
	var corners := ""
	for c in [[0, 0, 1, 1], [200, 0, -1, 1], [0, 200, 1, -1], [200, 200, -1, -1]]:
		var ox: float = c[0]
		var oy: float = c[1]
		var sx: float = c[2]
		var sy: float = c[3]
		var p := func(x: float, y: float) -> String: return "%.1f %.1f" % [ox + sx * x, oy + sy * y]
		corners += '<path d="M%s L%s L%s" fill="none" stroke="#B8873C" stroke-width="2"/>' % [p.call(20, 58), p.call(20, 20), p.call(58, 20)]
		corners += '<path d="M%s L%s L%s L%s L%s" fill="none" stroke="#C99B4C" stroke-width="1.2"/>' % [p.call(27, 46), p.call(27, 34), p.call(34, 34), p.call(34, 27), p.call(46, 27)]
	var body := '<rect x="0" y="0" width="200" height="200" rx="30" fill="url(#br)"/>' \
		+ '<rect x="7" y="7" width="186" height="186" rx="24" fill="url(#iv)" stroke="#6E4C1C" stroke-width="1.5"/>' + corners
	return _box(_doc(200, 200, body, BRASS_GRAD + IVORY_GRAD), Vector4(62, 62, 62, 62), Vector4(40, 34, 40, 34))


## Round brass medallion, `d` px across. face: brass (dark ink icon) or green (ivory icon).
static func medallion(d: int, face := "brass", down := false) -> Texture2D:
	var defs := (BRASS_DOWN if down else BRASS_GRAD) + GREEN_GRAD \
		+ '<radialGradient id="fc" cx=".38" cy=".3" r=".85"><stop offset="0" stop-color="#FBE4A6"/><stop offset=".55" stop-color="#D5A653"/><stop offset="1" stop-color="#9C7233"/></radialGradient>'
	var ticks := ""
	for i in 48:
		var a := TAU * i / 48.0
		ticks += '<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f"/>' % [50 + cos(a) * 42.5, 50 + sin(a) * 42.5, 50 + cos(a) * 46.5, 50 + sin(a) * 46.5]
	var f := "url(#fc)" if face == "brass" else "url(#gr)"
	var body := '<circle cx="50" cy="53" r="47" fill="#000" opacity=".35"/>' \
		+ '<circle cx="50" cy="50" r="47.5" fill="url(#br)" stroke="#5E4318" stroke-width="1"/>' \
		+ '<g stroke="#5E4318" stroke-opacity=".35" stroke-width="1">' + ticks + '</g>' \
		+ '<circle cx="50" cy="50" r="40" fill="%s" stroke="#5E4318" stroke-width="1.4"/>' % f \
		+ '<circle cx="50" cy="50" r="36.5" fill="none" stroke="%s" stroke-opacity=".55" stroke-width=".9"/>' % ("#FFF3CC" if face == "brass" else "#E9C97F")
	if down:
		body += '<circle cx="50" cy="50" r="40" fill="#000" opacity=".18"/>'
	var src := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 100 100"><defs>%s</defs>%s</svg>' % [d, d, defs, body]
	return svg(src)


## Enamel on/off switch, 104 x 60.
static func switch(on: bool) -> Texture2D:
	var defs := GREEN_GRAD + '<radialGradient id="kn" cx=".38" cy=".3" r=".8"><stop offset="0" stop-color="#FDEBB5"/><stop offset=".6" stop-color="#D3A453"/><stop offset="1" stop-color="#8A6226"/></radialGradient>'
	var track := "url(#gr)" if on else "#D9CBAA"
	var kx := 74 if on else 30
	var body := '<rect x="3" y="7" width="98" height="46" rx="23" fill="%s" stroke="#9C7233" stroke-width="2.5"/>' % track \
		+ '<circle cx="%d" cy="33" r="24" fill="#000" opacity=".3"/>' % kx \
		+ '<circle cx="%d" cy="30" r="24" fill="url(#kn)" stroke="#5E4318" stroke-width="1.5"/>' % kx
	return svg(_doc(104, 60, body, defs))


## Small round count badge (green enamel, brass rim).
static func badge() -> StyleBoxTexture:
	var body := '<circle cx="25" cy="27" r="23" fill="#000" opacity=".3"/><circle cx="25" cy="25" r="22.5" fill="url(#gr)" stroke="#E2B86B" stroke-width="3"/>'
	return _box(_doc(50, 52, body, GREEN_GRAD), Vector4(24, 24, 24, 26), Vector4(10, 6, 10, 9))
