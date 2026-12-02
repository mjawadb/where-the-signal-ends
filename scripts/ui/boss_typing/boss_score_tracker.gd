class_name BossScoreTracker
extends RefCounted
## Pelacak skor, streak combo multiplier (x1..x5), bonus kartu urgent (2x),
## penalti salah ketik / kartu kedaluwarsa, serta penentu stres akhir.

var score: int = 0
var min_score: int = 500
var streak: int = 0
var max_streak: int = 0
var cleared_count: int = 0
var mistakes: int = 0
var expired_count: int = 0


func reset(target_score: int) -> void:
	score = 0
	min_score = target_score
	streak = 0
	max_streak = 0
	cleared_count = 0
	mistakes = 0
	expired_count = 0


func get_multiplier() -> int:
	return mini(5, 1 + int(streak / 2))


func register_clear(combo: TypingCombo, lifetime_ratio: float) -> int:
	streak += 1
	max_streak = maxi(max_streak, streak)
	cleared_count += 1

	var key_count := maxi(1, combo.keys.size())
	var base_pts := 75 + key_count * 32
	if combo.mode == "WORD" or combo.mode == "ARROW_SEQ":
		base_pts += 30
	elif combo.mode == "HYBRID" or combo.mode == "ALPHANUM":
		base_pts += 50
	var speed_bonus := 40 if lifetime_ratio >= 0.55 else 0
	var urgent_mult := 2 if combo.is_urgent else 1
	var gained := (base_pts + speed_bonus) * get_multiplier() * urgent_mult
	score += gained
	return gained


func register_mistake(penalty: int = 0) -> int:
	mistakes += 1
	streak = 0
	var lost := mini(score, maxi(0, penalty))
	score -= lost
	return lost


func register_expired(penalty: int = 0, was_urgent: bool = false) -> int:
	expired_count += 1
	streak = 0
	var total_pen := penalty * (2 if was_urgent else 1)
	var lost := mini(score, maxi(0, total_pen))
	score -= lost
	return lost


func is_passed() -> bool:
	return score >= min_score


func get_stress_penalty(config: BossLevelConfig) -> int:
	if is_passed():
		return 0
	return config.stress_penalty
