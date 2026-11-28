class_name Ui
extends CanvasLayer
## Every 2D screen, built in code. Emits signals only; main.gd decides what happens.

signal action(name: String, arg: Variant)

const IVORY := Color(0.96, 0.91, 0.8)
const IVORY_DIM := Color(0.8, 0.74, 0.64)
const BRASS := Color(0.86, 0.68, 0.38)
const BRASS_DARK := Color(0.5, 0.37, 0.18)
const INK := Color(0.12, 0.08, 0.04)
const PANEL := Color(0.07, 0.055, 0.045, 0.9)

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
var undo_btn: Button
var hint_btn: Button
var toast: PanelContainer
var toast_label: Label
var modal: Control
var safe_hud: Control
var safe_lamps: Array[Panel] = []
var safe_prompt: Label
var safe_misses: Label
var safe_insets := Vector4.ZERO


func _ready() -> void:
	title_font = load("res://assets/fonts/Limelight-Regular.ttf")
	var base: Font = load("res://assets/fonts/JosefinSans[wght].ttf")
	body_font = FontVariation.new()
	body_font.base_font = base
	body_font.variation_opentype = {"wght": 500}
	body_bold = FontVariation.new()
	body_bold.base_font = base
	body_bold.variation_opentype = {"wght": 700}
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

func label(text: String, size := 30, color := IVORY, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else body_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	# only long text wraps; short labels in rows would otherwise wrap letter by letter
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 30 else TextServer.AUTOWRAP_OFF
	return l


func panel_style(bg := PANEL, border := BRASS, radius := 22, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 22
	s.content_margin_bottom = 22
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 14
	return s


func button(text: String, primary := true, act := "", arg: Variant = null, size := 34) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", body_bold)
	b.add_theme_font_size_override("font_size", size)
	var n := StyleBoxFlat.new()
	n.set_corner_radius_all(40)
	n.content_margin_left = 34
	n.content_margin_right = 34
	n.content_margin_top = 16
	n.content_margin_bottom = 14
	if primary:
		n.bg_color = BRASS
		n.border_color = Color(1.0, 0.88, 0.6)
		n.set_border_width_all(2)
		n.shadow_color = Color(0, 0, 0, 0.4)
		n.shadow_size = 8
		for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(k, INK)
	else:
		n.bg_color = Color(0.1, 0.08, 0.06, 0.85)
		n.border_color = BRASS
		n.set_border_width_all(2)
		for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(k, IVORY)
	var p := n.duplicate()
	p.bg_color = n.bg_color.darkened(0.18)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if act != "":
		b.pressed.connect(func(): _press(act, arg))
	return b


func _press(act: String, arg: Variant) -> void:
	Sfx.play("tap", -6.0)
	action.emit(act, arg)


func icon_button(text: String, act: String, size := 44) -> Button:
	var b := button(text, false, act, null, size)
	var n: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	n.set_corner_radius_all(48)
	n.content_margin_left = 22
	n.content_margin_right = 22
	n.content_margin_top = 10
	n.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	return b


## Three brass stars, filled up to `n`.
func stars_row(n: int, size := 64) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	for i in 3:
		var l := label("★", size, BRASS if i < n else Color(0.3, 0.25, 0.2), title_font)
		h.add_child(l)
	return h


func coin_chip() -> PanelContainer:
	var p := PanelContainer.new()
	var s := panel_style(Color(0.08, 0.06, 0.04, 0.8), BRASS_DARK, 30, 2)
	s.content_margin_left = 18
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 6
	s.shadow_size = 0
	p.add_theme_stylebox_override("panel", s)
	coin_label = label("● %d" % int(SaveData.d["coins"]), 30, BRASS, body_bold)
	p.add_child(coin_label)
	return p


func update_coins() -> void:
	if coin_label and is_instance_valid(coin_label):
		coin_label.text = "● %d" % int(SaveData.d["coins"])


func clear() -> void:
	for c in root.get_children():
		c.queue_free()
	hud = null
	modal = null
	safe_hud = null
	toast = null


## Soft dark gradients at the top and bottom so text reads over the brass and wood.
func scrims(parent: Control, top := 300.0, bottom := 300.0) -> void:
	for up in [true, false]:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0.5, 0.0 if up else 1.0)
		t.fill_to = Vector2(0.5, 1.0 if up else 0.0)
		t.width = 4
		t.height = 128
		var r := TextureRect.new()
		r.texture = t
		r.stretch_mode = TextureRect.STRETCH_SCALE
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


# --------------------------------------------------------------------------------------- play HUD

func show_hud(title: String, sub: String, par: int, budget: int, undos: int, hints: int) -> void:
	clear()
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	scrims(hud, 330, 260)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = _top_margin()
	top.add_theme_constant_override("separation", 12)
	hud.add_child(top)
	top.add_child(icon_button("⌂", "home"))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	hud_title = label(title, 44, IVORY, title_font)
	hud_sub = label(sub, 24, IVORY_DIM)
	mid.add_child(hud_title)
	mid.add_child(hud_sub)
	top.add_child(mid)
	top.add_child(coin_chip())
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
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_bottom = -_bottom_margin()
	bot.offset_top = -_bottom_margin() - 96
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 18)
	hud.add_child(bot)
	undo_btn = button("", false, "undo", null, 30)
	bot.add_child(undo_btn)
	bot.add_child(button(T.s("restart"), false, "restart", null, 30))
	hint_btn = button("", false, "hint", null, 30)
	bot.add_child(hint_btn)
	set_boosters(undos, hints)


