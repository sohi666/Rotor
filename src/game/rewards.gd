class_name Rewards
extends RefCounted
## 1.0's rewards, in 2.0: star chests, the 7-day key and the Lockbox (src/state/store.ts and
## src/skins.ts in 1.0). Rewards are always shown before they are given; nothing is random.
##   Star chest: every 15 stars (all wings) fills a chest; its contents follow a fixed cycle that
##     grows each round, and every fifth chest holds a golden key.
##   7-day key: one claim per local day; missing a day never resets it; day 7 is a golden key.
##   Lockbox: cosmetic dial, marble and hub styles, bought with coins or opened with a golden key.

const CHEST_COST := 15

## [coins, hints, undos, golden keys]
const CHEST_CYCLE := [[60, 1, 0, 0], [80, 0, 2, 0], [100, 1, 1, 0], [120, 2, 0, 0], [80, 0, 0, 1]]
const KEY_DAYS := [[20, 0, 0, 0], [30, 0, 0, 0], [0, 1, 0, 0], [40, 0, 0, 0], [0, 0, 2, 0], [60, 0, 0, 0], [0, 0, 0, 1]]

## Lockbox styles (1.0's ids and prices). Dials recolour the rings (the free one keeps each wing's
## own colours), marbles swap the six colours, hubs change the enamel face.
const SKINS := {
	"brass": {"kind": "dial", "price": 0},
	"marble": {"kind": "dial", "price": 1200, "rings": [Color(0.95, 0.94, 0.92), Color(0.62, 0.6, 0.58), Color(0.93, 0.92, 0.9), Color(0.56, 0.55, 0.54)]},
	"copper": {"kind": "dial", "price": 1200, "rings": [Color(0.86, 0.5, 0.32), Color(0.38, 0.2, 0.13), Color(0.82, 0.46, 0.29), Color(0.33, 0.18, 0.12)]},
	"jade": {"kind": "dial", "price": 1500, "rings": [Color(0.36, 0.72, 0.55), Color(0.08, 0.3, 0.22), Color(0.33, 0.68, 0.52), Color(0.07, 0.26, 0.2)]},
	"ice": {"kind": "dial", "price": 1500, "rings": [Color(0.82, 0.92, 0.98), Color(0.45, 0.62, 0.76), Color(0.78, 0.9, 0.97), Color(0.4, 0.57, 0.72)]},
	"midnight": {"kind": "dial", "price": 2000, "rings": [Color(0.22, 0.26, 0.45), Color(0.05, 0.06, 0.12), Color(0.2, 0.24, 0.42), Color(0.04, 0.05, 0.1)]},
	"enamel": {"kind": "marbles", "price": 0},
	"gems": {"kind": "marbles", "price": 1500, "colors": [Color("#D3123E"), Color("#1F52DA"), Color("#F4B400"), Color("#0EA36C"), Color("#9A3FD3"), Color("#FF7DB5")]},
	"candy": {"kind": "marbles", "price": 1500, "colors": [Color("#FF4F61"), Color("#3D7DFF"), Color("#FFD447"), Color("#3DDC97"), Color("#A65DFF"), Color("#FF8AD8")]},
	"neon": {"kind": "marbles", "price": 2000, "colors": [Color("#FF3B5C"), Color("#2EC5FF"), Color("#FFE53B"), Color("#39FF88"), Color("#B44DFF"), Color("#FF5CE1")]},
	"classic": {"kind": "hub", "price": 0},
	"silver": {"kind": "hub", "price": 600, "hub": Color(0.2, 0.26, 0.3)},
	"rosegold": {"kind": "hub", "price": 800, "hub": Color(0.45, 0.2, 0.18)},
	"obsidian": {"kind": "hub", "price": 1000, "hub": Color(0.05, 0.05, 0.06)},
}
const KINDS := ["dial", "marbles", "hub"]
const DEFAULTS := {"dial": "brass", "marbles": "enamel", "hub": "classic"}


static func defaults() -> Dictionary:
	return {
		"chests": {"opened": 0, "starsSpent": 0},
		"keys": {"day": 1, "lastClaim": null},
		"golden_keys": 0,
		"skins": {"owned": ["brass", "enamel", "classic"], "dial": "brass", "marbles": "enamel", "hub": "classic"},
	}


# ---------------------------------------------------------------------------------- star chests

static func total_stars() -> int:
	var n := 0
	for k in SaveData.d["stars"]:
		n += int(SaveData.d["stars"][k])
	return n


## {have: 0..15 (the bar, full while a chest is waiting), ready: chests waiting}
static func chest_progress() -> Dictionary:
	var avail := maxi(0, total_stars() - int(SaveData.d["chests"]["starsSpent"]))
	var ready := avail / CHEST_COST
	return {"have": CHEST_COST if ready > 0 else avail, "ready": ready}


