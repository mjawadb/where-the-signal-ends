class_name OverlookPOVController
extends Node
## Kontroler kamera POV Raka untuk seluruh bangku kayu di dunia (alun-alun, tepi sungai, bukit kabin, dan puncak utara).
## Transisi kamera mulus ke sudut pandang mata Raka dengan toleh kiri/kanan (A/D), dongak/tunduk (W/S), dan dialog sesuai waktu.

const POV_FOV := 56.0

const BENCH_CONFIGS := {
	"overlook": {
		"title": "PUNCAK HUTAN UTARA",
		"seat_pos": Vector3(2.0, 0.12, -46.2),
		"stand_pos": Vector3(2.0, 0.0, -45.15),
		"eye_pos": Vector3(2.0, 2.45, -45.45),
		"yaw": 180.0,
		"pitch": -7.2,
	},
	"bench_0": {
		"title": "BANGKU ALUN-ALUN BARAT",
		"seat_pos": Vector3(-3.4, 0.12, 36.2),
		"stand_pos": Vector3(-3.4, 0.0, 37.4),
		"eye_pos": Vector3(-3.4, 2.05, 35.6),
		"yaw": -22.0,
		"pitch": -6.0,
	},
	"bench_1": {
		"title": "BANGKU ALUN-ALUN TIMUR",
		"seat_pos": Vector3(3.4, 0.12, 36.2),
		"stand_pos": Vector3(3.4, 0.0, 37.4),
		"eye_pos": Vector3(3.4, 2.05, 35.6),
		"yaw": 22.0,
		"pitch": -6.0,
	},
	"bench_2": {
		"title": "TAMAN BARAT DESA",
		"seat_pos": Vector3(-11.0, 0.12, 40.6),
		"stand_pos": Vector3(-11.0, 0.0, 41.8),
		"eye_pos": Vector3(-11.0, 2.05, 40.0),
		"yaw": -28.0,
		"pitch": -6.0,
	},
	"bench_3": {
		"title": "TAMAN TIMUR DESA",
		"seat_pos": Vector3(15.5, 0.12, 40.6),
		"stand_pos": Vector3(15.5, 0.0, 41.8),
		"eye_pos": Vector3(15.5, 2.05, 40.0),
		"yaw": 28.0,
		"pitch": -6.0,
	},
	"bench_4": {
		"title": "BANGKU TEPI SUNGAI BARAT",
		"seat_pos": Vector3(-6.8, 0.12, 21.8),
		"stand_pos": Vector3(-6.8, 0.0, 23.0),
		"eye_pos": Vector3(-6.8, 2.15, 21.1),
		"yaw": -12.0,
		"pitch": -7.5,
	},
	"bench_5": {
		"title": "BANGKU TEPI SUNGAI TIMUR",
		"seat_pos": Vector3(7.2, 0.12, 21.8),
		"stand_pos": Vector3(7.2, 0.0, 23.0),
		"eye_pos": Vector3(7.2, 2.15, 21.1),
		"yaw": 12.0,
		"pitch": -7.5,
	},
	"bench_6": {
		"title": "TERAS BUKIT KABIN",
		"seat_pos": Vector3(-21.2, 0.12, -11.0),
		"stand_pos": Vector3(-21.2, 0.0, -9.7),
		"eye_pos": Vector3(-21.2, 2.25, -10.2),
		"yaw": 162.0,
		"pitch": -7.0,
	},
}

var _world: Node3D
var _player: CharacterBody3D
var _cam: Camera3D
var _hud: CanvasLayer

var _active: bool = false
var _transitioning: bool = false
var _can_exit: bool = false
var _dialogue_open: bool = false
var _exit_debounce: float = 0.0

var _current_title: String = "PUNCAK HUTAN UTARA"
var _cur_seat_pos: Vector3 = Vector3(2.0, 0.12, -46.2)
var _cur_stand_pos: Vector3 = Vector3(2.0, 0.0, -45.15)
var _cur_eye_pos: Vector3 = Vector3(2.0, 2.45, -45.45)
var _cur_base_yaw: float = 180.0
var _cur_base_pitch: float = -7.2