func _chip(text: String) -> Label:
	var p := PanelContainer.new()
	var s := panel_style(Color(0.06, 0.05, 0.04, 0.72), BRASS_DARK, 24, 2)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 6
	s.content_margin_bottom = 4
	s.shadow_size = 0
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, 26, IVORY)
	p.add_child(l)
	return l


func set_turns(text: String, urgent := false) -> void:
	if hud_turns:
		hud_turns.text = text
		hud_turns.add_theme_color_override("font_color", Color(1.0, 0.55, 0.4) if urgent else IVORY)


func set_boosters(undos: int, hints: int) -> void:
	if undo_btn:
		undo_btn.text = "%s · %d" % [T.s("undo"), undos]
	if hint_btn:
		hint_btn.text = "%s · %d" % [T.s("hint"), hints]


func show_toast(text: String, secs := 5.0) -> void:
	if toast and is_instance_valid(toast):
		toast.queue_free()
	toast = PanelContainer.new()
	toast.add_theme_stylebox_override("panel", panel_style(Color(0.07, 0.055, 0.045, 0.92), BRASS, 20, 2))
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 40
	toast.offset_right = -40
	toast.offset_top = _top_margin() + 190
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label = label(text, 28, IVORY)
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

## A card that rises from the bottom. `rows` are Controls; buttons go in a row at the end.
func card(rows: Array, buttons: Array, dim := 0.45) -> Control:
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
	p.add_theme_stylebox_override("panel", panel_style(Color(0.075, 0.06, 0.048, 0.96), BRASS, 30, 3))
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 30
	p.offset_right = -30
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
		h.add_theme_constant_override("separation", 18)
		for b in buttons:
			h.add_child(b)
		v.add_child(h)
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


func win_card(stars: int, turns: int, par: int, coins: int, master: bool) -> void:
	var rows := [label(T.s("master") if master else T.s("lock_open"), 52, BRASS, title_font), stars_row(stars, 78),
		label(T.s("in_turns", [turns, par]), 28, IVORY_DIM)]
	if coins > 0:
		rows.append(label(T.s("coins_won", coins), 34, BRASS, body_bold))
	card(rows, [button(T.s("replay"), false, "replay"), button(T.s("next"), true, "next")], 0.25)


func out_card() -> void:
	card([label(T.s("out_title"), 48, BRASS, title_font), label(T.s("out_body"), 28, IVORY_DIM)],
		[button(T.s("home"), false, "home"), button(T.s("try_again"), true, "restart")])


func bonus_card() -> void:
	card([label(T.s("bonus_title"), 26, BRASS_DARK.lightened(0.3), body_bold), label(T.s("safe_title"), 54, BRASS, title_font),
		label(T.s("bonus_safe"), 28, IVORY_DIM)],
		[button(T.s("skip"), false, "bonus_skip"), button(T.s("play"), true, "bonus_play")])


func finale_card() -> void:
	card([label(T.s("finale_title"), 54, BRASS, title_font), label(T.s("finale_body"), 28, IVORY_DIM)],
		[button(T.s("open_vault"), true, "finale_start")], 0.35)


func treasure_card() -> void:
	card([label(T.s("treasure_found"), 26, BRASS_DARK.lightened(0.3), body_bold), label(T.s("egg_name"), 48, BRASS, title_font),
		label(T.s("egg_desc"), 27, IVORY_DIM)],
		[button(T.s("home"), false, "home"), button(T.s("hall"), true, "hall")], 0.15)


