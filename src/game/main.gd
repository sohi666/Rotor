extends Node
## Rotor 2.0 flow. Test hooks (after --):
##   --scene=home|play|map|safe|finale|hall|settings|intro  --level=N  --unlock=N (not saved)
##   --autoplay=SECONDS (plays the stored solution / cracks the safe)  --misses=N (safe)
##   --shot=PATH --shot-at=SECONDS --quit-at=SECONDS  --lang=en|fr  --fresh (ignore the save)
##   --vault-open (pretend the Montréal vault is open: treasure in the hall)

const WING := "montreal"

var opts := {}
var ui: Ui
var sfx: Sfx
var world: Node3D
var vault: Vault
var hall: Hall
var play: Play
var safe: Safe
var font: Font
var level := 1
var finale_k := 0
var mode := ""
var _clock := 0.0
var _shot_done := false
var _home_spin := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	SaveData.load_data()
	if opts.has("fresh"):
		SaveData.d = SaveData.defaults()
		SaveData.d["settings"]["lang"] = "en"
	if opts.has("lang"):
		SaveData.d["settings"]["lang"] = opts["lang"]
	if opts.has("unlock"):
		SaveData.d["unlocked"][WING] = int(opts["unlock"])
		for n in range(1, int(opts["unlock"])):
			SaveData.d["stars"]["%s-%03d" % [WING, n]] = 3 if n % 4 else 2
	if opts.has("vault-open"):
		SaveData.d["finales"] = [WING]
		SaveData.d["treasures"] = [WING]
	font = load("res://assets/fonts/Limelight-Regular.ttf")
	sfx = Sfx.new()
	add_child(sfx)
	ui = Ui.new()
	add_child(ui)
	ui.action.connect(_on_action)
	world = Node3D.new()
	add_child(world)
	play = Play.new()
	add_child(play)
	play.won.connect(_on_won)
	play.failed.connect(_on_failed)
	play.changed.connect(_on_changed)
	safe = Safe.new()
	add_child(safe)
	safe.progress.connect(_on_safe_progress)
	safe.opened.connect(_on_safe_opened)
	level = mini(SaveData.unlocked(WING), Levels.count(WING))
	if opts.has("level"):
		level = int(opts["level"])
	Sfx.music(true)
	match opts.get("scene", "home"):
		"play":
			start_level(level)
		"map":
			show_map()
		"safe":
			start_safe()
		"finale":
			start_finale()
		"hall":
			show_hall()
		"settings":
			show_home()
			ui.show_settings()
		"intro":
			show_home()
			ui.show_wing_intro()
		_:
			show_home()


func toast(text: String) -> void:
	ui.show_toast(text, 4.0)


# ------------------------------------------------------------------------------------ worlds

func _use_vault() -> void:
	safe.stop()
	if hall and is_instance_valid(hall):
		hall.queue_free()
		hall = null
	if not vault or not is_instance_valid(vault):
		vault = Vault.new()
		world.add_child(vault)
		vault.build()
	vault.close_door()
	vault.camera.position = Vector3(0, -0.12, 4.6)
	vault.camera.current = true
	for t in vault.treasure_spot.get_children():
		t.queue_free()


func show_home() -> void:
	mode = "home"
	_use_vault()
	play.set_process_unhandled_input(false)
	safe.set_process_unhandled_input(false)
	play.start(vault, Levels.level(WING, clampi(level, 1, Levels.count(WING))), font)
	play.finished = true   # decorative: the dial turns by itself on the home screen
	play.dial.set_hub_text("")
	var total := Levels.count(WING)
	ui.show_home(SaveData.unlocked(WING), SaveData.total_stars(WING), total, WING in SaveData.d["finales"])


func show_map() -> void:
	mode = "map"
	_use_vault()
	ui.show_map(Levels.count(WING), SaveData.unlocked(WING), SaveData.d["stars"], WING, WING in SaveData.d["finales"])


# ------------------------------------------------------------------------------------ levels

func start_level(n: int) -> void:
	mode = "play"
	level = clampi(n, 1, Levels.count(WING))
	_use_vault()
	safe.set_process_unhandled_input(false)
	play.set_process_unhandled_input(true)
	var def := Levels.level(WING, level)
	play.start(vault, def, font)
	ui.show_hud(T.s("level_n", level), T.s("wing_montreal"), int(def["par"]), int(def["budget"]), int(SaveData.d["undos"]), int(SaveData.d["hints"]))
	_on_changed()
	_tutorial(def)
	if opts.has("autoplay") and mode == "play":
		play.autoplay(float(opts["autoplay"]))


func _tutorial(def: Dictionary) -> void:
	var n := int(def["n"])
	if n == 1:
		toast(T.s("tut_1"))
	elif n == 2:
		toast(T.s("tut_2"))
	elif n == 11:
		toast(T.s("tut_bolt") + " " + T.s("tut_budget"))
	else:
		# first level with keys and padlocks, or with the pearl
		for tw in ["lock", "wild"]:
			if tw in def.get("twists", []) and not _seen_before(tw, n):
				toast(T.s("tut_" + tw))
				return


