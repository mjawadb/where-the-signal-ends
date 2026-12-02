class_name ThiefWhackMinigame
extends CanvasLayer
## Minigame Whack-a-Mole 4-Fase "Tangkap Si Maling!" untuk Ronda Malam Hari ke-4.
## - 44 Stamina Maling dalam 4 fase eskalasi (~85 detik penuh aksi!)
## - Target: Maling Biasa (+1), Maling Gesit Emas (+2), Maling Berhelm/Kebal (2x pukul -> retak lalu +2),
##   Lentera Bonus (+4.0 detik).
## - Decoy: Oyen, Kelinci Hutan, Pak RT (jangan dipukul!).
## - Kombo Fever (x5+): setiap kelipatan 5 kombo memberi bonus pukulan +1!

const TEX_THIEF := preload("res://assets/art/characters/npc_bang_jaka.svg")
const TEX_OYEN := preload("res://assets/art/characters/npc_oyen.png")
const TEX_RABBIT := preload("res://assets/art/characters/animal_rabbit.svg")
const TEX_PAK_RT := preload("res://assets/art/characters/npc_pak_rt.svg")
const TEX_LANTERN := preload("res://assets/art/props/prop_nightstand_lamp.svg")

const SPOT_NAMES: Array[String] = [
	"Semak Kiri", "Jendela Gubuk", "Semak Kanan",
	"Balik Tong", "Pintu Gubuk", "Tumpukan Kayu",
	"Semak Gelap", "Akar Pinus", "Batu Besar"
]

# Posisi 9 tempat sembunyi di atas kanvas peta pedesaan (740 x 410)
const SPOT_POSITIONS: Array[Vector2] = [
	Vector2(18, 52),    # [1] Semak Kiri
	Vector2(272, 16),   # [2] Jendela Gubuk
	Vector2(526, 48),   # [3] Semak Kanan
	Vector2(24, 174),   # [4] Balik Tong
	Vector2(272, 148),  # [5] Pintu Gubuk
	Vector2(520, 174),  # [6] Tumpukan Kayu
	Vector2(18, 294),   # [7] Semak Gelap
	Vector2(272, 294),  # [8] Akar Pinus
	Vector2(526, 294)   # [9] Batu Besar
]

var _active: bool = false
var _finished: bool = false
var _hits: int = 0
var _target_hits: int = 44
var _phase: int = 1
var _streak: int = 0
var _best_streak: int = 0
var _time_left: float = 85.0
var _max_time: float = 85.0
var _spawn_cd: float = 0.4
var _shake_time: float = 0.0
var _fever_pulse: float = 0.0

var _on_victory: Callable = Callable()
var _on_cancel: Callable = Callable()
var _rng := RandomNumberGenerator.new()

var _root: Control
var _panel: PanelContainer
var _panel_style: StyleBoxFlat
var _base_panel_pos: Vector2 = Vector2.ZERO
var _phase_lbl: Label
var _hits_lbl: Label
var _streak_lbl: Label
var _time_lbl: Label
var _hp_bar: ProgressBar
var _hp_fill: StyleBoxFlat
var _time_bar: ProgressBar
var _feedback_lbl: Label
var _fx_layer: Control
var _result_box: PanelContainer
var _result_title: Label
var _result_sub: Label
var _retry_btn: Button
var _back_btn: Button

# Per-slot state arrays (strictly typed untuk Godot 4.7)
var _slot_btns: Array[Button] = []
var _slot_styles: Array[StyleBoxFlat] = []
var _slot_sprites: Array[TextureRect] = []
var _slot_tags: Array[Label] = []
var _slot_kind: Array[String] = [] # "", "thief", "thief_gold", "thief_armored", "lantern", "oyen", "rabbit", "pak_rt"
var _slot_timer: Array[float] = []
var _slot_max_timer: Array[float] = []
var _slot_dashed: Array[bool] = []
var _slot_flash: Array[float] = []


func _ready() -> void:
	layer = 58
	_rng.randomize()
	_build_ui()
	_root.visible = false


func start_minigame(target_hits: int, duration_sec: float, on_victory: Callable, on_cancel: Callable = Callable()) -> void:
	_target_hits = maxi(20, target_hits)
	_max_time = maxf(40.0, duration_sec)
	_on_victory = on_victory
	_on_cancel = on_cancel
	_begin_round()


func _begin_round() -> void:
	_active = true
	_finished = false
	_hits = 0
	_phase = 1
	_streak = 0
	_best_streak = 0
	_time_left = _max_time
	_spawn_cd = 0.35
	_shake_time = 0.0
	_fever_pulse = 0.0

	for i in range(9):
		_clear_slot(i)
		_slot_flash[i] = 0.0

	_result_box.visible = false
	_panel_style.border_color = Color(0.95, 0.76, 0.34)
	_feedback_lbl.text = "FASE 1/4: Klik / tekan [1]-[9] saat MALING mengintip! Kombo x5 = Fever!"
	_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56))
	_update_hud()

	GameManager.is_ui_locked = true
	_root.visible = true
	AudioManager.start_thief_bgm()
	var vp := get_viewport().get_visible_rect().size
	_base_panel_pos = (vp - _panel.size) * 0.5
	_panel.position = _base_panel_pos


