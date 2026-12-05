extends CanvasLayer
## Orkestrator UI Minigame Spam Bos (Beat the Ads Typing Mechanic).
## Seluruh logika dipecah modular di res://scripts/ui/boss_typing/.

const SPAM_MESSAGES: Array[Dictionary] = [
	{"header": "BOS (PAK HENDRA) • 4G", "title": "REVISI SLIDE SEKARANG!!", "sub": "\"Katanya cuti, laptop kan dibawa??\"", "color": Color(0.95, 0.48, 0.10)},
	{"header": "INCOMING CALL • KANTOR", "title": "MISSED CALL (5) KANTOR!", "sub": "Bos menelpon berkali-kali...", "color": Color(0.88, 0.22, 0.56)},
	{"header": "CALENDAR ALERT • URGENT", "title": "MEETING DADAKAN 5 MENIT LAGI!", "sub": "Semua tim wajib hadir sekarang!", "color": Color(0.86, 0.22, 0.20)},
	{"header": "GRUP KANTOR (99+)", "title": "P! P! HALO?! DIBACA DOANG?!", "sub": "Tolong cek file laporan Q4 dong!", "color": Color(0.90, 0.40, 0.08)},
	{"header": "EMAIL PRIORITAS TINGGI", "title": "FILE LAPORAN DI MANA?!", "sub": "Klien nunggu 10 menit lagi!", "color": Color(0.48, 0.22, 0.74)},
	{"header": "CHAT KERJA • @ALL", "title": "REVISI FINAL_V9_FIX_BANGET!", "sub": "\"Cuma ganti warna tombol dikit kok!\"", "color": Color(0.16, 0.52, 0.74)},
	{"header": "DEADLINE MENDADAK!", "title": "PRESENTASI DIMAJUIN JAM INI!", "sub": "Buka laptop di jalan juga bisa kan?!", "color": Color(0.80, 0.18, 0.34)},
	{"header": "VOICE NOTE BOS (03:42)", "title": "TOLONG CEK SPREADSHEET!!", "sub": "Jangan lupa update KPI sebelum makan!", "color": Color(0.72, 0.40, 0.12)},
]

@onready var root_control: Control = %PopupRoot
@onready var glitch_backdrop: ColorRect = %GlitchBackdrop
@onready var top_alert_bar: PanelContainer = %TopAlertBar
@onready var timer_bar: ProgressBar = %PanicTimerBar
@onready var status_label: Label = %StatusLabel
@onready var popup_container: Control = %PopupContainer

var _typing_engine := BossTypingEngine.new()
var _combo_gen := BossComboGenerator.new()
var _score := BossScoreTracker.new()
var _anomalies := BossAnomalyController.new()
var _config: BossLevelConfig = BossLevelConfig.get_preset("easy")

var _active: bool = false
var _in_recovery: bool = false
var _in_overload: bool = false
var _time_left: float = 14.0
var _spawn_timer: float = 0.0
var _shake_timer: float = 0.0
var _callback: Callable = Callable()
var _rng := RandomNumberGenerator.new()

var _combo_to_card: Dictionary = {} # int (combo.id) -> BossPopupCard
var _diff_badge: Label
var _combo_badge: Label
var _hint_bar: PanelContainer
var _hint_label: Label
var _result_banner: PanelContainer
var _result_title: Label
var _result_sub: Label
var _airplane_button: Button


func _ready() -> void:
	_rng.randomize()
	root_control.visible = false
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	_build_extra_hud()
	_connect_typing_signals()
	GameManager.boss_popup_requested.connect(_start_attack)


func _connect_typing_signals() -> void:
	_typing_engine.combo_locked.connect(_on_combo_locked)
	_typing_engine.combo_updated.connect(_on_combo_updated)
	_typing_engine.combo_completed.connect(_on_combo_completed)
	_typing_engine.combo_failed.connect(_on_combo_failed)
	_anomalies.glitch_scramble_triggered.connect(_on_glitch_scramble)


