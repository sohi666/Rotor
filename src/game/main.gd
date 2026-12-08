extends Node
## Rotor 2.0 flow. Test hooks (after --):
##   --scene=home|play|map|safe|spin|rush|pick|finale|hall|settings|intro|notebook|chapter|previously|win|say  --replay (bonus at 30%)  --level=N  --unlock=N (not saved)
##   --autoplay=SECONDS (plays the stored solution / cracks the safe)  --misses=N (safe)
##   --shot=PATH --shot-at=SECONDS --quit-at=SECONDS  --lang=en|fr  --fresh (ignore the save)
##   --vault-open (pretend the Montréal vault is open: treasure in the hall)
##   --open-all (every wing open)  --treasures=all (every vault open, every treasure in the hall)
##   --finale-k=N (Grand Vault starts at lock N+1)  --hall-tour=SECONDS (pan past every exhibit)
##   --skins=id,id (Lockbox styles owned and worn)   (store screenshots: scripts/store/shots.sh)

## The wing being played (SaveData "wing"); see set_wing.
var WING := "montreal"

var opts := {}
var ui: Ui
var sfx: Sfx
var world: Node3D
var vault: Vault
var hall: Hall
var play: Play
var safe: Safe
var spin: Spin
var pick: Pick
var box: PuzzleBox
var orrery: Orrery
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
	# Rotor 1.0 players: their progress comes along on 2.0's first launch (MigrateV1)
	if opts.has("v1-db"):
		_welcome = MigrateV1.run_once(opts["v1-db"])
	elif not opts.has("fresh"):
		_welcome = MigrateV1.run_once()
	if opts.has("no-music"):   # video recordings: sound effects only (the music is laid in later)
		SaveData.d["settings"]["music"] = false
	if opts.has("open-all"):   # renders (store screenshots): every wing open
		for w in Wings.ORDER:
			SaveData.d["unlocked"][w] = maxi(int(SaveData.d["unlocked"].get(w, 1)), 101)
		SaveData.d["announced"] = Wings.ORDER.duplicate()   # no "new wing" or intro cards over the shot
		SaveData.d["intros"] = Wings.ORDER.duplicate()
		SaveData.d["intro_seen"] = true
		SaveData.d["story_seen"] = true   # renders: no "Previously…" card over the home screen
		SaveData.d["analytics"] = 0
		SaveData.d["analytics_v"] = Analytics.CONSENT_VERSION
	if opts.has("treasures") and opts["treasures"] == "all":
		SaveData.d["treasures"] = Wings.ORDER.duplicate()
		SaveData.d["finales"] = Wings.ORDER.duplicate()
	if opts.has("wing"):
		SaveData.d["wing"] = opts["wing"]
	WING = str(SaveData.d.get("wing", "montreal"))
	if not Levels.wing(WING) or not Wings.is_open(WING) and not opts.has("wing"):
		WING = "montreal"
	if opts.has("unlock"):
		SaveData.d["unlocked"][WING] = int(opts["unlock"])
		for n in range(1, int(opts["unlock"])):
			SaveData.d["stars"]["%s-%03d" % [WING, n]] = 3 if n % 4 else 2
			if Bonus.kind_for(n) != "":
				SaveData.d["bonus_done"].append("%s-%03d" % [WING, n])
	if opts.has("vault-open"):
		SaveData.d["finales"] = ["montreal", WING]
		SaveData.d["treasures"] = ["montreal", WING]
	if opts.has("skins"):   # renders: --skins=midnight,neon,obsidian (owned and worn)
		for id in str(opts["skins"]).split(","):
			if Rewards.SKINS.has(id):
				if not id in SaveData.d["skins"]["owned"]:
					SaveData.d["skins"]["owned"].append(id)
				Rewards.equip(id)
	font = load("res://assets/fonts/Limelight-Regular.ttf")
	Analytics.start()   # no-op until the player allows statistics (and until keys exist)
	_apply_wing()
	sfx = Sfx.new()
	add_child(sfx)
	ui = Ui.new()
	add_child(ui)
	ui.action.connect(_on_action)
	ui.wing = WING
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
	spin = Spin.new()
	add_child(spin)
	spin.changed.connect(_on_spin_changed)
	spin.stopped.connect(_on_spin_stopped)
	spin.finished_all.connect(_on_spin_done)
	pick = Pick.new()
	add_child(pick)
	pick.progress.connect(_on_pick_progress)
	pick.opened.connect(_on_pick_opened)
	box = PuzzleBox.new()
	add_child(box)
	box.progress.connect(_on_box_progress)
	box.opened.connect(_on_pick_opened)
	orrery = Orrery.new()
	add_child(orrery)
	orrery.progress.connect(_on_orrery_progress)
	orrery.opened.connect(_on_pick_opened)
	play.rush_paid.connect(_on_rush_paid)
	play.rush_over.connect(_on_rush_over)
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
		"spin", "rush", "pick", "box", "orrery":
			# a level whose bonus is this kind: 10 spin, 15 rush, 20 pick (5 is the safe)
			start_bonus({"spin": 10, "rush": 15, "pick": 20, "box": 25, "orrery": 30}[opts["scene"]], opts.has("replay"))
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
		"daily":
			start_daily()
		"notebook":
			show_home()
			_on_action("notebook", null)
		"chapter":   # a chapter card: --scene=chapter --part=open|vault
			ui.show_chapter(WING, str(opts.get("part", "open")), "home", T.s("story_continue"))
		"previously":
			SaveData.d["intro_seen"] = true
			SaveData.d["story_seen"] = false
			show_home()
		"win":   # the win card with Lucie's line and a page: --scene=win --level=10
			start_level(level)
			ui.win_card(3, 5, 5, 30, false, Story.react("page", 0), level / 10)
		"say":
			start_level(level)
			ui.say("joy", Story.react("perfect", 0)[1], 30.0)
			ui.tic_react("listen")
		"tester":
			show_home()
			ui.show_tester()
			if opts.has("tester-unlock"):
				_on_action("tester_unlock", null)
		"card":
			# the bonus offer card: --scene=card --card=spin|rush|pick|safe
			show_home()
			ui.bonus_card(opts.get("card", "spin"))
		"consent":   # the statistics question (normally only once keys exist)
			show_home()
			ui.consent_card()
		"chest", "key", "lockbox":
			show_home()
			_on_action({"chest": "chest", "key": "daily_key", "lockbox": "lockbox"}[opts["scene"]], null)
		_:
			show_home()