func _process(delta: float) -> void:
	if not _active or _finished:
		return

	# Border berkilau saat Fever Mode (kombo >= 5) atau Fase Pamungkas
	if _streak >= 5:
		_fever_pulse += delta * 8.0
		var glow := 0.5 + 0.5 * sin(_fever_pulse)
		_panel_style.border_color = Color(1.0, 0.72 + glow * 0.25, 0.20 + glow * 0.25)
	elif _phase == 4:
		_panel_style.border_color = Color(1.0, 0.30, 0.28)
	elif _phase == 3:
		_panel_style.border_color = Color(0.98, 0.54, 0.26)
	else:
		_panel_style.border_color = Color(0.95, 0.76, 0.34)

	# Screen shake panel
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var mag := (_shake_time / 0.22) * 11.0
		_panel.position = _base_panel_pos + Vector2(_rng.randf_range(-mag, mag), _rng.randf_range(-mag * 0.6, mag * 0.6))
	else:
		_panel.position = _base_panel_pos

	# Countdown waktu
	_time_left = maxf(0.0, _time_left - delta)
	_update_hud()
	if _time_left <= 0.0:
		_finish_round(false)
		return

	# Update timer tiap lubang + dash fake-out di Fase 3 & 4
	var active_count: int = 0
	for i in range(9):
		if _slot_flash[i] > 0.0:
			_slot_flash[i] = maxf(0.0, _slot_flash[i] - delta)
			if _slot_flash[i] <= 0.0 and _slot_kind[i] == "":
				_apply_slot_idle_style(i)

		if _slot_kind[i] != "":
			active_count += 1
			_slot_timer[i] -= delta
			if _phase >= 3 and _slot_kind[i] == "thief" and not _slot_dashed[i] and _slot_timer[i] < _slot_max_timer[i] * 0.45:
				_slot_dashed[i] = true
				var dash_prob := 0.26 if _phase == 3 else 0.38
				if _rng.randf() < dash_prob:
					_try_dash_thief(i)
					continue
			if _slot_timer[i] <= 0.0:
				_clear_slot(i)

	# Spawn dinamis sesuai fase (1 -> 2 -> 3 -> 4)
	_spawn_cd -= delta
	var max_simultaneous: int = 2
	var base_cd: float = 0.74
	match _phase:
		2:
			max_simultaneous = 3
			base_cd = 0.58
		3:
			max_simultaneous = 4
			base_cd = 0.46
		4:
			max_simultaneous = 5
			base_cd = 0.34

	if _spawn_cd <= 0.0 and active_count < max_simultaneous:
		_spawn_one()
		_spawn_cd = base_cd * _rng.randf_range(0.80, 1.15)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		var idx: int = -1
		if kc >= KEY_1 and kc <= KEY_9:
			idx = kc - KEY_1
		elif kc >= KEY_KP_1 and kc <= KEY_KP_9:
			idx = kc - KEY_KP_1
		if idx >= 0 and idx < 9:
			get_viewport().set_input_as_handled()
			_on_slot_pressed(idx)


func _try_dash_thief(from_idx: int) -> void:
	var empties: Array[int] = []
	for j in range(9):
		if _slot_kind[j] == "" and j != from_idx:
			empties.append(j)
	if empties.is_empty():
		return
	var to_idx: int = empties[_rng.randi_range(0, empties.size() - 1)]
	_clear_slot(from_idx)
	_flash_slot(from_idx, Color(0.18, 0.16, 0.28, 0.85), Color(0.68, 0.56, 0.94), "Wush! Pindah!")
	_populate_slot(to_idx, "thief", 0.96)
	_slot_dashed[to_idx] = true


