class_name EndingSequenceUI
extends CanvasLayer
## Sistem 3 Ending Multi-Slide Hari ke-7 berdasarkan Skor Stres Akhir:
##   - GOOD ENDING (< 25%)     : Sinyal Hati Terhubung (Back to Basic!)
##   - NEUTRAL ENDING (25-60%) : Kembali Lebih Bijak
##   - BAD ENDING (> 60%)      : Terjebak di Dalam Sinyal (Burnout Warning)

const PORT_HAPPY := preload("res://assets/art/characters/port_mc_happy.png")
const PORT_NEUTRAL := preload("res://assets/art/characters/port_mc_neutral.png")
const PORT_STRESSED := preload("res://assets/art/characters/port_mc_stressed.png")

const IMG_SAWAH := preload("res://assets/art/ui/laptop/dest_sawah.jpg")
const IMG_DANAU := preload("res://assets/art/ui/laptop/dest_danau.jpg")
const IMG_PINUS := preload("res://assets/art/ui/laptop/dest_pinus.jpg")
const IMG_VAN := preload("res://assets/art/ui/laptop/van_rental.jpg")

var _slides: Array[Dictionary] = []
var _slide_idx: int = 0
var _ending_tier: String = "NEUTRAL"

var _bg: ColorRect
var _scene_tex: TextureRect
var _tint_rect: ColorRect
var _portrait: TextureRect
var _badge_lbl: Label
var _title_lbl: Label
var _body_lbl: Label
var _stats_lbl: Label
var _next_btn: Button
var _replay_btn: Button


func start_ending(stress_override: int = -1) -> void:
	layer = 55
	GameManager.is_ui_locked = true
	var final_stress := GameManager.stress if stress_override < 0 else stress_override
	_prepare_ending_data(final_stress)
	_build_ui()
	_show_slide(0)


func _prepare_ending_data(final_stress: int) -> void:
	_slides.clear()
	if final_stress < 25:
		_ending_tier = "GOOD"
		AudioManager.play_sfx("pickup", -2.0, 0.0)
		_slides = [
			{
				"img": IMG_DANAU,
				"tint": Color(1.0, 0.92, 0.72, 0.16),
				"port": PORT_HAPPY,
				"badge": "GOOD ENDING  (Stres Akhir: %d%% < 25%%)" % final_stress,
				"color": Color(0.22, 0.72, 0.42),
				"title": "Pagi Terakhir di Desa Tanpa Sinyal",
				"body": "Dito, Pak Budi, Bu Sari, Pak RT, dan Bang Jaka melepas kepergian Raka di tepi jalan desa. Tidak ada raut tegang di wajah Raka—hanya senyum tulus setelah 7 hari benar-benar hidup di dunia nyata.",
			},
			{
				"img": IMG_VAN,
				"tint": Color(0.98, 0.88, 0.65, 0.14),
				"port": PORT_HAPPY,
				"badge": "GOOD ENDING  •  BACK TO BASIC",
				"color": Color(0.22, 0.72, 0.42),
				"title": "Ponsel Dimatikan, Pikiran Terbebaskan",
				"body": "Saat van melaju meninggalkan sawah dan sinyal 4G kembali muncul di perbatasan kota, Raka tidak lagi panik meraih ponselnya. Buku Jurnal Cutinya tersimpan hangat di dashboard.",
			},
			{
				"img": IMG_SAWAH,
				"tint": Color(0.96, 0.90, 0.70, 0.14),
				"port": PORT_HAPPY,
				"badge": "GOOD ENDING: SINYAL HATI TERHUBUNG",
				"color": Color(0.22, 0.72, 0.42),
				"title": "Pulang Sebagai Manusia yang Utuh",
				"body": "Kembali ke kota bukan lagi mimpi buruk. Raka kini tahu batas sehat antara kerja dan hidup—kadang untuk benar-benar terhubung dengan diri sendiri, kita perlu memutus sinyal sejenak.",
			},
		]
	elif final_stress <= 60:
		_ending_tier = "NEUTRAL"
		AudioManager.play_sfx("interact", -3.0, 0.0)
		_slides = [
			{
				"img": IMG_PINUS,
				"tint": Color(0.68, 0.78, 0.92, 0.22),
				"port": PORT_NEUTRAL,
				"badge": "ENDING BIASA  (Stres Akhir: %d%% | 25%%–60%%)" % final_stress,
				"color": Color(0.88, 0.64, 0.16),
				"title": "Perpisahan yang Tenang Namun Singkat",
				"body": "Raka berpamitan kepada warga desa dengan perasaan jauh lebih lega dibanding hari pertama, meski sebagian pikirannya masih teringat tumpukan tugas di kantor.",
			},
			{
				"img": IMG_VAN,
				"tint": Color(0.65, 0.72, 0.84, 0.26),
				"port": PORT_NEUTRAL,
				"badge": "ENDING BIASA  •  SELANGKAH LEBIH TENANG",
				"color": Color(0.88, 0.64, 0.16),
				"title": "Sinyal 4G Mulai Kembali...",
				"body": "Begitu keluar dari bukit, deretan notifikasi kantor kembali berdenting. Raka sempat tertegun, lalu menarik napas panjang dan memutuskan membisukan grup kerja di luar jam kantor.",
			},
			{
				"img": IMG_SAWAH,
				"tint": Color(0.75, 0.80, 0.86, 0.22),
				"port": PORT_NEUTRAL,
				"badge": "NEUTRAL ENDING: KEMBALI LEBIH BIJAK",
				"color": Color(0.88, 0.64, 0.16),
				"title": "Belum Sempurna, Tapi Sudah Berubah",
				"body": "Cuti 7 hari ini membuka matanya. Tips untuk Good Ending (< 25% Stres): rajin menulis Jurnal di Kabin, memancing 2x sehari, latihan napas teh hangat, dan kalahkan spam bos!",
			},
		]
	else:
		_ending_tier = "BAD"
		AudioManager.play_sfx("boss_notif", -1.5, 0.04)
		_slides = [
			{
				"img": IMG_VAN,
				"tint": Color(0.28, 0.16, 0.18, 0.50),
				"port": PORT_STRESSED,
				"badge": "BAD ENDING  (Stres Akhir: %d%% > 60%%)" % final_stress,
				"color": Color(0.86, 0.22, 0.22),
				"title": "Cuti Berakhir Sebelum Sempat Bernapas",
				"body": "Tujuh hari berlalu begitu cepat, namun bahu Raka tetap kaku dan matanya lelah. Spam kantor dan tekanan sepanjang perjalanan tidak pernah benar-benar ia lepaskan.",
			},
			{
				"img": IMG_PINUS,
				"tint": Color(0.20, 0.14, 0.18, 0.56),
				"port": PORT_STRESSED,
				"badge": "BAD ENDING  •  NOTIFIKASI 99+",
				"color": Color(0.86, 0.22, 0.22),
				"title": "Kembali Menepi Membuka Laptop...",
				"body": "Baru beberapa kilometer meninggalkan desa, 99+ pesan revisi membanjiri layar HP. Tanpa sadar, Raka menepikan van di bahu jalan dan kembali membuka spreadsheet di tengah jalan.",
			},
			{
				"img": IMG_DANAU,
				"tint": Color(0.18, 0.14, 0.16, 0.62),
				"port": PORT_STRESSED,
				"badge": "BAD ENDING: TERJEBAK DI DALAM SINYAL",
				"color": Color(0.86, 0.22, 0.22),
				"title": "Liburan Tak Berarti Jika Pikiran Tetap di Kantor",
				"body": "Coba ulangi cuti 7 harimu! Manfaatkan Jurnal Kabin tiap hari, latihan napas teh hangat, memancing 2x sehari, dan capai skor target saat Bos melakukan spam agar stresmu turun di bawah 25%!",
			},
		]


