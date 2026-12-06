class_name Ui
extends CanvasLayer
## Every 2D screen, built in code. Emits signals only; main.gd decides what happens.
## Look: polished brass medallions with engraved icons over the 3D scene, ivory enamel cards in a
## brass frame, banker's-green enamel for secondary buttons (Deco builds them all from SVG).

signal action(name: String, arg: Variant)

const IVORY := Color(0.98, 0.94, 0.84)
const IVORY_DIM := Color(0.88, 0.82, 0.71)
const BRASS := Color(0.95, 0.78, 0.45)
const BRASS_DARK := Color(0.5, 0.37, 0.18)
const INK := Color("#2B1A0A")
const INK_SOFT := Color("#5C4730")
const TITLE := Color("#7A4F14")
## The wing on show (main.gd sets it): its pictures and names.
var wing := "montreal"

func _art(kind: String) -> String:
	var path: String = Wings.get_data(wing)[kind]
	return path if ResourceLoader.exists(path) else str(Wings.get_data("montreal")[kind])


var title_font: Font
var body_font: FontVariation
var body_bold: FontVariation
var root: Control
var hud: Control
var hud_title: Label
var hud_sub: Label
var hud_par: Label
var hud_turns: Label
var coin_label: Label
var undo_badge: Label
var hint_badge: Label
var lucie_face: TextureRect
var tic_face: TextureRect
var bubble: PanelContainer
var bubble_bottom := 0.0
var toast: PanelContainer
var toast_label: Label
var modal: Control
var safe_hud: Control
var safe_lamps: Array[Panel] = []
var safe_plate: PanelContainer
var safe_dir_icon: TextureRect
var safe_dir_label: Label
var safe_misses: Label
var safe_insets := Vector4.ZERO
var _safe_dir := 0
var _spin: Tween
var _map_scroll: ScrollContainer
var _tap_scroll := 0


func _ready() -> void:
	title_font = load("res://assets/fonts/Limelight-Regular.ttf")
	var base: Font = load("res://assets/fonts/JosefinSans[wght].ttf")
	body_font = FontVariation.new()
	body_font.base_font = base
	# variation axes take the OpenType tag as an int ("wght" as a string is silently ignored)
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	body_font.variation_opentype = {wght: 500}
	body_bold = FontVariation.new()
	body_bold.base_font = base
	body_bold.variation_opentype = {wght: 700}
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var safe := DisplayServer.get_display_safe_area()
	var scr := DisplayServer.screen_get_size()
	if OS.has_feature("mobile") and scr.y > 0:
		var k := 1560.0 / float(scr.y)
		safe_insets = Vector4(0, safe.position.y * k, 0, (scr.y - safe.end.y) * k)


# --------------------------------------------------------------------------------------- kit

## `shadow` for text drawn straight over the 3D scene.
func label(text: String, size := 30, color := IVORY, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else body_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	# only long text wraps; short labels in rows would otherwise wrap letter by letter
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 30 else TextServer.AUTOWRAP_OFF
	if shadow:
		l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.85))
		l.add_theme_constant_override("outline_size", maxi(4, size / 7))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_y", 3)
	return l


func _colors(b: Button, c: Color) -> void:
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, c)
	for k in ["icon_normal_color", "icon_pressed_color", "icon_hover_color", "icon_focus_color", "icon_hover_pressed_color", "icon_disabled_color"]:
		b.add_theme_color_override(k, Color.WHITE)