## Contents of the n-th chest (0-based): the cycle, with 20 more coins each round.
static func chest_rewards(index: int) -> Array:
	var r: Array = CHEST_CYCLE[index % CHEST_CYCLE.size()].duplicate()
	if r[0] > 0:
		r[0] += (index / CHEST_CYCLE.size()) * 20
	return r


static func next_chest() -> Array:
	return chest_rewards(int(SaveData.d["chests"]["opened"]))


## Open one waiting chest; returns its rewards ([] if none is ready).
static func open_chest() -> Array:
	if int(chest_progress()["ready"]) < 1:
		return []
	var r := next_chest()
	var c: Dictionary = SaveData.d["chests"]
	c["opened"] = int(c["opened"]) + 1
	c["starsSpent"] = int(c["starsSpent"]) + CHEST_COST
	grant(r)
	return r


# ---------------------------------------------------------------------------------- 7-day key

static func can_claim_key(today := "") -> bool:
	var t := today if today != "" else Daily.today()
	return str(SaveData.d["keys"].get("lastClaim")) != t


## 1..7: the day the next claim is.
static func key_day() -> int:
	return int(SaveData.d["keys"]["day"])


static func claim_key(today := "") -> Array:
	var t := today if today != "" else Daily.today()
	if not can_claim_key(t):
		return []
	var day := key_day()
	var r: Array = KEY_DAYS[(day - 1) % 7].duplicate()
	SaveData.d["keys"] = {"day": day % 7 + 1, "lastClaim": t}
	grant(r)
	return r


# ---------------------------------------------------------------------------------- shared

## Add [coins, hints, undos, golden keys] and save.
static func grant(r: Array) -> void:
	SaveData.d["coins"] = int(SaveData.d["coins"]) + int(r[0])
	SaveData.d["hints"] = int(SaveData.d["hints"]) + int(r[1])
	SaveData.d["undos"] = int(SaveData.d["undos"]) + int(r[2])
	SaveData.d["golden_keys"] = int(SaveData.d.get("golden_keys", 0)) + int(r[3])
	SaveData.save()


## Reward lines for a card ("● 60", "Hint +1", "Golden key +1").
static func lines(r: Array) -> Array:
	var out := []
	if int(r[0]) > 0:
		out.append("● %d" % int(r[0]))
	if int(r[1]) > 0:
		out.append("%s +%d" % [T.s("hint"), int(r[1])])
	if int(r[2]) > 0:
		out.append("%s +%d" % [T.s("undo"), int(r[2])])
	if int(r[3]) > 0:
		out.append("%s +%d" % [T.s("golden_key"), int(r[3])])
	return out


# ---------------------------------------------------------------------------------- Lockbox

static func owns(id: String) -> bool:
	return id in SaveData.d["skins"]["owned"]


static func equipped(kind: String) -> String:
	return str(SaveData.d["skins"].get(kind, DEFAULTS[kind]))


static func ids_of(kind: String) -> Array:
	var out := []
	for id in SKINS:
		if SKINS[id]["kind"] == kind:
			out.append(id)
	return out


static func equip(id: String) -> bool:
	if not SKINS.has(id) or not owns(id):
		return false
	SaveData.d["skins"][SKINS[id]["kind"]] = id
	SaveData.save()
	return true


static func buy(id: String) -> bool:
	if not SKINS.has(id) or owns(id):
		return false
	var price := int(SKINS[id]["price"])
	if int(SaveData.d["coins"]) < price:
		return false
	SaveData.d["coins"] = int(SaveData.d["coins"]) - price
	SaveData.d["skins"]["owned"].append(id)
	return equip(id)


static func open_with_key(id: String) -> bool:
	if not SKINS.has(id) or owns(id) or int(SaveData.d.get("golden_keys", 0)) < 1:
		return false
	SaveData.d["golden_keys"] = int(SaveData.d["golden_keys"]) - 1
	SaveData.d["skins"]["owned"].append(id)
	return equip(id)


## The ring colours for a wing with the equipped dial style.
static func ring_palette(wing_rings: Array) -> Array:
	var s: Dictionary = SKINS.get(equipped("dial"), {})
	return s.get("rings", wing_rings)


static func marble_colors(base: Array) -> Array:
	var s: Dictionary = SKINS.get(equipped("marbles"), {})
	return s.get("colors", base)


static func hub_color(wing_hub: Color) -> Color:
	var s: Dictionary = SKINS.get(equipped("hub"), {})
	return s.get("hub", wing_hub)
