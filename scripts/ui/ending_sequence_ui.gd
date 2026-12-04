class_name EndingSequenceUI
extends CanvasLayer
## Sistem 3 Ending Multi-Slide Hari ke-7 menggunakan ComicCutscene Sinematik + Kartu Statistik Akhir:
##   - GOOD ENDING (< 25%)     : Sinyal Hati Terhubung (Back to Basic!)
##   - NEUTRAL ENDING (25-60%) : Kembali Lebih Bijak
##   - BAD ENDING (> 60%)      : Terjebak di Dalam Sinyal (Burnout Warning)

var _panels: Array[Dictionary] = []
var _ending_tier: String = "NEUTRAL"
var _badge_text: String = ""
var _badge_color: Color = Color.WHITE
var _closing_title: String = ""
var _closing_body: String = ""


func start_ending(stress_override: int = -1) -> void:
	layer = 55
	GameManager.is_ui_locked = true
	var final_stress := GameManager.stress if stress_override < 0 else stress_override
	_prepare_ending_data(final_stress)

	var intro_black := ColorRect.new()
	intro_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_black.color = Color(0.02, 0.02, 0.03, 0.0)
	add_child(intro_black)
	var pre_tw := create_tween()
	pre_tw.tween_property(intro_black, "color:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	await pre_tw.finished

	# 1. Putar 3 panel komik sinematik (full-frame + subtitle)
	var cutscene := ComicCutscene.new()
	cutscene.layer = 56
	add_child(cutscene)
	# keep_black_at_end = true agar berakhir mulus di layar gelap sebelum kartu statistik muncul
	await cutscene.play_sequence(_panels, true)

	# 2. Tampilkan Kartu Epilog & Laporan Statistik 7 Hari + Tombol Replay di atas layar gelap terlebih dahulu
	GameManager.is_ui_locked = true
	_show_epilogue_summary(cutscene)
	intro_black.queue_free()


func _prepare_ending_data(final_stress: int) -> void:
	_panels.clear()
	if final_stress < 25:
		_ending_tier = "GOOD"
		_badge_text = "GOOD ENDING  •  STRES AKHIR: %d%%" % final_stress
		_badge_color = Color(0.22, 0.72, 0.42)
		_closing_title = "SINYAL HATI TERHUBUNG"
		_closing_body = "Kembali ke kota bukan lagi mimpi buruk. Raka kini tahu batas sehat antara kerja dan hidup. Kadang untuk benar-benar terhubung dengan diri sendiri, kita perlu memutus sinyal sejenak."
		AudioManager.play_sfx("pickup", -2.0, 0.0)
		_panels = [
			{
				"tag": "GOOD ENDING • PAGI TERAKHIR DI DESA",
				"text": "Dito, Pak Budi, Bu Sari, Pak RT, dan Bang Jaka melepas kepergian Raka di tepi jalan desa. Tidak ada lagi raut tegang di wajah Raka, hanya senyum tulus setelah 7 hari benar-benar hidup di dunia nyata.",
				"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
			},
			{
				"tag": "GOOD ENDING • BACK TO BASIC",
				"text": "Saat van melaju meninggalkan sawah dan sinyal 4G kembali muncul di perbatasan kota, Raka tidak lagi panik meraih ponselnya. Buku Jurnal Cutinya tersimpan hangat di dashboard.",
				"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
			},
			{
				"tag": "GOOD ENDING • PULANG SEBAGAI MANUSIA UTUH",
				"text": "Langit pagi menyambut perjalanan pulang dengan tenang. Untuk pertama kalinya setelah sekian lama, Raka merasa siap menghadapi hari esok tanpa kehilangan dirinya sendiri.",
				"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
			}
		]
	elif final_stress <= 60:
		_ending_tier = "NEUTRAL"
		_badge_text = "NEUTRAL ENDING  •  STRES AKHIR: %d%%" % final_stress
		_badge_color = Color(0.88, 0.64, 0.16)
		_closing_title = "KEMBALI LEBIH BIJAK"
		_closing_body = "Tips untuk Good Ending (< 25% Stres): rajin menulis Jurnal di Kabin tiap hari, memancing 2x sehari, latihan napas teh hangat, dan halau spam bos!"
		AudioManager.play_sfx("interact", -3.0, 0.0)
		_panels = [
			{
				"tag": "NEUTRAL ENDING • PERPISAHAN SINGKAT",
				"text": "Raka berpamitan kepada warga desa dengan perasaan jauh lebih lega dibanding hari pertama, meski sebagian pikirannya masih teringat tumpukan tugas di kantor.",
				"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
			},
			{
				"tag": "NEUTRAL ENDING • SINYAL KEMBALI MUNCUL",
				"text": "Begitu keluar dari bukit, deretan notifikasi kantor kembali berdenting. Raka sempat tertegun, lalu menarik napas panjang dan membisukan grup kerja di luar jam kantor.",
				"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
			},
			{
				"tag": "NEUTRAL ENDING • SELANGKAH LEBIH TENANG",
				"text": "Cuti tujuh hari ini belum sempurna, namun cukup untuk membuka matanya bahwa istirahat bukanlah sebuah kesalahan.",
				"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
			}
		]
	else:
		_ending_tier = "BAD"
		_badge_text = "BAD ENDING  •  STRES AKHIR: %d%%" % final_stress
		_badge_color = Color(0.86, 0.22, 0.22)
		_closing_title = "TERJEBAK DI DALAM SINYAL"
		_closing_body = "Liburan tak berarti jika pikiran tetap di kantor. Ulangi cuti 7 harimu, manfaatkan Jurnal Kabin, teh hangat, memancing, dan mode pesawat agar stresmu turun di bawah 25%!"
		AudioManager.play_sfx("boss_notif", -1.5, 0.04)
		_panels = [
			{
				"tag": "BAD ENDING • CUTI YANG TERBURU-BURU",
				"text": "Tujuh hari berlalu begitu cepat, namun bahu Raka tetap kaku dan matanya lelah. Spam kantor dan tekanan sepanjang perjalanan tidak pernah benar-benar ia lepaskan.",
				"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
			},
			{
				"tag": "BAD ENDING • NOTIFIKASI 99+",
				"text": "Baru beberapa kilometer meninggalkan desa, 99+ pesan revisi membanjiri layar ponsel. Tanpa sadar, Raka menepikan van di bahu jalan dan kembali membuka laptopnya.",
				"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
			},
			{
				"tag": "BAD ENDING • BURNOUT WARNING",
				"text": "Di tengah jalan pulang yang sepi, layar spreadsheet kembali menyala terang di wajahnya, seolah ia tidak pernah benar-benar meninggalkan kantor.",
				"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
			}
		]


func _show_epilogue_summary(old_cutscene: ComicCutscene = null) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.03, 1.0)
	add_child(bg)

	var card := PanelContainer.new()
	card.modulate.a = 0.0
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -360.0
	card.offset_right = 360.0
	card.offset_top = -195.0
	card.offset_bottom = 195.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.97, 0.95, 0.90, 1.0)
	st.border_color = Color(0.10, 0.10, 0.12, 1.0)
	st.set_border_width_all(4)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", st)
	bg.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var badge_lbl := Label.new()
	badge_lbl.text = _badge_text
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 14)
	badge_lbl.add_theme_color_override("font_color", _badge_color)
	v.add_child(badge_lbl)

	var title_lbl := Label.new()
	title_lbl.text = _closing_title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", Color(0.10, 0.10, 0.12))
	v.add_child(title_lbl)

	var body_lbl := Label.new()
	body_lbl.text = _closing_body
	body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_lbl.add_theme_font_size_override("font_size", 15)
	body_lbl.add_theme_color_override("font_color", Color(0.22, 0.24, 0.26))
	v.add_child(body_lbl)

	var stats_lbl := Label.new()
	stats_lbl.text = "Laporan Cuti 7 Hari\nJurnal Ditulis: %d Hari  •  Ikan Dipancing: %d  •  Spam Bos Terhalau: %d  •  Sesi Napas: %d" % [
		GameManager.journal_entries.size(),
		GameManager.total_fish_caught,
		GameManager.total_boss_wins,
		GameManager.total_breath_sessions,
	]
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 13)
	stats_lbl.add_theme_color_override("font_color", Color(0.26, 0.42, 0.30))
	v.add_child(stats_lbl)

	var btn_center := CenterContainer.new()
	v.add_child(btn_center)

	var replay_btn := Button.new()
	replay_btn.text = "Main Ulang Dari Hari ke-1"
	replay_btn.custom_minimum_size = Vector2(240, 42)
	replay_btn.pressed.connect(func():
		replay_btn.disabled = true
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		GameManager.is_ui_locked = false
		GameManager.current_day = 1
		GameManager.stress = 85
		GameManager.energy = 80
		GameManager.airplane_mode_unlocked = false
		GameManager.transition_to_scene("res://scenes/world/day1_room.tscn", 0.55, 0.0, true)
	)
	btn_center.add_child(replay_btn)

	if is_instance_valid(old_cutscene):
		old_cutscene.queue_free()
	var card_tw := create_tween()
	card_tw.tween_interval(0.15)
	card_tw.tween_property(card, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
