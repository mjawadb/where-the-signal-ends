class_name BossAnomalyController
extends RefCounted
## Menggerakkan kartu popup (Drift, DVD Bounce, Orbit) serta memicu Glitch Scramble
## pada level Sulit & Ekstrem — terinspirasi Boss Bounce & Boss Glitch di Beat the Ads.

signal glitch_scramble_triggered

var _tracks: Dictionary = {} # BossPopupCard -> Dictionary
var _rng := RandomNumberGenerator.new()
var _glitch_timer: float = 0.0
var _glitch_interval: float = 0.0


func _init() -> void:
	_rng.randomize()


func reset(config: BossLevelConfig) -> void:
	_tracks.clear()
	_glitch_interval = config.glitch_interval
	_glitch_timer = _glitch_interval


func register_card(card: BossPopupCard, start_pos: Vector2, config: BossLevelConfig) -> void:
	var mode := "STATIC"
	var vel := Vector2.ZERO
	var orbit_angle := _rng.randf_range(0.0, TAU)
	var orbit_radius := _rng.randf_range(26.0, 52.0)

	if config.movement_chance > 0.0 and _rng.randf() < config.movement_chance:
		var spd := config.move_speed * _rng.randf_range(0.85, 1.15)
		if config.id == "medium":
			mode = "DRIFT"
			vel = Vector2(spd * (1.0 if _rng.randf() < 0.5 else -1.0), 0.0)
		else:
			var roll := _rng.randf()
			if roll < 0.52:
				mode = "DVD_BOUNCE"
				var ang := _rng.randf_range(0.35, 1.2)
				var sx := 1.0 if _rng.randf() < 0.5 else -1.0
				var sy := 1.0 if _rng.randf() < 0.5 else -1.0
				vel = Vector2(cos(ang) * spd * sx, sin(ang) * spd * sy)
			elif roll < 0.80:
				mode = "DRIFT"
				vel = Vector2(spd * (1.0 if _rng.randf() < 0.5 else -1.0), 0.0)
			else:
				mode = "ORBIT"
				vel = Vector2(spd / maxf(24.0, orbit_radius), 0.0)

	_tracks[card] = {
		"mode": mode,
		"base_pos": start_pos,
		"vel": vel,
		"angle": orbit_angle,
		"radius": orbit_radius,
	}


func unregister_card(card: BossPopupCard) -> void:
	_tracks.erase(card)


func update(delta: float, vp_size: Vector2, focused_card: BossPopupCard) -> void:
	var min_x := 36.0
	var min_y := 96.0
	var max_y_margin := 96.0

	var dead: Array = []
	for card in _tracks.keys():
		if not is_instance_valid(card) or card.is_closing:
			dead.append(card)
			continue

		var info: Dictionary = _tracks[card]
		var mode: String = info["mode"]
		var base_pos: Vector2 = info["base_pos"]
		var vel: Vector2 = info["vel"]
		var card_w := maxf(360.0, card.size.x)
		var card_h := maxf(178.0, card.size.y)
		var max_x := maxf(min_x + 20.0, vp_size.x - card_w - 36.0)
		var max_y := maxf(min_y + 20.0, vp_size.y - card_h - max_y_margin)

		# Kartu yang sedang diketik sedikit melambat agar adil & tetap menantang
		var speed_scale := 0.45 if card == focused_card else 1.0

		if mode == "DRIFT" or mode == "DVD_BOUNCE":
			base_pos += vel * delta * speed_scale
			if base_pos.x <= min_x:
				base_pos.x = min_x
				vel.x = absf(vel.x)
			elif base_pos.x >= max_x:
				base_pos.x = max_x
				vel.x = -absf(vel.x)
			if base_pos.y <= min_y:
				base_pos.y = min_y
				vel.y = absf(vel.y)
			elif base_pos.y >= max_y:
				base_pos.y = max_y
				vel.y = -absf(vel.y)
			info["base_pos"] = base_pos
			info["vel"] = vel
			card.position = base_pos + card.get_shake_offset()
		elif mode == "ORBIT":
			var ang: float = float(info["angle"]) + vel.x * delta * speed_scale
			var rad: float = float(info["radius"])
			info["angle"] = ang
			var orbit_pos := Vector2(
				clampf(base_pos.x + cos(ang) * rad, min_x, max_x),
				clampf(base_pos.y + sin(ang) * rad * 0.65, min_y, max_y)
			)
			card.position = orbit_pos + card.get_shake_offset()
		else:
			card.position = base_pos + card.get_shake_offset()

	for d in dead:
		_tracks.erase(d)

	# Anomali Glitch Scramble untuk level Sulit & Ekstrem
	if _glitch_interval > 0.0:
		_glitch_timer -= delta
		if _glitch_timer <= 0.0:
			_glitch_timer = _glitch_interval
			_scramble_unfocused(vp_size, focused_card)


func _scramble_unfocused(vp_size: Vector2, focused_card: BossPopupCard) -> void:
	var moved := false
	for card in _tracks.keys():
		if not is_instance_valid(card) or card.is_closing or card == focused_card:
			continue
		var card_w := maxf(360.0, card.size.x)
		var card_h := maxf(178.0, card.size.y)
		var max_x := maxf(80.0, vp_size.x - card_w - 40.0)
		var max_y := maxf(120.0, vp_size.y - card_h - 100.0)
		var next_pos := Vector2(_rng.randf_range(40.0, max_x), _rng.randf_range(98.0, max_y))
		_tracks[card]["base_pos"] = next_pos
		card.position = next_pos
		moved = true
	if moved:
		glitch_scramble_triggered.emit()