func _spawn_one() -> void:
	var empty_slots: Array[int] = []
	for i in range(9):
		if _slot_kind[i] == "":
			empty_slots.append(i)
	if empty_slots.is_empty():
		return

	var idx: int = empty_slots[_rng.randi_range(0, empty_slots.size() - 1)]

	var has_thief := false
	var has_lantern := false
	for k in _slot_kind:
		if k == "thief" or k == "thief_gold" or k == "thief_armored":
			has_thief = true
		elif k == "lantern":
			has_lantern = true

	var kind: String = "thief"
	var roll := _rng.randf()
	if not has_lantern and _phase >= 2 and _time_left < (_max_time * 0.65) and roll < 0.14:
		kind = "lantern"
	elif has_thief and roll < (0.26 if _phase == 1 else 0.34):
		var decoys: Array[String] = ["oyen", "rabbit"]
		if _phase > 1:
			decoys.append("pak_rt")
		kind = decoys[_rng.randi_range(0, decoys.size() - 1)]
	elif _phase >= 3 and roll > 0.78:
		kind = "thief_armored"
	elif _phase >= 2 and roll > 0.58:
		kind = "thief_gold"
	elif not has_thief and roll < 0.14:
		var decoys2: Array[String] = ["oyen", "rabbit"]
		kind = decoys2[_rng.randi_range(0, decoys2.size() - 1)]

	var base_stay: float = 1.48 if _phase == 1 else (1.24 if _phase == 2 else (1.12 if _phase == 3 else 0.96))
	var stay_time: float = base_stay * _rng.randf_range(0.88, 1.12)
	if kind == "thief_gold":
		stay_time *= 0.84
	elif kind == "thief_armored":
		stay_time *= 1.38
	elif kind == "lantern":
		stay_time = 1.45

	_populate_slot(idx, kind, stay_time)


