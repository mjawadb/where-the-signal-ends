extends CanvasLayer
## Serangan Pop-up Notifikasi Kaget Bos (ala Beat the Ads!)
## Dilengkapi screen shake saat notif muncul & efek dizzy (pusing) sebelum balik normal.

const BOSS_AVATAR := preload("res://assets/art/characters/avatar_boss.png")

@onready var root_control: Control = %PopupRoot
@onready var glitch_backdrop: ColorRect = %GlitchBackdrop
@onready var top_alert_bar: PanelContainer = %TopAlertBar
@onready var timer_bar: ProgressBar = %PanicTimerBar
@onready var status_label: Label = %StatusLabel
@onready var popup_container: Control = %PopupContainer

var _active: bool = false
var _in_dizzy_phase: bool = false
var _time_left: float = 10.0
var _max_time: float = 10.0
var _remaining_to_spawn: int = 0
var _spawn_cooldown: float = 0.0
var _shake_timer: float = 0.0
var _callback: Callable = Callable()
var _rng := RandomNumberGenerator.new()
var _airplane_button: Button

const SPAM_MESSAGES: Array[Dictionary] = [
	{
		"header": "BOS (PAK HENDRA) • 4G",
		"title": "REVISI SLIDE SEKARANG!!",
		"sub": "\"Katanya cuti, laptop kan dibawa??\"",
		"color": Color(1.0, 0.56, 0.08)
	},
	{
		"header": "INCOMING CALL • KANTOR",
		"title": "MISSED CALL (5) KANTOR!",
		"sub": "Bos menelpon berkali-kali...",
		"color": Color(0.95, 0.22, 0.62)
	},
	{
		"header": "CALENDAR ALERT • URGENT",
		"title": "MEETING DADAKAN 5 MENIT LAGI!",
		"sub": "Semua tim wajib hadir sekarang!",
		"color": Color(0.92, 0.22, 0.20)
	},
	{
		"header": "GRUP KANTOR (99+)",
		"title": "P! P! HALO?! DIBACA DOANG?!",
		"sub": "Tolong cek file laporan Q4 dong!",
		"color": Color(0.98, 0.45, 0.05)
	},
	{
		"header": "EMAIL PRIORITAS TINGGI",
		"title": "FILE LAPORAN DI MANA?!",
		"sub": "Klien nunggu 10 menit lagi!",
		"color": Color(0.50, 0.20, 0.78)
	},
	{
		"header": "CHAT KERJA • @ALL",
		"title": "REVISI FINAL_V9_FIX_BANGET!",
		"sub": "\"Cuma ganti warna tombol dikit kok!\"",
		"color": Color(0.16, 0.56, 0.76)
	},
	{
		"header": "DEADLINE MENDADAK!",
		"title": "PRESENTASI DIMAJUIN JAM INI!",
		"sub": "Buka laptop di mobil juga bisa kan?!",
		"color": Color(0.84, 0.18, 0.34)
	},
	{
		"header": "VOICE NOTE BOS (03:42)",
		"title": "TOLONG CEK SPREADSHEET!!",
		"sub": "Jangan lupa update KPI sebelum makan!",
		"color": Color(0.76, 0.42, 0.12)
	}
]


func _ready() -> void:
	_rng.randomize()
	root_control.visible = false
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	_build_airplane_button()
	GameManager.boss_popup_requested.connect(_start_attack)


func _build_airplane_button() -> void:
	_airplane_button = Button.new()
	_airplane_button.name = "AirplaneButton"
	_airplane_button.text = "  AKTIFKAN MODE PESAWAT (Blokir Semua Spam! -10 Stres)  "
	_airplane_button.custom_minimum_size = Vector2(440, 44)
	_airplane_button.anchor_left = 0.5
	_airplane_button.anchor_right = 0.5
	_airplane_button.anchor_top = 1.0
	_airplane_button.anchor_bottom = 1.0
	_airplane_button.offset_left = -240.0
	_airplane_button.offset_right = 240.0
	_airplane_button.offset_top = -72.0
	_airplane_button.offset_bottom = -26.0
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.22, 0.62, 0.92)
	s.border_color = Color(0.08, 0.08, 0.08)
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	_airplane_button.add_theme_stylebox_override("normal", s)
	var sh := s.duplicate() as StyleBoxFlat
	sh.bg_color = Color(0.30, 0.72, 0.98)
	_airplane_button.add_theme_stylebox_override("hover", sh)
	_airplane_button.add_theme_color_override("font_color", Color.WHITE)
	_airplane_button.add_theme_font_size_override("font_size", 15)
	_airplane_button.visible = false
	_airplane_button.pressed.connect(_on_airplane_pressed)
	root_control.add_child(_airplane_button)