## The first-visit picture of a wing has been shown (Montréal's flag predates the list).
func _intro_seen(id: String) -> bool:
	if id == "montreal" and SaveData.d.get("intro_seen", false):
		return true
	return id in SaveData.d.get("intros", [])


func toast(text: String) -> void:
	ui.show_toast(text, 4.0)


# ------------------------------------------------------------------------------------ worlds

var _vault_wing := ""
var _welcome := {}


## Make `id` the current wing: its dial colours, room, music and screens.
func set_wing(id: String) -> void:
	WING = id
	SaveData.d["wing"] = id
	SaveData.save()
	_apply_wing()
	level = mini(SaveData.unlocked(WING), Levels.count(WING))
	Sfx.music(true)


func _apply_wing() -> void:
	var w := Wings.get_data(WING)
	# the wing's own colours, unless a Lockbox style is equipped
	Dial.palette = Rewards.ring_palette(w["rings"])
	Dial.hub_enamel = Rewards.hub_color(w["hub"])
	Dial.marble_colors = Rewards.marble_colors(Dial.MARBLE_COLORS)
	if ui:
		ui.wing = WING


func _use_vault() -> void:
	safe.stop()
	spin.stop()
	pick.stop()
	box.stop()
	orrery.stop()
	for n in [spin, pick, box, orrery]:
		n.set_process_unhandled_input(false)
	if hall and is_instance_valid(hall):
		hall.queue_free()
		hall = null
	if vault and is_instance_valid(vault) and _vault_wing != WING:
		vault.queue_free()
		vault = null
	if not vault or not is_instance_valid(vault):
		vault = Vault.new()
		world.add_child(vault)
		vault.build(WING)
		_vault_wing = WING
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
	ui.show_home(next_level(), SaveData.total_stars(WING), total, WING in SaveData.d["finales"])
	if not _welcome.is_empty():
		ui.welcome_card(_welcome)
		_welcome = {}
		return
	if SaveData.d.get("intro_seen", false) and not SaveData.d.get("story_seen", false):
		ui.previously_card()   # players from before the story: what they missed, once
		return
	if Analytics.needs_consent() and SaveData.d.get("intro_seen", false) and not _consent_asked:
		_consent_asked = true   # once a launch; the answer is kept (Settings can change it)
		ui.consent_card()
		return
	_announce_wing(0)