var _yaw_offset: float = 0.0
var _pitch_offset: float = 0.0
var _breath_time: float = 0.0

var _saved_cam_pos: Vector3 = Vector3.ZERO
var _saved_cam_rot: Vector3 = Vector3(-23.0, 0.0, 0.0)
var _saved_cam_fov: float = 34.0
var _on_finished: Callable = Callable()

# UI sinematik khusus POV
var _layer: CanvasLayer
var _top_bar: ColorRect
var _bot_bar: ColorRect
var _badge_panel: PanelContainer
var _badge_title: Label
var _badge_sub: Label
var _hint_panel: PanelContainer


func setup(p_world: Node3D, p_player: CharacterBody3D, p_cam: Camera3D, p_hud: CanvasLayer) -> void:
	_world = p_world
	_player = p_player
	_cam = p_cam
	_hud = p_hud
	_build_cinema_ui()


func is_active() -> bool:
	return _active


static func is_bench_prop(prop_id: String) -> bool:
	return BENCH_CONFIGS.has(prop_id)


static func get_phase_monologue(bench_id: String, phase: String, is_first_today: bool, relief: int) -> Array[String]:
	var bonus_txt := " (Stres -%d, Semangat +8)" % relief if is_first_today and relief > 0 else ""

	if bench_id == "overlook":
		match phase:
			"PAGI":
				if is_first_today:
					return [
						"Udara pagi di puncak ini dingin dan bersih banget, kabut tipis masih menggantung di sela pohon pinus.",
						"Dari bangku kayu ini hampir seluruh lembah desa kelihatan luas. Rasanya kepala jadi jauh lebih jernih.%s" % bonus_txt
					]
				return ["Angin pagi puncak bertiup sejuk. Enak sekali duduk diam sebentar melihat desa bangun pelan-pelan."]
			"SIANG":
				if is_first_today:
					return [
						"Di bawah teduhnya pinus puncak, angin siang terasa sejuk banget. Hutan, kabin, sampai desa di selatan kelihatan rapi.",
						"Di tempat tanpa sinyal seperti ini, pikiran justru terasa paling utuh.%s" % bonus_txt
					]
				return ["Siang yang tenang di puncak. Duduk sebentar di bangku kayu ini bikin bahu langsung rileks."]
			"SORE":
				if is_first_today:
					return [
						"Langit sore perlahan berubah keemasan di atas hamparan pinus dan danau.",
						"Dari bangku puncak ini, seluruh desa terlihat begitu damai tanpa bunyi notifikasi sama sekali.%s" % bonus_txt
					]
				return ["Angin sore bertiup lembut. Pemandangan senja dari bangku puncak ini benar-benar menenangkan."]
			_:
				if is_first_today:
					return [
						"Langit malam di puncak penuh bintang, sementara lampu-lampu kecil desa berkelip hangat di kejauhan.",
						"Malam tanpa sinyal dan tanpa dering pesan kerja rasanya damai sekali.%s" % bonus_txt
					]
				return ["Angin malam puncak bertiup sejuk. Melihat hamparan hutan gelap dan bintang dari bangku ini bikin hati adem."]

	if bench_id == "bench_4" or bench_id == "bench_5":
		match phase:
			"PAGI":
				return ["Suara aliran sungai di pagi hari terdengar jernih banget. Duduk di tepi air bikin pikiran ikut mengalir tenang.%s" % bonus_txt]
			"SIANG":
				return ["Gemericik sungai di siang hari terasa adem di telinga. Rasanya nggak pengen buru-buru ke mana-mana.%s" % bonus_txt]
			"SORE":
				return ["Cahaya sore memantul keemasan di permukaan sungai. Duduk santai di bangku ini rasanya jauh lebih nikmat daripada rapat sore di kantor.%s" % bonus_txt]
			_:
				return ["Air sungai tampak tenang di bawah cahaya lampu jembatan malam ini. Sunyi yang hangat dan menenangkan.%s" % bonus_txt]

	if bench_id == "bench_6":
		match phase:
			"PAGI":
				return ["Duduk di bangku halaman kabin pagi-pagi sambil menghirup bau embun dan kayu basah, rasanya lega sekali.%s" % bonus_txt]
			"SIANG":
				return ["Halaman Bukit Kabin terasa teduh di siang hari. Sinyal cuma tipis, tapi suasananya bikin betah berlama-lama.%s" % bonus_txt]
			"SORE":
				return ["Cahaya sore jatuh miring di halaman kabin bukit. Tempat sederhana begini ternyata cukup banget bikin tenang.%s" % bonus_txt]
			_:
				return ["Malam di teras bukit terasa sunyi dan nyaman. Cuma ada suara jangkrik, angin, dan cahaya hangat dari dalam kabin.%s" % bonus_txt]

	# Bangku-bangku di area Alun-Alun & Taman Desa
	match phase:
		"PAGI":
			return ["Pagi di alun-alun desa terasa hidup tapi nggak tergesa-gesa. Enak juga duduk sebentar memperhatikan aktivitas warga.%s" % bonus_txt]
		"SIANG":
			return ["Duduk di bangku desa siang-siang begini rasanya santai sekali. Nggak ada klakson macet, cuma angin dan suara dedaunan.%s" % bonus_txt]
		"SORE":
			return ["Sore di desa selalu punya warna langit yang hangat. Duduk diam di bangku taman ini bikin badan terasa ringan.%s" % bonus_txt]
		_:
			return ["Lampu-lampu jalan desa menyala hangat di malam hari. Duduk sebentar menikmati suasana malam yang tenang ini rasanya damai.%s" % bonus_txt]


