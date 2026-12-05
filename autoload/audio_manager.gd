extends Node
## Global AudioManager Autoload — Where the Signal Ends
## Mendukung SFX ekspresif, dual-deck crossfade BGM (3 tingkat stres dunia + musik panik bos + kamar),
## serta looping ambient api unggun/bakaran.

const FOOTSTEP_PATHS: Array[String] = [
	"res://assets/audio/sfx/sfx_footstep_0.ogg",
	"res://assets/audio/sfx/sfx_footstep_1.ogg",
	"res://assets/audio/sfx/sfx_footstep_2.ogg",
	"res://assets/audio/sfx/sfx_footstep_3.ogg",
	"res://assets/audio/sfx/sfx_footstep_4.ogg",
	"res://assets/audio/sfx/sfx_footstep_5.ogg"
]

const GRASS_FOOTSTEP_PATHS: Array[String] = [
	"res://assets/audio/sfx/sfx_footstep_grass_0.ogg",
	"res://assets/audio/sfx/sfx_footstep_grass_1.ogg",
	"res://assets/audio/sfx/sfx_footstep_grass_2.ogg",
	"res://assets/audio/sfx/sfx_footstep_grass_3.ogg",
	"res://assets/audio/sfx/sfx_footstep_grass_4.ogg",
	"res://assets/audio/sfx/sfx_footstep_grass_5.ogg",
]

const SURFACE_FOOTSTEP_PATHS: Dictionary = {
	"grass": GRASS_FOOTSTEP_PATHS,
	"dirt": GRASS_FOOTSTEP_PATHS,
	"hard": FOOTSTEP_PATHS,
	"wood": FOOTSTEP_PATHS,
	"stone": FOOTSTEP_PATHS,
}

const SFX_PATHS: Dictionary = {
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	"interact": "res://assets/audio/sfx/sfx_interact.wav",
	"pickup": "res://assets/audio/sfx/sfx_pickup.wav",
	"dialogue": "res://assets/audio/sfx/sfx_dialogue_blip.wav",
	"boss_notif": "res://assets/audio/sfx/sfx_boss_notif.wav",
	"popup_close": "res://assets/audio/sfx/sfx_popup_close.wav",
	"dizzy": "res://assets/audio/sfx/sfx_dizzy.wav",
	"sleep": "res://assets/audio/sfx/sfx_sleep_jingle.wav",
	"boss_card_clear": "res://assets/audio/sfx/sfx_boss_card_clear.wav",
	"boss_win": "res://assets/audio/sfx/sfx_boss_win.wav",
	"boss_lose": "res://assets/audio/sfx/sfx_boss_lose.wav",
	"fish_catch": "res://assets/audio/sfx/sfx_fish_catch.wav",
	"whack_hit": "res://assets/audio/sfx/sfx_whack_hit.wav",
	"whack_crit": "res://assets/audio/sfx/sfx_whack_crit.wav",
	"whack_armor": "res://assets/audio/sfx/sfx_whack_armor.wav",
	"whack_wrong": "res://assets/audio/sfx/sfx_whack_wrong.wav",
	"fire_fan": "res://assets/audio/sfx/sfx_fire_fan.wav",
	"fire_crackle": "res://assets/audio/sfx/sfx_fire_crackle.wav",
	"fire_sizzle_done": "res://assets/audio/sfx/sfx_fire_sizzle_done.wav",
	"voice_low": "res://assets/audio/sfx/sfx_voice_low.wav",
	"voice_mid": "res://assets/audio/sfx/sfx_voice_mid.wav",
	"voice_warm": "res://assets/audio/sfx/sfx_voice_warm.wav",
	"voice_kid": "res://assets/audio/sfx/sfx_voice_kid.wav",
	"voice_cat": "res://assets/audio/sfx/sfx_voice_cat.wav",
	"breath_inhale": "res://assets/audio/sfx/sfx_breath_inhale.wav",
	"breath_hold": "res://assets/audio/sfx/sfx_breath_hold.wav",
	"breath_exhale": "res://assets/audio/sfx/sfx_breath_exhale.wav",
	"angel_choir": "res://assets/audio/sfx/sfx_angel_choir.wav",
	"stone_rise": "res://assets/audio/sfx/sfx_stone_rise.wav",
}