## The level Play should open: the first one reached but not yet solved (levels can be skipped
## with the tester tools, or are all open after a 1.0 carry-over), else the furthest one; 0 when
## every level of the wing is solved.
func next_level() -> int:
	var total := Levels.count(WING)
	var reach := mini(SaveData.unlocked(WING), total)
	for n in range(1, reach + 1):
		if not SaveData.d["stars"].has("%s-%03d" % [WING, n]):
			return n
	return reach + 1 if reach < total else 0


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
	ui.show_hud(T.s("level_n", level), T.s("wing_" + WING), int(def["par"]), int(def["budget"]), int(SaveData.d["undos"]), int(SaveData.d["hints"]))
	_on_changed()
	_tutorial(def)
	_starts += 1
	if _starts == 1 or _starts % 5 == 0:
		var r := Story.react("start", _line_seed + _starts)
		ui.say(r[0], r[1])
	Analytics.level_start("level", WING, "L%03d" % level)
	if opts.has("autoplay") and mode == "play":
		play.autoplay(float(opts["autoplay"]))
	if opts.has("hint-at") and mode == "play":   # reels: press Hint after S seconds (Tic listens)
		get_tree().create_timer(float(opts["hint-at"])).timeout.connect(func(): _on_action("hint", null), CONNECT_ONE_SHOT)


var _starts := 0   # levels started this session (Lucie greets the first, then every fifth)


func _tutorial(def: Dictionary) -> void:
	var n := int(def["n"])
	if n == 1:
		if def.get("sand", false):
			toast(T.s("tut_sand"))
		elif "link" in def.get("twists", []):
			toast(T.s("tut_link"))
		elif "clock" in def.get("twists", []):
			toast(T.s("tut_clock"))
		elif "mirror" in def.get("twists", []):
			toast(T.s("tut_mirror"))
		elif "sun" in def.get("twists", []):
			toast(T.s("tut_sun"))
		else:
			toast(T.s("tut_1"))
	elif n == 2:
		toast(T.s("tut_2"))
	elif n == 11:
		toast(T.s("tut_bolt") + " " + T.s("tut_budget"))
	else:
		# first level with keys and padlocks, or with the pearl
		for tw in ["link", "counter", "lock", "wild"]:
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
	if mode != "play" and mode != "finale" and mode != "daily":
		return
	if play.budget() > 0:
		ui.set_turns(T.s("turns_left", play.turns_left()), play.turns_left() <= 2)
	else:
		ui.set_turns(T.s("turns", play.turns))


func _on_won(turns: int) -> void:
	if mode == "finale":
		_finale_lock_open()
		return
	if mode == "daily":
		_daily_won(turns)
		return
	var def := play.def
	var res := SaveData.record_win(WING, level, def["id"], turns, int(def["par"]), int(def["budget"]))
	Analytics.level_won("level", WING, "L%03d" % level, int(res["stars"]))
	Analytics.coins_in(int(res["coins"]), "level", "%s:L%03d" % [WING, level])
	vault.open_bolts()
	Sfx.play("win")
	Sfx.buzz("win")
	if res["stars"] == 3:
		Sfx.play("star3")
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 30 + 10 * int(res["stars"]))
	for i in 3:
		Fx.shard_firework(vault, Vector3(randf_range(-0.9, 0.9), randf_range(0.2, 1.4), 0.6), Dial.PIN_COLORS[randi() % 6], 0.35)
	ui.update_coins()
	# the story: a notebook page every ten levels, and now and then a word from Lucie
	var page := level / 10 if res["first"] and level % 10 == 0 and Story.NOTES.has(WING) else 0
	var react := _reaction(int(res["stars"]), turns, int(def["par"]), page > 0)
	if int(res["stars"]) == 3:
		ui.tic_react("happy")
	await get_tree().create_timer(0.9).timeout
	ui.win_card(int(res["stars"]), turns, int(def["par"]), int(res["coins"]), def.get("master", false), react, page)
	_pending_first = res["first"]