func _build_extra_hud() -> void:
	var hbox := top_alert_bar.get_node_or_null("HBox") as HBoxContainer
	if hbox != null:
		_diff_badge = Label.new()
		_diff_badge.text = "[MUDAH]"
		_diff_badge.add_theme_font_size_override("font_size", 15)
		_diff_badge.add_theme_color_override("font_color", Color(0.24, 0.72, 0.44))
		hbox.add_child(_diff_badge)
		hbox.move_child(_diff_badge, 0)

		_combo_badge = Label.new()
		_combo_badge.text = "COMBO x1"
		_combo_badge.add_theme_font_size_override("font_size", 15)
		_combo_badge.add_theme_color_override("font_color", Color(0.86, 0.42, 0.08))
		hbox.add_child(_combo_badge)

	# Bottom keyboard instruction bar
	_hint_bar = PanelContainer.new()
	_hint_bar.anchor_left = 0.5
	_hint_bar.anchor_right = 0.5
	_hint_bar.anchor_top = 1.0
	_hint_bar.anchor_bottom = 1.0
	_hint_bar.offset_left = -330.0
	_hint_bar.offset_right = 330.0
	_hint_bar.offset_top = -44.0
	_hint_bar.offset_bottom = -10.0
	var hst := StyleBoxFlat.new()
	hst.bg_color = Color(0.10, 0.12, 0.16, 0.90)
	hst.border_color = Color(0.96, 0.86, 0.42)
	hst.set_border_width_all(2)
	hst.set_corner_radius_all(8)
	hst.set_content_margin_all(6)
	_hint_bar.add_theme_stylebox_override("panel", hst)
	_hint_label = Label.new()
	_hint_label.text = "KETIK KEYBOARD: HURUF (A-Z) ATAU TOMBOL PANAH (↑ ↓ ← →)! Capai Target agar Stres +0!"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 13)
	_hint_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	_hint_bar.add_child(_hint_label)
	root_control.add_child(_hint_bar)

	# Day 5+ Mode Pesawat button
	_airplane_button = Button.new()
	_airplane_button.text = "  AKTIFKAN MODE PESAWAT (Blokir Total! -10 Stres)  "
	_airplane_button.anchor_left = 0.5
	_airplane_button.anchor_right = 0.5
	_airplane_button.anchor_top = 1.0
	_airplane_button.anchor_bottom = 1.0
	_airplane_button.offset_left = -240.0
	_airplane_button.offset_right = 240.0
	_airplane_button.offset_top = -94.0
	_airplane_button.offset_bottom = -50.0
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.20, 0.60, 0.92)
	s.border_color = Color(0.08, 0.08, 0.08)
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	_airplane_button.add_theme_stylebox_override("normal", s)
	var sh := s.duplicate() as StyleBoxFlat
	sh.bg_color = Color(0.28, 0.70, 0.98)
	_airplane_button.add_theme_stylebox_override("hover", sh)
	_airplane_button.add_theme_color_override("font_color", Color.WHITE)
	_airplane_button.add_theme_font_size_override("font_size", 15)
	_airplane_button.visible = false
	_airplane_button.pressed.connect(_on_airplane_pressed)
	root_control.add_child(_airplane_button)

	# Result banner overlay
	_result_banner = PanelContainer.new()
	_result_banner.set_anchors_preset(Control.PRESET_CENTER)
	_result_banner.offset_left = -280.0
	_result_banner.offset_right = 280.0
	_result_banner.offset_top = -78.0
	_result_banner.offset_bottom = 78.0
	_result_banner.visible = false
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.97, 0.96, 0.92, 0.98)
	rst.border_color = Color(0.10, 0.10, 0.12)
	rst.set_border_width_all(5)
	rst.set_corner_radius_all(14)
	rst.set_content_margin_all(20)
	_result_banner.add_theme_stylebox_override("panel", rst)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	_result_banner.add_child(rv)
	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 24)
	rv.add_child(_result_title)
	_result_sub = Label.new()
	_result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_sub.add_theme_font_size_override("font_size", 15)
	_result_sub.add_theme_color_override("font_color", Color(0.20, 0.22, 0.26))
	rv.add_child(_result_sub)
	root_control.add_child(_result_banner)