## True if an earlier level of the wing already had this twist.
func _seen_before(twist: String, n: int) -> bool:
	for i in range(1, n):
		if twist in Levels.level(WING, i).get("twists", []):
			return true
	return false


func _on_changed() -> void:
	if mode != "play" and mode != "finale":
		return
	if play.budget() > 0:
		ui.set_turns(T.s("turns_left", play.turns_left()), play.turns_left() <= 2)
	else:
		ui.set_turns(T.s("turns", play.turns))


func _on_won(turns: int) -> void:
	if mode == "finale":
		_finale_lock_open()
		return
	var def := play.def
	var res := SaveData.record_win(WING, level, def["id"], turns, int(def["par"]), int(def["budget"]))
	vault.open_bolts()
	Sfx.play("win")
	Sfx.buzz("win")
	if res["stars"] == 3:
		Sfx.play("star3")
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 30 + 10 * int(res["stars"]))
	for i in 3:
		Fx.shard_firework(vault, Vector3(randf_range(-0.9, 0.9), randf_range(0.2, 1.4), 0.6), Dial.PIN_COLORS[randi() % 6], 0.35)
	ui.update_coins()
	await get_tree().create_timer(0.9).timeout
	ui.win_card(int(res["stars"]), turns, int(def["par"]), int(res["coins"]), def.get("master", false))
	_pending_first = res["first"]


var _pending_first := false


func _on_failed() -> void:
	Sfx.play("deny")
	ui.out_card()


func _next_after_level() -> void:
	var first := _pending_first
	_pending_first = false
	var key := "%s-%03d" % [WING, level]
	if first and level % 10 == 5 and not key in SaveData.d["bonus_done"]:
		SaveData.d["bonus_done"].append(key)
		SaveData.save()
		ui.bonus_card()
		return
	if level >= Levels.count(WING):
		if not WING in SaveData.d["finales"]:
			ui.finale_card()
		else:
			show_map()
		return
	start_level(level + 1)


# ------------------------------------------------------------------------------------ safecracker

func start_safe() -> void:
	mode = "safe"
	_use_vault()
	play.set_process_unhandled_input(false)
	safe.set_process_unhandled_input(true)
	if play.dial and is_instance_valid(play.dial):
		play.dial.queue_free()
	var numerals := FontVariation.new()
	numerals.base_font = load("res://assets/fonts/JosefinSans[wght].ttf")
	numerals.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	safe.start(vault, int(SaveData.d["safes"]) + 7, numerals)
	ui.show_safe_hud()
	_on_safe_progress(0, 0)
	if opts.has("autoplay"):
		safe.autoplay(float(opts["autoplay"]), int(opts.get("misses", "0")))


func _on_safe_progress(step: int, misses: int) -> void:
	ui.set_safe_lamps(step)
	if step < 3:
		ui.set_safe_prompt(Safe.DIRS[step], misses)
	else:
		ui.set_safe_prompt(0, misses)


var _safe_rewards := []


func _on_safe_opened(tier: String, rewards: Array) -> void:
	_safe_rewards = rewards
	var lines := ["● %d" % rewards[0]]
	if rewards[1] > 0:
		lines.append("%s +%d" % [T.s("hint"), rewards[1]])
	if rewards[2] > 0:
		lines.append("%s +%d" % [T.s("undo"), rewards[2]])
	ui.safe_prize_card(tier, lines)


func _collect_safe() -> void:
	SaveData.d["coins"] = int(SaveData.d["coins"]) + int(_safe_rewards[0])
	SaveData.d["hints"] = int(SaveData.d["hints"]) + int(_safe_rewards[1])
	SaveData.d["undos"] = int(SaveData.d["undos"]) + int(_safe_rewards[2])
	SaveData.d["safes"] = int(SaveData.d["safes"]) + 1
	SaveData.save()
	Sfx.play("coin4")
	start_level(mini(level + 1, Levels.count(WING)))


# ------------------------------------------------------------------------------------ grand vault

func start_finale() -> void:
	mode = "finale"
	finale_k = 0
	_use_vault()
	safe.set_process_unhandled_input(false)
	play.set_process_unhandled_input(true)
	_finale_load()


func _finale_load() -> void:
	var def := Levels.finale(WING, finale_k)
	play.start(vault, def, font)
	ui.show_finale_hud(finale_k + 1, int(def["budget"]))
	_on_changed()
	if opts.has("autoplay"):
		play.autoplay(float(opts["autoplay"]))


