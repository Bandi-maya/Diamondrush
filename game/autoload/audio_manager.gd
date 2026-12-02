extends Node
## Music, SFX and ambience playback on dedicated buses (Music / SFX / Ambient)
## under Master, each with its own volume setting.
## All audio is bundled (res://assets/audio). Pauses with the app.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_SIZE := 10
const AMBIENT_DIR := "res://assets/audio/ambient/"

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_track := ""
var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last_play: Dictionary = {}
var _ambient: AudioStreamPlayer
var _current_ambient := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("Ambient")
	_ambient = _make_player("Ambient")
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active_music = _music_a
	for i in POOL_SIZE:
		_pool.append(_make_player("SFX"))
	GameState.settings_changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


static func _lin_to_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)


func apply_volumes() -> void:
	var master: float = GameState.setting("master_volume")
	var mv: float = GameState.setting("music_volume")
	var sv: float = GameState.setting("sfx_volume")
	var av: float = GameState.setting("ambient_volume")
	AudioServer.set_bus_volume_db(0, _lin_to_db(master))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), _lin_to_db(av))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Ambient"), av <= 0.001)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _lin_to_db(mv))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _lin_to_db(sv))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), mv <= 0.001)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), sv <= 0.001)


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	_cache[path] = s
	return s


## Plays a one-shot effect. `pitch_var` adds slight random pitch for variety.
func sfx(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sfx_name, -1000)) < 40:
		return  # avoid stacking identical sounds in the same frame burst
	_last_play[sfx_name] = now
	var s := _load(SFX_DIR + sfx_name + ".ogg")
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for cand in _pool:
		if not cand.playing:
			p = cand
			break
	if p == null:
		p = _pool[0]
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func play_music(track: String, fade: float = 0.8) -> void:
	if track == _current_track and _active_music.playing:
		return
	_current_track = track
	var s := _load(MUSIC_DIR + track + ".ogg")
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	var old := _active_music
	var nw := _music_b if old == _music_a else _music_a
	nw.stream = s
	nw.volume_db = -40.0
	nw.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nw, "volume_db", 0.0, fade)
	if old.playing:
		tw.tween_property(old, "volume_db", -40.0, fade)
		tw.chain().tween_callback(old.stop)
	_active_music = nw


## Looping world ambience (wind, drips, crackle...). "" stops it.
func play_ambient(track: String, fade: float = 1.0) -> void:
	if track == _current_ambient and _ambient.playing:
		return
	_current_ambient = track
	if track == "":
		var tw0 := create_tween()
		tw0.tween_property(_ambient, "volume_db", -40.0, fade)
		tw0.tween_callback(_ambient.stop)
		return
	var s := _load(AMBIENT_DIR + track + ".ogg")
	if s == null:
		_ambient.stop()
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_ambient.stream = s
	_ambient.volume_db = -40.0
	_ambient.play()
	create_tween().tween_property(_ambient, "volume_db", -6.0, fade)


func current_music() -> String:
	return _current_track


func stop_music(fade: float = 0.5) -> void:
	_current_track = ""
	var p := _active_music
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -40.0, fade)
	tw.tween_callback(p.stop)


func _notification(what: int) -> void:
	# Silence everything while the app is in the background (calls, home button, lock screen).
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, float(GameState.setting("master_volume")) <= 0.001)