# ------------------------------------------------------------------------------
# LIFECYCLE
# ------------------------------------------------------------------------------
func _start_attack(popup_count: int, duration: float, callback: Callable, difficulty: String = "") -> void:
	if _active or _in_recovery:
		return

	if difficulty != "":
		_config = BossLevelConfig.get_preset(difficulty)
	else:
		_config = BossLevelConfig.pick_for_context(GameManager.current_day, GameManager.signal_strength, popup_count)

	_active = true
	_in_recovery = false
	_in_overload = false
	_time_left = _config.duration if duration <= 0.0 or difficulty != "" else maxf(_config.duration, duration)
	_callback = callback
	GameManager.is_ui_locked = true

	_clear_cards()
	_typing_engine.clear()
	_score.reset(_config.min_score)
	_anomalies.reset(_config)

	root_control.visible = true
	top_alert_bar.visible = true
	_hint_bar.visible = true
	_hint_label.text = "KETIK KEYBOARD: HURUF (A-Z) ATAU TOMBOL PANAH (↑ ↓ ← →)! Capai Target agar Stres +0!"
	_hint_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	_result_banner.visible = false
	_airplane_button.visible = GameManager.airplane_mode_unlocked or GameManager.current_day >= 5
	popup_container.position = Vector2.ZERO

	_diff_badge.text = "[%s]" % _config.display_name
	_diff_badge.add_theme_color_override("font_color", _config.badge_color)

	timer_bar.max_value = _time_left
	timer_bar.value = _time_left

	_set_shader_params(0.85, 0.012, 0.0, 0.26)
	AudioManager.start_boss_bgm()

	for _i in range(_config.initial_spawn):
		_spawn_card()
	_spawn_timer = _config.spawn_interval_start * 0.7
	_update_hud()
	_trigger_shake(0.45)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			var token := _keycode_to_token(kev.keycode)
			if token != "":
				get_viewport().set_input_as_handled()
				_typing_engine.process_key(token)


func _keycode_to_token(code: int) -> String:
	if code >= KEY_A and code <= KEY_Z:
		return OS.get_keycode_string(code).to_upper()
	if code >= KEY_0 and code <= KEY_9:
		return str(code - KEY_0)
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return str(code - KEY_KP_0)
	match code:
		KEY_UP:
			return "UP"
		KEY_DOWN:
			return "DOWN"
		KEY_LEFT:
			return "LEFT"
		KEY_RIGHT:
			return "RIGHT"
		KEY_SPACE:
			return "SPACE"
	return ""


func _process(delta: float) -> void:
	if not _active:
		return

	_time_left = maxf(0.0, _time_left - delta)
	timer_bar.value = _time_left

	# Update shake layar
	var mat := glitch_backdrop.material as ShaderMaterial
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var intensity := _shake_timer / 0.45
		popup_container.position = Vector2(
			_rng.randf_range(-10.0, 10.0) * intensity,
			_rng.randf_range(-7.0, 7.0) * intensity
		)
		if mat != null:
			mat.set_shader_parameter("shake_strength", 0.014 * intensity + 0.0018)
	else:
		popup_container.position = Vector2.ZERO
		if mat != null:
			mat.set_shader_parameter("shake_strength", 0.0015)

	# Overload Surge di 32% waktu terakhir -> tempo & gerakan makin ekstrem!
	var remain_ratio := _time_left / maxf(1.0, timer_bar.max_value)
	if not _in_overload and remain_ratio <= _config.overload_ratio and _config.id != "easy":
		_in_overload = true
		_hint_label.text = "!! BOS NGAMUK! OVERLOAD SURGE, KECEPATAN & SPAM MENINGKAT !!"
		_hint_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
		_set_shader_params(1.0, 0.014, 0.0, 0.36)
		_trigger_shake(0.45)

	# Tick kartu aktif & gerakan anomali
	var active_combo := _typing_engine.get_active_combo()
	var focused_card: BossPopupCard = _combo_to_card.get(active_combo.id, null) if active_combo != null else null
	for card in _combo_to_card.values():
		if is_instance_valid(card) and not card.is_closing:
			card.tick_card(delta)
	_anomalies.update(delta * (1.35 if _in_overload else 1.0), get_viewport().get_visible_rect().size, focused_card)

	# Spawn berkala dengan percepatan ritme seiring waktu berjalan
	_spawn_timer -= delta * (1.35 if _in_overload else 1.0)
	if _spawn_timer <= 0.0:
		if _combo_to_card.size() < _config.max_concurrent:
			_spawn_card()
		var progress := 1.0 - remain_ratio
		_spawn_timer = lerpf(_config.spawn_interval_start, _config.spawn_interval_min, clampf(progress, 0.0, 1.0))

	if _time_left <= 0.0:
		_finish_round()