# --------------------------------------------------------------------------------------- home

func show_home(level: int, stars: int, total: int, finale_open: bool) -> void:
	clear()
	scrims(root, 420, 520)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 26
	top.offset_right = -26
	top.offset_top = _top_margin()
	root.add_child(top)
	top.add_child(coin_chip())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(icon_button("⚙", "settings"))
	var title := label(T.s("title"), 150, BRASS, title_font)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = _top_margin() + 70
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("shadow_outline_size", 12)
	root.add_child(title)
	var sub := label(T.s("subtitle"), 36, IVORY, body_bold)
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = _top_margin() + 250
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub.add_theme_constant_override("shadow_outline_size", 10)
	root.add_child(sub)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color(0.07, 0.055, 0.045, 0.9), BRASS, 30, 2))
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 34
	p.offset_right = -34
	p.offset_bottom = -_bottom_margin()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(label(T.s("wing_montreal"), 50, BRASS, title_font))
	v.add_child(label(T.s("wing_montreal_sub"), 26, IVORY_DIM))
	v.add_child(label("★ %d / %d" % [stars, total * 3], 28, BRASS, body_bold))
	var play := button("%s · %s" % [T.s("play"), T.s("level_n", mini(level, total))] if level <= total else T.s("levels"), true, "play" if level <= total else "map", null, 40)
	v.add_child(play)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	h.add_child(button(T.s("levels"), false, "map"))
	h.add_child(button(T.s("hall"), false, "hall"))
	v.add_child(h)


# --------------------------------------------------------------------------------------- level map

func show_map(total: int, unlocked: int, stars: Dictionary, wing: String, finale_open: bool) -> void:
	clear()
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.02, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = _top_margin()
	root.add_child(top)
	top.add_child(icon_button("⌂", "home"))
	var t := label(T.s("wing_montreal"), 52, BRASS, title_font)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(coin_chip())
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = _top_margin() + 130
	scroll.offset_bottom = -_bottom_margin()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 22)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	scroll.add_child(center)
	for n in range(1, total + 1):
		var id := "%s-%03d" % [wing, n]
		var b := Button.new()
		b.custom_minimum_size = Vector2(112, 128)
		b.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(56)
		var open := n <= unlocked
		var done := stars.has(id)
		st.bg_color = BRASS if done else (Color(0.18, 0.14, 0.1) if open else Color(0.1, 0.085, 0.07))
		st.border_color = Color(1, 0.9, 0.6) if n == unlocked else (BRASS if open else Color(0.25, 0.2, 0.15))
		st.set_border_width_all(4 if n == unlocked else 2)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("disabled", st)
		b.text = "%d\n%s" % [n, "★".repeat(int(stars.get(id, 0)))] if open else "%d\n" % n
		b.add_theme_font_override("font", body_bold)
		b.add_theme_font_size_override("font_size", 32)
		var fc := INK if done else (IVORY if open else Color(0.4, 0.35, 0.3))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(k, fc)
		b.disabled = not open
		if open:
			b.pressed.connect(func(): _press("level", n))
		grid.add_child(b)
	# the Grand Vault after the last level
	var fv := button(T.s("finale_title"), finale_open or unlocked > total, "finale", null, 30)
	fv.disabled = unlocked <= total
	var fc2 := CenterContainer.new()
	fc2.add_child(fv)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 30)
	center.remove_child(grid)
	vb.add_child(grid)
	vb.add_child(fc2)
	center.add_child(vb)


# --------------------------------------------------------------------------------------- settings

func show_settings() -> void:
	var rows: Array = [label(T.s("settings"), 52, BRASS, title_font)]
	for k in ["sound", "music", "haptics"]:
		rows.append(_toggle_row(T.s(k), T.s("on") if SaveData.setting(k) else T.s("off"), "toggle", k))
	rows.append(_toggle_row(T.s("language"), "English" if SaveData.setting("lang") == "en" else "Français", "lang", null))
	rows.append(label("Rotor %s · Consultation Behtoyi Inc." % ProjectSettings.get_setting("application/config/version"), 22, IVORY_DIM))
	card(rows, [button(T.s("close"), true, "close")])