func enter_bench_pov(bench_id: String, speaker: String, lines: Array, on_after_dialogue: Callable = Callable(), on_stand_up: Callable = Callable()) -> void:
	var cfg: Dictionary = BENCH_CONFIGS.get(bench_id, BENCH_CONFIGS["overlook"])
	_current_title = str(cfg.get("title", "PUNCAK HUTAN UTARA"))
	_cur_seat_pos = cfg.get("seat_pos", Vector3(2.0, 0.12, -46.2))
	_cur_stand_pos = cfg.get("stand_pos", Vector3(2.0, 0.0, -45.15))
	_cur_eye_pos = cfg.get("eye_pos", Vector3(2.0, 2.45, -45.45))
	_cur_base_yaw = float(cfg.get("yaw", 180.0))
	_cur_base_pitch = float(cfg.get("pitch", -7.2))
	enter_pov(speaker, lines, on_after_dialogue, on_stand_up)


func enter_pov(speaker: String, lines: Array, on_after_dialogue: Callable = Callable(), on_stand_up: Callable = Callable()) -> void:
	if _active or _transitioning or not is_instance_valid(_cam) or not is_instance_valid(_player):
		return
	var typed_lines: Array[String] = []
	for line in lines:
		typed_lines.append(str(line))

	_active = true
	_transitioning = true
	_can_exit = false
	_dialogue_open = false
	_exit_debounce = 0.0
	_yaw_offset = 0.0
	_pitch_offset = 0.0
	_breath_time = 0.0
	_on_finished = on_stand_up

	_saved_cam_pos = _cam.global_position
	_saved_cam_rot = _cam.rotation_degrees
	_saved_cam_fov = _cam.fov

	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)
	_player.global_position = _cur_seat_pos

	_update_badge_text()
	_layer.visible = true
	_top_bar.modulate.a = 0.0
	_bot_bar.modulate.a = 0.0
	_badge_panel.modulate.a = 0.0
	_hint_panel.modulate.a = 0.0
	_hint_panel.visible = false

	var hud_root := _get_hud_root()
	if hud_root != null:
		var htw := create_tween()
		htw.tween_property(hud_root, "modulate:a", 0.0, 0.35)

	AudioManager.play_sfx("interact", -6.0, 0.04)

	var target_rot := Vector3(_cur_base_pitch, _cur_base_yaw, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "global_position", _cur_eye_pos, 1.10)
	tw.tween_property(_cam, "rotation_degrees", target_rot, 1.10)
	tw.tween_property(_cam, "fov", POV_FOV, 1.10)
	tw.tween_property(_top_bar, "modulate:a", 1.0, 0.75)
	tw.tween_property(_bot_bar, "modulate:a", 1.0, 0.75)
	tw.tween_property(_badge_panel, "modulate:a", 1.0, 0.85)

	var hide_tw := create_tween()
	hide_tw.tween_interval(0.50)
	hide_tw.tween_callback(func():
		if is_instance_valid(_player) and _active:
			_player.visible = false
	)

	tw.chain().tween_callback(func():
		_transitioning = false
		if not typed_lines.is_empty():
			_dialogue_open = true
			GameManager.show_dialogue(speaker, typed_lines, func():
				_dialogue_open = false
				_exit_debounce = 0.28
				_can_exit = true
				_show_exit_hint()
				if on_after_dialogue.is_valid():
					on_after_dialogue.call()
			)
		else:
			_exit_debounce = 0.25
			_can_exit = true
			_show_exit_hint()
			if on_after_dialogue.is_valid():
				on_after_dialogue.call()
	)