const BGM_ROOM_PATH := "res://assets/audio/bgm/bgm_room_night.wav"
const BGM_VILLAGE_PATH := "res://assets/audio/bgm/bgm_village_nature.wav"
const BGM_STRESS_HIGH := "res://assets/audio/bgm/bgm_world_stress_high.mp3"
const BGM_STRESS_MID := "res://assets/audio/bgm/bgm_world_stress_mid.mp3"
const BGM_STRESS_LOW := "res://assets/audio/bgm/bgm_world_stress_low.mp3"
const BGM_WORLD_NIGHT := "res://assets/audio/bgm/bgm_world_night.wav"
const BGM_BOSS_BATTLE := "res://assets/audio/bgm/bgm_boss_battle.wav"
const BGM_THIEF_CHASE := "res://assets/audio/bgm/bgm_thief_chase.wav"

var _footsteps: Array[AudioStream] = []
var _surface_footsteps: Dictionary = {}
var _last_step_by_surface: Dictionary = {}
var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _fire_loop_player: AudioStreamPlayer
var _breath_player: AudioStreamPlayer
var _crossfade_tween: Tween

var _next_sfx_idx: int = 0
var _last_step_idx: int = -1
var _rng := RandomNumberGenerator.new()
var _bgm_base_db: float = -12.0
var _current_bgm_path: String = ""
var _world_mode: bool = false
var _boss_bgm_active: bool = false
var _thief_bgm_active: bool = false
var _pre_boss_path: String = ""
var _cheerful_override: bool = false
var _world_phase: String = "PAGI"

var _bgm_vol_mult: float = 1.0
var _sfx_vol_mult: float = 1.0

func _ready() -> void:
	_rng.randomize()

	for path in FOOTSTEP_PATHS:
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st != null:
				_footsteps.append(st)

	for surf_key in SURFACE_FOOTSTEP_PATHS:
		var pool: Array[AudioStream] = []
		var paths: Array = SURFACE_FOOTSTEP_PATHS[surf_key]
		for p in paths:
			var spath := str(p)
			if ResourceLoader.exists(spath):
				var st := load(spath) as AudioStream
				if st != null:
					pool.append(st)
		_surface_footsteps[str(surf_key)] = pool

	for key in SFX_PATHS:
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.bus = "Master"
	_bgm_a.volume_db = _bgm_base_db
	_bgm_a.finished.connect(func():
		if _active_bgm == _bgm_a and _bgm_a.stream != null:
			_bgm_a.play()
	)
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.bus = "Master"
	_bgm_b.volume_db = -42.0
	_bgm_b.finished.connect(func():
		if _active_bgm == _bgm_b and _bgm_b.stream != null:
			_bgm_b.play()
	)
	add_child(_bgm_b)
	_active_bgm = _bgm_a

	_fire_loop_player = AudioStreamPlayer.new()
	_fire_loop_player.bus = "Master"
	_fire_loop_player.volume_db = -14.0
	_fire_loop_player.finished.connect(func():
		if _fire_loop_player.stream != null and _fire_loop_player.volume_db > -40.0:
			_fire_loop_player.play()
	)
	add_child(_fire_loop_player)

	_breath_player = AudioStreamPlayer.new()
	_breath_player.bus = "Master"
	_breath_player.volume_db = -4.0
	add_child(_breath_player)