func _toggle_row(name: String, value: String, act: String, arg: Variant) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := label(name, 32, IVORY, null, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(button(value, false, act, arg, 28))
	return h


# --------------------------------------------------------------------------------------- safecracker

func show_safe_hud() -> void:
	clear()
	safe_hud = Control.new()
	safe_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(safe_hud)
	scrims(safe_hud, 360, 260)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = _top_margin()
	safe_hud.add_child(top)
	top.add_child(coin_chip())
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(label(T.s("bonus_title"), 22, IVORY_DIM, body_bold))
	mid.add_child(label(T.s("safe_title"), 46, BRASS, title_font))
	top.add_child(mid)
	top.add_child(button(T.s("skip"), false, "safe_skip", null, 26))
	var lamps := HBoxContainer.new()
	lamps.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lamps.offset_top = _top_margin() + 140
	lamps.alignment = BoxContainer.ALIGNMENT_CENTER
	lamps.add_theme_constant_override("separation", 26)
	safe_hud.add_child(lamps)
	safe_lamps.clear()
	for i in 3:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(48, 48)
		lamps.add_child(p)
		safe_lamps.append(p)
	set_safe_lamps(0)
	safe_prompt = label("", 44, IVORY, title_font)
	safe_prompt.set_anchors_preset(Control.PRESET_TOP_WIDE)
	safe_prompt.offset_top = _top_margin() + 205
	safe_hud.add_child(safe_prompt)
	var help := label(T.s("safe_help"), 28, IVORY_DIM)
	help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -_bottom_margin() - 110
	safe_hud.add_child(help)
	safe_misses = label(T.s("safe_misses", 0), 26, IVORY_DIM)
	safe_misses.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	safe_misses.offset_top = -_bottom_margin() - 60
	safe_hud.add_child(safe_misses)


func set_safe_lamps(done: int) -> void:
	for i in safe_lamps.size():
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(24)
		s.bg_color = Color(0.45, 0.95, 0.55) if i < done else (Color(1.0, 0.78, 0.35) if i == done else Color(0.18, 0.15, 0.12))
		s.border_color = BRASS
		s.set_border_width_all(3)
		if i <= done:
			s.shadow_color = s.bg_color
			s.shadow_size = 10 if i < done else 6
		safe_lamps[i].add_theme_stylebox_override("panel", s)


func set_safe_prompt(text: String, misses: int) -> void:
	if safe_prompt:
		safe_prompt.text = text
	if safe_misses:
		safe_misses.text = T.s("safe_misses", misses)


func safe_prize_card(tier: String, rewards: Array) -> void:
	var rows := [label(T.s("safe_" + tier), 54, BRASS, title_font)]
	for r in rewards:
		rows.append(label(r, 32, IVORY, body_bold))
	card(rows, [button(T.s("collect"), true, "safe_collect")], 0.2)


# --------------------------------------------------------------------------------------- finale / hall

func show_finale_hud(k: int, budget: int) -> void:
	clear()
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	scrims(hud, 300, 260)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = _top_margin()
	hud.add_child(top)
	top.add_child(label(T.s("finale_title"), 46, BRASS, title_font))
	hud_sub = label(T.s("finale_lock", k), 30, IVORY, body_bold)
	top.add_child(hud_sub)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(chips)
	hud_turns = _chip("")
	chips.add_child(hud_turns.get_parent())
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_bottom = -_bottom_margin()
	bot.offset_top = -_bottom_margin() - 96
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 18)
	hud.add_child(bot)
	bot.add_child(icon_button("⌂", "home", 36))
	undo_btn = button("", false, "undo", null, 30)
	bot.add_child(undo_btn)
	bot.add_child(button(T.s("restart"), false, "restart", null, 30))
	hint_btn = button("", false, "hint", null, 30)
	bot.add_child(hint_btn)
	set_boosters(int(SaveData.d["undos"]), int(SaveData.d["hints"]))


func show_hall_hud(title: String, sub: String) -> void:
	clear()
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = _top_margin()
	root.add_child(top)
	top.add_child(icon_button("⌂", "home"))
	var t := label(T.s("hall_title"), 50, BRASS, title_font)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(88, 0)
	top.add_child(sp)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color(0.06, 0.05, 0.04, 0.82), BRASS_DARK, 24, 2))
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 34
	p.offset_right = -34
	p.offset_bottom = -_bottom_margin()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	hud_title = label(title, 42, BRASS, title_font)
	hud_sub = label(sub, 26, IVORY_DIM)
	hud_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hud_title)
	v.add_child(hud_sub)


func set_hall_text(title: String, sub: String) -> void:
	if hud_title:
		hud_title.text = title
	if hud_sub:
		hud_sub.text = sub