# ------------------------------------------------------------------------------
# SPAWNING & TYPING CALLBACKS
# ------------------------------------------------------------------------------
func _spawn_card() -> void:
	var used_first := _typing_engine.get_used_first_keys()
	var combo := _combo_gen.create_combo(_config, used_first)
	var msg: Dictionary = SPAM_MESSAGES[_rng.randi_range(0, SPAM_MESSAGES.size() - 1)]

	var card := BossPopupCard.new()
	card.setup(combo, msg, _config.card_lifetime)
	card.expired.connect(_on_card_expired)

	var pos := _find_spaced_position(Vector2(390, 176))
	card.position = pos
	card.size = Vector2(390, 176)
	card.scale = Vector2(0.25, 0.25)
	card.pivot_offset = Vector2(195, 88)
	popup_container.add_child(card)
	card.call_deferred("set_size", Vector2(390, 176))

	_typing_engine.register_combo(combo)
	_combo_to_card[combo.id] = card
	_anomalies.register_card(card, pos, _config)

	AudioManager.play_sfx("boss_notif", -4.5, 0.09)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.16)


func _find_spaced_position(card_size: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	var min_x := 40.0
	var max_x := maxf(min_x + 20.0, vp.x - card_size.x - 40.0)
	var min_y := 96.0
	var max_y := maxf(min_y + 20.0, vp.y - card_size.y - 108.0)

	var best_pos := Vector2(_rng.randf_range(min_x, max_x), _rng.randf_range(min_y, max_y))
	var best_dist := -1.0
	for _attempt in range(14):
		var cand := Vector2(_rng.randf_range(min_x, max_x), _rng.randf_range(min_y, max_y))
		var nearest := 99999.0
		for existing in _combo_to_card.values():
			if is_instance_valid(existing):
				nearest = minf(nearest, cand.distance_to(existing.position))
		if nearest > best_dist:
			best_dist = nearest
			best_pos = cand
	return best_pos


func _on_combo_locked(combo: TypingCombo) -> void:
	for cid in _combo_to_card.keys():
		var card: BossPopupCard = _combo_to_card[cid]
		if is_instance_valid(card):
			card.set_focused(cid == combo.id)


func _on_combo_updated(combo: TypingCombo) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.12)
	var card: BossPopupCard = _combo_to_card.get(combo.id, null)
	if is_instance_valid(card):
		card.refresh_combo_visuals()
		card.play_key_hit_pop()


func _on_combo_completed(combo: TypingCombo) -> void:
	AudioManager.play_sfx("boss_card_clear", -1.5, 0.08)
	var card: BossPopupCard = _combo_to_card.get(combo.id, null)
	_combo_to_card.erase(combo.id)

	var life_ratio := 0.5
	var fx_pos := Vector2(540, 320)
	if is_instance_valid(card):
		life_ratio = card.get_lifetime_ratio()
		fx_pos = card.position + card.size * 0.5
		_anomalies.unregister_card(card)
		card.play_clear_animation()

	var gained := _score.register_clear(combo, life_ratio)
	_spawn_floating_score(fx_pos, "+%d (x%d)" % [gained, _score.get_multiplier()], Color(0.28, 0.95, 0.50))
	_update_hud()
	_trigger_shake(0.14)

	# Jika layar kosong, langsung munculkan spam baru agar tempo seru terjaga!
	if _combo_to_card.is_empty() and _time_left > 1.2:
		_spawn_card()
		_spawn_timer = _config.spawn_interval_min


func _on_combo_failed(combo: TypingCombo, _wrong_key: String) -> void:
	AudioManager.play_sfx("boss_notif", -1.5, 0.14)
	var lost := _score.register_mistake(_config.mistake_score_penalty)
	_trigger_shake(0.32)

	if combo != null:
		var card: BossPopupCard = _combo_to_card.get(combo.id, null)
		if is_instance_valid(card):
			card.set_focused(false)
			card.refresh_combo_visuals()
			card.play_wrong_shake()
			var err_txt := "SALAH! -%d" % lost if lost > 0 else "SALAH! COMBO RESET"
			_spawn_floating_score(card.position + Vector2(card.size.x * 0.5, 24), err_txt, Color(1.0, 0.34, 0.34))
	_update_hud()


