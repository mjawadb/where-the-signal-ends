class_name BossLevelConfig
extends RefCounted
## Konfigurasi tingkat kesulitan modular yang seimbang & adil (menantang namun bisa dimenangkan!).

var id: String = "easy"
var display_name: String = "MUDAH"
var badge_color: Color = Color(0.24, 0.72, 0.44)

var duration: float = 15.0
var min_score: int = 1350
var stress_penalty: int = 8

var initial_spawn: int = 2
var max_concurrent: int = 2
var spawn_interval_start: float = 2.1
var spawn_interval_min: float = 1.5

var key_len_min: int = 2
var key_len_max: int = 3
var card_lifetime: float = 10.0

var allow_numbers: bool = false
var allow_arrows: bool = true
var allow_hybrid: bool = false
var urgent_chance: float = 0.0

var mistake_score_penalty: int = 0
var expire_score_penalty: int = 0
var movement_chance: float = 0.0
var move_speed: float = 55.0
var glitch_interval: float = 0.0
var overload_ratio: float = 0.28


static func get_preset(level_id: String) -> BossLevelConfig:
	var cfg := BossLevelConfig.new()
	match level_id.to_lower():
		"easy", "mudah":
			cfg.id = "easy"
			cfg.display_name = "MUDAH"
			cfg.badge_color = Color(0.24, 0.72, 0.44)
			cfg.duration = 15.0
			cfg.min_score = 1350
			cfg.stress_penalty = 10
			cfg.initial_spawn = 2
			cfg.max_concurrent = 3
			cfg.spawn_interval_start = 1.85
			cfg.spawn_interval_min = 1.25
			cfg.key_len_min = 2
			cfg.key_len_max = 3
			cfg.card_lifetime = 10.5
			cfg.allow_numbers = false
			cfg.allow_arrows = true
			cfg.allow_hybrid = false
			cfg.urgent_chance = 0.0
			cfg.mistake_score_penalty = 0
			cfg.expire_score_penalty = 0
			cfg.movement_chance = 0.0
			cfg.move_speed = 50.0
			cfg.glitch_interval = 0.0

		"medium", "sedang":
			cfg.id = "medium"
			cfg.display_name = "SEDANG"
			cfg.badge_color = Color(0.92, 0.62, 0.14)
			cfg.duration = 17.0
			cfg.min_score = 2200
			cfg.stress_penalty = 14
			cfg.initial_spawn = 2
			cfg.max_concurrent = 3
			cfg.spawn_interval_start = 1.65
			cfg.spawn_interval_min = 1.10
			cfg.key_len_min = 3
			cfg.key_len_max = 4
			cfg.card_lifetime = 9.2
			cfg.allow_numbers = false
			cfg.allow_arrows = true
			cfg.allow_hybrid = false
			cfg.urgent_chance = 0.16
			cfg.mistake_score_penalty = 10
			cfg.expire_score_penalty = 20
			cfg.movement_chance = 0.28
			cfg.move_speed = 65.0
			cfg.glitch_interval = 0.0

		"hard", "sulit":
			cfg.id = "hard"
			cfg.display_name = "SULIT"
			cfg.badge_color = Color(0.88, 0.24, 0.20)
			cfg.duration = 19.0
			cfg.min_score = 3200
			cfg.stress_penalty = 18
			cfg.initial_spawn = 2
			cfg.max_concurrent = 4
			cfg.spawn_interval_start = 1.45
			cfg.spawn_interval_min = 0.95
			cfg.key_len_min = 3
			cfg.key_len_max = 5
			cfg.card_lifetime = 8.4
			cfg.allow_numbers = false
			cfg.allow_arrows = true
			cfg.allow_hybrid = false
			cfg.urgent_chance = 0.24
			cfg.mistake_score_penalty = 20
			cfg.expire_score_penalty = 35
			cfg.movement_chance = 0.45
			cfg.move_speed = 88.0
			cfg.glitch_interval = 7.5

		"extreme", "ekstrem":
			cfg.id = "extreme"
			cfg.display_name = "PANIK BOS"
			cfg.badge_color = Color(0.66, 0.14, 0.84)
			cfg.duration = 21.0
			cfg.min_score = 4400
			cfg.stress_penalty = 22
			cfg.initial_spawn = 3
			cfg.max_concurrent = 4
			cfg.spawn_interval_start = 1.30
			cfg.spawn_interval_min = 0.85
			cfg.key_len_min = 4
			cfg.key_len_max = 6
			cfg.card_lifetime = 7.8
			cfg.allow_numbers = false
			cfg.allow_arrows = true
			cfg.allow_hybrid = false
			cfg.urgent_chance = 0.30
			cfg.mistake_score_penalty = 30
			cfg.expire_score_penalty = 50
			cfg.movement_chance = 0.58
			cfg.move_speed = 115.0
			cfg.glitch_interval = 6.5

		_:
			return get_preset("medium")

	return cfg


static func pick_for_context(day: int, signal_strength: String, requested_count: int = 0) -> BossLevelConfig:
	if signal_strength == "2 Bar" or signal_strength == "1 Bar":
		return get_preset("easy")
	if day <= 2:
		return get_preset("easy" if requested_count <= 2 else "medium")
	if day == 3:
		return get_preset("medium")
	if day == 4:
		return get_preset("medium" if randf() < 0.45 else "hard")
	return get_preset("hard")
