class_name Analytics
extends RefCounted
## Opt-in gameplay statistics through the GameAnalytics plugin (addons/GameAnalytics, installed by
## scripts/ci/install_gameanalytics.sh in release builds; not committed). Same design as Cargo
## Swing's src/analytics.gd.
##
## Nothing is initialised and nothing leaves the device until the player taps Allow on the consent
## card (Quebec Law 25 / GDPR). The choice lives in SaveData ("analytics": -1 not asked, 0 no,
## 1 yes; "analytics_v": the policy version it was given under) and can be changed in Settings.
## Every call is a no-op without consent, without the plugin (editor, CI, 32-bit Android) or with
## empty keys, so the game never depends on it. GameAnalytics games "Rotor" (iOS) and "Rotor"
## (Android), studio Cibinc Games, created Nov 30, 2026.

## GameAnalytics -> game settings -> keys, one GA game per platform. Empty = statistics stay off
## (and the consent card is not shown): fill these only once the privacy page and the store
## privacy forms say the game can send statistics.
const KEYS := {
	"iOS": {"game": "e58091cb5ecb9615be4594fad31d6879", "secret": "343ee9d0ae2c7e2868a670465b089e2f1a1b5616"},
	"Android": {"game": "a698bde1c1cfb9e464568321c97e3ca0", "secret": "d681405ba3552c839cbfbafd85ac0a03e1d3166e"},
}
## Bump when the privacy policy changes, so players answer again.
const CONSENT_VERSION := 1
const PRIVACY_URL := "https://sohi666.github.io/rotor-info/en/privacy.html"
const PRIVACY_URL_FR := "https://sohi666.github.io/rotor-info/privacy.html"

# GameAnalytics rejects resource and dimension values that are not declared before init.
const CURRENCIES := ["coins"]
const ITEM_TYPES := ["level", "daily", "bonus", "finale", "chest", "key", "skin", "migrate"]
const LANGS := ["en", "fr"]

static var _ga: Object = null


## Statistics can exist in this build: the keys for this platform are filled in.
static func configured() -> bool:
	var keys: Dictionary = KEYS.get(OS.get_name(), {})
	return not keys.is_empty() and String(keys["game"]) != ""


## True when the consent card has to be shown (never answered, or the policy changed since).
static func needs_consent() -> bool:
	if not configured():
		return false
	return int(SaveData.d.get("analytics_v", 0)) < CONSENT_VERSION or int(SaveData.d.get("analytics", -1)) < 0


static func allowed() -> bool:
	return int(SaveData.d.get("analytics", -1)) == 1 and int(SaveData.d.get("analytics_v", 0)) >= CONSENT_VERSION


static func set_consent(granted: bool) -> void:
	SaveData.d["analytics"] = 1 if granted else 0
	SaveData.d["analytics_v"] = CONSENT_VERSION
	SaveData.d["settings"]["stats"] = granted   # mirrors the Settings switch
	SaveData.save()
	if granted:
		start()
	if _ga:
		_ga.setEnabledEventSubmission(granted)


static func terms_url() -> String:
	return "https://sohi666.github.io/rotor-info/terms.html" if str(SaveData.setting("lang")) == "fr" else "https://sohi666.github.io/rotor-info/en/terms.html"


static func privacy_url() -> String:
	return PRIVACY_URL_FR if str(SaveData.setting("lang")) == "fr" else PRIVACY_URL


## Call once at launch (after SaveData.load_data) and after consent is given.
static func start() -> void:
	if _ga or not allowed() or not configured() or not Engine.has_singleton("GameAnalytics"):
		return
	var keys: Dictionary = KEYS[OS.get_name()]
	var ga := Engine.get_singleton("GameAnalytics")
	ga.setEnabledInfoLog(OS.is_debug_build())
	ga.setEnabledVerboseLog(false)
	ga.configureAvailableResourceCurrencies(PackedStringArray(CURRENCIES))
	ga.configureAvailableResourceItemTypes(PackedStringArray(ITEM_TYPES))
	ga.configureAvailableCustomDimensions01(PackedStringArray(LANGS))
	ga.configureAutoDetectAppVersion(false)
	ga.configureBuild(str(ProjectSettings.get_setting("application/config/version", "")))
	ga.enableSDKInitEvent(true)
	ga.enableHealthHardwareInfo(true)
	ga.init(String(keys["game"]), String(keys["secret"]))
	_ga = ga
	set_lang(str(SaveData.setting("lang")))


static func _on() -> bool:
	return _ga != null and allowed()


static func set_lang(lang: String) -> void:
	if _on() and lang in LANGS:
		_ga.setCustomDimension01(lang)


# ---------------------------------------------------------------- events
# Progression: kind : wing : level, e.g. "level" : "cairo" : "L042", "daily" : "daily" : "D2026-12-01".

static func level_start(kind: String, wing: String, id: String) -> void:
	if _on():
		_ga.addProgressionEvent("start", kind, wing, id, {})


static func level_won(kind: String, wing: String, id: String, stars: int) -> void:
	if _on():
		_ga.addProgressionEventWithScore("complete", kind, wing, id, stars)


static func level_failed(kind: String, wing: String, id: String) -> void:
	if _on():
		_ga.addProgressionEvent("fail", kind, wing, id, {})


static func coins_in(amount: int, item_type: String, item_id: String) -> void:
	if _on() and amount > 0:
		_ga.addResourceEvent("source", "coins", float(amount), item_type, item_id, {})


static func coins_out(amount: int, item_type: String, item_id: String) -> void:
	if _on() and amount > 0:
		_ga.addResourceEvent("sink", "coins", float(amount), item_type, item_id, {})


## Design event: up to five ":"-separated parts, e.g. "Hint:Rewind" or "Bonus:Skip:orrery".
static func design(event_id: String, value: Variant = null) -> void:
	if not _on():
		return
	if value == null:
		_ga.addDesignEvent(event_id, {})
	else:
		_ga.addDesignEventWithValue(event_id, float(value))
