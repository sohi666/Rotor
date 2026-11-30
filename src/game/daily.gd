class_name Daily
extends RefCounted
## The Daily Lock (1.0's rules and data): one puzzle per local date from data/daily.json (made by
## 1.0's factory, 2026-11-01..2027-12-31; later dates reuse the list in order), a streak of
## consecutive days, 30 + 10 per star coins the first time it opens each day, and a spoiler-free
## share text (one mark per turn: no clear, one spoke, several).

static var _data := {}
static var _keys := []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/daily.json"))
		_keys = _data.keys()
		_keys.sort()
	return _data


## Local date as YYYY-MM-DD (the player's day, as in 1.0).
static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


static func previous(date: String) -> String:
	var p := date.split("-")
	var t := Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12})
	var d := Time.get_datetime_dict_from_unix_time(t - 86400)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


## The puzzle for a date (a copy, with id "D<date>").
static func puzzle(date: String) -> Dictionary:
	var dd := data()
	var def: Dictionary
	if dd.has(date):
		def = dd[date].duplicate(true)
	else:
		# past the list: reuse it in order, so every date still has one fixed puzzle
		var p := date.split("-")
		var days := int(Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12}) / 86400)
		def = dd[_keys[posmod(days, _keys.size())]].duplicate(true)
	def["id"] = "D" + date
	def["n"] = 0
	return def


static func won_today() -> bool:
	return bool(SaveData.d.get("daily", {}).get(today(), {}).get("won", false))


## Streak counting today or yesterday; a missed day shows 0 (1.0's liveStreak).
static func live_streak() -> int:
	var s: Dictionary = SaveData.d.get("streak", {})
	var last = s.get("lastDate")
	if last == null:
		return 0
	var t := today()
	return int(s.get("current", 0)) if str(last) == t or str(last) == previous(t) else 0


## Record a win (first one of the day pays). Returns {coins, streak, stars, first}.
static func record(date: String, turns: int, par: int, clears: Array) -> Dictionary:
	var daily: Dictionary = SaveData.d.get("daily", {})
	var stars := Rules.stars_for(turns, par)
	var first := not bool(daily.get(date, {}).get("won", false))
	var coins := 30 + stars * 10 if first else 0
	if first:
		daily[date] = {"won": true, "turns": turns, "par": par, "clears": clears}
		SaveData.d["daily"] = daily
		var s: Dictionary = SaveData.d.get("streak", {"current": 0, "best": 0, "lastDate": null})
		var last = s.get("lastDate")
		var cur := int(s.get("current", 0))
		if last != null and str(last) == previous(date):
			cur += 1
		elif last == null or str(last) != date:
			cur = 1
		s["current"] = cur
		s["best"] = maxi(int(s.get("best", 0)), cur)
		s["lastDate"] = date
		SaveData.d["streak"] = s
		SaveData.d["coins"] = int(SaveData.d["coins"]) + coins
		SaveData.save()
	return {"coins": coins, "streak": live_streak(), "stars": stars, "first": first}


static func long_date(date: String) -> String:
	var p := date.split("-")
	var m := int(p[1]) - 1
	var day := int(p[2])
	if str(SaveData.setting("lang")) == "fr":
		var fr := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
		return "%d %s" % [day, fr[m]]
	var en := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return "%s %d" % [en[m], day]


## 1.0's share text: date, turns vs par, streak, and a mark per turn (no spoilers).
static func share_text(date: String, turns: int, par: int, clears: Array) -> String:
	var marks := ""
	for c in clears:
		marks += "⚪" if int(c) == 0 else ("🟢" if int(c) == 1 else "💥")
	var s := live_streak()
	return T.s("daily_share", [long_date(date), turns, "s" if turns > 1 else "", par]) \
		+ ("\n" + T.s("daily_share_streak", s) if s > 1 else "") + "\n" + marks
