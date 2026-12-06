extends SceneTree
## godot --headless --script tests/test_story.gd
## The story layer (2.1), played with injected screen touches (the mouse is emulated from them, as
## on a phone), never by calling a screen's handlers:
##   new player: Play opens Chapter 1, its button starts level 1, Lucie greets, Lucie and Tic sit in
##   the bottom bar; every Hint press shows something (a glowing ring, Tic listening, "Tic listens…");
##   tapping Tic or Lucie costs nothing; level 10 earns notebook page 1 on the win card; the home
##   badge counts it; the notebook shows it inked and the next page locked; a carried-over player gets
##   "Previously…" once; the Grand Vault ends on its chapter card, then the treasure card.
## Then the layout: the level bar, chapter button and notebook controls on six phone sizes, EN and
## FR, with and without a notch: inside the screen and never overlapping (a finger margin).

var main: Node
var fails := 0
var errors := []


class Catch extends Logger:
	var out: Array
	func _init(o: Array) -> void:
		out = o
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtrace: Array[ScriptBacktrace]) -> void:
		out.append("%s %s" % [code, rationale])
	func _log_message(message: String, error: bool) -> void:
		if error and "SCRIPT ERROR" in message:
			out.append(message)


func _initialize() -> void:
	OS.add_logger(Catch.new(errors))
	main = load("res://src/game/main.tscn").instantiate()
	main.opts["fresh"] = "1"   # read by _ready before the save is applied
	root.add_child(main)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: " + what)
	else:
		print("ok   " + what)


func wait(secs: float) -> void:
	# game time: Godot caps each step, so a slow runner can't let animations land late
	await create_timer(secs).timeout


func frames(n: int) -> void:
	for i in n:
		await process_frame


## A finger tap at the centre of a Control: press and release as screen touches.
func tap(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		check(false, "tap target exists")
		return
	var p: Vector2 = root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size * 0.5))
	for pressed in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = pressed
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await frames(2)
	await frames(2)


## The first Button under `from` whose text (or a Label beside it) contains `text`.
func find_button(from: Node, text: String) -> Button:
	for n in from.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree():
			continue
		if text in b.text:
			return b
		var box := b.get_parent()
		if box is VBoxContainer:
			for l in box.get_children():
				if l is Label and text in (l as Label).text:
					return b
	return null


func has_text(from: Node, text: String) -> bool:
	for n in from.find_children("*", "Label", true, false):
		if (n as Label).is_visible_in_tree() and text in (n as Label).text:
			return true
	return false


func _reset() -> void:
	SaveData.d = SaveData.defaults()
	SaveData.d["settings"]["lang"] = "en"
	SaveData.d["analytics"] = 0
	SaveData.d["settings"]["music"] = false
	main.WING = "montreal"
	main._apply_wing()
	main.level = 1