func _populate_slot(idx: int, kind: String, stay_time: float) -> void:
	_slot_kind[idx] = kind
	_slot_timer[idx] = stay_time
	_slot_max_timer[idx] = stay_time
	_slot_dashed[idx] = false

	var sp: TextureRect = _slot_sprites[idx]
	var tag: Label = _slot_tags[idx]
	var st: StyleBoxFlat = _slot_styles[idx]

	match kind:
		"thief":
			sp.texture = TEX_THIEF
			sp.modulate = Color(1.0, 0.92, 0.92)
			tag.text = "MALING! [PUKUL!]"
			tag.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
			st.bg_color = Color(0.32, 0.10, 0.12, 0.72)
			st.border_color = Color(0.98, 0.34, 0.24, 1.0)
		"thief_gold":
			sp.texture = TEX_THIEF
			sp.modulate = Color(1.0, 0.90, 0.42)
			tag.text = "MALING GESIT! (+2!)"
			tag.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
			st.bg_color = Color(0.36, 0.25, 0.08, 0.75)
			st.border_color = Color(1.0, 0.84, 0.22, 1.0)
		"thief_armored":
			sp.texture = TEX_THIEF
			sp.modulate = Color(0.68, 0.84, 1.0)
			tag.text = "BERHELM! [PUKUL 2X!]"
			tag.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
			st.bg_color = Color(0.12, 0.22, 0.38, 0.75)
			st.border_color = Color(0.42, 0.76, 1.0, 1.0)
		"lantern":
			sp.texture = TEX_LANTERN
			sp.modulate = Color(1.0, 0.96, 0.72)
			tag.text = "LENTERA (+4 DETIK!)"
			tag.add_theme_color_override("font_color", Color(1.0, 0.94, 0.48))
			st.bg_color = Color(0.28, 0.24, 0.08, 0.75)
			st.border_color = Color(0.98, 0.88, 0.34, 1.0)
		"oyen":
			sp.texture = TEX_OYEN
			sp.modulate = Color.WHITE
			tag.text = "OYEN! (JANGAN!)"
			tag.add_theme_color_override("font_color", Color(0.56, 0.96, 0.66))
			st.bg_color = Color(0.10, 0.24, 0.16, 0.72)
			st.border_color = Color(0.42, 0.84, 0.56, 1.0)
		"rabbit":
			sp.texture = TEX_RABBIT
			sp.modulate = Color.WHITE
			tag.text = "KELINCI! (JANGAN!)"
			tag.add_theme_color_override("font_color", Color(0.64, 0.88, 1.0))
			st.bg_color = Color(0.10, 0.20, 0.30, 0.72)
			st.border_color = Color(0.46, 0.78, 0.98, 1.0)
		"pak_rt":
			sp.texture = TEX_PAK_RT
			sp.modulate = Color.WHITE
			tag.text = "PAK RT! (JANGAN!)"
			tag.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
			st.bg_color = Color(0.24, 0.22, 0.10, 0.72)
			st.border_color = Color(0.92, 0.80, 0.38, 1.0)

	# Animasi menyembul naik dari balik objek tempat sembunyi
	sp.visible = true
	sp.position.y = 34.0
	sp.scale = Vector2(0.58, 0.58)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sp, "position:y", 4.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_slot_pressed(idx: int) -> void:
	if not _active or _finished:
		return

	var kind: String = _slot_kind[idx]
	if kind == "thief_armored":
		_streak += 1
		_best_streak = maxi(_best_streak, _streak)
		_hits = mini(_target_hits, _hits + 1)
		_slot_kind[idx] = "thief"
		_slot_timer[idx] = maxf(_slot_timer[idx], 0.95)
		_slot_sprites[idx].modulate = Color(1.0, 0.85, 0.85)
		_slot_tags[idx].text = "RETAK! [PUKUL LAGI!]"
		_slot_tags[idx].add_theme_color_override("font_color", Color(1.0, 0.46, 0.32))
		_slot_styles[idx].bg_color = Color(0.36, 0.14, 0.14, 0.78)
		_slot_styles[idx].border_color = Color(1.0, 0.50, 0.28, 1.0)
		_spawn_floating_text(idx, "KLANG! RETAK! +1", Color(0.62, 0.90, 1.0))
		AudioManager.play_sfx("whack_armor", -1.0, 0.06)
		_shake_time = 0.14
		_feedback_lbl.text = "KLANG!! Topi pelindungnya retak! Hajar sekali lagi mumpung limbung!"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
		_check_phase_advance()
		_update_hud()
		if _hits >= _target_hits:
			_finish_round(true)
		return

	if kind == "thief" or kind == "thief_gold":
		var dmg: int = 2 if kind == "thief_gold" else 1
		_streak += 1
		_best_streak = maxi(_best_streak, _streak)
		var fever_bonus := (_streak % 5 == 0)
		if fever_bonus:
			dmg += 1
		_hits = mini(_target_hits, _hits + dmg)
		_clear_slot(idx)

		var pop_txt := "KRITIKAL!! +%d" % dmg if dmg >= 2 else "DUAK! +1"
		var pop_col := Color(1.0, 0.88, 0.26) if dmg >= 2 else Color(0.42, 0.98, 0.56)
		_flash_slot(idx, Color(0.20, 0.58, 0.30, 0.78), pop_col, pop_txt)
		_spawn_floating_text(idx, pop_txt, pop_col)

		var pitch_boost := minf(0.14, float(_streak) * 0.012)
		AudioManager.play_sfx("whack_crit" if dmg >= 2 else "whack_hit", -1.0, 0.04 + pitch_boost)
		_shake_time = 0.16 if dmg >= 2 else 0.11

		if fever_bonus:
			_feedback_lbl.text = "FEVER KOMBO x%d!! BONUS PUKULAN +%d! Sisa Stamina Maling: %d" % [_streak, dmg, _target_hits - _hits]
			_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
		elif kind == "thief_gold":
			_feedback_lbl.text = "MANTAP!! Maling Gesit kena telak (+2)! Sisa Stamina Maling: %d" % (_target_hits - _hits)
			_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
		else:
			var combo_txt := " (KOMBO x%d!)" % _streak if _streak >= 2 else ""
			_feedback_lbl.text = "DUAK!! Kena telak!%s Sisa Stamina Maling: %d" % [combo_txt, _target_hits - _hits]
			_feedback_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))

		_check_phase_advance()
		_update_hud()
		if _hits >= _target_hits:
			_finish_round(true)

	elif kind == "lantern":
		_time_left = minf(_max_time, _time_left + 4.0)
		_clear_slot(idx)
		_flash_slot(idx, Color(0.46, 0.42, 0.12, 0.78), Color(1.0, 0.92, 0.36), "+4.0 DETIK!")
		_spawn_floating_text(idx, "+4.0 DETIK!", Color(1.0, 0.94, 0.42))
		AudioManager.play_sfx("pickup", -3.0, 0.10)
		_feedback_lbl.text = "Lentera ronda menyala terang! Waktu kejar bertambah +4.0 detik!"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.44))
		_update_hud()

	elif kind != "":
		_hits = maxi(0, _hits - 1)
		_streak = 0
		var who := "Oyen" if kind == "oyen" else ("Kelinci Hutan" if kind == "rabbit" else "Pak RT")
		_clear_slot(idx)
		_flash_slot(idx, Color(0.66, 0.16, 0.16, 0.80), Color(1.0, 0.38, 0.34), "ADUH! (-1)")
		_spawn_floating_text(idx, "SALAH! -1", Color(1.0, 0.36, 0.32))
		AudioManager.play_sfx("whack_wrong", -1.5, 0.06)
		_shake_time = 0.22
		_feedback_lbl.text = "ADUH! Itu %s, bukan maling! Maling sempat kabur (+1 HP)!" % who
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
		_update_hud()

	else:
		_streak = 0
		_flash_slot(idx, Color(0.18, 0.20, 0.26, 0.65), Color(0.55, 0.60, 0.68), "Kosong...")
		AudioManager.play_sfx("ui_click", -6.0, 0.10)
		_update_hud()


func _check_phase_advance() -> void:
	var ratio: float = float(_hits) / float(_target_hits)
	var next_phase: int = 1
	if ratio >= 0.75:
		next_phase = 4
	elif ratio >= 0.50:
		next_phase = 3
	elif ratio >= 0.25:
		next_phase = 2

	if next_phase > _phase:
		_phase = next_phase
		_shake_time = 0.24
		AudioManager.play_sfx("boss_notif", -3.0, 0.04)
		match _phase:
			2:
				_feedback_lbl.text = ">> FASE 2/4: MELARIKAN DIRI! Awas Maling Gesit (+2) & Pak RT patroli! <<"
				_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.28))
			3:
				_feedback_lbl.text = ">> FASE 3/4: PENGEJARAN SENGIT! Maling Berhelm (pukul 2x) & gerak cepat! <<"
				_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.28))
			4:
				_feedback_lbl.text = ">> FASE 4/4: KEPUNG GUBUK PAMUNGKAS!! Hajar beruntun sampai menyerah! <<"
				_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34))