var _pending_first := false
var _consent_asked := false
var _quiet := 0          # wins since Lucie last said something (she speaks every few levels, not every one)
var _line_seed := randi()


## Lucie's line on the win card: [face, line], or [] to stay quiet this time.
func _reaction(stars: int, turns: int, par: int, page: bool) -> Array:
	_line_seed += 1
	var kind := ""
	if page:
		kind = "page"
	elif stars == 3 and turns <= par and _quiet >= 1:
		kind = "perfect"
	elif _quiet >= 3:
		kind = "three" if stars == 3 else "win"
	if kind == "":
		_quiet += 1
		return []
	_quiet = 0
	return Story.react(kind, _line_seed)


func _on_failed() -> void:
	if mode == "play":
		Analytics.level_failed("level", WING, "L%03d" % level)
	Sfx.play("deny")
	_line_seed += 1
	ui.out_card(Story.react("fail", _line_seed) if _line_seed % 2 == 0 else [])


func _next_after_level() -> void:
	var first := _pending_first
	_pending_first = false
	var key := "%s-%03d" % [WING, level]
	var kind := Bonus.kind_for(level)
	if first and kind != "" and not key in SaveData.d["bonus_done"]:
		SaveData.d["bonus_done"].append(key)
		SaveData.save()
		_bonus_level = level
		ui.bonus_card(kind)
		return
	_continue_after(level)


## Where play goes after level n (and its bonus): the next level, or the Grand Vault after the last.
func _continue_after(n: int) -> void:
	# a wing that opens at this level: a card with its entrance, once
	if _announce_wing(n):
		return
	if n >= Levels.count(WING):
		if not WING in SaveData.d["finales"]:
			ui.finale_card()
		else:
			show_map()
		return
	start_level(n + 1)


var _stay_level := 0


## Show the "new wing open" card for a wing that is open but was never announced (SaveData
## "announced"). `after` = the level just finished (0 on the home screen). True if shown.
func _announce_wing(after: int) -> bool:
	var done: Array = SaveData.d.get("announced", [])
	for w in Wings.ORDER:
		if w == WING or w in done or not Wings.is_open(w) or not Levels.wing(w):
			continue
		if (Wings.get_data(w)["opens"] as Array).is_empty():
			continue   # the first wing is never "new"
		if w in SaveData.d.get("intros", []):
			continue
		done.append(w)
		SaveData.d["announced"] = done
		SaveData.save()
		_stay_level = after
		Sfx.play("key")
		ui.wing_open_card(w)
		return true
	return false


# ------------------------------------------------------------------------------------ daily lock

var _daily_date := ""


## Today's Daily Lock (1.0's puzzle for the local date), in the current wing's room.
func start_daily() -> void:
	mode = "daily"
	_daily_date = Daily.today()
	_use_vault()
	safe.set_process_unhandled_input(false)
	play.set_process_unhandled_input(true)
	var def := Daily.puzzle(_daily_date)
	play.start(vault, def, font)
	ui.show_hud(T.s("daily_title"), Daily.long_date(_daily_date), int(def["par"]), int(def["budget"]), int(SaveData.d["undos"]), int(SaveData.d["hints"]))
	mode = "daily"
	_on_changed()
	if Daily.won_today():
		toast(T.s("daily_again"))
	Analytics.level_start("daily", "daily", "D" + _daily_date)
	if opts.has("autoplay"):
		play.autoplay(float(opts["autoplay"]))