func _show_slide(idx: int) -> void:
	_slide_idx = idx
	var data: Dictionary = _slides[idx]
	_scene_tex.texture = data["img"]
	_tint_rect.color = data["tint"]
	_portrait.texture = data["port"]
	_badge_lbl.text = "%s   (%d/%d)" % [str(data["badge"]), idx + 1, _slides.size()]
	var col: Color = data["color"]
	_badge_lbl.add_theme_color_override("font_color", col)
	_title_lbl.text = str(data["title"])
	_body_lbl.text = str(data["body"])

	var is_last := (idx >= _slides.size() - 1)
	_stats_lbl.visible = is_last
	_next_btn.visible = not is_last
	_replay_btn.visible = is_last

	if is_last:
		_stats_lbl.text = "Laporan Cuti 7 Hari  |  Jurnal Ditulis: %d Hari  |  Ikan Dipancing: %d  |  Spam Bos Terhalau: %d  |  Sesi Napas: %d" % [
			GameManager.journal_entries.size(),
			GameManager.total_fish_caught,
			GameManager.total_boss_wins,
			GameManager.total_breath_sessions,
		]
	if _ending_tier == "BAD" and idx == 1:
		AudioManager.play_sfx("boss_notif", -2.0, 0.08)


func _build_ui() -> void:
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.06, 0.07, 0.10, 1.0)
	add_child(_bg)

	_scene_tex = TextureRect.new()
	_scene_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.add_child(_scene_tex)

	_tint_rect = ColorRect.new()
	_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.add_child(_tint_rect)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -430.0
	card.offset_right = 430.0
	card.offset_top = -275.0
	card.offset_bottom = -28.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.97, 0.95, 0.90, 0.96)
	st.border_color = Color(0.10, 0.10, 0.12)
	st.set_border_width_all(5)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", st)
	_bg.add_child(card)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	card.add_child(h)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(118, 118)
	port_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.90, 0.88, 0.82)
	pst.border_color = Color(0.10, 0.10, 0.12)
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(10)
	port_frame.add_theme_stylebox_override("panel", pst)
	h.add_child(port_frame)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port_frame.add_child(_portrait)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)

	_badge_lbl = Label.new()
	_badge_lbl.add_theme_font_size_override("font_size", 14)
	v.add_child(_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(0.10, 0.10, 0.12))
	v.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 15)
	_body_lbl.add_theme_color_override("font_color", Color(0.20, 0.22, 0.24))
	v.add_child(_body_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 12)
	_stats_lbl.add_theme_color_override("font_color", Color(0.26, 0.42, 0.30))
	v.add_child(_stats_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	v.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut Epilog ->"
	_next_btn.custom_minimum_size = Vector2(180, 40)
	_next_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_show_slide(_slide_idx + 1)
	)
	btn_row.add_child(_next_btn)

	_replay_btn = Button.new()
	_replay_btn.text = "Main Ulang Dari Hari ke-1"
	_replay_btn.custom_minimum_size = Vector2(230, 40)
	_replay_btn.pressed.connect(func():
		GameManager.is_ui_locked = false
		GameManager.current_day = 1
		GameManager.stress = 85
		GameManager.energy = 80
		GameManager.airplane_mode_unlocked = false
		get_tree().change_scene_to_file("res://scenes/world/day1_room.tscn")
	)
	btn_row.add_child(_replay_btn)