func _spawn_floating_text(slot_idx: int, txt: String, col: Color) -> void:
	var btn: Button = _slot_btns[slot_idx]
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.add_child(lbl)

	var start_pos := btn.global_position + Vector2(btn.size.x * 0.20, 14.0)
	lbl.global_position = start_pos
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", start_pos.y - 46.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.52)
	tw.chain().tween_callback(lbl.queue_free)


func _clear_slot(idx: int) -> void:
	_slot_kind[idx] = ""
	_slot_timer[idx] = 0.0
	_slot_dashed[idx] = false
	_slot_sprites[idx].visible = false
	_slot_tags[idx].text = SPOT_NAMES[idx]
	_slot_tags[idx].add_theme_color_override("font_color", Color(0.92, 0.94, 0.88))
	_apply_slot_idle_style(idx)


func _apply_slot_idle_style(idx: int) -> void:
	var st: StyleBoxFlat = _slot_styles[idx]
	st.bg_color = Color(0.06, 0.09, 0.12, 0.28)
	st.border_color = Color(0.85, 0.82, 0.68, 0.45)


func _flash_slot(idx: int, bg_col: Color, border_col: Color, msg: String) -> void:
	_slot_flash[idx] = 0.28
	var st: StyleBoxFlat = _slot_styles[idx]
	st.bg_color = bg_col
	st.border_color = border_col
	_slot_tags[idx].text = msg
	_slot_tags[idx].add_theme_color_override("font_color", Color.WHITE)


func _update_hud() -> void:
	var hp_left := maxi(0, _target_hits - _hits)
	var phase_names: Array[String] = ["MENYUSUP", "MELARIKAN DIRI", "PENGEJARAN SENGIT", "KEPUNG GUBUK!"]
	_phase_lbl.text = "FASE %d / 4 • %s" % [_phase, phase_names[_phase - 1]]
	var p_cols: Array[Color] = [
		Color(0.56, 0.88, 1.0), Color(1.0, 0.82, 0.32),
		Color(1.0, 0.58, 0.28), Color(1.0, 0.36, 0.34)
	]
	_phase_lbl.add_theme_color_override("font_color", p_cols[_phase - 1])

	_hits_lbl.text = "STAMINA MALING: %d / %d" % [hp_left, _target_hits]
	_streak_lbl.text = "FEVER x%d!!" % _streak if _streak >= 5 else "KOMBO: x%d" % maxi(1, _streak)
	_streak_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.28) if _streak >= 5 else Color(0.98, 0.78, 0.30))
	_time_lbl.text = "WAKTU: %.1fd" % _time_left

	_hp_bar.max_value = _target_hits
	_hp_bar.value = hp_left
	var hp_ratio := float(hp_left) / float(_target_hits)
	_hp_fill.bg_color = Color(0.92, 0.26, 0.24) if hp_ratio > 0.5 else (Color(0.96, 0.62, 0.18) if hp_ratio > 0.22 else Color(0.32, 0.86, 0.46))

	_time_bar.max_value = _max_time
	_time_bar.value = _time_left


func _finish_round(won: bool) -> void:
	_finished = true
	for i in range(9):
		_clear_slot(i)

	_result_box.visible = true
	if won:
		GameManager.change_energy(-5)
		AudioManager.play_sfx("boss_win", -1.5, 0.03)
		_result_title.text = "MALING BERHASIL DISUDUTKAN!"
		_result_title.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
		_result_sub.text = "Setelah pengejaran 4 fase penuh di hutan gelap, sosok misterius akhirnya kehabisan napas dan menyerah!\n(Kombo Terbaik: x%d | Sisa Waktu: %.1fd)" % [maxi(1, _best_streak), _time_left]
		_retry_btn.visible = false
		_back_btn.visible = false
		get_tree().create_timer(1.85).timeout.connect(func():
			_active = false
			_root.visible = false
			AudioManager.stop_thief_bgm()
			GameManager.is_ui_locked = false
			if _on_victory.is_valid():
				_on_victory.call()
		)
	else:
		AudioManager.play_sfx("boss_lose", -2.0, 0.05)
		GameManager.change_stress(5)
		GameManager.change_energy(-8)
		_result_title.text = "MALING LOLOS KE SEMAK GELAP!"
		_result_title.add_theme_color_override("font_color", Color(1.0, 0.44, 0.36))
		_result_sub.text = "Baru masuk %d/%d pukulan (Stres +5). Incar Lentera (+4d), Maling Gesit (+2), & kejar Kombo x5!" % [_hits, _target_hits]
		_retry_btn.visible = true
		_back_btn.visible = true


