extends Node
## 背景音乐（切换时淡入淡出）和音效。音量保存在 user://settings.cfg。

const SETTINGS_PATH := "user://settings.cfg"
const DIR := "res://assets/audio/"
const MUSIC_GAIN := 0.7

var music_volume := 0.6
var sfx_volume := 0.8
var current_music := ""

var _music: AudioStreamPlayer
var _fade: Tween
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = cfg.get_value("audio", "music", music_volume)
		sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)

func play_music(track: String) -> void:
	if track == current_music:
		return
	current_music = track
	if _fade:
		_fade.kill()
	if _music:
		var old := _music
		var out := old.create_tween()
		out.tween_property(old, "volume_linear", 0.0, 0.6)
		out.tween_callback(old.queue_free)
		_music = null
	if track == "":
		return
	var stream: AudioStreamWAV = load(DIR + "music_%s.wav" % track)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_linear = 0.0
	add_child(_music)
	_music.play()
	_fade = _music.create_tween()
	_fade.tween_property(_music, "volume_linear", music_volume * MUSIC_GAIN, 0.8)

func play(sound: String) -> void:
	var p := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	p.stream = load(DIR + sound + ".wav")
	p.volume_linear = sfx_volume
	p.pitch_scale = randf_range(0.94, 1.06) if sound in ["hit", "swing", "card", "block", "fire", "ice", "bow", "arrow_hit", "pierce_hit"] else 1.0
	p.play()

func set_volumes(music: float, effects: float) -> void:
	music_volume = music
	sfx_volume = effects
	if _fade:
		_fade.kill()
	if _music:
		_music.volume_linear = music_volume * MUSIC_GAIN
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(SETTINGS_PATH)