## Pill button: brass with dark ink (primary) or green enamel with ivory (secondary).
func button(text: String, primary := true, act := "", arg: Variant = null, size := 32, icon := "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 92)
	b.add_theme_font_override("font", body_bold)
	b.add_theme_font_size_override("font_size", size)
	var kind := "brass" if primary else "green"
	b.add_theme_stylebox_override("normal", Deco.pill(kind))
	b.add_theme_stylebox_override("hover", Deco.pill(kind))
	b.add_theme_stylebox_override("pressed", Deco.pill(kind, true))
	b.add_theme_stylebox_override("disabled", Deco.pill(kind, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fc := INK if primary else IVORY
	_colors(b, fc)
	if icon != "":
		b.icon = Icons.tex(icon, 38, fc, 2.4)
		b.add_theme_constant_override("h_separation", 12)
	if act != "":
		b.pressed.connect(func(): _press(act, arg))
	return b


## Small ivory chip button (Skip, language choice).
func chip_button(text: String, act: String, arg: Variant = null, selected := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", body_bold)
	b.add_theme_font_size_override("font_size", 26)
	var st: StyleBox = Deco.chip("green" if selected else "ivory")
	b.custom_minimum_size = Vector2(0, 54)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_colors(b, IVORY if selected else INK)
	b.pressed.connect(func(): _press(act, arg))
	return b


func _press(act: String, arg: Variant) -> void:
	Sfx.play("tap", -6.0)
	action.emit(act, arg)


## Round brass medallion with an engraved icon, a caption under it and an optional count badge.
func medal(icon: String, caption: String, act: String, d := 108, face := "brass") -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Button.new()
	b.custom_minimum_size = Vector2(d, d)
	b.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var bg := TextureRect.new()
	bg.texture = Deco.medallion(d, face)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	var ic := TextureRect.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	if icon.begins_with("res://"):
		# a character portrait (a round picture) inside the brass rim
		ic.texture = load(icon)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var inset := d * 0.1
		ic.offset_left = inset
		ic.offset_top = inset
		ic.offset_right = -inset
		ic.offset_bottom = -inset
		ic.pivot_offset = Vector2(d, d) * 0.5 - Vector2(inset, inset)
		ic.name = "Face"
	else:
		ic.texture = Icons.tex(icon, int(d * 0.42), INK if face == "brass" else IVORY, 2.5)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.button_down.connect(func():
		bg.texture = Deco.medallion(d, face, true)
		ic.position.y += 2)
	b.button_up.connect(func():
		bg.texture = Deco.medallion(d, face)
		ic.position.y -= 2)
	b.pressed.connect(func(): _press(act, null))
	b.name = "Medal"
	box.add_child(b)
	if caption != "":
		box.add_child(label(caption, 24, IVORY, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	return box


## A count badge on a medal's top-right; returns its label.
func _badge(m: VBoxContainer, d: int) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.badge())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label("0", 26, IVORY, body_bold)
	l.custom_minimum_size = Vector2(30, 0)
	p.add_child(l)
	var b: Control = m.get_node("Medal")
	b.add_child(p)
	p.position = Vector2(d - 44, -10)
	return l


## Three stars, filled up to `n`.
func stars_row(n: int, size := 64, gap := 14) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", gap)
	for i in 3:
		var t := TextureRect.new()
		if i < n:
			t.texture = Icons.tex("star", size, Color("#7A4F14"), 1.4, Color("#E3AE45"))
		else:
			t.texture = Icons.tex("star", size, Color("#B9A57E"), 1.4, Color("#E6DAC0"))
		h.add_child(t)
	return h


func coin_chip() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.chip())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var ic := TextureRect.new()
	ic.texture = Icons.tex("coins", 30, TITLE, 2.2)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(ic)
	coin_label = label(str(int(SaveData.d["coins"])), 28, INK, body_bold)
	h.add_child(coin_label)
	p.add_child(h)
	return p


func update_coins() -> void:
	if coin_label and is_instance_valid(coin_label):
		coin_label.text = str(int(SaveData.d["coins"]))


func clear() -> void:
	for c in root.get_children():
		c.queue_free()
	# forget every node of the old screen: on iOS release builds, touching a freed node crashes
	# (a second Safecracker in one session restyled the first one's lamps, build 2017)
	hud = null
	lucie_face = null
	tic_face = null
	bubble = null
	hud_title = null
	hud_sub = null
	hud_par = null
	hud_turns = null
	coin_label = null
	modal = null
	safe_hud = null
	safe_lamps.clear()
	safe_plate = null
	safe_dir_icon = null
	safe_dir_label = null
	safe_misses = null
	toast = null
	toast_label = null
	undo_badge = null
	hint_badge = null
	bonus_info = null
	_map_scroll = null
	if _spin:
		_spin.kill()
		_spin = null


## Soft dark gradients at the top and bottom so text reads over the brass and wood.
func scrims(parent: Control, top := 300.0, bottom := 300.0, strength := 0.7) -> void:
	for up in [true, false]:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, strength), Color(0, 0, 0, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0.5, 0.0 if up else 1.0)
		t.fill_to = Vector2(0.5, 1.0 if up else 0.0)
		t.width = 4
		t.height = 128
		var r := TextureRect.new()
		r.texture = t
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_TOP_WIDE if up else Control.PRESET_BOTTOM_WIDE)
		if up:
			r.offset_bottom = top + safe_insets.y
		else:
			r.offset_top = -(bottom + safe_insets.w)
		parent.add_child(r)
		parent.move_child(r, 0)


func _top_margin() -> float:
	return 24.0 + safe_insets.y


func _bottom_margin() -> float:
	return 28.0 + safe_insets.w


## A picture cropped to `aspect` (w/h) around a vertical focus point (0 top .. 1 bottom).
func _crop(path: String, aspect: float, focus_y := 0.5) -> Texture2D:
	var tex: Texture2D = load(path)
	var w := float(tex.get_width())
	var h := w / aspect
	var y := clampf(tex.get_height() * focus_y - h * 0.5, 0.0, tex.get_height() - h)
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(0, y, w, h)
	return a


## A rounded picture banner with a shaded foot for the title over it.
func banner(path: String, h: int, focus_y: float, title := "", sub := "") -> Control:
	var clip := Panel.new()
	clip.custom_minimum_size = Vector2(0, h)
	var st := StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.set_corner_radius_all(18)
	clip.add_theme_stylebox_override("panel", st)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.texture = _crop(path, 580.0 / h, focus_y)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(tr)
	if title != "":
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.72)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0.5, 0.35)
		gt.fill_to = Vector2(0.5, 1.0)
		var shade := TextureRect.new()
		shade.texture = gt
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		clip.add_child(shade)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		v.offset_bottom = -14
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.add_theme_constant_override("separation", 0)
		v.add_child(label(title, 54, IVORY, title_font, HORIZONTAL_ALIGNMENT_CENTER, true))
		if sub != "":
			v.add_child(label(sub, 24, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
		clip.add_child(v)
	# brass hairline frame over the picture
	var fr := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.draw_center = false
	fs.border_color = Color("#B8873C")
	fs.set_border_width_all(3)
	fs.set_corner_radius_all(18)
	fr.add_theme_stylebox_override("panel", fs)
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, h)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(clip)
	holder.add_child(fr)
	return holder


func _top_bar(parent: Control, left: Control, mid: Control, right: Control) -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = _top_margin()
	top.add_theme_constant_override("separation", 12)
	parent.add_child(top)
	for c in [left, mid, right]:
		if c == null:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(84, 0)
			top.add_child(sp)
		else:
			top.add_child(c)
	if mid:
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if left:
		left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


# --------------------------------------------------------------------------------------- play HUD

func show_hud(title: String, sub: String, par: int, budget: int, undos: int, hints: int) -> void:
	clear()
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	scrims(hud, 330, 300)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	hud_title = label(title, 46, IVORY, title_font, HORIZONTAL_ALIGNMENT_CENTER, true)
	hud_sub = label(sub, 24, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true)
	mid.add_child(hud_title)
	mid.add_child(hud_sub)
	_top_bar(hud, medal("house", "", "home", 84), mid, coin_chip())
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_TOP_WIDE)
	chips.offset_top = _top_margin() + 118
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 14)
	hud.add_child(chips)
	hud_par = _chip(T.s("par", par))
	chips.add_child(hud_par.get_parent())
	hud_turns = _chip("")
	chips.add_child(hud_turns.get_parent())
	_booster_bar(hud, false)
	set_boosters(undos, hints)


func _booster_bar(parent: Control, with_home: bool) -> void:
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_bottom = -_bottom_margin()
	bot.offset_top = -_bottom_margin() - 146
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 40 if not with_home else 26)
	parent.add_child(bot)
	if with_home:
		bot.add_child(medal("house", T.s("home"), "home", 100))
	else:
		# the story: Lucie on the left, Tic on the right (Story; rotor/STORY.md)
		bot.add_theme_constant_override("separation", 16)
		var lu := medal(Story.lucie("focus"), "Lucie", "lucie", 108)
		bot.add_child(lu)
		lucie_face = lu.find_child("Face", true, false)
	var u := medal("undo-2", T.s("undo"), "undo", 108)
	bot.add_child(u)
	undo_badge = _badge(u, 108)
	bot.add_child(medal("rotate-ccw", T.s("restart"), "restart", 108))
	var h := medal("lightbulb", T.s("hint"), "hint", 108)
	bot.add_child(h)
	hint_badge = _badge(h, 108)
	if not with_home:
		var tc := medal(Story.tic("curious"), "Tic", "tic", 108)
		bot.add_child(tc)
		tic_face = tc.find_child("Face", true, false)
		bubble_bottom = _bottom_margin() + 146 + 10


func _chip(text: String) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.chip())
	var l := label(text, 26, INK, body_bold)
	p.add_child(l)
	return l


func set_turns(text: String, urgent := false) -> void:
	if hud_turns and is_instance_valid(hud_turns):
		hud_turns.text = text
		hud_turns.add_theme_color_override("font_color", IVORY if urgent else INK)
		hud_turns.get_parent().add_theme_stylebox_override("panel", Deco.chip("red" if urgent else "ivory"))


func set_boosters(undos: int, hints: int) -> void:
	if undo_badge and is_instance_valid(undo_badge):
		undo_badge.text = str(undos)
	if hint_badge and is_instance_valid(hint_badge):
		# no hints left: the badge shows the coin price instead
		hint_badge.text = str(hints) if hints > 0 else "30●"