# ==============================================================================
# UI PETA PEDESAAN MALAM + 9 OBJEK TEMPAT SEMBUNYI
# ==============================================================================
func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.09, 0.86)
	_root.add_child(dim)

	_panel = PanelContainer.new()
	_panel.size = Vector2(780.0, 620.0)
	_base_panel_pos = Vector2(250.0, 50.0)
	_panel.position = _base_panel_pos
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(0.08, 0.11, 0.16, 0.98)
	_panel_style.border_color = Color(0.95, 0.76, 0.34)
	_panel_style.set_border_width_all(3)
	_panel_style.set_corner_radius_all(16)
	_panel_style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", _panel_style)
	_root.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	_panel.add_child(v)

	var top_h := HBoxContainer.new()
	v.add_child(top_h)

	var title := Label.new()
	title.text = "RONDA MALAM: TANGKAP SI MALING!"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	top_h.add_child(title)

	_phase_lbl = Label.new()
	_phase_lbl.add_theme_font_size_override("font_size", 15)
	top_h.add_child(_phase_lbl)

	var sub := Label.new()
	sub.text = "Klik Mouse / [1]-[9]! Maling Biasa (+1), Maling Gesit (+2), Berhelm (2x pukul), Lentera (+4d). Hindari Oyen/Kelinci/Pak RT!"
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	v.add_child(sub)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 14)
	v.add_child(hud)

	_hits_lbl = Label.new()
	_hits_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hits_lbl.add_theme_font_size_override("font_size", 15)
	_hits_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48))
	hud.add_child(_hits_lbl)

	_streak_lbl = Label.new()
	_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_streak_lbl.add_theme_font_size_override("font_size", 15)
	hud.add_child(_streak_lbl)

	_time_lbl = Label.new()
	_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_lbl.add_theme_font_size_override("font_size", 15)
	_time_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	hud.add_child(_time_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 12)
	_hp_bar.show_percentage = false
	var hbg := StyleBoxFlat.new()
	hbg.bg_color = Color(0.16, 0.14, 0.18)
	hbg.set_corner_radius_all(6)
	_hp_bar.add_theme_stylebox_override("background", hbg)
	_hp_fill = StyleBoxFlat.new()
	_hp_fill.bg_color = Color(0.92, 0.26, 0.24)
	_hp_fill.set_corner_radius_all(6)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill)
	v.add_child(_hp_bar)

	_time_bar = ProgressBar.new()
	_time_bar.custom_minimum_size = Vector2(0, 8)
	_time_bar.show_percentage = false
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.16, 0.20, 0.26)
	tbg.set_corner_radius_all(4)
	_time_bar.add_theme_stylebox_override("background", tbg)
	var tfill := StyleBoxFlat.new()
	tfill.bg_color = Color(0.96, 0.78, 0.26)
	tfill.set_corner_radius_all(4)
	_time_bar.add_theme_stylebox_override("fill", tfill)
	v.add_child(_time_bar)

	# KANVAS PETA PEDESAAN MALAM (menggantikan grid kotak polos)
	var map_frame := PanelContainer.new()
	map_frame.custom_minimum_size = Vector2(742, 412)
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mf_st := StyleBoxFlat.new()
	mf_st.bg_color = Color(0.10, 0.18, 0.14)
	mf_st.border_color = Color(0.26, 0.36, 0.28)
	mf_st.set_border_width_all(2)
	mf_st.set_corner_radius_all(12)
	map_frame.add_theme_stylebox_override("panel", mf_st)
	v.add_child(map_frame)

	var village_map := Control.new()
	village_map.clip_contents = true
	village_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(village_map)
	_decorate_village_map(village_map)

	for i in range(9):
		var slot_idx: int = i
		var btn := Button.new()
		btn.position = SPOT_POSITIONS[i]
		btn.size = Vector2(194, 108)
		btn.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.09, 0.12, 0.28)
		st.border_color = Color(0.85, 0.82, 0.68, 0.45)
		st.set_border_width_all(2)
		st.set_corner_radius_all(12)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		btn.pressed.connect(func(): _on_slot_pressed(slot_idx))
		village_map.add_child(btn)

		# Sprite karakter yang menyembul di belakang prop tempat sembunyi
		var sp := TextureRect.new()
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.position = Vector2(56, 4)
		sp.size = Vector2(82, 76)
		sp.pivot_offset = Vector2(41, 68)
		sp.visible = false
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sp)

		# Ilustrasi Prop Tempat Sembunyi (di depan karakter bagian bawah)
		var prop_holder := Control.new()
		prop_holder.position = Vector2(0, 0)
		prop_holder.size = Vector2(194, 108)
		prop_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(prop_holder)
		_build_hiding_prop(prop_holder, i)

		# Nomor shortcut [1]-[9]
		var num_badge := PanelContainer.new()
		num_badge.position = Vector2(6, 5)
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nst := StyleBoxFlat.new()
		nst.bg_color = Color(0.07, 0.09, 0.12, 0.82)
		nst.set_corner_radius_all(5)
		nst.set_content_margin_all(2)
		num_badge.add_theme_stylebox_override("panel", nst)
		btn.add_child(num_badge)

		var num := Label.new()
		num.text = " [%d] " % (i + 1)
		num.add_theme_font_size_override("font_size", 11)
		num.add_theme_color_override("font_color", Color(0.95, 0.88, 0.64))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_badge.add_child(num)

		var tag_bg := ColorRect.new()
		tag_bg.position = Vector2(8, 84)
		tag_bg.size = Vector2(178, 20)
		tag_bg.color = Color(0.05, 0.07, 0.10, 0.82)
		tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tag_bg)

		var tag := Label.new()
		tag.text = SPOT_NAMES[i]
		tag.position = Vector2(8, 84)
		tag.size = Vector2(178, 20)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size", 11)
		tag.add_theme_color_override("font_color", Color(0.92, 0.94, 0.88))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tag)

		_slot_btns.append(btn)
		_slot_styles.append(st)
		_slot_sprites.append(sp)
		_slot_tags.append(tag)
		_slot_kind.append("")
		_slot_timer.append(0.0)
		_slot_max_timer.append(1.0)
		_slot_dashed.append(false)
		_slot_flash.append(0.0)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 14)
	v.add_child(_feedback_lbl)

	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fx_layer)

	_result_box = PanelContainer.new()
	_result_box.set_anchors_preset(Control.PRESET_CENTER)
	_result_box.offset_left = -260
	_result_box.offset_right = 260
	_result_box.offset_top = -100
	_result_box.offset_bottom = 100
	_result_box.visible = false
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.07, 0.09, 0.14, 0.97)
	rst.border_color = Color(0.98, 0.82, 0.36)
	rst.set_border_width_all(3)
	rst.set_corner_radius_all(14)
	rst.set_content_margin_all(18)
	_result_box.add_theme_stylebox_override("panel", rst)
	_root.add_child(_result_box)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 10)
	_result_box.add_child(rv)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 22)
	rv.add_child(_result_title)

	_result_sub = Label.new()
	_result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_sub.add_theme_font_size_override("font_size", 14)
	_result_sub.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	rv.add_child(_result_sub)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	rv.add_child(btn_row)

	_retry_btn = Button.new()
	_retry_btn.text = "  COBA TANGKAP LAGI  "
	_retry_btn.pressed.connect(func(): _begin_round())
	btn_row.add_child(_retry_btn)

	_back_btn = Button.new()
	_back_btn.text = "  Mundur Sebentar  "
	_back_btn.pressed.connect(func():
		_active = false
		_root.visible = false
		AudioManager.stop_thief_bgm()
		GameManager.is_ui_locked = false
		if _on_cancel.is_valid():
			_on_cancel.call()
	)
	btn_row.add_child(_back_btn)