func exit_pov() -> void:
	if not _active or _transitioning:
		return

	_transitioning = true
	_can_exit = false
	AudioManager.play_sfx("interact", -7.0, 0.05)

	if is_instance_valid(_player):
		_player.global_position = _cur_stand_pos
		_player.visible = true

	var target_follow := Vector3(
		clampf(_cur_stand_pos.x, -43.0, 43.0),
		5.4,
		clampf(_cur_stand_pos.z + 11.2, -49.0, 66.5)
	)

	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "global_position", target_follow, 0.88)
	tw.tween_property(_cam, "rotation_degrees", _saved_cam_rot, 0.88)
	tw.tween_property(_cam, "fov", _saved_cam_fov, 0.88)
	tw.tween_property(_top_bar, "modulate:a", 0.0, 0.45)
	tw.tween_property(_bot_bar, "modulate:a", 0.0, 0.45)
	tw.tween_property(_badge_panel, "modulate:a", 0.0, 0.35)
	tw.tween_property(_hint_panel, "modulate:a", 0.0, 0.30)

	var hud_root := _get_hud_root()
	if hud_root != null:
		tw.tween_property(hud_root, "modulate:a", 1.0, 0.55)

	tw.chain().tween_callback(func():
		_layer.visible = false
		_hint_panel.visible = false
		_transitioning = false
		_active = false
		if is_instance_valid(_player):
			_player.set_physics_process(true)
			_player.set_process_unhandled_input(true)
		if _on_finished.is_valid():
			var cb := _on_finished
			_on_finished = Callable()
			cb.call()
	)


func _process(delta: float) -> void:
	if not _active or _transitioning:
		return

	if _exit_debounce > 0.0:
		_exit_debounce = maxf(0.0, _exit_debounce - delta)

	_breath_time += delta
	if not _dialogue_open and not GameManager.is_ui_locked:
		var look_x := Input.get_axis("move_right", "move_left")
		var look_y := Input.get_axis("move_down", "move_up")
		_yaw_offset = clampf(_yaw_offset + look_x * 38.0 * delta, -46.0, 46.0)
		_pitch_offset = clampf(_pitch_offset + look_y * 22.0 * delta, -12.0, 14.0)

	var breath_y := sin(_breath_time * 1.15) * 0.025
	var breath_pitch := sin(_breath_time * 0.85) * 0.25
	_cam.global_position = _cur_eye_pos + Vector3(0.0, breath_y, 0.0)
	_cam.rotation_degrees = Vector3(
		_cur_base_pitch + _pitch_offset + breath_pitch,
		_cur_base_yaw + _yaw_offset,
		0.0
	)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _transitioning or _dialogue_open or not _can_exit or _exit_debounce > 0.0:
		return
	if GameManager.is_ui_locked:
		return

	var pressed_exit := false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		pressed_exit = true
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_E or key == KEY_SPACE or key == KEY_ESCAPE:
			pressed_exit = true

	if pressed_exit:
		get_viewport().set_input_as_handled()
		exit_pov()