## Lucie says a line in a bubble above the level screen's bottom bar, with the matching face.
func say(face: String, text: String, secs := 3.2) -> void:
	if not lucie_face or not is_instance_valid(lucie_face):
		return
	lucie_face.texture = load(Story.lucie(face))
	var tw0 := lucie_face.create_tween()
	lucie_face.scale = Vector2.ONE * 1.12
	tw0.tween_property(lucie_face, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if bubble and is_instance_valid(bubble):
		bubble.queue_free()
	bubble = PanelContainer.new()
	var st: StyleBoxTexture = Deco.chip().duplicate()
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 12
	st.content_margin_bottom = 14
	bubble.add_theme_stylebox_override("panel", st)
	bubble.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bubble.offset_left = 24
	bubble.offset_right = -150
	bubble.offset_bottom = -bubble_bottom
	bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, 27, INK, body_bold, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_child(l)
	(hud if hud and is_instance_valid(hud) else root).add_child(bubble)
	bubble.modulate.a = 0.0
	var b := bubble
	var face_ref := lucie_face
	var tw := b.create_tween()
	tw.tween_property(b, "modulate:a", 1.0, 0.2)
	tw.tween_interval(secs)
	tw.tween_property(b, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		if is_instance_valid(face_ref):
			face_ref.texture = load(Story.lucie("focus"))
		b.queue_free())


## Tic's turn: `pose` is listen (the Hint: ears twitch, head tilts, chest clock glows) or happy.
func tic_react(pose: String) -> void:
	if not tic_face or not is_instance_valid(tic_face):
		return
	var f := tic_face
	f.texture = load(Story.tic(pose))
	var tw := f.create_tween()
	if pose == "listen":
		for i in 3:   # quick ear twitches, then a head tilt that holds while he listens
			tw.tween_property(f, "rotation", deg_to_rad(-7.0), 0.07)
			tw.tween_property(f, "rotation", deg_to_rad(5.0), 0.07)
		tw.tween_property(f, "rotation", deg_to_rad(-11.0), 0.25).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(f, "modulate", Color(1.35, 1.2, 0.85), 0.25)
		tw.tween_interval(1.6)
		tw.tween_property(f, "modulate", Color.WHITE, 0.4)
		tw.parallel().tween_property(f, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	else:   # a purr: a soft bounce
		for i in 2:
			tw.tween_property(f, "scale", Vector2(1.08, 0.94), 0.12)
			tw.tween_property(f, "scale", Vector2.ONE, 0.14)
		tw.tween_interval(1.2)
	tw.tween_callback(func(): f.texture = load(Story.tic("curious")))


func show_toast(text: String, secs := 5.0) -> void:
	if toast and is_instance_valid(toast):
		toast.queue_free()
	toast = PanelContainer.new()
	var st: StyleBoxTexture = Deco.chip().duplicate()
	st.content_margin_left = 30
	st.content_margin_right = 30
	st.content_margin_top = 14
	st.content_margin_bottom = 16
	toast.add_theme_stylebox_override("panel", st)
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 40
	toast.offset_right = -40
	toast.offset_top = _top_margin() + 190
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label = label(text, 28, INK, body_bold)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.add_child(toast_label)
	root.add_child(toast)
	toast.modulate.a = 0.0
	var tw := toast.create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.25)
	if secs > 0:
		tw.tween_interval(secs)
		tw.tween_property(toast, "modulate:a", 0.0, 0.4)
		tw.tween_callback(toast.queue_free)


# --------------------------------------------------------------------------------------- cards

## An ivory card that rises from the bottom. `rows` are Controls; buttons go in a row at the end.
func card(rows: Array, buttons: Array, dim := 0.45, slide := true) -> Control:
	if modal and is_instance_valid(modal):
		modal.queue_free()
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	# the card slides up inside a full-screen holder (layout-independent animation)
	var slider := Control.new()
	slider.set_anchors_preset(Control.PRESET_FULL_RECT)
	slider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(slider)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.card())
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 26
	p.offset_right = -26
	p.offset_bottom = -_bottom_margin()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	slider.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	for r in rows:
		v.add_child(r)
	if not buttons.is_empty():
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 16)
		for b in buttons:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(b)
		v.add_child(h)
	if slide:
		slider.position.y = 600
		var tw := slider.create_tween()
		tw.tween_property(slider, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		shade.modulate.a = 0.0
		shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.3)
	return modal


func close_card() -> void:
	if modal and is_instance_valid(modal):
		modal.queue_free()
	modal = null


