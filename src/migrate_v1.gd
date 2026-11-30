class_name MigrateV1
extends RefCounted
## Rotor 1.0 (React Native) -> 2.0, once, on 2.0's first launch. 2.0 replaces 1.0 in the same store
## record, so 1.0's expo-sqlite key-value database is still in the app's own folder (iOS Documents,
## Android files/, which is also Godot's user://): SQLite/ExpoSQLiteStorage, table storage(key,
## value), progress JSON under "rotor.progress.v1". Nothing in 1.0 has to change.
##
## Mapping (the plan in rotor/GODOT_2.0_PROPOSAL.md): 1.0's 200 levels become Montréal 1-100 and
## Cairo 1-100, with their stars; coins, hints and undos carry over and a thank-you gift is added;
## sound, vibration, colour symbols and language carry over; the Daily Lock streak is kept.

const KEY := "rotor.progress.v1"
const GIFT := 200


static func db_path() -> String:
	return OS.get_user_data_dir().path_join("SQLite").path_join("ExpoSQLiteStorage")


## 1.0's progress as a Dictionary, or {} when there is none.
static func read_progress(path := "") -> Dictionary:
	var db := SqliteLite.open(path if path != "" else db_path())
	if not db:
		return {}
	for r in db.rows("storage"):
		if r.size() >= 2 and str(r[0]) == KEY and r[1] is String:
			var p = JSON.parse_string(r[1])
			return p if p is Dictionary else {}
	return {}


## Fold 1.0 progress into a 2.0 save Dictionary. Returns a summary for the welcome card:
## {levels, stars, coins}.
static func apply(p: Dictionary, d: Dictionary) -> Dictionary:
	var u := clampi(int(p.get("unlocked", 1)), 1, 201)
	var mtl := mini(u, 101)
	d["unlocked"]["montreal"] = maxi(int(d["unlocked"].get("montreal", 1)), mtl)
	if u > 100:
		d["unlocked"]["cairo"] = maxi(int(d["unlocked"].get("cairo", 1)), u - 100)
	var stars_in: Dictionary = p.get("stars", {})
	var star_total := 0
	for k in stars_in:
		var n := str(k).trim_prefix("L").to_int()
		if n < 1 or n > 200:
			continue
		var id := "montreal-%03d" % n if n <= 100 else "cairo-%03d" % (n - 100)
		var s := clampi(int(stars_in[k]), 0, 3)
		d["stars"][id] = maxi(int(d["stars"].get(id, 0)), s)
		star_total += s
	# bonus rounds of levels already played are not offered again (they can be replayed)
	for wing in ["montreal", "cairo"]:
		for n in range(1, int(d["unlocked"].get(wing, 1))):
			var key := "%s-%03d" % [wing, n]
			if Bonus.kind_for(n) != "" and not key in d["bonus_done"]:
				d["bonus_done"].append(key)
	var coins := maxi(0, int(p.get("coins", 0)))
	d["coins"] = int(d["coins"]) + coins + GIFT
	var b: Dictionary = p.get("boosters", {})
	d["hints"] = int(d["hints"]) + maxi(0, int(b.get("hint", 0)))
	d["undos"] = int(d["undos"]) + maxi(0, int(b.get("undo", 0)))
	var st: Dictionary = p.get("settings", {})
	d["settings"]["sound"] = bool(st.get("sound", true))
	d["settings"]["haptics"] = bool(st.get("haptics", true))
	d["settings"]["color_symbols"] = bool(st.get("symbols", false))
	if st.get("lang") in ["en", "fr"]:
		d["settings"]["lang"] = st["lang"]
	if p.get("streak") is Dictionary:
		d["streak"] = p["streak"]
	# 1.0's star chests, 7-day key, golden keys and Lockbox styles (same ids)
	if p.get("chests") is Dictionary:
		d["chests"] = {"opened": int(p["chests"].get("opened", 0)), "starsSpent": int(p["chests"].get("starsSpent", 0))}
	if p.get("keys") is Dictionary:
		d["keys"] = {"day": clampi(int(p["keys"].get("day", 1)), 1, 7), "lastClaim": p["keys"].get("lastClaim")}
	d["golden_keys"] = int(d.get("golden_keys", 0)) + maxi(0, int(p.get("goldenKeys", 0)))
	if p.get("skins") is Dictionary:
		var sk: Dictionary = d["skins"]
		for id in p["skins"].get("owned", []):
			if Rewards.SKINS.has(str(id)) and not str(id) in sk["owned"]:
				sk["owned"].append(str(id))
		for pair in [["dial", "dial"], ["pins", "marbles"], ["hub", "hub"]]:
			var id := str(p["skins"].get(pair[0], ""))
			if id in sk["owned"] and Rewards.SKINS[id]["kind"] == pair[1]:
				sk[pair[1]] = id
	# days already opened in 1.0 stay opened (no second reward for today)
	var won := {}
	for date in p.get("daily", {}):
		var r = p["daily"][date]
		if r is Dictionary and bool(r.get("won", false)):
			won[date] = {"won": true, "turns": int(r.get("turns", 0)), "par": int(r.get("par", 0)), "clears": r.get("clears", [])}
	if not won.is_empty():
		var dd: Dictionary = d.get("daily", {})
		dd.merge(won, false)
		d["daily"] = dd
	return {"levels": u - 1, "stars": star_total, "coins": coins + GIFT}


## Run once per install: look for 1.0's database, fold it in, remember that it was done.
## Returns the summary when something was carried over, else {}.
static func run_once(path := "") -> Dictionary:
	if SaveData.d.get("v1_checked", false):
		return {}
	SaveData.d["v1_checked"] = true
	var p := read_progress(path)
	var out := {}
	if not p.is_empty() and int(p.get("unlocked", 1)) > 1:
		out = apply(p, SaveData.d)
		SaveData.d["v1_migrated"] = out
	SaveData.save()
	return out
