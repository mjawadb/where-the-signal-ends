extends Node
## Global AudioManager Autoload — Where the Signal Ends
## Langkah kaki menggunakan rekaman foley asli Kenney RPG Audio (CC0 Public Domain).

const FOOTSTEP_PATHS: Array[String] = [
	"res://assets/audio/sfx/sfx_footstep_0.ogg",
	"res://assets/audio/sfx/sfx_footstep_1.ogg",
	"res://assets/audio/sfx/sfx_footstep_2.ogg",
	"res://assets/audio/sfx/sfx_footstep_3.ogg",
	"res://assets/audio/sfx/sfx_footstep_4.ogg",
	"res://assets/audio/sfx/sfx_footstep_5.ogg"
]

const SFX_PATHS: Dictionary = {
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	"interact": "res://assets/audio/sfx/sfx_interact.wav",
	"pickup": "res://assets/audio/sfx/sfx_pickup.wav",
	"dialogue": "res://assets/audio/sfx/sfx_dialogue_blip.wav",
	"boss_notif": "res://assets/audio/sfx/sfx_boss_notif.wav",
	"popup_close": "res://assets/audio/sfx/sfx_popup_close.wav",
	"dizzy": "res://assets/audio/sfx/sfx_dizzy.wav",
	"sleep": "res://assets/audio/sfx/sfx_sleep_jingle.wav"
}

const BGM_ROOM_PATH := "res://assets/audio/bgm/bgm_room_night.wav"
const BGM_VILLAGE_PATH := "res://assets/audio/bgm/bgm_village_nature.wav"

var _footsteps: Array[AudioStream] = []
var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _next_sfx_idx: int = 0
var _last_step_idx: int = -1
var _rng := RandomNumberGenerator.new()
var _bgm_base_db: float = -12.0


func _ready() -> void:
	_rng.randomize()

	for path in FOOTSTEP_PATHS:
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st != null:
				_footsteps.append(st)

	for key in SFX_PATHS:
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = _bgm_base_db
	add_child(_bgm_player)


func _play_stream(stream: AudioStream, volume_db: float, pitch_jitter: float) -> void:
	if stream == null:
		return
	var player := _sfx_players[_next_sfx_idx]
	_next_sfx_idx = (_next_sfx_idx + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func play_sfx(key: String, volume_db: float = -4.0, pitch_jitter: float = 0.04) -> void:
	if not _streams.has(key):
		return
	_play_stream(_streams[key], volume_db, pitch_jitter)


func play_footstep() -> void:
	if _footsteps.is_empty():
		return
	var idx := _rng.randi_range(0, _footsteps.size() - 1)
	if _footsteps.size() > 1 and idx == _last_step_idx:
		idx = (idx + 1) % _footsteps.size()
	_last_step_idx = idx
	_play_stream(_footsteps[idx], -20.0, 0.06)


func play_bgm_room() -> void:
	_bgm_base_db = -12.0
	_play_looping_bgm(BGM_ROOM_PATH)


func play_bgm_village() -> void:
	_bgm_base_db = -13.0
	_play_looping_bgm(BGM_VILLAGE_PATH)


func _play_looping_bgm(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	if _bgm_player.stream == stream and _bgm_player.playing:
		return
	_bgm_player.stream = stream
	_bgm_player.volume_db = _bgm_base_db
	_bgm_player.play()


func duck_bgm(ducked: bool) -> void:
	if not is_instance_valid(_bgm_player):
		return
	var target_db := -24.0 if ducked else _bgm_base_db
	var tw := create_tween()
	tw.tween_property(_bgm_player, "volume_db", target_db, 0.35)