func _run() -> void:
	await frames(3)
	_reset()
	main.show_home()
	await frames(4)
	var ui = main.ui

	# --- a new player: Play opens Chapter 1
	await tap(find_button(ui.root, "Play"))
	await wait(0.6)
	check(has_text(ui.root, Story.chapter_title("montreal")), "Play opens the Chapter 1 card")
	check(has_text(ui.root, Story.lines("montreal", "open")[0]), "the chapter card shows Lucie's first line")
	await tap(find_button(ui.root, T.s("wing_enter")))
	await wait(1.0)
	check(main.mode == "play" and main.level == 1, "the chapter button starts level 1")
	check(SaveData.d["story_seen"] == true, "the story is marked as seen")
	check(ui.lucie_face != null and is_instance_valid(ui.lucie_face), "Lucie is in the bottom bar")
	check(ui.tic_face != null and is_instance_valid(ui.tic_face), "Tic is in the bottom bar")
	check(ui.bubble != null and is_instance_valid(ui.bubble), "Lucie greets the first level")

	# --- every Hint press shows something
	await wait(1.2)
	for press in 3:
		var hints_before := int(SaveData.d["hints"])
		var coins_before := int(SaveData.d["coins"])
		main.play._hint_ring = -1
		if ui.toast and is_instance_valid(ui.toast):
			ui.toast.queue_free()
		await tap(find_button(ui.root, T.s("hint")))
		await wait(0.4)
		while main.play.busy:
			await frames(1)
		await frames(3)
		check(main.play._hint_ring >= 0, "hint %d: a ring glows" % (press + 1))
		check(ui.toast and is_instance_valid(ui.toast) and T.s("tic_listens") in ui.toast_label.text, "hint %d: \"Tic listens…\" with the move" % (press + 1))
		check(ui.tic_face.texture.resource_path == Story.tic("listen"), "hint %d: Tic listens" % (press + 1))
		check(int(SaveData.d["hints"]) == hints_before - 1 or int(SaveData.d["coins"]) == coins_before - 30, "hint %d: paid once" % (press + 1))
		await wait(2.6)

	# --- Tic and Lucie are free to tap
	var h0 := int(SaveData.d["hints"])
	var c0 := int(SaveData.d["coins"])
	await tap(ui.tic_face.get_parent() as Control)
	await wait(0.1)
	check(ui.tic_face.texture.resource_path == Story.tic("happy"), "tapping Tic: he purrs")
	check(int(SaveData.d["hints"]) == h0 and int(SaveData.d["coins"]) == c0, "tapping Tic costs nothing")
	if ui.bubble and is_instance_valid(ui.bubble):
		ui.bubble.queue_free()
		ui.bubble = null
	await frames(2)
	await tap(ui.lucie_face.get_parent() as Control)
	await wait(0.3)
	check(ui.bubble != null and is_instance_valid(ui.bubble), "tapping Lucie: she says something")

	# --- level 10 earns notebook page 1, shown on the win card
	SaveData.d["unlocked"]["montreal"] = 10
	for n in range(1, 10):
		SaveData.d["stars"]["montreal-%03d" % n] = 3
		SaveData.d["bonus_done"].append("montreal-%03d" % n)
	main.start_level(10)
	await wait(0.5)
	main.play.autoplay(0.3)
	var t := 0.0
	while not (ui.modal and is_instance_valid(ui.modal)) and t < 30.0:
		await wait(0.25)
		t += 0.25
	check(has_text(ui.modal, T.s("new_page", 1)), "the win card says notebook page 1 was found")
	check(Story.page_earned("montreal", 1), "page 1 is earned")
	check(not Story.page_earned("montreal", 2), "page 2 is not")

	# --- home badge, then the notebook
	ui.close_card()
	main.show_home()   # the win card leads on to the next level; going home is not under test here
	await frames(4)
	var book: Button = null
	for n in ui.root.find_children("Medal", "Button", true, false):
		var face := n.get_child(1) as TextureRect
		if face and face.texture == Icons.tex("book-open", int(84 * 0.42), ui.INK, 2.5):
			book = n
	check(book != null, "the notebook is on the home screen")
	check(has_text(book.get_parent(), "1") if book else false, "its badge counts the new page")
	await tap(book)
	await frames(4)
	check(main.mode == "notebook", "tapping it opens the notebook")
	var dial: Control = ui.root.find_child("NoteDial", true, false)
	check(dial != null and not dial.faint, "page 1 is inked")
	check(has_text(ui.root, Story.note("montreal", 1)), "page 1 has Émile's line")
	await tap(_medal(ui, "note_next"))
	await frames(4)
	dial = ui.root.find_child("NoteDial", true, false)
	check(dial != null and dial.faint, "page 2 is still blank")
	check(has_text(ui.root, T.s("page_locked", [20, T.s("wing_montreal")])), "page 2 says how to find it")
	check(int(SaveData.d["pages_seen"]) == 1, "the page counts as seen")
	await tap(_medal(ui, "notebook_close"))
	await frames(4)
	check(main.mode == "home", "the notebook closes to home")

	# --- a player from before the story: "Previously…" once
	SaveData.d["story_seen"] = false
	main.show_home()
	await wait(0.5)
	check(ui.modal and is_instance_valid(ui.modal) and has_text(ui.modal, Story.previously()[1]), "a carried-over player sees Previously…")
	await tap(find_button(ui.modal, T.s("story_continue")))
	await frames(4)
	check(SaveData.d["story_seen"] == true and not (ui.modal and is_instance_valid(ui.modal)), "Continue closes it for good")

	# --- the Grand Vault ends on its chapter card, then the treasure
	SaveData.d["unlocked"]["montreal"] = 100
	for n in range(1, 101):
		SaveData.d["stars"]["montreal-%03d" % n] = 3
	main.opts["autoplay"] = "0.3"
	main.start_finale()
	t = 0.0
	while not has_text(ui.root, Story.chapter_title("montreal")) and t < 90.0:
		await wait(0.5)
		t += 0.5
	main.opts.erase("autoplay")
	check(has_text(ui.root, Story.lines("montreal", "vault")[0]), "the Grand Vault ends on its chapter card")
	await tap(find_button(ui.root, T.s("story_continue")))
	await frames(4)
	check(ui.modal and is_instance_valid(ui.modal) and has_text(ui.modal, T.s("egg_name")), "then the treasure card")

	await _monkey(ui)
	await _layouts(ui)

	for e in errors:
		check(false, "no script errors: " + str(e))
		break
	print("story: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## Random taps and drags on the level screen (Lucie, Tic, Hint, Undo, the rings, cards that pop
## up), with invariants after every step; then the level, restarted, must still be winnable.
func _monkey(ui) -> void:
	SaveData.d["hints"] = 2
	SaveData.d["coins"] = 45
	main.start_level(12)
	await wait(0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2101
	var vis := root.get_visible_rect()
	var bad := ""
	for step in 120:
		if main.mode != "play":
			main.start_level(12)
			await frames(3)
		var p := Vector2(rng.randf_range(10, vis.size.x - 10), rng.randf_range(10, vis.size.y - 10))
		if step % 3 == 0:   # the bottom bar, where the characters sit
			p.y = vis.size.y - rng.randf_range(60, 150)
		var w := root.get_final_transform() * p
		var t := InputEventScreenTouch.new()
		t.position = w
		t.pressed = true
		Input.parse_input_event(t)
		if step % 4 == 1:   # a drag: turns a ring
			for k in 4:
				var dr := InputEventScreenDrag.new()
				w += Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
				dr.position = w
				dr.relative = Vector2(10, 10)
				Input.parse_input_event(dr)
				await frames(1)
		t = t.duplicate()
		t.pressed = false
		t.position = w
		Input.parse_input_event(t)
		await wait(rng.randf_range(0.05, 0.4))
		if ui.modal and is_instance_valid(ui.modal) and rng.randf() < 0.5:
			ui.close_card()
		if int(SaveData.d["hints"]) < 0 or int(SaveData.d["coins"]) < 0:
			bad = "boosters below zero at step %d" % step
			break
	while main.play.busy:
		await frames(1)
	check(bad == "", "monkey: 120 random touches, boosters never below zero " + bad)
	ui.close_card()
	main.start_level(12)
	await wait(0.3)
	var won := [false]
	main.play.won.connect(func(_t): won[0] = true, CONNECT_ONE_SHOT)
	main.play.autoplay(0.25)
	var t2 := 0.0
	while not won[0] and t2 < 30.0:
		await wait(0.25)
		t2 += 0.25
	check(won[0], "monkey: the level still opens afterwards")
	await wait(1.5)   # the win card comes 0.9 s after the win
	ui.close_card()


func _medal(ui, act: String) -> Button:
	# medals don't keep their action name: find them by order instead
	var all: Array = ui.root.find_children("Medal", "Button", true, false)
	match act:
		"notebook_close":
			return all[0]
		"note_prev":
			return all[1]
		"note_next":
			return all[2]
	return null


## Tap targets on six phone shapes (points of a 720-wide canvas), EN and FR, notch or not.
func _layouts(ui) -> void:
	var phones := {"iPhone SE 16:9": Vector2i(750, 1334), "iPhone 16 19.5:9": Vector2i(1179, 2556), "iPhone 16 Pro Max": Vector2i(1320, 2868),
		"Galaxy A07 20:9": Vector2i(720, 1600), "Pixel 9 20:9": Vector2i(1080, 2424), "iPad 4:3": Vector2i(1640, 2360)}
	for lang in ["en", "fr"]:
		SaveData.d["settings"]["lang"] = lang
		for ph in phones:
			var px: Vector2i = phones[ph]
			root.size = px
			DisplayServer.window_set_size(px)
			ui.safe_insets = Vector4(0, 118, 0, 68) if px.y * 1.0 / px.x > 2.0 else Vector4.ZERO
			await frames(3)
			var vis := root.get_visible_rect()
			var tag := "%s %s %dx%d" % [ph, lang, int(vis.size.x), int(vis.size.y)]
			main.start_level(12)
			await frames(4)
			_targets(ui, vis, tag + " level bar", 5)
			ui.show_chapter("montreal", "open", "home", T.s("wing_enter"))
			await frames(4)
			_targets(ui, vis, tag + " chapter card", 1)
			main.show_home()
			main._on_action("notebook", null)
			await frames(4)
			_targets(ui, vis, tag + " notebook", 3)
			var paper: Control = ui.root.find_child("NoteDial", true, false)
			check(paper and paper.size.y >= 240, tag + " notebook: the sketch has room (%d px)" % (paper.size.y if paper else 0))
	SaveData.d["settings"]["lang"] = "en"


func _targets(ui, vis: Rect2, tag: String, want: int) -> void:
	var rects := []
	for n in ui.root.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree():
			continue
		rects.append(b.get_global_rect())
	check(rects.size() >= want, "%s: %d tap targets" % [tag, rects.size()])
	var bad := ""
	for i in rects.size():
		var r: Rect2 = rects[i]
		if not vis.encloses(r):
			bad += " outside %s;" % str(r)
		for j in range(i + 1, rects.size()):
			if r.grow(-4).intersects((rects[j] as Rect2).grow(-4)):
				bad += " overlap %s %s;" % [str(r), str(rects[j])]
	check(bad == "", "%s: inside the screen, no overlaps%s" % [tag, bad])