func _on_card_expired(card: BossPopupCard) -> void:
	if not _active:
		return
	_typing_engine.unregister_combo(card.combo)
	_combo_to_card.erase(card.combo.id)
	_anomalies.unregister_card(card)
	var lost := _score.register_expired(_config.expire_score_penalty, card.combo.is_urgent)
	var exp_txt := "DARURAT TERLEWAT! -%d" % lost if (card.combo.is_urgent and lost > 0) else ("TERLEWAT! -%d" % lost if lost > 0 else "TERLEWAT!")
	_spawn_floating_score(card.position + card.size * 0.5, exp_txt, Color(1.0, 0.38, 0.22))
	card.play_expire_animation()
	_trigger_shake(0.38 if card.combo.is_urgent else 0.25)
	_update_hud()
	if _combo_to_card.is_empty() and _time_left > 1.2:
		_spawn_card()
		_spawn_timer = _config.spawn_interval_min


func _on_glitch_scramble() -> void:
	AudioManager.play_sfx("dizzy", -6.0, 0.12)
	_trigger_shake(0.40)


# ------------------------------------------------------------------------------
# HUD, RESULT & AIRPLANE MODE
# ------------------------------------------------------------------------------
func _update_hud() -> void:
	var passed := _score.is_passed()
	var state_tag := "AMAN (+0 STRES!)" if passed else "TARGET: %d" % _score.min_score
	status_label.text = "SKOR: %d  |  %s  |  Ditutup: %d" % [_score.score, state_tag, _score.cleared_count]
	status_label.add_theme_color_override("font_color", Color(0.14, 0.62, 0.32) if passed else Color(0.84, 0.14, 0.14))

	if is_instance_valid(_combo_badge):
		var mult := _score.get_multiplier()
		_combo_badge.text = "COMBO x%d (Streak %d)" % [mult, _score.streak]
		_combo_badge.add_theme_color_override("font_color", Color(0.16, 0.64, 0.36) if mult >= 3 else Color(0.86, 0.42, 0.08))


func _spawn_floating_score(pos: Vector2, text_str: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.position = pos - Vector2(70, 14)
	lbl.z_index = 25
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08))
	lbl.add_theme_constant_override("outline_size", 6)
	popup_container.add_child(lbl)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(lbl.queue_free)


func _on_airplane_pressed() -> void:
	if not _active:
		return
	AudioManager.play_sfx("boss_win", -1.0, 0.02)
	_active = false
	_in_recovery = false
	_clear_cards()
	_typing_engine.clear()
	top_alert_bar.visible = false
	_hint_bar.visible = false
	_airplane_button.visible = false
	_result_banner.visible = false
	GameManager.change_stress(-6)
	GameManager.change_energy(15)
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	AudioManager.stop_boss_bgm()
	GameManager.is_ui_locked = false
	root_control.visible = false
	_fire_callback(true)