func _play_stream(stream: AudioStream, volume_db: float, pitch_jitter: float) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_next_sfx_idx]
	_next_sfx_idx = (_next_sfx_idx + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func play_sfx(key: String, volume_db: float = -4.0, pitch_jitter: float = 0.04) -> void:
	if not _streams.has(key):
		var path: String = str(SFX_PATHS.get(key, ""))
		if path != "" and ResourceLoader.exists(path):
			_streams[key] = load(path)
		else:
			return
	_play_stream(_streams[key], volume_db, pitch_jitter)


func play_footstep(surface: String = "grass") -> void:
	var key := surface if _surface_footsteps.has(surface) else "grass"
	var pool: Array = _surface_footsteps.get(key, _footsteps)
	if pool.is_empty():
		pool = _footsteps
	if pool.is_empty():
		return
	var prev := int(_last_step_by_surface.get(key, -1))
	var idx := _rng.randi_range(0, pool.size() - 1)
	if pool.size() > 1 and idx == prev:
		idx = (idx + 1) % pool.size()
	_last_step_by_surface[key] = idx
	var vol := -18.0 if (key == "grass" or key == "dirt") else -19.5
	_play_stream(pool[idx] as AudioStream, vol, 0.06)


func play_bgm_room() -> void:
	_world_mode = false
	_boss_bgm_active = false
	_cheerful_override = false
	_bgm_base_db = -12.0
	_crossfade_to_bgm(BGM_ROOM_PATH, 0.7)


func play_bgm_village() -> void:
	_world_mode = true
	_boss_bgm_active = false
	_bgm_base_db = -11.5
	set_world_stress_bgm(GameManager.stress, _cheerful_override)


func set_cheerful_world_override(enabled: bool) -> void:
	_cheerful_override = enabled
	if _world_mode and not _boss_bgm_active:
		set_world_stress_bgm(GameManager.stress, _cheerful_override)


func set_world_phase_bgm(phase: String) -> void:
	_world_phase = phase.to_upper()
	if _world_mode and not _boss_bgm_active and not _thief_bgm_active:
		set_world_stress_bgm(GameManager.stress, _cheerful_override)


func set_world_stress_bgm(stress_val: int, cheerful_override: bool = false) -> void:
	_world_mode = true
	if cheerful_override:
		_cheerful_override = true
	if _boss_bgm_active or _thief_bgm_active:
		_pre_boss_path = _pick_world_track(stress_val, _cheerful_override)
		return
	var target := _pick_world_track(stress_val, _cheerful_override)
	_bgm_base_db = -13.0 if _world_phase == "MALAM" else -11.5
	_crossfade_to_bgm(target, 1.25)


func _pick_world_track(stress_val: int, cheerful: bool) -> String:
	if _world_phase == "MALAM" and ResourceLoader.exists(BGM_WORLD_NIGHT):
		return BGM_WORLD_NIGHT
	if cheerful or stress_val <= 37:
		return BGM_STRESS_LOW if ResourceLoader.exists(BGM_STRESS_LOW) else BGM_VILLAGE_PATH
	if stress_val < 72:
		return BGM_STRESS_MID if ResourceLoader.exists(BGM_STRESS_MID) else BGM_VILLAGE_PATH
	return BGM_STRESS_HIGH if ResourceLoader.exists(BGM_STRESS_HIGH) else BGM_VILLAGE_PATH


func start_boss_bgm() -> void:
	if _boss_bgm_active:
		return
	_boss_bgm_active = true
	_pre_boss_path = _current_bgm_path
	_bgm_base_db = -10.5
	_crossfade_to_bgm(BGM_BOSS_BATTLE, 0.35)


func stop_boss_bgm() -> void:
	if not _boss_bgm_active:
		return
	_boss_bgm_active = false
	_bgm_base_db = -11.5 if _world_mode else -12.0
	if _world_mode:
		var target := _pick_world_track(GameManager.stress, _cheerful_override)
		_crossfade_to_bgm(target, 0.95)
	elif _pre_boss_path != "":
		_crossfade_to_bgm(_pre_boss_path, 0.85)


func start_thief_bgm() -> void:
	if _thief_bgm_active:
		return
	_thief_bgm_active = true
	_pre_boss_path = _current_bgm_path
	_bgm_base_db = -10.0
	_crossfade_to_bgm(BGM_THIEF_CHASE, 0.35)


func stop_thief_bgm() -> void:
	if not _thief_bgm_active:
		return
	_thief_bgm_active = false
	_bgm_base_db = -13.0 if _world_phase == "MALAM" else -11.5
	if _world_mode:
		var target := _pick_world_track(GameManager.stress, _cheerful_override)
		_crossfade_to_bgm(target, 1.0)
	elif _pre_boss_path != "":
		_crossfade_to_bgm(_pre_boss_path, 0.85)


func start_fire_loop(volume_db: float = -12.0) -> void:
	if not _streams.has("fire_crackle"):
		if ResourceLoader.exists(SFX_PATHS["fire_crackle"]):
			_streams["fire_crackle"] = load(SFX_PATHS["fire_crackle"])
		else:
			return
	var st := _streams["fire_crackle"] as AudioStream
	if st is AudioStreamWAV:
		var wav := st as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_fire_loop_player.stream = st
	_fire_loop_player.volume_db = -36.0
	if not _fire_loop_player.playing:
		_fire_loop_player.play()
	var tw := create_tween()
	tw.tween_property(_fire_loop_player, "volume_db", volume_db, 0.5)


func stop_fire_loop() -> void:
	if not is_instance_valid(_fire_loop_player) or not _fire_loop_player.playing:
		return
	var tw := create_tween()
	tw.tween_property(_fire_loop_player, "volume_db", -42.0, 0.45)
	tw.tween_callback(_fire_loop_player.stop)


func play_breath_sfx(key: String, volume_db: float = -3.0) -> void:
	if not is_instance_valid(_breath_player):
		return
	if not _streams.has(key):
		var path: String = str(SFX_PATHS.get(key, ""))
		if path != "" and ResourceLoader.exists(path):
			_streams[key] = load(path)
		else:
			return
	_breath_player.stop()
	_breath_player.stream = _streams[key]
	_breath_player.volume_db = volume_db
	_breath_player.pitch_scale = 1.0
	_breath_player.play()


func stop_breath_sfx() -> void:
	if is_instance_valid(_breath_player) and _breath_player.playing:
		_breath_player.stop()


func _crossfade_to_bgm(path: String, duration: float = 0.9) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	if path == _current_bgm_path and is_instance_valid(_active_bgm) and _active_bgm.playing:
		return

	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)

	_current_bgm_path = path
	var outgoing: AudioStreamPlayer = _active_bgm
	var incoming: AudioStreamPlayer = _bgm_b if _active_bgm == _bgm_a else _bgm_a
	_active_bgm = incoming

	incoming.stream = stream
	incoming.volume_db = -42.0
	incoming.play()

	if _crossfade_tween != null and is_instance_valid(_crossfade_tween):
		_crossfade_tween.kill()

	_crossfade_tween = create_tween().set_parallel(true)
	_crossfade_tween.tween_property(incoming, "volume_db", _bgm_base_db, duration)
	if outgoing.playing:
		_crossfade_tween.tween_property(outgoing, "volume_db", -44.0, duration)
		_crossfade_tween.chain().tween_callback(outgoing.stop)