func _title(text: String, size := 52) -> Label:
	var l := label(text, size, TITLE, title_font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # long titles (French) wrap instead of widening the card
	return l


func _body(text: String, size := 28) -> Label:
	var l := label(text, size, INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func win_card(stars: int, turns: int, par: int, coins: int, master: bool, lucie: Array = [], page := 0) -> void:
	var rows := [_title(T.s("master") if master else T.s("lock_open")), stars_row(stars, 76), _body(T.s("in_turns", [turns, par]))]
	if coins > 0:
		rows.append(label(T.s("coins_won", coins), 32, TITLE, body_bold))
	if page > 0:
		rows.append(_icon_line("book-open", T.s("new_page", page), TITLE))
	if not lucie.is_empty():
		rows.append(_lucie_line(str(lucie[0]), str(lucie[1])))
	card(rows, [button(T.s("replay"), false, "replay", null, 30, "rotate-ccw"), button(T.s("next"), true, "next", null, 32, "play")], 0.25)


## Lucie's face and one line, for a card (a win, a lock that ran out of turns).
func _lucie_line(face: String, text: String) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(92, 92)
	var bg := TextureRect.new()
	bg.texture = Deco.medallion(92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	holder.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = load(Story.lucie(face))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["offset_left", "offset_top"]:
		pic.set(k, 9)
	for k in ["offset_right", "offset_bottom"]:
		pic.set(k, -9)
	holder.add_child(pic)
	h.add_child(holder)
	var l := label("« %s »" % text if Story._fr() else "“%s”" % text, 27, INK, body_bold, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _icon_line(icon: String, text: String, color: Color) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	var ic := TextureRect.new()
	ic.texture = Icons.tex(icon, 36, color, 2.4)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(ic)
	h.add_child(label(text, 30, color, body_bold))
	return h


func out_card(lucie: Array = []) -> void:
	var rows := [_title(T.s("out_title"), 48), _body(T.s("out_body"))]
	if not lucie.is_empty():
		rows.append(_lucie_line(str(lucie[0]), str(lucie[1])))
	card(rows,
		[button(T.s("home"), false, "home", null, 30, "house"), button(T.s("try_again"), true, "restart", null, 30, "rotate-ccw")])


const BONUS_ICONS := {"safe": "lock-keyhole", "spin": "refresh-cw", "rush": "coins", "pick": "key-round", "box": "box", "orrery": "orbit"}


## The bonus round offered after a level: its name, what to do, and the prize up front.
func bonus_card(kind := "safe") -> void:
	var prize := T.s("prize_tiers") if kind in ["safe", "pick", "box"] else T.s("prize_" + kind)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 14)
	var ic := TextureRect.new()
	ic.texture = Icons.tex(BONUS_ICONS.get(kind, "gift"), 52, TITLE, 2.2)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(ic)
	var ht := _title(T.s(kind + "_title"), 54)
	ht.autowrap_mode = TextServer.AUTOWRAP_OFF   # beside its icon in a row: must keep its width
	head.add_child(ht)
	var p := label(prize, 24, TITLE, body_bold)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card([label(T.s("bonus_title"), 26, INK_SOFT, body_bold), head, _body(T.s("bonus_" + kind)), _rule(), p],
		[button(T.s("skip"), false, "bonus_skip", null, 30), button(T.s("play"), true, "bonus_play", null, 32, "play")])


## HUD for Ring Rush, Golden Rush and Tumbler Pick: title, a live info chip, an optional big
## action button, and the one-line help.
var bonus_info: Label


func show_bonus_hud(title: String, help: String, action_text := "", act := "") -> void:
	clear()
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	scrims(hud, 360, 300)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.add_child(label(T.s("bonus_title"), 22, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	mid.add_child(label(title, 46, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true))
	_top_bar(hud, coin_chip(), mid, chip_button(T.s("skip"), "round_skip"))
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_TOP_WIDE)
	chips.offset_top = _top_margin() + 128
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(chips)
	bonus_info = _chip("")
	chips.add_child(bonus_info.get_parent())
	var help_l := label(help, 30, IVORY, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true)
	help_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help_l.offset_left = 30
	help_l.offset_right = -30
	help_l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help_l.offset_bottom = -_bottom_margin() - (128 if action_text != "" else 20)
	hud.add_child(help_l)
	if action_text != "":
		var b := button(action_text, true, act, null, 44)
		b.custom_minimum_size = Vector2(320, 96)
		var c := CenterContainer.new()
		c.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		c.offset_top = -_bottom_margin() - 100
		c.offset_bottom = -_bottom_margin()
		c.add_child(b)
		hud.add_child(c)


func set_bonus_info(text: String) -> void:
	if bonus_info and is_instance_valid(bonus_info):
		bonus_info.text = text


func finale_card() -> void:
	card([banner(_art("hall"), 300, 0.47, T.s("finale_title")), _body(T.s("finale_body"))],
		[button(T.s("open_vault"), true, "finale_start", null, 32, "lock-keyhole")], 0.35)


## The Daily Lock opened: stars, turns, coins (only the first time each day), streak, share.
func daily_card(stars: int, turns: int, par: int, coins: int, streak: int, first: bool) -> void:
	var rows := [_title(T.s("daily_won"), 50), stars_row(stars, 72), _body(T.s("in_turns", [turns, par]))]
	if first:
		rows.append(label(T.s("coins_won", coins), 32, TITLE, body_bold))
	else:
		rows.append(_body(T.s("daily_again"), 24))
	if streak > 0:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 8)
		var ic := TextureRect.new()
		ic.texture = Icons.tex("flame", 34, Color("#C2521C"), 2.2)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		h.add_child(ic)
		h.add_child(label(T.s("daily_share_streak", streak), 30, INK, body_bold))
		rows.append(h)
	rows.append(_body(T.s("daily_tomorrow"), 22))
	card(rows, [button(T.s("share"), false, "daily_share", null, 30, "share-2"), button(T.s("home"), true, "home", null, 30, "house")], 0.25)


## Rotor 1.0 players on 2.0's first launch: what came with them.
func welcome_card(s: Dictionary) -> void:
	var rows := [_title(T.s("welcome_title"), 44), _body(T.s("welcome_body", [int(s["levels"]), int(s["stars"])])),
		label(T.s("welcome_coins", int(s["coins"])), 32, TITLE, body_bold)]
	if int(s["levels"]) > 100:
		rows.append(_body(T.s("welcome_cairo"), 24))
	card(rows, [button(T.s("welcome_go"), true, "welcome_ok", null, 32, "play")], 0.5)


## A new wing has opened: its entrance, a line about it, travel there or keep playing here.
func wing_open_card(w: String) -> void:
	var name := T.s("wing_" + w)
	card([label(T.s("wing_open_title"), 26, INK_SOFT, body_bold),
		banner(str(Wings.get_data(w)["entrance"]), 300, 0.5, name, T.s("wing_" + w + "_sub")),
		_body(T.s("wing_open_body_" + w)),
		button(T.s("travel_to", name), true, "wing_go", w, 32, "chevron-right"),
		button(T.s("keep_playing"), false, "wing_stay", null, 28)], [], 0.5)


## Players from before the story (2.1): who Lucie is, once. Their progress and pages are already there.
func previously_card() -> void:
	var t: Array = Story.previously()
	card([label(str(t[0]).to_upper(), 24, INK_SOFT, body_bold),
		banner(Story.scene("montreal", "open"), 300, 0.4, str(t[1])),
		_body(str(t[2]), 27), _body(str(t[3]), 24)],
		[button(T.s("story_continue"), true, "story_ok", null, 32, "chevron-right")], 0.5)


func treasure_card() -> void:
	card([label(T.s("treasure_found"), 26, INK_SOFT, body_bold), _title(T.s(str(Wings.get_data(wing)["treasure"]) + "_name"), 46), _body(T.s(str(Wings.get_data(wing)["treasure"]) + "_desc"), 26)],
		[button(T.s("home"), false, "home", null, 30, "house"), button(T.s("hall"), true, "hall", null, 30, "landmark")], 0.15)


# --------------------------------------------------------------------------------------- home

## `level` = the level Play opens, 0 when every level of the wing is solved.
func show_home(level: int, stars: int, total: int, finale_open: bool) -> void:
	clear()
	scrims(root, 430, 300, 0.75)
	_top_bar(root, coin_chip(), _reward_medals(), medal("settings", "", "settings", 84))
	var title := label(T.s("title"), 150, BRASS, title_font)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = _top_margin() + 70
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("shadow_outline_size", 12)
	root.add_child(title)
	var sub := label(T.s("subtitle"), 36, IVORY, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true)
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = _top_margin() + 250
	root.add_child(sub)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.card())
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 26
	p.offset_right = -26
	p.offset_bottom = -_bottom_margin()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var ban := banner(_art("entrance"), 290, 0.5, T.s("wing_" + wing), T.s("wing_" + wing + "_sub"))
	v.add_child(ban)
	var open := Wings.is_open(wing)
	if not open:
		var veil := ColorRect.new()
		veil.color = Color(0.05, 0.03, 0.02, 0.55)
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ban.add_child(veil)
		var lk := TextureRect.new()
		lk.texture = Icons.tex("lock-keyhole", 72, IVORY, 2.2)
		lk.set_anchors_preset(Control.PRESET_FULL_RECT)
		lk.offset_bottom = -90
		lk.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ban.add_child(lk)
	# arrows to the other wings
	var i := Wings.index(wing)
	for side in [-1, 1]:
		var j: int = i + side
		if j < 0 or j >= Wings.ORDER.size():
			continue
		var m := medal("chevron-left" if side < 0 else "chevron-right", "", "wing_prev" if side < 0 else "wing_next", 70)
		m.set_anchors_preset(Control.PRESET_CENTER_LEFT if side < 0 else Control.PRESET_CENTER_RIGHT)
		m.position = Vector2(8 if side < 0 else 0, 0)
		m.offset_top = -60
		if side > 0:
			m.offset_left = -78
		else:
			m.offset_left = 8
		ban.add_child(m)
	var prog := HBoxContainer.new()
	prog.alignment = BoxContainer.ALIGNMENT_CENTER
	prog.add_theme_constant_override("separation", 10)
	var st := TextureRect.new()
	st.texture = Icons.tex("star", 34, Color("#7A4F14"), 1.5, Color("#E3AE45"))
	st.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	prog.add_child(st)
	prog.add_child(label("%d / %d" % [stars, total * 3], 30, INK, body_bold))
	v.add_child(prog)
	var done := level <= 0
	if not open:
		var o: Array = Wings.get_data(wing)["opens"]
		var note := label(T.s("wing_locked", [int(o[1]), T.s("wing_" + str(o[0]))]), 28, INK_SOFT, body_bold)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(note)
	else:
		var play: Button
		if not done:
			play = button("%s · %s" % [T.s("play"), T.s("level_n", level)], true, "play", null, 38, "play")
		elif not finale_open:
			play = button(T.s("open_vault"), true, "finale", null, 36, "lock-keyhole")
		else:
			play = button(T.s("levels"), true, "map", null, 38, "layout-grid")
		v.add_child(play)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	# the Daily Lock: today's status and the streak, on every wing's card
	var streak := Daily.live_streak()
	var dtext := T.s("daily_title")
	if Daily.won_today():
		dtext = T.s("daily_done")
	if streak > 1:
		dtext += " · " + T.s("daily_streak_short", streak)
	var daily := button(dtext, false, "daily", null, 28, "check" if Daily.won_today() else "calendar-days")
	v.add_child(daily)
	var row := [button(T.s("hall"), false, "hall", null, 28, "landmark")]
	if open and not (done and finale_open):   # the big button is already "Levels" then
		row.push_front(button(T.s("levels"), false, "map", null, 28, "layout-grid"))
	for b in row:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)


## The statistics question (Quebec Law 25): what is sent, to whom, and why, before anything is.
func consent_card() -> void:
	var priv := Button.new()
	priv.flat = true
	priv.focus_mode = Control.FOCUS_NONE
	priv.text = T.s("privacy")
	priv.add_theme_font_override("font", body_bold)
	priv.add_theme_font_size_override("font_size", 26)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		priv.add_theme_color_override(c, TITLE)
	priv.pressed.connect(func(): _press("privacy", null))
	card([_title(T.s("consent_title"), 48), _body(T.s("consent_body")), priv],
		[button(T.s("consent_decline"), false, "consent_no", null, 28), button(T.s("consent_allow"), true, "consent_yes", null, 30)])


## Star chest, 7-day key and Lockbox, beside Settings on the home screen. A badge shows what is
## waiting: chests ready, a key to claim today, golden keys in hand.
func _reward_medals() -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 10)
	var chest := medal("gift", "", "chest", 84)
	var ready := int(Rewards.chest_progress()["ready"])
	if ready > 0:
		_badge(chest, 84).text = str(ready)
	var key := medal("key-round", "", "daily_key", 84)
	if Rewards.can_claim_key():
		_badge(key, 84).text = "!"
	var box := medal("palette", "", "lockbox", 84)
	var gk := int(SaveData.d.get("golden_keys", 0))
	if gk > 0:
		_badge(box, 84).text = str(gk)
	var book := medal("book-open", "", "notebook", 84)
	var fresh := Story.pages_earned_all() - int(SaveData.d.get("pages_seen", 0))
	if fresh > 0:
		_badge(book, 84).text = str(fresh)
	for m in [book, chest, key, box]:
		m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(m)
	return h