func _finale_lock_open() -> void:
	Sfx.play("unlock")
	Sfx.play("key")
	Sfx.buzz("unlock")
	vault.open_bolts()
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 20)
	await get_tree().create_timer(0.9).timeout
	finale_k += 1
	if finale_k < 3:
		_finale_load()
		return
	# all three: the great door swings open and the camera walks in to the treasure
	ui.clear()
	if play.dial and is_instance_valid(play.dial):
		play.set_process_unhandled_input(false)
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(2.2)
	var egg := Treasures.egg(1.1)
	vault.treasure_spot.add_child(egg)
	egg.scale = Vector3.ONE * 0.01
	await get_tree().create_timer(2.0).timeout
	vault.push_in(2.4)
	var tw := egg.create_tween()
	tw.tween_property(egg, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("jackpot")
	await get_tree().create_timer(1.4).timeout
	for i in 4:
		Fx.shard_firework(vault, Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 0.8), -1.6), Dial.PIN_COLORS[i], 0.5)
		Fx.coin_shower(vault, Vector3(0, -0.4, -1.8), 12)
	Sfx.play("win")
	if not WING in SaveData.d["finales"]:
		SaveData.d["finales"].append(WING)
	if not WING in SaveData.d["treasures"]:
		SaveData.d["treasures"].append(WING)
	SaveData.d["coins"] = int(SaveData.d["coins"]) + 250
	SaveData.save()
	await get_tree().create_timer(1.2).timeout
	ui.treasure_card()


# ------------------------------------------------------------------------------------ hall

func show_hall() -> void:
	mode = "hall"
	play.set_process_unhandled_input(false)
	safe.set_process_unhandled_input(false)
	if vault and is_instance_valid(vault):
		vault.queue_free()
		vault = null
	hall = Hall.new()
	world.add_child(hall)
	hall.build(SaveData.d["treasures"])
	hall.focus_changed.connect(_on_hall_focus)
	ui.show_hall_hud("", "")
	_on_hall_focus(0)


func _on_hall_focus(i: int) -> void:
	var w: String = Hall.WINGS[i]
	if w in SaveData.d["treasures"]:
		ui.set_hall_text(T.s("egg_name"), T.s("egg_desc"))
	else:
		ui.set_hall_text(T.s("wing_" + w), T.s("hall_empty") if w == WING else T.s("coming_soon"))


# ------------------------------------------------------------------------------------ actions

func _on_action(name: String, arg: Variant) -> void:
	match name:
		"home":
			ui.close_card()
			show_home()
		"play":
			if not SaveData.d.get("intro_seen", false):
				ui.show_wing_intro()
				return
			start_level(SaveData.unlocked(WING))
		"intro_done":
			SaveData.d["intro_seen"] = true
			SaveData.save()
			Sfx.play("key")
			await ui.fade_out(0.45)
			start_level(SaveData.unlocked(WING))
		"map":
			show_map()
		"level":
			start_level(int(arg))
		"hall":
			show_hall()
		"finale":
			start_finale()
		"settings":
			ui.show_settings()
		"close":
			ui.close_card()
			if mode == "home":
				show_home()
		"toggle":
			SaveData.d["settings"][arg] = not SaveData.setting(arg)
			SaveData.save()
			if arg == "music":
				Sfx.music(true)
		"lang":
			if SaveData.setting("lang") == str(arg):
				return
			SaveData.d["settings"]["lang"] = str(arg)
			SaveData.save()
			ui.show_settings(false)
		"undo":
			if play.history.is_empty():
				return
			var free := play.budget() == 0
			if not free and int(SaveData.d["undos"]) <= 0:
				toast(T.s("need_coins"))
				return
			if play.undo() and not free:
				SaveData.d["undos"] = int(SaveData.d["undos"]) - 1
				SaveData.save()
			ui.set_boosters(int(SaveData.d["undos"]), int(SaveData.d["hints"]))
		"restart":
			ui.close_card()
			if mode == "finale":
				_finale_load()
			else:
				start_level(level)
		"hint":
			if play.busy or play.finished:
				return
			var paid := "hint"
			if int(SaveData.d["hints"]) <= 0:
				if int(SaveData.d["coins"]) < 30:
					toast(T.s("need_coins"))
					return
				paid = "coins"
			var text: String = await play.hint()
			if text == "":
				return
			if paid == "coins":
				SaveData.d["coins"] = int(SaveData.d["coins"]) - 30
			else:
				SaveData.d["hints"] = int(SaveData.d["hints"]) - 1
			SaveData.save()
			toast(text)
			ui.set_boosters(int(SaveData.d["undos"]), int(SaveData.d["hints"]))
			ui.update_coins()
		"next":
			ui.close_card()
			_next_after_level()
		"replay":
			ui.close_card()
			start_level(level)
		"bonus_play":
			ui.close_card()
			start_safe()
		"bonus_skip":
			ui.close_card()
			start_level(mini(level + 1, Levels.count(WING)))
		"safe_skip":
			start_level(mini(level + 1, Levels.count(WING)))
		"safe_collect":
			ui.close_card()
			_collect_safe()
		"finale_start":
			ui.close_card()
			start_finale()


# ------------------------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	_clock += delta
	if mode == "home" and play.dial and is_instance_valid(play.dial):
		_home_spin += delta
		for i in play.dial.ring_nodes.size():
			play.dial.ring_nodes[i].rotation.z = sin(_home_spin * 0.35 + i * 1.3) * 0.5 * (1 if i % 2 == 0 else -1)
	if opts.has("shot") and not _shot_done and _clock >= float(opts.get("shot-at", "1.5")):
		_shot_done = true
		get_viewport().get_texture().get_image().save_png(opts["shot"])
		if not opts.has("quit-at"):
			get_tree().quit()
	if opts.has("quit-at") and _clock >= float(opts["quit-at"]):
		get_tree().quit()