func _decorate_village_map(map: Control) -> void:
	var sky := ColorRect.new()
	sky.position = Vector2(0, 0)
	sky.size = Vector2(742, 74)
	sky.color = Color(0.07, 0.11, 0.20)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(sky)

	var moon := Panel.new()
	moon.position = Vector2(666, 12)
	moon.size = Vector2(30, 30)
	moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.99, 0.94, 0.72, 0.92)
	mst.set_corner_radius_all(15)
	moon.add_theme_stylebox_override("panel", mst)
	map.add_child(moon)

	for star_pos in [Vector2(45, 16), Vector2(142, 28), Vector2(228, 14), Vector2(495, 22), Vector2(610, 15)]:
		var st := ColorRect.new()
		st.position = star_pos
		st.size = Vector2(3, 3)
		st.color = Color(0.95, 0.96, 1.0, 0.75)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map.add_child(st)

	var meadow := ColorRect.new()
	meadow.position = Vector2(0, 68)
	meadow.size = Vector2(742, 344)
	meadow.color = Color(0.13, 0.25, 0.16)
	meadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(meadow)

	var paddy_l := ColorRect.new()
	paddy_l.position = Vector2(10, 78)
	paddy_l.size = Vector2(236, 92)
	paddy_l.color = Color(0.18, 0.31, 0.17)
	paddy_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(paddy_l)

	var paddy_r := ColorRect.new()
	paddy_r.position = Vector2(496, 78)
	paddy_r.size = Vector2(236, 92)
	paddy_r.color = Color(0.19, 0.32, 0.18)
	paddy_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(paddy_r)

	var road_h := ColorRect.new()
	road_h.position = Vector2(0, 266)
	road_h.size = Vector2(742, 30)
	road_h.color = Color(0.32, 0.25, 0.18)
	road_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(road_h)

	var road_v := ColorRect.new()
	road_v.position = Vector2(354, 150)
	road_v.size = Vector2(30, 136)
	road_v.color = Color(0.32, 0.25, 0.18)
	road_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(road_v)

	var roof := Polygon2D.new()
	roof.polygon = PackedVector2Array([Vector2(246, 52), Vector2(369, 8), Vector2(492, 52)])
	roof.color = Color(0.42, 0.22, 0.14)
	map.add_child(roof)

	var hut_wall := ColorRect.new()
	hut_wall.position = Vector2(262, 52)
	hut_wall.size = Vector2(214, 198)
	hut_wall.color = Color(0.28, 0.20, 0.14)
	hut_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(hut_wall)

	var creek := ColorRect.new()
	creek.position = Vector2(0, 388)
	creek.size = Vector2(742, 24)
	creek.color = Color(0.10, 0.22, 0.32)
	creek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(creek)

	# Pagar kayu desa dekoratif
	for px in [20, 70, 120, 170, 520, 570, 620, 670]:
		var post := ColorRect.new()
		post.position = Vector2(px, 254)
		post.size = Vector2(6, 16)
		post.color = Color(0.45, 0.34, 0.22)
		post.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map.add_child(post)


