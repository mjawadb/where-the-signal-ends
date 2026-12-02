class_name TimingZoneModel
extends RefCounted
## Model fisika & penilaian minigame timing 4-zona:
## MERAH (Gagal / -progres & -nyawa), KUNING (Lumayan), HIJAU (Bagus), EMAS (Sempurna!).
## Dilengkapi pergeseran zona dinamis (drifting), lonjakan kecepatan mendadak, dan decay halus.

var progress: float = 0.0 # 0.0 .. 100.0
var lives: int = 3
var max_lives: int = 3
var streak: int = 0
var difficulty: int = 3

var cursor_pos: float = 0.08
var cursor_dir: float = 1.0
var cursor_speed: float = 1.35

var zone_center: float = 0.50
var zone_drift_dir: float = 1.0
var zone_drift_speed: float = 0.0

var gold_half: float = 0.028
var green_half: float = 0.095
var yellow_half: float = 0.195

var burst_timer: float = 0.0
var burst_cooldown: float = 2.8
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func reset(rounds_needed: int) -> void:
	difficulty = clampi(rounds_needed, 1, 5)
	progress = 0.0
	max_lives = 3
	lives = max_lives
	streak = 0
	cursor_pos = 0.06
	cursor_dir = 1.0
	burst_timer = 0.0
	burst_cooldown = _rng.randf_range(2.4, 3.8)
	_recompute_zone(true)


func tick(delta: float) -> bool:
	var burst_just_started := false

	# Lonjakan kecepatan sesekali (seperti ikan memberontak) saat progres >= 25%
	if progress >= 25.0 and difficulty >= 2:
		if burst_timer > 0.0:
			burst_timer = maxf(0.0, burst_timer - delta)
		else:
			burst_cooldown -= delta
			if burst_cooldown <= 0.0:
				burst_timer = 0.75
				burst_cooldown = _rng.randf_range(2.6, 4.2)
				burst_just_started = true

	var burst_mult := 1.42 if burst_timer > 0.0 else 1.0

	# Gerak kursor
	cursor_pos += cursor_dir * cursor_speed * burst_mult * delta
	if cursor_pos >= 1.0:
		cursor_pos = 1.0
		cursor_dir = -1.0
	elif cursor_pos <= 0.0:
		cursor_pos = 0.0
		cursor_dir = 1.0

	# Zona target ikut bergeser pelan saat progres >= 28% (semakin tinggi makin lincah!)
	if zone_drift_speed > 0.001:
		var min_c := yellow_half + 0.05
		var max_c := 1.0 - yellow_half - 0.05
		zone_center += zone_drift_dir * zone_drift_speed * (1.25 if burst_timer > 0.0 else 1.0) * delta
		if zone_center <= min_c:
			zone_center = min_c
			zone_drift_dir = 1.0
		elif zone_center >= max_c:
			zone_center = max_c
			zone_drift_dir = -1.0

	# Decay halus bila pemain ragu terlalu lama di atas 45%
	if progress > 45.0:
		progress = maxf(45.0, progress - (2.8 + float(difficulty) * 0.6) * delta)

	return burst_just_started


func evaluate_hit() -> Dictionary:
	var dist := absf(cursor_pos - zone_center)
	var grade := "MISS"
	var delta_prog := 0.0
	var lost_life := false
	var reset_round := false

	if dist <= gold_half:
		grade = "PERFECT"
		streak += 1
		delta_prog = 38.0 + minf(12.0, float(streak - 1) * 4.0)
	elif dist <= green_half:
		grade = "GOOD"
		streak += 1
		delta_prog = 27.0 + minf(9.0, float(streak - 1) * 3.0)
	elif dist <= yellow_half:
		grade = "OKAY"
		streak = 0
		delta_prog = 12.0
	else:
		grade = "MISS"
		streak = 0
		delta_prog = -22.0
		lives -= 1
		lost_life = true
		if lives <= 0:
			reset_round = true
			progress = 0.0
			lives = max_lives

	if not reset_round:
		progress = clampf(progress + delta_prog, 0.0, 100.0)

	var completed := progress >= 100.0
	if not completed:
		if grade == "PERFECT" or grade == "GOOD":
			cursor_dir *= -1.0
		_recompute_zone(reset_round)

	return {
		"grade": grade,
		"delta": delta_prog,
		"completed": completed,
		"lost_life": lost_life,
		"reset_round": reset_round,
	}


func _recompute_zone(center_start: bool) -> void:
	var t := clampf(progress / 100.0, 0.0, 1.0)
	var diff_f := float(difficulty - 1) * 0.14

	# Zona semakin ramping seiring progres naik!
	gold_half = maxf(0.018, 0.032 - t * 0.010 - diff_f * 0.008)
	green_half = maxf(0.056, 0.105 - t * 0.038 - diff_f * 0.022)
	yellow_half = maxf(0.115, 0.205 - t * 0.062 - diff_f * 0.035)

	cursor_speed = clampf(1.28 + t * 0.92 + diff_f * 0.45, 1.25, 2.55)
	zone_drift_speed = 0.0 if progress < 24.0 else (0.14 + t * 0.24 + diff_f * 0.08)

	var min_c := yellow_half + 0.06
	var max_c := 1.0 - yellow_half - 0.06
	if center_start:
		zone_center = 0.50
	else:
		zone_center = _rng.randf_range(min_c, max_c)
	zone_drift_dir = 1.0 if _rng.randf() < 0.5 else -1.0
