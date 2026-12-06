class_name SaveData
extends RefCounted
## Progress on the device (user://rotor2.json). Nothing leaves the phone.

const PATH := "user://rotor2.json"

static var d := {}


static func defaults() -> Dictionary:
	return {
		"version": 1,
		"wing": "montreal",
		"unlocked": {"montreal": 1},     # furthest level reachable per wing
		"stars": {},                      # "montreal-001" -> 1..3
		"best": {},                       # "montreal-001" -> fewest turns
		"coins": 100,
		"hints": 3,
		"undos": 5,
		"safes": 0,                       # safes cracked
		"bonus_done": [],                 # "montreal-005" etc: bonus already offered after that level
		"finales": [],                    # wings whose vault is open
		"treasures": [],                  # exhibits in the Treasure Hall
		"settings": {"sound": true, "music": true, "haptics": true, "lang": "", "color_symbols": false, "stats": false},
		"analytics": -1,                  # statistics: -1 not asked, 0 declined, 1 allowed (Analytics)
		"analytics_v": 0,                 # Analytics.CONSENT_VERSION the answer was given under
		"intro_seen": false,
		"story_seen": false,              # the story (2.1): new players meet it in Chapter 1, others get "Previously…"
		"pages_seen": 0,                  # notebook pages the player has looked at (the home badge counts the rest)
		"daily": {},                      # "YYYY-MM-DD" -> {won, turns, par, clears}
		"streak": {"current": 0, "best": 0, "lastDate": null},
	}.merged(Rewards.defaults())


static func load_data() -> void:
	d = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var got = JSON.parse_string(f.get_as_text())
		if got is Dictionary:
			for k in got:
				d[k] = got[k]
			if not got.has("chests"):
				# saves from before star chests start with exactly one chest ready (as 1.0 did)
				var n := 0
				for k in d["stars"]:
					n += int(d["stars"][k])
				d["chests"] = {"opened": 0, "starsSpent": maxi(0, n - Rewards.CHEST_COST)}
	if str(d["settings"].get("lang", "")) == "":
		d["settings"]["lang"] = "fr" if OS.get_locale_language() == "fr" else "en"


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


static func setting(k: String):
	return d["settings"].get(k)


static func unlocked(wing: String) -> int:
	return int(d["unlocked"].get(wing, 1))


## Record a win. Returns {"first": bool, "stars": n, "coins": n}.
static func record_win(wing: String, n: int, id: String, turns: int, par: int, budget: int) -> Dictionary:
	var stars := Rules.stars_for(turns, par)
	var first: bool = not d["stars"].has(id)
	var prev := int(d["stars"].get(id, 0))
	d["stars"][id] = maxi(prev, stars)
	d["best"][id] = mini(int(d["best"].get(id, 999)), turns)
	if n + 1 > unlocked(wing):
		d["unlocked"][wing] = n + 1
	# coins: 10 + 5 per star the first time; replays pay only for new stars
	var coins := 0
	if first:
		coins = 10 + 5 * stars
	elif stars > prev:
		coins = 5 * (stars - prev)
	if budget > 0 and first:
		coins += 5
	d["coins"] = int(d["coins"]) + coins
	save()
	return {"first": first, "stars": stars, "coins": coins}


static func total_stars(wing: String) -> int:
	var t := 0
	for k in d["stars"]:
		if str(k).begins_with(wing + "-"):
			t += int(d["stars"][k])
	return t