func _on_airplane_pressed() -> void:
	if not _active:
		return
	AudioManager.play_sfx("pickup", -2.0, 0.02)
	_active = false
	_in_dizzy_phase = false
	_remaining_to_spawn = 0
	top_alert_bar.visible = false
	_airplane_button.visible = false
	popup_container.position = Vector2.ZERO
	for child in popup_container.get_children():
		popup_container.remove_child(child)
		child.queue_free()
	GameManager.change_stress(-10)
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	AudioManager.duck_bgm(false)
	GameManager.is_ui_locked = false
	root_control.visible = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call(true)


func _set_shader_params(glitch: float, shake: float, dizzy: float, tint: float) -> void:
	var mat := glitch_backdrop.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("glitch_strength", glitch)
	mat.set_shader_parameter("shake_strength", shake)
	mat.set_shader_parameter("dizzy_strength", dizzy)
	mat.set_shader_parameter("tint_strength", tint)


func _start_attack(popup_count: int, duration: float, callback: Callable) -> void:
	if _active or _in_dizzy_phase:
		return
	_active = true
	_in_dizzy_phase = false
	_max_time = duration
	_time_left = duration
	_callback = callback
	GameManager.is_ui_locked = true

	for child in popup_container.get_children():
		popup_container.remove_child(child)
		child.queue_free()

	root_control.visible = true
	top_alert_bar.visible = true
	_airplane_button.visible = GameManager.airplane_mode_unlocked or GameManager.current_day >= 5
	popup_container.position = Vector2.ZERO
	_set_shader_params(1.0, 0.014, 0.0, 0.34)
	AudioManager.duck_bgm(true)

	timer_bar.max_value = _max_time
	timer_bar.value = _time_left

	_remaining_to_spawn = 0
	_spawn_cooldown = 0.0

	var count := maxi(1, popup_count)
	for i in count:
		_spawn_one_popup(i, count)

	_update_status()
	_trigger_notif_shake(0.55)


func _process(delta: float) -> void:
	if not _active:
		return

	_time_left -= delta
	timer_bar.value = maxf(0.0, _time_left)

	# Efek shake layar berkurang halus setelah ledakan notif, plus getar halus terus-menerus selama masih ada spam
	var mat := glitch_backdrop.material as ShaderMaterial
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var intensity := (_shake_timer / 0.45)
		popup_container.position = Vector2(
			_rng.randf_range(-12.0, 12.0) * intensity,
			_rng.randf_range(-8.0, 8.0) * intensity
		)
		if mat:
			mat.set_shader_parameter("shake_strength", 0.015 * intensity + 0.002)
	else:
		# Getaran halus seperti HP terus bergetar selama masih ada pop-up terbuka
		popup_container.position = Vector2(
			_rng.randf_range(-1.8, 1.8),
			_rng.randf_range(-1.2, 1.2)
		)
		if mat:
			mat.set_shader_parameter("shake_strength", 0.0022)

	if _time_left <= 0.0:
		_finish_attack(false)


func _spawn_one_popup(idx: int = 0, total: int = 1) -> void:
	var data: Dictionary = SPAM_MESSAGES[_rng.randi_range(0, SPAM_MESSAGES.size() - 1)]

	var win := PanelContainer.new()
	win.custom_minimum_size = Vector2(368, 150)

	var style := StyleBoxFlat.new()
	style.bg_color = data["color"]
	style.border_color = Color(0.08, 0.08, 0.08)
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 8
	style.shadow_offset = Vector2(5, 5)
	win.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	win.add_child(vbox)

	# Header putih + tombol [X] merah besar
	var header_bg := PanelContainer.new()
	var hstyle := StyleBoxFlat.new()
	hstyle.bg_color = Color(0.98, 0.98, 0.96)
	hstyle.border_color = Color(0.08, 0.08, 0.08)
	hstyle.border_width_bottom = 3
	hstyle.corner_radius_top_left = 8
	hstyle.corner_radius_top_right = 8
	hstyle.content_margin_left = 10
	hstyle.content_margin_right = 6
	hstyle.content_margin_top = 4
	hstyle.content_margin_bottom = 4
	header_bg.add_theme_stylebox_override("panel", hstyle)
	vbox.add_child(header_bg)

	var hbox := HBoxContainer.new()
	header_bg.add_child(hbox)

	var hlabel := Label.new()
	hlabel.text = data["header"]
	hlabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hlabel.add_theme_color_override("font_color", Color(0.12, 0.12, 0.12))
	hlabel.add_theme_font_size_override("font_size", 13)
	hbox.add_child(hlabel)

	var close_btn := Button.new()
	close_btn.text = " X "
	close_btn.custom_minimum_size = Vector2(34, 26)
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.95, 0.18, 0.18)
	bstyle.border_color = Color(0.08, 0.08, 0.08)
	bstyle.set_border_width_all(2)
	bstyle.set_corner_radius_all(5)
	close_btn.add_theme_stylebox_override("normal", bstyle)
	var bhover := bstyle.duplicate() as StyleBoxFlat
	bhover.bg_color = Color(1.0, 0.35, 0.35)
	close_btn.add_theme_stylebox_override("hover", bhover)
	close_btn.add_theme_color_override("font_color", Color.WHITE)
	close_btn.pressed.connect(_on_popup_closed.bind(win))
	hbox.add_child(close_btn)

	# Body pesan spam (dengan Avatar Bos di kiri!)
	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 12)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 8)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	vbox.add_child(body_margin)

	var body_hbox := HBoxContainer.new()
	body_hbox.add_theme_constant_override("separation", 10)
	body_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	body_margin.add_child(body_hbox)

	var boss_icon := TextureRect.new()
	boss_icon.texture = BOSS_AVATAR
	boss_icon.custom_minimum_size = Vector2(68, 64)
	boss_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body_hbox.add_child(boss_icon)

	var body_vbox := VBoxContainer.new()
	body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	body_hbox.add_child(body_vbox)

	var title_lbl := Label.new()
	title_lbl.text = data["title"]
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.08))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.add_theme_font_size_override("font_size", 18)
	body_vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = data["sub"]
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.85))
	sub_lbl.add_theme_font_size_override("font_size", 13)
	body_vbox.add_child(sub_lbl)

	var vp_size := get_viewport().get_visible_rect().size
	var max_x := maxf(100.0, vp_size.x - 410.0)
	var max_y := maxf(140.0, vp_size.y - 230.0)
	var cols := maxi(2, mini(3, total))
	var rows := maxi(1, int(ceil(float(total) / float(cols))))
	var col_idx := idx % cols
	var row_idx := int(idx / cols) % rows
	var cell_w := (max_x - 50.0) / float(cols)
	var cell_h := (max_y - 80.0) / float(rows)
	var base_x := 50.0 + col_idx * cell_w + _rng.randf_range(0.0, maxf(16.0, cell_w - 60.0))
	var base_y := 80.0 + row_idx * cell_h + _rng.randf_range(0.0, maxf(16.0, cell_h - 40.0))
	win.position = Vector2(clampf(base_x, 45.0, max_x), clampf(base_y, 78.0, max_y))
	win.scale = Vector2(0.18, 0.18)
	win.pivot_offset = Vector2(184, 75)

	popup_container.add_child(win)

	# Animasi pop-in beruntun cepat namun semua langsung terhitung & tampak di layar!
	var delay := float(idx) * 0.06
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func(): AudioManager.play_sfx("boss_notif", -2.0, 0.09))
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(win, "scale", Vector2.ONE, 0.16)

	_update_status()


