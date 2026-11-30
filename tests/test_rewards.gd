extends SceneTree
## godot --headless --script tests/test_rewards.gd
## Star chests, the 7-day key and the Lockbox (1.0's rules), and their carry-over from 1.0.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAIL: " + what)
		fails += 1


func _init() -> void:
	SaveData.d = SaveData.defaults()
	# --- star chests: 15 stars a chest, the cycle grows 20 coins a round, every 5th a golden key
	check(int(Rewards.chest_progress()["ready"]) == 0 and Rewards.open_chest().is_empty(), "no chest without stars")
	for n in 14:
		SaveData.d["stars"]["montreal-%03d" % (n + 1)] = 3   # 42 stars
	var pr := Rewards.chest_progress()
	check(int(pr["ready"]) == 2 and int(pr["have"]) == 15, "42 stars: 2 chests ready, bar full (got %s)" % pr)
	var coins := int(SaveData.d["coins"])
	var r := Rewards.open_chest()
	check(r == [60, 1, 0, 0], "first chest is 60 coins and a hint (got %s)" % [r])
	check(int(SaveData.d["coins"]) == coins + 60 and int(SaveData.d["hints"]) == 4, "chest rewards granted")
	Rewards.open_chest()
	pr = Rewards.chest_progress()
	check(int(pr["ready"]) == 0 and int(pr["have"]) == 12, "after 2 chests: 12 of 15 (got %s)" % pr)
	check(Rewards.chest_rewards(4)[3] == 1, "5th chest holds a golden key")
	check(int(Rewards.chest_rewards(5)[0]) == 80, "6th chest: 60 + 20 coins")
	# --- 7-day key: once a day, never reset, day 7 golden, then round again
	check(Rewards.can_claim_key("2026-12-01"), "key claimable on a fresh day")
	var gk := int(SaveData.d["golden_keys"])
	for i in 7:
		var got := Rewards.claim_key("2026-12-%02d" % (i + 1) if i < 3 else "2026-12-%02d" % (i + 5))   # gap after day 3
		check(not got.is_empty(), "key day %d claimed" % (i + 1))
		check(Rewards.claim_key("2026-12-%02d" % (i + 1) if i < 3 else "2026-12-%02d" % (i + 5)).is_empty(), "no second claim the same day (%d)" % (i + 1))
	check(int(SaveData.d["golden_keys"]) == gk + 1, "day 7 gives a golden key")
	check(Rewards.key_day() == 1, "after day 7 the calendar starts again")
	# --- Lockbox: buy with coins, open with a golden key, wear, and the dial colours follow
	SaveData.d["coins"] = 1300
	check(not Rewards.buy("midnight"), "cannot buy a 2000-coin style with 1300")
	check(Rewards.buy("marble") and Rewards.equipped("dial") == "marble" and int(SaveData.d["coins"]) == 100, "buy Marble for 1200 and wear it")
	check(Rewards.ring_palette([Color.RED]) == Rewards.SKINS["marble"]["rings"], "Marble rings replace the wing colours")
	check(Rewards.open_with_key("neon") and Rewards.equipped("marbles") == "neon" and int(SaveData.d["golden_keys"]) == gk, "golden key opens Neon")
	check(not Rewards.open_with_key("obsidian"), "no golden key left")
	check(Rewards.equip("brass") and Rewards.ring_palette([Color.RED]) == [Color.RED], "Wing colours give the wing's rings back")
	check(not Rewards.equip("ice"), "cannot wear a style not owned")
	# --- carry-over from 1.0 (same ids; pins -> marbles)
	var d := SaveData.defaults()
	MigrateV1.apply({"unlocked": 30, "stars": {"L1": 3}, "coins": 10, "chests": {"opened": 3, "starsSpent": 45},
		"keys": {"day": 5, "lastClaim": "2026-11-20"}, "goldenKeys": 2,
		"skins": {"owned": ["brass", "enamel", "classic", "jade", "gems", "silver", "bogus"], "dial": "jade", "pins": "gems", "hub": "silver"}}, d)
	check(d["chests"] == {"opened": 3, "starsSpent": 45}, "1.0 chests carried (got %s)" % d["chests"])
	check(int(d["keys"]["day"]) == 5 and str(d["keys"]["lastClaim"]) == "2026-11-20", "1.0 key calendar carried")
	check(int(d["golden_keys"]) == 2, "1.0 golden keys carried")
	check("jade" in d["skins"]["owned"] and not "bogus" in d["skins"]["owned"], "1.0 styles carried, unknown ids dropped")
	check(d["skins"]["dial"] == "jade" and d["skins"]["marbles"] == "gems" and d["skins"]["hub"] == "silver", "1.0 equipped styles carried")
	print("rewards: %d failures" % fails)
	quit(1 if fails > 0 else 0)