func _finish_round() -> void:
	_active = false
	_in_recovery = true
	_clear_cards()
	_typing_engine.clear()
	top_alert_bar.visible = false
	_hint_bar.visible = false
	_airplane_button.visible = false
	popup_container.position = Vector2.ZERO

	var passed := _score.is_passed()
	var penalty := _score.get_stress_penalty(_config)
	if penalty > 0:
		GameManager.change_stress(penalty)

	_result_banner.visible = true
	if passed:
		GameManager.total_boss_wins += 1
		var clean_clear: bool = _score.score >= _score.min_score * 2
		if not clean_clear:
			GameManager.change_stress(1)
		GameManager.change_energy(-6)
		GameManager.log_activity("Menghalau spam bos meski sempat terganggu")
		AudioManager.play_sfx("boss_win", -1.0, 0.02)
		if clean_clear:
			_result_title.text = "SPAM TERHALAU SEMPURNA! (+0 STRES)"
			_result_sub.text = "Level %s  |  Skor: %d / %d  |  Max Streak: %d\nRespon cepatmu menjaga fokus tetap tenang (+0 Stres)!" % [
				_config.display_name, _score.score, _score.min_score, _score.max_streak
			]
		else:
			_result_title.text = "SPAM TERHALAU!"
			_result_sub.text = "Level %s  |  Skor: %d / %d  |  Max Streak: %d\nBerhasil ditahan, tapi gangguan kerja tetap bikin sedikit tegang (+1 Stres)." % [
				_config.display_name, _score.score, _score.min_score, _score.max_streak
			]
		_result_title.add_theme_color_override("font_color", Color(0.16, 0.66, 0.34))
		var tw := create_tween()
		tw.tween_interval(1.45)
		tw.tween_callback(_end_recovery.bind(true))
	else:
		GameManager.change_energy(-14)
		AudioManager.play_sfx("boss_lose", -1.5, 0.02)
		_result_title.text = "SKOR KURANG! (STRES +%d)" % penalty
		_result_title.add_theme_color_override("font_color", Color(0.86, 0.18, 0.18))
		_result_sub.text = "Level %s  |  Skor: %d / %d  |  Salah Ketik: %d\nSpam bos bikin kepala makin pusing..." % [
			_config.display_name, _score.score, _score.min_score, _score.mistakes
		]
		# Efek shake + flash merah saat gagal lawan boss
		var red_flash := ColorRect.new()
		red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		red_flash.color = Color(0.92, 0.08, 0.08, 0.46)
		red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_control.add_child(red_flash)
		root_control.move_child(red_flash, _result_banner.get_index())

		var rf_tw := create_tween()
		rf_tw.tween_property(red_flash, "color:a", 0.16, 0.25).set_trans(Tween.TRANS_SINE)
		rf_tw.tween_property(red_flash, "color:a", 0.34, 0.18).set_trans(Tween.TRANS_SINE)
		rf_tw.tween_property(red_flash, "color:a", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
		rf_tw.tween_callback(red_flash.queue_free)

		var base_pos := _result_banner.position
		var sh_tw := create_tween()
		for _s in range(6):
			var ox := _rng.randf_range(-14.0, 14.0)
			var oy := _rng.randf_range(-9.0, 9.0)
			sh_tw.tween_property(_result_banner, "position", base_pos + Vector2(ox, oy), 0.045)
		sh_tw.tween_property(_result_banner, "position", base_pos, 0.06)

		var mat := glitch_backdrop.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("shake_strength", 0.022)
			mat.set_shader_parameter("tint_strength", 0.55)
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(mat, "shader_parameter/glitch_strength", 0.0, 0.45)
			tw.tween_property(mat, "shader_parameter/shake_strength", 0.0, 0.85).set_trans(Tween.TRANS_SINE)
			tw.tween_property(mat, "shader_parameter/tint_strength", 0.0, 0.95).set_trans(Tween.TRANS_SINE)
			tw.tween_property(mat, "shader_parameter/dizzy_strength", 1.0, 0.30).set_trans(Tween.TRANS_SINE)
			tw.chain().tween_interval(0.75)
			tw.chain().tween_property(mat, "shader_parameter/dizzy_strength", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.chain().tween_callback(_end_recovery.bind(false))
		else:
			var tw := create_tween()
			tw.tween_interval(1.6)
			tw.tween_callback(_end_recovery.bind(false))


func _end_recovery(passed: bool) -> void:
	_in_recovery = false
	_result_banner.visible = false
	root_control.visible = false
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	AudioManager.stop_boss_bgm()
	GameManager.is_ui_locked = false
	_fire_callback(passed)


func _fire_callback(passed: bool) -> void:
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call(passed)


func _clear_cards() -> void:
	_combo_to_card.clear()
	for child in popup_container.get_children():
		popup_container.remove_child(child)
		child.queue_free()


func _trigger_shake(duration: float) -> void:
	_shake_timer = maxf(_shake_timer, duration)


func _set_shader_params(glitch: float, shake: float, dizzy: float, tint: float) -> void:
	var mat := glitch_backdrop.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("glitch_strength", glitch)
	mat.set_shader_parameter("shake_strength", shake)
	mat.set_shader_parameter("dizzy_strength", dizzy)
	mat.set_shader_parameter("tint_strength", tint)