func _daily_won(turns: int) -> void:
	var res := Daily.record(_daily_date, turns, int(play.def["par"]), play.clears_log())
	Analytics.level_won("daily", "daily", "D" + _daily_date, int(res["stars"]))
	Analytics.coins_in(int(res["coins"]), "daily", _daily_date)
	vault.open_bolts()
	Sfx.play("win")
	Sfx.buzz("win")
	if res["stars"] == 3:
		Sfx.play("star3")
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), 30 + 10 * int(res["stars"]))
	ui.update_coins()
	await get_tree().create_timer(0.9).timeout
	ui.daily_card(int(res["stars"]), turns, int(play.def["par"]), int(res["coins"]), int(res["streak"]), bool(res["first"]))


# ------------------------------------------------------------------------------------ bonus rounds

var _bonus_kind := ""
var _bonus_level := 0
var _bonus_replay := false
var _bonus_rewards := []


## Start the bonus round that follows level `n` (Bonus.kind_for). A replay (from the level map)
## pays Bonus.REPLAY_SHARE and returns to the map.
func start_bonus(n: int, replay := false) -> void:
	_bonus_level = n
	_bonus_kind = Bonus.kind_for(n)
	_bonus_replay = replay
	if _bonus_kind == "safe":
		start_safe()
		return
	mode = "bonus"
	_use_vault()
	safe.set_process_unhandled_input(false)
	play.set_process_unhandled_input(_bonus_kind == "rush")
	spin.set_process_unhandled_input(_bonus_kind == "spin")
	pick.set_process_unhandled_input(_bonus_kind == "pick")
	box.set_process_unhandled_input(_bonus_kind == "box")
	orrery.set_process_unhandled_input(_bonus_kind == "orrery")
	if play.dial and is_instance_valid(play.dial) and _bonus_kind != "rush":
		play.dial.queue_free()
	var seed := int(SaveData.d["safes"]) * 31 + n
	match _bonus_kind:
		"spin":
			ui.show_bonus_hud(T.s("spin_title"), T.s("spin_help"), T.s("spin_stop"), "spin_stop")
			spin.start(vault, font, seed)
			if opts.has("autoplay"):
				spin.autoplay(float(opts["autoplay"]))
		"rush":
			ui.show_bonus_hud(T.s("rush_title"), T.s("rush_help"))
			play.start_rush(vault, font, seed)
			_on_rush_paid(0, 0, 0)
			if opts.has("autoplay"):
				_rush_autoplay(float(opts["autoplay"]))
		"pick":
			ui.show_bonus_hud(T.s("pick_title"), T.s("pick_help"))
			pick.start(vault)
			if opts.has("autoplay"):
				pick.autoplay(float(opts["autoplay"]), int(opts.get("misses", "0")))
		"box":
			ui.show_bonus_hud(T.s("box_title"), T.s("box_help"))
			box.start(vault, seed)
			if opts.has("autoplay"):
				box.autoplay(float(opts["autoplay"]), int(opts.get("misses", "0")))
		"orrery":
			ui.show_bonus_hud(T.s("orrery_title"), T.s("orrery_help"))
			orrery.start(vault, seed)
			if opts.has("autoplay"):
				orrery.autoplay(float(opts["autoplay"]))


func _on_spin_changed(n: int, rings_left: int) -> void:
	ui.set_bonus_info(T.s("spin_info", [n, Bonus.SPINS, spin.total]))


func _on_spin_stopped(n: int, matches: int, coins: int, total: int) -> void:
	ui.set_bonus_info(T.s("spin_info", [n, Bonus.SPINS, total]))
	toast(T.s("spin_jackpot", coins) if matches >= 8 else T.s("spin_result", [matches, coins]))


func _on_spin_done(total: int) -> void:
	_bonus_prize(T.s("spin_title"), [total, 0, 0])


func _on_rush_paid(coins: int, spokes: int, total: int) -> void:
	if mode != "bonus":
		return
	ui.set_bonus_info(T.s("rush_info", [play.turns_left(), total]))
	if spokes > 0:
		toast(T.s("rush_paid", [spokes, coins]))