func _build_hiding_prop(holder: Control, idx: int) -> void:
	match idx:
		0, 2, 6:
			var bush_col := Color(0.14, 0.36, 0.18) if idx != 6 else Color(0.10, 0.24, 0.15)
			for puff in [Rect2(24, 54, 52, 34), Rect2(66, 46, 62, 42), Rect2(118, 56, 50, 32)]:
				var p := Panel.new()
				p.position = puff.position
				p.size = puff.size
				p.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var pst := StyleBoxFlat.new()
				pst.bg_color = bush_col
				pst.border_color = Color(0.06, 0.14, 0.08)
				pst.set_border_width_all(2)
				pst.set_corner_radius_all(16)
				p.add_theme_stylebox_override("panel", pst)
				holder.add_child(p)
		1:
			var frame := Panel.new()
			frame.position = Vector2(36, 52)
			frame.size = Vector2(122, 34)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var fst := StyleBoxFlat.new()
			fst.bg_color = Color(0.38, 0.26, 0.16)
			fst.border_color = Color(0.16, 0.10, 0.06)
			fst.set_border_width_all(3)
			fst.set_corner_radius_all(4)
			frame.add_theme_stylebox_override("panel", fst)
			holder.add_child(frame)
		3:
			var barrel := Panel.new()
			barrel.position = Vector2(54, 44)
			barrel.size = Vector2(86, 44)
			barrel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bst := StyleBoxFlat.new()
			bst.bg_color = Color(0.46, 0.30, 0.16)
			bst.border_color = Color(0.18, 0.12, 0.08)
			bst.set_border_width_all(3)
			bst.set_corner_radius_all(10)
			barrel.add_theme_stylebox_override("panel", bst)
			holder.add_child(barrel)
		4:
			var door_ledge := Panel.new()
			door_ledge.position = Vector2(44, 52)
			door_ledge.size = Vector2(106, 34)
			door_ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dst := StyleBoxFlat.new()
			dst.bg_color = Color(0.34, 0.22, 0.13)
			dst.border_color = Color(0.14, 0.09, 0.05)
			dst.set_border_width_all(3)
			door_ledge.add_theme_stylebox_override("panel", dst)
			holder.add_child(door_ledge)
		5:
			for log_r in [Rect2(28, 66, 66, 18), Rect2(96, 66, 66, 18), Rect2(56, 50, 82, 18)]:
				var lg := Panel.new()
				lg.position = log_r.position
				lg.size = log_r.size
				lg.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var lst := StyleBoxFlat.new()
				lst.bg_color = Color(0.52, 0.36, 0.20)
				lst.border_color = Color(0.20, 0.12, 0.06)
				lst.set_border_width_all(2)
				lst.set_corner_radius_all(8)
				lg.add_theme_stylebox_override("panel", lst)
				holder.add_child(lg)
		7:
			var root_base := Panel.new()
			root_base.position = Vector2(32, 50)
			root_base.size = Vector2(130, 36)
			root_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var rst := StyleBoxFlat.new()
			rst.bg_color = Color(0.32, 0.22, 0.14)
			rst.border_color = Color(0.14, 0.09, 0.06)
			rst.set_border_width_all(2)
			rst.set_corner_radius_all(12)
			root_base.add_theme_stylebox_override("panel", rst)
			holder.add_child(root_base)
		8:
			var rock := Panel.new()
			rock.position = Vector2(34, 46)
			rock.size = Vector2(126, 40)
			rock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var rkst := StyleBoxFlat.new()
			rkst.bg_color = Color(0.38, 0.42, 0.46)
			rkst.border_color = Color(0.16, 0.18, 0.22)
			rkst.set_border_width_all(3)
			rkst.set_corner_radius_all(18)
			rock.add_theme_stylebox_override("panel", rkst)
			holder.add_child(rock)