func duck_bgm(ducked: bool) -> void:
	if not is_instance_valid(_active_bgm):
		return
	var target_db := -24.0 if ducked else _bgm_base_db
	var tw := create_tween()
	tw.tween_property(_active_bgm, "volume_db", target_db, 0.35)


func set_bgm_volume(linear_val: float) -> void:
	_bgm_vol_mult = clampf(linear_val, 0.0, 1.0)
	if is_instance_valid(_active_bgm) and _active_bgm.playing:
		_active_bgm.volume_db = _calc_bgm_db(_bgm_base_db)


func get_bgm_volume() -> float:
	return _bgm_vol_mult


func set_sfx_volume(linear_val: float) -> void:
	_sfx_vol_mult = clampf(linear_val, 0.0, 1.0)
	if is_instance_valid(_fire_loop_player) and _fire_loop_player.playing:
		_fire_loop_player.volume_db = _calc_sfx_db(-12.0)


func get_sfx_volume() -> float:
	return _sfx_vol_mult


func _calc_bgm_db(base_db: float) -> float:
	if _bgm_vol_mult <= 0.001:
		return -80.0
	return base_db + linear_to_db(_bgm_vol_mult)


func _calc_sfx_db(base_db: float) -> float:
	if _sfx_vol_mult <= 0.001:
		return -80.0
	return base_db + linear_to_db(_sfx_vol_mult)