func _on_rush_over(total: int) -> void:
	# the door swings open and the round's coins pour out, then the prize card
	Sfx.play("safeopen")
	Sfx.buzz("win")
	vault.open_door(1.2)
	await get_tree().create_timer(1.6).timeout
	if mode != "bonus":
		return
	Fx.coin_shower(vault, Vector3(0, 0, 0.8), clampi(30 + total / 4, 40, 90))
	Fx.coin_shower(vault, Vector3(0, -0.3, -1.2), 30)
	Sfx.play("win")
	await get_tree().create_timer(0.8).timeout
	if mode != "bonus":
		return
	_bonus_prize(T.s("rush_title"), [maxi(total, 10), 0, 0])


func _on_pick_progress(pin_n: int, misses: int) -> void:
	ui.set_bonus_info(T.s("pick_info", [mini(pin_n + 1, Bonus.PICK_PINS), Bonus.PICK_PINS, misses]))


func _on_box_progress(layer_n: int, step_n: int, misses: int) -> void:
	ui.set_bonus_info(T.s("box_info", [mini(layer_n + 1, Bonus.BOX_LAYERS.size()), Bonus.BOX_LAYERS.size(), misses]))


func _on_orrery_progress(turns: float, near: int) -> void:
	ui.set_bonus_info(T.s("orrery_info", [snappedf(turns, 0.1), near, Bonus.ORRERY_RATIOS.size()]))


func _on_pick_opened(tier: String, rewards: Array) -> void:
	var key := _bonus_kind + "_" + tier
	_bonus_prize(T.s(key) if T.has(key) else T.s("safe_" + tier), rewards)


## Test hook: Golden Rush plays the first clearing turn it finds each time.
func _rush_autoplay(secs: float) -> void:
	while mode == "bonus" and play.rush and not play.finished:
		await get_tree().create_timer(secs).timeout
		if play.busy:
			continue
		var done := false
		for r in play.rules.R:
			for d in range(1, play.rules.S):
				var c := play.rules.copy()
				c.turn(r, d)
				if c.pins_left() < play.rules.pins_left():
					play.turn(r, d)
					done = true
					break
			if done:
				break
		if not done:
			play.turn(0, 1)


## The prize card for any round; replays get Bonus.REPLAY_SHARE.
func _bonus_prize(title: String, rewards: Array) -> void:
	_bonus_rewards = Bonus.replay_rewards(rewards) if _bonus_replay else rewards
	var lines := ["● %d" % _bonus_rewards[0]]
	if _bonus_rewards[1] > 0:
		lines.append("%s +%d" % [T.s("hint"), _bonus_rewards[1]])
	if _bonus_rewards[2] > 0:
		lines.append("%s +%d" % [T.s("undo"), _bonus_rewards[2]])
	if _bonus_replay:
		lines.append(T.s("replay_share"))
	ui.safe_prize_card(title, lines)


func _collect_bonus() -> void:
	SaveData.d["coins"] = int(SaveData.d["coins"]) + int(_bonus_rewards[0])
	SaveData.d["hints"] = int(SaveData.d["hints"]) + int(_bonus_rewards[1])
	SaveData.d["undos"] = int(SaveData.d["undos"]) + int(_bonus_rewards[2])
	if _bonus_kind == "safe":
		SaveData.d["safes"] = int(SaveData.d["safes"]) + 1
	SaveData.save()
	Sfx.play("coin4")
	_leave_bonus()


func _leave_bonus() -> void:
	if _bonus_replay:
		show_map()
	else:
		_continue_after(_bonus_level)


# ------------------------------------------------------------------------------------ safecracker

func start_safe() -> void:
	mode = "safe"
	_bonus_kind = "safe"
	_use_vault()
	play.set_process_unhandled_input(false)
	safe.set_process_unhandled_input(true)
	if play.dial and is_instance_valid(play.dial):
		play.dial.queue_free()
	var numerals := FontVariation.new()
	numerals.base_font = load("res://assets/fonts/JosefinSans[wght].ttf")
	numerals.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	ui.show_safe_hud()   # before safe.start: it reports progress to the new HUD's lamps
	safe.start(vault, int(SaveData.d["safes"]) + 7, numerals)
	_on_safe_progress(0, 0)
	if opts.has("autoplay"):
		safe.autoplay(float(opts["autoplay"]), int(opts.get("misses", "0")))