func _on_popup_closed(win: Control) -> void:
	if not _active:
		return
	AudioManager.play_sfx("popup_close", -2.0, 0.08)
	# Hapus langsung dari tree agar get_child_count() langsung 0 saat pop-up terakhir ditutup (FIX BUG "Sisa: 1"!)
	if is_instance_valid(win):
		if win.get_parent() == popup_container:
			popup_container.remove_child(win)
		win.queue_free()

	_trigger_notif_shake(0.14)
	_update_status()

	if popup_container.get_child_count() == 0 and _remaining_to_spawn == 0:
		_finish_attack(true)


func _update_status() -> void:
	var active_count := popup_container.get_child_count()
	status_label.text = "SPAM BOS MENYERANG! KLIK [X] UNTUK TUTUP! (Sisa: %d)" % active_count


func _trigger_notif_shake(duration: float) -> void:
	_shake_timer = maxf(_shake_timer, duration)


func _finish_attack(success: bool) -> void:
	_active = false
	_in_dizzy_phase = true
	top_alert_bar.visible = false
	_airplane_button.visible = false
	popup_container.position = Vector2.ZERO

	for child in popup_container.get_children():
		popup_container.remove_child(child)
		child.queue_free()

	if success:
		GameManager.change_stress(5)
	else:
		GameManager.change_stress(15)

	# FASE DIZZY (Pusing berputar + berbayang ganda) selama ~2.1 detik lalu pulih mulus ke normal!
	AudioManager.play_sfx("dizzy", -3.0, 0.02)
	var mat := glitch_backdrop.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("shake_strength", 0.0)
		var tw := create_tween()
		# 1. Glitch cepat berubah jadi pusing (dizzy puncak 1.0)
		tw.set_parallel(true)
		tw.tween_property(mat, "shader_parameter/glitch_strength", 0.0, 0.35)
		tw.tween_property(mat, "shader_parameter/tint_strength", 0.0, 0.45)
		tw.tween_property(mat, "shader_parameter/dizzy_strength", 1.0, 0.30).set_trans(Tween.TRANS_SINE)
		# 2. Tahan pusing sebentar (0.65s), lalu perlahan pulih kembali normal (1.25s)
		tw.chain().tween_interval(0.65)
		tw.chain().tween_property(mat, "shader_parameter/dizzy_strength", 0.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(_on_dizzy_recovered.bind(success))
	else:
		_on_dizzy_recovered(success)


func _on_dizzy_recovered(success: bool) -> void:
	_in_dizzy_phase = false
	root_control.visible = false
	_set_shader_params(0.0, 0.0, 0.0, 0.0)
	AudioManager.duck_bgm(false)
	GameManager.is_ui_locked = false

	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call(success)
