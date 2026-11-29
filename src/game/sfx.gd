class_name Sfx
extends Node
## Sounds (1.0's FluidR3 bells and machined clicks, MIT) and haptics. One player per voice.

static var me: Sfx
var _players: Array[AudioStreamPlayer] = []
var _cache := {}
var _music: AudioStreamPlayer
var _last_tick := 0


func _ready() -> void:
	me = self
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -14.0
	add_child(_music)


static func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	if not me or not SaveData.setting("sound"):
		return
	var s: AudioStream = me._cache.get(name)
	if not s:
		var path := "res://assets/sfx/%s.wav" % name
		if not ResourceLoader.exists(path):
			return
		s = load(path)
		me._cache[name] = s
	for p in me._players:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return


## Short buzz: kind = tick (ring notch), click (heavy catch), unlock, win, deny.
static func buzz(kind: String) -> void:
	if not SaveData.setting("haptics"):
		return
	var now := Time.get_ticks_msec()
	match kind:
		"tick":
			if me and now - me._last_tick < 45:
				return
			if me:
				me._last_tick = now
			Input.vibrate_handheld(8, 0.25)
		"click":
			Input.vibrate_handheld(28, 0.9)
		"unlock":
			Input.vibrate_handheld(35, 0.7)
		"win":
			Input.vibrate_handheld(60, 0.8)
		"deny":
			Input.vibrate_handheld(20, 0.5)


static func music(on: bool) -> void:
	if not me:
		return
	var path: String = Wings.get_data(str(SaveData.d.get("wing", "montreal")))["music"]
	if not ResourceLoader.exists(path):
		path = "res://assets/music/montreal.ogg"
	if on and SaveData.setting("music") and ResourceLoader.exists(path):
		if me._music.playing and me._music.stream and me._music.stream.resource_path != path:
			me._music.stop()
		if not me._music.playing:
			var st: AudioStream = load(path)
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
			me._music.stream = st
			me._music.play()
	else:
		me._music.stop()