func _on_safe_progress(step: int, misses: int) -> void:
	ui.set_safe_lamps(step)
	if step < 3:
		ui.set_safe_prompt(Safe.DIRS[step], misses)
	else:
		ui.set_safe_prompt(0, misses)


func _on_safe_opened(tier: String, rewards: Array) -> void:
	_bonus_prize(T.s("safe_" + tier), rewards)


# ------------------------------------------------------------------------------------ grand vault

func start_finale() -> void:
	mode = "finale"
	finale_k = clampi(int(opts.get("finale-k", 0)), 0, 2)   # renders: start at a later lock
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
	var egg := Treasures.make(str(Wings.get_data(WING)["treasure"]), 1.1)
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
	await get_tree().create_timer(1.6).timeout
	if Story.CHAPTERS.has(WING):
		await ui.fade_out(0.5)
		ui.show_chapter(WING, "vault", "vault_story_done", T.s("story_continue"))
	else:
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
	if opts.has("hall-focus"):
		hall.go(int(opts["hall-focus"]))
	if opts.has("hall-tour"):   # renders: one slow pan past every exhibit
		hall.tour(float(opts["hall-tour"]))


func _on_hall_focus(i: int) -> void:
	var w: String = Hall.WINGS[i]
	if w in SaveData.d["treasures"]:
		var tk := str(Wings.get_data(w)["treasure"])
		ui.set_hall_text(T.s(tk + "_name"), T.s(tk + "_desc"))
	else:
		ui.set_hall_text(T.s("wing_" + w), T.s("hall_empty") if w in Wings.ORDER and Wings.is_open(w) else T.s("coming_soon"))


# ------------------------------------------------------------------------------------ actions