## The star chest: how far the bar is, and what the next chest holds (shown before it is opened).
func chest_card() -> void:
	var pr := Rewards.chest_progress()
	var ready := int(pr["ready"])
	var rows := [_title(T.s("chest_title"), 50), _body(T.s("chest_body", Rewards.CHEST_COST))]
	var bar := ProgressBar.new()
	bar.max_value = Rewards.CHEST_COST
	bar.value = int(pr["have"])
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 26)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.2, 0.15, 0.1, 0.25)
	bg.set_corner_radius_all(13)
	var fg := StyleBoxFlat.new()
	fg.bg_color = BRASS
	fg.set_corner_radius_all(13)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	rows.append(bar)
	rows.append(label(T.s("chest_ready", ready) if ready > 0 else T.s("chest_bar", [int(pr["have"]), Rewards.CHEST_COST]), 28, INK, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	rows.append(_rule())
	rows.append(label(T.s("chest_inside"), 24, INK_SOFT, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	rows.append(label(" · ".join(Rewards.lines(Rewards.next_chest())), 32, TITLE, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	var buttons := [button(T.s("close"), false, "card_close", null, 30)]
	if ready > 0:
		buttons.append(button(T.s("chest_open"), true, "chest_open", null, 32, "gift"))
	card(rows, buttons)


## The 7-day key: a row of seven days, today's highlighted; day 7 is a golden key.
func key_card() -> void:
	var day := Rewards.key_day()
	var can := Rewards.can_claim_key()
	var rows := [_title(T.s("key_title"), 50), _body(T.s("key_body"))]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in 7:
		var p := PanelContainer.new()
		var st := StyleBoxFlat.new()
		var here := i + 1 == day
		st.bg_color = BRASS if here and can else (Color(0.2, 0.15, 0.1, 0.12) if i + 1 >= day else Color(0.25, 0.55, 0.35, 0.25))
		st.set_corner_radius_all(14)
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		p.add_theme_stylebox_override("panel", st)
		p.custom_minimum_size = Vector2(148, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.add_child(label(T.s("key_day", i + 1), 22, INK_SOFT, body_bold, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(label(" ".join(Rewards.lines(Rewards.KEY_DAYS[i])) if i < 6 else T.s("golden_key"), 22, INK, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
		p.add_child(v)
		grid.add_child(p)
	var c := CenterContainer.new()
	c.add_child(grid)
	rows.append(c)
	var buttons := [button(T.s("close"), false, "card_close", null, 30)]
	if can:
		buttons.append(button(T.s("key_claim", day), true, "key_claim", null, 32, "key-round"))
	else:
		rows.append(label(T.s("key_tomorrow"), 26, INK_SOFT, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	card(rows, buttons)


## The Lockbox: dial, marble and hub styles. Tap a style to wear it, or to buy or open it.
func lockbox_card() -> void:
	var gk := int(SaveData.d.get("golden_keys", 0))
	var rows := [_title(T.s("lockbox_title"), 50), _body(T.s("lockbox_body"))]
	if gk > 0:
		rows.append(label(T.s("golden_keys_n", gk), 26, TITLE, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	for kind in Rewards.KINDS:
		rows.append(label(T.s("lockbox_" + kind), 26, INK_SOFT, body_bold, HORIZONTAL_ALIGNMENT_CENTER))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		for id in Rewards.ids_of(kind):
			var text := T.s("skin_" + id)
			if Rewards.equipped(kind) == id:
				text += "  ✓"
			elif not Rewards.owns(id):
				text += " · ● %d" % int(Rewards.SKINS[id]["price"])
			var b := button(text, Rewards.equipped(kind) == id, "skin", id, 24)
			b.custom_minimum_size = Vector2(300, 0)
			grid.add_child(b)
		var c := CenterContainer.new()
		c.add_child(grid)
		rows.append(c)
	card(rows, [button(T.s("close"), false, "card_close", null, 30)])


## Buying or opening a style: price up front, with the golden key as the other way in.
func skin_buy_card(id: String) -> void:
	var price := int(Rewards.SKINS[id]["price"])
	var rows := [_title(T.s("skin_" + id), 50), _body(T.s("skin_buy_body", [T.s("lockbox_" + str(Rewards.SKINS[id]["kind"])).to_lower(), price]))]
	var buttons := [button(T.s("close"), false, "lockbox", null, 28)]
	if int(SaveData.d.get("golden_keys", 0)) > 0:
		buttons.append(button(T.s("use_golden_key"), false, "skin_key", id, 28, "key-round"))
	if int(SaveData.d["coins"]) >= price:
		buttons.append(button("● %d" % price, true, "skin_buy", id, 30, "coins"))
	else:
		rows.append(label(T.s("not_enough_coins"), 26, INK_SOFT, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	card(rows, buttons)


## A reward handed out (chest, key): what came, and a Collect button that only closes the card.
func reward_card(title: String, lines: Array) -> void:
	var rows := [_title(title, 54)]
	for r in lines:
		rows.append(label(r, 32, INK, body_bold, HORIZONTAL_ALIGNMENT_CENTER))
	card(rows, [button(T.s("collect"), true, "reward_close", null, 32, "coins")])


## The wing's entrance, shown the first time the player walks into Montréal: the bank's bronze
## doors in the snow, a slow push towards them, one line of story and the way in.
func show_wing_intro() -> void:
	show_chapter(wing, "open", "intro_done", T.s("wing_enter"), "lock-keyhole")


## A chapter card of the story, full screen: the painted scene, "Chapter N", its title and 2–3 lines
## in Lucie's voice. `part` "open" when a wing opens (its first visit), "vault" at its Grand Vault.
func show_chapter(w: String, part: String, act: String, btn: String, icon := "chevron-right") -> void:
	clear()
	var pic := TextureRect.new()
	var path := Story.scene(w, part)
	pic.texture = load(path if ResourceLoader.exists(path) else str(Wings.get_data(w)["entrance"]))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# the painting fills the top of the screen and fades into a dark page that holds the text
	var page := ColorRect.new()
	page.color = Color(0.07, 0.045, 0.025)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.anchor_bottom = 0.7
	pic.clip_contents = true
	root.add_child(pic)
	var fade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.07, 0.045, 0.025, 0.0))
	g.set_color(1, Color(0.07, 0.045, 0.025, 1.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.anchor_top = 0.45
	fade.anchor_bottom = 0.75
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	scrims(root, 220, 0, 0.6)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_left = 44
	v.offset_right = -44
	v.offset_bottom = -_bottom_margin() - 12
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)
	v.add_child(label(T.s("wing_" + w).to_upper() if part == "open" else T.s("finale_title"), 26, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	var t := label(Story.chapter_title(w), 54, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	v.add_child(lines)
	for line in Story.lines(w, part):
		var l := label(line, 29, IVORY, body_font, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lines.add_child(l)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	v.add_child(sp)
	v.add_child(button(btn, true, act, w, 34, icon))
	# a slow push into the painting; the lines come in one after another, like a page being read
	pic.pivot_offset = Vector2(360, 600)
	var tw := pic.create_tween()
	tw.tween_property(pic, "scale", Vector2.ONE * 1.06, 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for c in v.get_children():
		c.modulate.a = 0.0
	for c in lines.get_children():
		c.modulate.a = 0.0
	var t2 := v.create_tween()
	t2.tween_interval(0.5)
	for c in v.get_children():
		if c == lines:
			c.modulate.a = 1.0
			for l in lines.get_children():
				t2.tween_property(l, "modulate:a", 1.0, 0.6)
				t2.tween_interval(0.25)
		else:
			t2.tween_property(c, "modulate:a", 1.0, 0.45)
	root.modulate.a = 0.0
	root.create_tween().tween_property(root, "modulate:a", 1.0, 0.6)


## Fade the whole UI layer out (the intro's exit).
func fade_out(secs := 0.5) -> void:
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, secs)
	await tw.finished
	root.modulate.a = 1.0


# --------------------------------------------------------------------------------------- level map

func show_map(total: int, unlocked: int, stars: Dictionary, wing: String, finale_open: bool) -> void:
	clear()
	var pic := TextureRect.new()
	pic.texture = load(_art("hall"))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(pic)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.04, 0.02, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	scrims(root, 260, 200, 0.8)
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.add_child(label(T.s("wing_" + wing), 54, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true))
	t.add_child(label(T.s("wing_" + wing + "_sub"), 22, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	_top_bar(root, medal("house", "", "home", 84), t, coin_chip())
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = _top_margin() + 130
	scroll.offset_bottom = -_bottom_margin()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_map_scroll = scroll
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_theme_constant_override("separation", 30)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	vb.add_child(center)
	for n in range(1, total + 1):
		var tile := _tile(n, n <= unlocked, n == unlocked, int(stars.get("%s-%03d" % [wing, n], 0)), stars.has("%s-%03d" % [wing, n]))
		grid.add_child(tile)
		# bonus rounds already played can be replayed from a small badge on their level
		if Bonus.kind_for(n) != "" and "%s-%03d" % [wing, n] in SaveData.d["bonus_done"]:
			tile.add_child(_replay_badge(n))
	# the Grand Vault after the last level
	var fv := button(T.s("finale_title"), true, "finale", null, 32, "lock-keyhole")
	fv.disabled = unlocked <= total and not finale_open
	if fv.disabled:
		fv.modulate = Color(1, 1, 1, 0.55)
	var fc2 := CenterContainer.new()
	fc2.add_child(fv)
	vb.add_child(fc2)


func _replay_badge(n: int) -> Control:
	var d := 54
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(d, d)
	b.size = Vector2(d, d)
	b.position = Vector2(-6, -8)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var m := TextureRect.new()
	m.texture = Deco.medallion(d, "green")
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var ic := TextureRect.new()
	ic.texture = Icons.tex(BONUS_ICONS.get(Bonus.kind_for(n), "gift"), 26, IVORY, 2.4)
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.button_down.connect(func(): _tap_scroll = _map_scroll.scroll_vertical if _map_scroll else 0)
	b.pressed.connect(func():
		if _map_scroll and absi(_map_scroll.scroll_vertical - _tap_scroll) > 12:
			return
		_press("bonus_replay", n))
	return b


## A level medallion: brass when solved (with its stars), green enamel for the next one to play,
## dimmed with a padlock when locked.
func _tile(n: int, open: bool, current: bool, star_n: int, done: bool) -> Control:
	var d := 104
	var b := Button.new()
	b.custom_minimum_size = Vector2(116, 150)
	b.focus_mode = Control.FOCUS_NONE
	# let drags reach the ScrollContainer (a STOP button swallowed them: the map couldn't scroll)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var face := "green" if current else "brass"
	var m := TextureRect.new()
	m.texture = Deco.medallion(d, face)
	m.position = Vector2((116 - d) / 2.0, 0)
	m.size = Vector2(d, d)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	if open:
		var num := label(str(n), 38, IVORY if current else INK, body_bold)
		num.position = m.position
		num.size = Vector2(d, d)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(num)
		if done:
			var sr := stars_row(star_n, 26, 1)
			sr.position = Vector2(0, d + 4)
			sr.size = Vector2(116, 30)
			sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(sr)
		# a drag that started on a tile scrolls; only a tap opens the level
		b.button_down.connect(func(): _tap_scroll = _map_scroll.scroll_vertical if _map_scroll else 0)
		b.pressed.connect(func():
			if _map_scroll and absi(_map_scroll.scroll_vertical - _tap_scroll) > 12:
				return
			_press("level", n))
		if current:
			var tw := m.create_tween().set_loops()
			m.pivot_offset = Vector2(d, d) / 2.0
			tw.tween_property(m, "scale", Vector2.ONE * 1.06, 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(m, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	else:
		m.modulate = Color(0.42, 0.38, 0.34, 0.9)
		var lk := TextureRect.new()
		lk.texture = Icons.tex("lock-keyhole", 40, Color("#3A2A16"), 2.4)
		lk.position = m.position
		lk.size = Vector2(d, d)
		lk.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lk)
		b.disabled = true
	return b


# --------------------------------------------------------------------------------------- settings

func show_settings(slide := true) -> void:
	var rows: Array = [_title(T.s("settings"))]
	for k in [["sound", "volume-2", "sound"], ["music", "music", "music"], ["haptics", "vibrate", "haptics"], ["symbols", "eye", "color_symbols"]]:
		rows.append(_switch_row(k[1], T.s(k[0]), k[2]))
	if Analytics.configured():   # only in builds that can send statistics at all
		rows.append(_switch_row("chart-column", T.s("stats"), "stats"))
	var lang := HBoxContainer.new()
	lang.add_theme_constant_override("separation", 10)
	lang.add_child(_row_icon("languages"))
	var ll := label(T.s("language"), 30, INK, body_bold, HORIZONTAL_ALIGNMENT_LEFT)
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang.add_child(ll)
	var en: bool = SaveData.setting("lang") == "en"
	lang.add_child(chip_button("English", "lang", "en", en))
	lang.add_child(chip_button("Français", "lang", "fr", not en))
	lang.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.append(lang)
	rows.append(_rule())
	# privacy policy and terms (App Store 5.1.1: reachable from inside the app), then the credits
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 30)
	for l in [["privacy", "privacy"], ["terms", "terms"]]:
		var lb := Button.new()
		lb.flat = true
		lb.focus_mode = Control.FOCUS_NONE
		lb.text = T.s(l[0])
		lb.add_theme_font_override("font", body_bold)
		lb.add_theme_font_size_override("font_size", 26)
		_colors(lb, TITLE)
		for k in ["normal", "hover", "pressed", "focus"]:
			lb.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		lb.pressed.connect(func(): _press(l[1], null))
		links.add_child(lb)
	rows.append(links)
	var cr := label(T.s("credits"), 18, INK_SOFT, body_font)
	cr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.append(cr)
	# the version line: 7 quick taps open the tester tools (as in Cargo Swing)
	var ver := Button.new()
	ver.text = "Rotor %s · Consultation Behtoyi Inc." % ProjectSettings.get_setting("application/config/version")
	ver.flat = true
	ver.focus_mode = Control.FOCUS_NONE
	ver.add_theme_font_override("font", body_font)
	ver.add_theme_font_size_override("font_size", 22)
	_colors(ver, INK_SOFT)
	for k in ["normal", "hover", "pressed", "focus"]:
		ver.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	ver.pressed.connect(func():
		var now := Time.get_ticks_msec()
		_ver_taps = _ver_taps + 1 if now - _ver_last < 700 else 1
		_ver_last = now
		if _ver_taps >= 7:
			_ver_taps = 0
			show_tester())
	rows.append(ver)
	card(rows, [button(T.s("close"), true, "close", null, 32, "x")], 0.45, slide)


var _ver_taps := 0
var _ver_last := 0


## Tester tools (hidden behind 7 taps on the version line): open every wing and level, top up.
func show_tester() -> void:
	Sfx.play("key")
	card([_title(T.s("tester_title"), 46), _body(T.s("tester_body")),
		button(T.s("tester_unlock"), true, "tester_unlock", null, 28, "lock-keyhole"),
		button(T.s("tester_rich"), false, "tester_rich", null, 28, "coins"),
		button(T.s("close"), false, "close", null, 28, "x")], [], 0.5, false)


func _row_icon(name: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Icons.tex(name, 40, TITLE, 2.2)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.custom_minimum_size = Vector2(48, 60)
	return t


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color("#C99B4C")
	r.custom_minimum_size = Vector2(0, 2)
	return r


func _switch_row(icon: String, name: String, key: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(_row_icon(icon))
	var l := label(name, 30, INK, body_bold, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var sw := TextureButton.new()
	sw.toggle_mode = true
	sw.focus_mode = Control.FOCUS_NONE
	sw.texture_normal = Deco.switch(false)
	sw.texture_pressed = Deco.switch(true)
	sw.button_pressed = bool(SaveData.setting(key))
	sw.toggled.connect(func(_on: bool): _press("toggle", key))
	h.add_child(sw)
	return h


# --------------------------------------------------------------------------------------- safecracker

func show_safe_hud() -> void:
	clear()
	safe_hud = Control.new()
	safe_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(safe_hud)
	scrims(safe_hud, 420, 280)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.add_child(label(T.s("bonus_title"), 22, IVORY_DIM, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true))
	mid.add_child(label(T.s("safe_title"), 46, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true))
	var skip := chip_button(T.s("skip"), "safe_skip")
	_top_bar(safe_hud, coin_chip(), mid, skip)
	var lamps := HBoxContainer.new()
	lamps.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lamps.offset_top = _top_margin() + 122
	lamps.alignment = BoxContainer.ALIGNMENT_CENTER
	lamps.add_theme_constant_override("separation", 26)
	safe_hud.add_child(lamps)
	safe_lamps.clear()
	_safe_dir = 0
	for i in 3:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(44, 44)
		lamps.add_child(p)
		safe_lamps.append(p)
	set_safe_lamps(0)
	# the turn direction: a big green enamel plate with a turning arrow (as 1.0's heading)
	safe_plate = PanelContainer.new()
	var ps: StyleBoxTexture = Deco.pill("green").duplicate()
	ps.content_margin_left = 34
	ps.content_margin_right = 40
	ps.content_margin_top = 12
	ps.content_margin_bottom = 18
	safe_plate.add_theme_stylebox_override("panel", ps)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	safe_dir_icon = TextureRect.new()
	safe_dir_icon.custom_minimum_size = Vector2(64, 64)
	safe_dir_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	safe_dir_icon.pivot_offset = Vector2(32, 32)
	h.add_child(safe_dir_icon)
	safe_dir_label = label("", 46, IVORY, title_font)
	h.add_child(safe_dir_label)
	safe_plate.add_child(h)
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	pc.offset_top = _top_margin() + 186
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(safe_plate)
	safe_hud.add_child(pc)
	var help := label(T.s("safe_help"), 30, IVORY, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true)
	help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -_bottom_margin() - 110
	safe_hud.add_child(help)
	safe_misses = label(T.s("safe_misses", 0), 26, IVORY_DIM, body_font, HORIZONTAL_ALIGNMENT_CENTER, true)
	safe_misses.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	safe_misses.offset_top = -_bottom_margin() - 60
	safe_hud.add_child(safe_misses)


func set_safe_lamps(done: int) -> void:
	for i in safe_lamps.size():
		if not is_instance_valid(safe_lamps[i]):
			continue
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(22)
		s.bg_color = Color(0.45, 0.95, 0.55) if i < done else (Color(1.0, 0.78, 0.35) if i == done else Color(0.18, 0.15, 0.12))
		s.border_color = BRASS
		s.set_border_width_all(4)
		if i <= done:
			s.shadow_color = s.bg_color
			s.shadow_size = 12 if i < done else 7
		safe_lamps[i].add_theme_stylebox_override("panel", s)


## dir: +1 right (clockwise), -1 left, 0 = done (plate hidden).
func set_safe_prompt(dir: int, misses: int) -> void:
	if safe_misses and is_instance_valid(safe_misses):
		safe_misses.text = T.s("safe_misses", misses)
	if not safe_plate or not is_instance_valid(safe_plate):
		return
	safe_plate.visible = dir != 0
	if dir == 0 or dir == _safe_dir:
		_safe_dir = dir
		return
	_safe_dir = dir
	safe_dir_label.text = T.s("turn_right") if dir > 0 else T.s("turn_left")
	safe_dir_icon.texture = Icons.tex("rotate-cw" if dir > 0 else "rotate-ccw", 60, IVORY, 2.6)
	if _spin:
		_spin.kill()
	safe_dir_icon.rotation = 0.0
	_spin = safe_dir_icon.create_tween().set_loops()
	_spin.tween_property(safe_dir_icon, "rotation", TAU * dir, 2.2).as_relative()
	# a pop so the change of direction is noticed
	safe_plate.pivot_offset = safe_plate.size / 2.0
	safe_plate.scale = Vector2.ONE * 1.18
	safe_plate.create_tween().tween_property(safe_plate, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func safe_prize_card(title: String, rewards: Array) -> void:
	var rows := [_title(title, 54)]
	for r in rewards:
		rows.append(label(r, 32, INK, body_bold))
	card(rows, [button(T.s("collect"), true, "safe_collect", null, 32, "coins")], 0.2)


# --------------------------------------------------------------------------------------- finale / hall

func show_finale_hud(k: int, budget: int) -> void:
	clear()
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	scrims(hud, 300, 300)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = _top_margin()
	top.add_theme_constant_override("separation", 6)
	hud.add_child(top)
	top.add_child(label(T.s("finale_title"), 46, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true))
	hud_sub = label(T.s("finale_lock", k), 30, IVORY, body_bold, HORIZONTAL_ALIGNMENT_CENTER, true)
	top.add_child(hud_sub)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(chips)
	hud_turns = _chip("")
	chips.add_child(hud_turns.get_parent())
	_booster_bar(hud, true)
	set_boosters(int(SaveData.d["undos"]), int(SaveData.d["hints"]))


func show_hall_hud(title: String, sub: String) -> void:
	clear()
	var t := label(T.s("hall_title"), 50, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true)
	_top_bar(root, medal("house", "", "home", 84), t, null)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Deco.card())
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 26
	p.offset_right = -26
	p.offset_bottom = -_bottom_margin()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	hud_title = _title(title, 42)
	hud_sub = _body(sub, 26)
	hud_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hud_title)
	v.add_child(hud_sub)


func set_hall_text(title: String, sub: String) -> void:
	if hud_title and is_instance_valid(hud_title):
		hud_title.text = title
	if hud_sub and is_instance_valid(hud_sub):
		hud_sub.text = sub


# --------------------------------------------------------------------------------------- notebook

const INK_SEPIA := Color(0.29, 0.19, 0.1)
const PAPER := Color(0.93, 0.87, 0.74)

## A level's dial, sketched in ink the way Émile draws them in his notebook (rings, spokes and the
## marbles where the level starts them). Seeded wobble, so the same page always looks the same.
class NoteDial extends Control:
	var def: Dictionary
	var faint := false

	func _draw() -> void:
		var rings: Array = def.get("rings", [])
		var R := rings.size()
		var S := int(def.get("spokes", 6))
		if R == 0:
			return
		var c := size * 0.5
		var outer := minf(size.x, size.y) * 0.46
		var hub := outer * 0.24
		var band := (outer - hub) / R
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(def.get("id", "")))
		var ink := INK_SEPIA
		ink.a = 0.25 if faint else 0.85
		# ring edges: hand-drawn circles (two passes, slightly off)
		for i in R + 1:
			var rad := hub + band * i
			for pass_n in 2:
				var pts := PackedVector2Array()
				var ph := rng.randf() * TAU
				for k in 73:
					var t := TAU * k / 72.0
					var wob := 1.0 + 0.012 * sin(t * 3.0 + ph) + rng.randf_range(-0.004, 0.004)
					pts.append(c + Vector2(sin(t), -cos(t)) * rad * wob)
				draw_polyline(pts, ink, 2.2 if pass_n == 0 else 1.1, true)
		# spokes, faint
		var sp := ink
		sp.a *= 0.35
		for p in S:
			var t := TAU * (p + 0.5) / S
			draw_line(c + Vector2(sin(t), -cos(t)) * hub, c + Vector2(sin(t), -cos(t)) * outer, sp, 1.2, true)
		# the top mark: where lines are read
		draw_line(c + Vector2(0, -outer - 4), c + Vector2(0, -outer - 22), ink, 2.4, true)
		if faint:
			return
		for r in R:
			var s: String = rings[r]
			for p in S:
				var ch := s[p]
				if ch == ".":
					continue
				var t := TAU * p / S
				var rad := hub + band * (r + 0.5)
				var at := c + Vector2(sin(t), -cos(t)) * rad + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
				var mr := minf(band * 0.32, TAU * rad / S * 0.3)
				var col := _ink_color(ch)
				if col.a > 0.0:
					draw_circle(at, mr, col, true, -1.0, true)
				draw_arc(at, mr, 0, TAU, 24, ink, 1.8, true)
				if ch == "#":
					draw_line(at - Vector2(mr, mr) * 0.6, at + Vector2(mr, mr) * 0.6, ink, 1.8, true)
					draw_line(at + Vector2(-mr, mr) * 0.6, at + Vector2(mr, -mr) * 0.6, ink, 1.8, true)

	static func _ink_color(ch: String) -> Color:
		var u := ch.unicode_at(0)
		var k := -1
		if u >= 97 and u < 103:
			k = u - 97
		elif u >= 65 and u < 71:
			k = u - 65
		elif u >= 49 and u < 55:
			k = u - 49
		elif u >= 117 and u < 123:
			k = u - 117
		if k < 0:
			return Color(0, 0, 0, 0)
		# watercolour: the marble colour washed toward the paper
		var col: Color = Dial.PIN_COLORS[k].lerp(PAPER, 0.35)
		col.a = 0.9
		return col


var note_pages: Array = []   # [wing, page] for every page of every open wing
var note_i := 0


## Grandpa's notebook: one page per ten levels; a page is the dial of the level that earned it.
func show_notebook(start := -1) -> void:
	note_pages = []
	for w in Wings.ORDER:
		if Levels.wing(w) and Wings.is_open(w) and Story.NOTES.has(w):
			for k in range(1, Story.pages(w) + 1):
				note_pages.append([w, k])
	if start < 0:
		# the newest page earned, else the first one
		start = 0
		for i in note_pages.size():
			if Story.page_earned(note_pages[i][0], note_pages[i][1]):
				start = i
	note_i = clampi(start, 0, note_pages.size() - 1)
	_notebook_page()


func _notebook_page() -> void:
	clear()
	var w: String = note_pages[note_i][0]
	var k: int = note_pages[note_i][1]
	var earned := Story.page_earned(w, k)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.08, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var paper := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = PAPER
	st.set_corner_radius_all(14)
	st.border_color = BRASS_DARK
	st.set_border_width_all(3)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 18
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 26
	st.content_margin_bottom = 30
	paper.add_theme_stylebox_override("panel", st)
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.offset_left = 22
	paper.offset_right = -22
	paper.offset_top = _top_margin() + 104
	paper.offset_bottom = -_bottom_margin() - 150
	root.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	paper.add_child(v)
	v.add_child(label(T.s("wing_" + w) + "  ·  " + T.s("page_n", [k, Story.pages(w)]), 26, BRASS_DARK, body_bold))
	var dial := NoteDial.new()
	dial.def = Levels.level(w, k * 10)
	dial.faint = not earned
	dial.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dial.custom_minimum_size = Vector2(0, 360)
	dial.name = "NoteDial"
	v.add_child(dial)
	var line: Label
	if earned:
		line = label(Story.note(w, k), 32, INK_SEPIA, body_font)
		line.add_theme_constant_override("line_spacing", 4)
		v.add_child(line)
		v.add_child(label("— É. L.", 26, BRASS_DARK, body_bold, HORIZONTAL_ALIGNMENT_RIGHT))
		v.add_child(label(T.s("level_n", k * 10), 22, BRASS_DARK, body_font))
	else:
		line = label(T.s("page_locked", [k * 10, T.s("wing_" + w)]), 28, BRASS_DARK, body_bold)
		v.add_child(line)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var title := label(T.s("notebook"), 44, BRASS, title_font, HORIZONTAL_ALIGNMENT_CENTER, true)
	_top_bar(root, medal("x", "", "notebook_close", 84), title, null)
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_bottom = -_bottom_margin()
	bot.offset_top = -_bottom_margin() - 130
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 60)
	root.add_child(bot)
	var prev := medal("chevron-left", "", "note_prev", 96)
	var next := medal("chevron-right", "", "note_next", 96)
	prev.modulate.a = 1.0 if note_i > 0 else 0.35
	next.modulate.a = 1.0 if note_i < note_pages.size() - 1 else 0.35
	bot.add_child(prev)
	bot.add_child(label("%d / %d" % [Story.pages_earned_all(), note_pages.size()], 28, IVORY, body_bold))
	bot.add_child(next)


func notebook_turn(d: int) -> void:
	var j := note_i + d
	if j < 0 or j >= note_pages.size():
		return
	note_i = j
	_notebook_page()