func _show_exit_hint() -> void:
	_hint_panel.visible = true
	_hint_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_hint_panel, "modulate:a", 1.0, 0.35)


func _update_badge_text() -> void:
	if not is_instance_valid(_badge_sub):
		return
	var phase_label := "Pagi Sejuk"
	match GameManager.day_phase:
		"SIANG":
			phase_label = "Siang Cerah"
		"SORE":
			phase_label = "Senja Keemasan"
		"MALAM":
			phase_label = "Malam Berbintang"
		_:
			phase_label = "Pagi Sejuk"
	_badge_title.text = "%s  |  POV RAKA" % _current_title
	_badge_sub.text = "Hari ke-%d  |  %s (%s)" % [GameManager.current_day, phase_label, GameManager.signal_strength]


func _get_hud_root() -> Control:
	if not is_instance_valid(_hud):
		return null
	return _hud.get_node_or_null("Root") as Control


func _build_cinema_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "OverlookPOVLayer"
	_layer.layer = 12
	_layer.visible = false
	add_child(_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)

	_top_bar = ColorRect.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_bottom = 46.0
	_top_bar.color = Color(0.07, 0.06, 0.05, 0.72)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top_bar)

	_bot_bar = ColorRect.new()
	_bot_bar.anchor_left = 0.0
	_bot_bar.anchor_right = 1.0
	_bot_bar.anchor_top = 1.0
	_bot_bar.anchor_bottom = 1.0
	_bot_bar.offset_top = -54.0
	_bot_bar.color = Color(0.07, 0.06, 0.05, 0.76)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bot_bar)

	_badge_panel = PanelContainer.new()
	_badge_panel.anchor_left = 0.0
	_badge_panel.anchor_top = 0.0
	_badge_panel.offset_left = 24.0
	_badge_panel.offset_top = 60.0
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color(0.11, 0.13, 0.16, 0.78)
	badge_sb.border_color = Color(0.95, 0.82, 0.45, 0.90)
	badge_sb.set_border_width_all(2)
	badge_sb.set_corner_radius_all(12)
	badge_sb.content_margin_left = 14.0
	badge_sb.content_margin_right = 14.0
	badge_sb.content_margin_top = 8.0
	badge_sb.content_margin_bottom = 8.0
	_badge_panel.add_theme_stylebox_override("panel", badge_sb)
	root.add_child(_badge_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	_badge_panel.add_child(bv)

	_badge_title = Label.new()
	_badge_title.add_theme_font_size_override("font_size", 13)
	_badge_title.add_theme_color_override("font_color", Color(0.98, 0.87, 0.50, 1.0))
	bv.add_child(_badge_title)

	_badge_sub = Label.new()
	_badge_sub.add_theme_font_size_override("font_size", 12)
	_badge_sub.add_theme_color_override("font_color", Color(0.93, 0.95, 0.96, 0.94))
	bv.add_child(_badge_sub)

	_hint_panel = PanelContainer.new()
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -310.0
	_hint_panel.offset_right = 310.0
	_hint_panel.offset_top = -44.0
	_hint_panel.offset_bottom = -10.0
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint_sb := StyleBoxFlat.new()
	hint_sb.bg_color = Color(0.16, 0.14, 0.11, 0.88)
	hint_sb.border_color = Color(0.95, 0.82, 0.45, 0.85)
	hint_sb.set_border_width_all(2)
	hint_sb.set_corner_radius_all(14)
	hint_sb.content_margin_left = 16.0
	hint_sb.content_margin_right = 16.0
	hint_sb.content_margin_top = 4.0
	hint_sb.content_margin_bottom = 4.0
	_hint_panel.add_theme_stylebox_override("panel", hint_sb)
	root.add_child(_hint_panel)

	var hint_lbl := Label.new()
	hint_lbl.text = "[A / D] Toleh Kiri-Kanan   |   [W / S] Dongak   |   [E / Spasi / Esc] Berdiri"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84, 1.0))
	_hint_panel.add_child(hint_lbl)