func _on_action(name: String, arg: Variant) -> void:
	match name:
		"home":
			ui.close_card()
			show_home()
		"play":
			if not _intro_seen(WING):
				ui.show_wing_intro()
				return
			start_level(maxi(1, next_level()))
		"welcome_ok":
			ui.close_card()
			show_home()
		"tester_unlock":
			# every wing open and every level playable (stars and treasures untouched)
			for w in Wings.ORDER:
				if Levels.wing(w):
					SaveData.d["unlocked"][w] = maxi(SaveData.unlocked(w), Levels.count(w))
			SaveData.save()
			ui.close_card()
			toast(T.s("tester_done"))
			show_home()
		"tester_rich":
			SaveData.d["coins"] = int(SaveData.d["coins"]) + 1000
			SaveData.d["hints"] = int(SaveData.d["hints"]) + 10
			SaveData.d["undos"] = int(SaveData.d["undos"]) + 10
			SaveData.save()
			ui.update_coins()
			toast(T.s("tester_done"))
		"wing_go":
			ui.close_card()
			set_wing(str(arg))
			show_home()
			if not _intro_seen(WING):
				ui.show_wing_intro()
		"vault_story_done":
			ui.clear()
			ui.treasure_card()
		"lucie":
			_line_seed += 1
			var r := Story.react("start", _line_seed)
			ui.say(r[0], r[1])
		"tic":
			ui.tic_react("happy")
			Sfx.play("notch2", -4.0, 1.4)
			Sfx.buzz("tick")
		"notebook":
			ui.close_card()
			mode = "notebook"
			SaveData.d["pages_seen"] = Story.pages_earned_all()
			SaveData.save()
			ui.show_notebook()
		"notebook_close":
			show_home()
		"note_prev", "note_next":
			Sfx.play("tap")
			ui.notebook_turn(-1 if name == "note_prev" else 1)
		"story_ok":
			ui.close_card()
			SaveData.d["story_seen"] = true
			SaveData.save()
			show_home()
		"wing_stay":
			ui.close_card()
			if _stay_level > 0:
				start_level(mini(_stay_level + 1, Levels.count(WING)))
			_stay_level = 0
		"wing_prev", "wing_next":
			var j: int = Wings.index(WING) + (-1 if name == "wing_prev" else 1)
			if j >= 0 and j < Wings.ORDER.size() and Levels.wing(Wings.ORDER[j]):
				set_wing(Wings.ORDER[j])
				show_home()
		"intro_done":
			var seen: Array = SaveData.d.get("intros", [])
			if not WING in seen:
				seen.append(WING)
			SaveData.d["intros"] = seen
			SaveData.d["intro_seen"] = true
			SaveData.d["story_seen"] = true
			SaveData.save()
			Sfx.play("key")
			await ui.fade_out(0.45)
			start_level(maxi(1, next_level()))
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
		"card_close":
			ui.close_card()
		# star chest, 7-day key, Lockbox (Rewards): rewards are shown before they are given
		"chest":
			ui.chest_card()
		"chest_open":
			var r := Rewards.open_chest()
			Analytics.coins_in(int(r[0]) if not r.is_empty() else 0, "chest", "chest")
			if not r.is_empty():
				Sfx.play("jackpot")
				Sfx.buzz("win")
				ui.reward_card(T.s("chest_title"), Rewards.lines(r))
		"daily_key":
			ui.key_card()
		"key_claim":
			var day := Rewards.key_day()
			var r := Rewards.claim_key()
			Analytics.coins_in(int(r[0]) if not r.is_empty() else 0, "key", "day%d" % day)
			if not r.is_empty():
				Sfx.play("unlock")
				Sfx.buzz("unlock")
				ui.reward_card(T.s("key_day", day), Rewards.lines(r))
		"reward_close":
			Sfx.play("coin4")
			ui.close_card()
			show_home()
		"lockbox":
			ui.lockbox_card()
		"skin":
			var id := str(arg)
			if Rewards.owns(id):
				Rewards.equip(id)
				_apply_wing()
				show_home()
				ui.lockbox_card()
			else:
				ui.skin_buy_card(id)
		"skin_buy", "skin_key":
			var ok := Rewards.buy(str(arg)) if name == "skin_buy" else Rewards.open_with_key(str(arg))
			if ok:
				if name == "skin_buy":
					Analytics.coins_out(int(Rewards.SKINS[str(arg)]["price"]), "skin", str(arg))
				else:
					Analytics.design("Skin:GoldenKey:" + str(arg))
				Sfx.play("unlock")
				Sfx.buzz("unlock")
				_apply_wing()
				show_home()
			ui.lockbox_card()
		"toggle" when arg == "stats":
			Analytics.set_consent(not Analytics.allowed())
		"consent_yes", "consent_no":  # (Law 25: nothing is sent before Allow)
			Analytics.set_consent(name == "consent_yes")
			if name == "consent_yes":
				Analytics.design("Consent:Allowed")   # only ever sent when allowed
			ui.close_card()
		"privacy":
			OS.shell_open(Analytics.privacy_url())
		"terms":
			OS.shell_open(Analytics.terms_url())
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
			elif mode == "daily":
				start_daily()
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
			ui.tic_react("listen")
			var text: String = await play.hint()
			if text == "":
				return
			if paid == "coins":
				SaveData.d["coins"] = int(SaveData.d["coins"]) - 30
			else:
				SaveData.d["hints"] = int(SaveData.d["hints"]) - 1
			SaveData.save()
			toast(T.s("tic_listens") + " " + text)
			ui.set_boosters(int(SaveData.d["undos"]), int(SaveData.d["hints"]))
			ui.update_coins()
		"next":
			ui.close_card()
			_next_after_level()
		"replay":
			ui.close_card()
			if mode == "daily":
				start_daily()
			else:
				start_level(level)
		"daily":
			start_daily()
		"daily_share":
			DisplayServer.clipboard_set(Daily.share_text(_daily_date, play.turns, int(play.def["par"]), play.clears_log()))
			toast(T.s("daily_copied"))
		"bonus_play":
			Analytics.design("Bonus:Play:" + Bonus.kind_for(_bonus_level))
			ui.close_card()
			start_bonus(_bonus_level)
		"bonus_skip":
			Analytics.design("Bonus:Skip:" + Bonus.kind_for(_bonus_level))
			ui.close_card()
			_continue_after(_bonus_level)
		"bonus_replay":
			start_bonus(int(arg), true)
		"safe_skip", "round_skip":
			_leave_bonus()
		"spin_stop":
			spin.stop_next()
		"safe_collect":
			ui.close_card()
			_collect_bonus()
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
