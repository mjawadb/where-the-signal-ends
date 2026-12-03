class_name JournalUI
extends CanvasLayer
## Buku Jurnal Cuti Harian Raka — pemain benar-benar menuliskan jurnal bebas
## minimal 20 kata tentang kegiatan & perasaannya hari ini sebelum lanjut tidur ke hari berikutnya.

signal journal_saved(stress_relief: int)

const MIN_WORDS := 20
const INK := Color(0.14, 0.11, 0.09)
const PAGE_BG := Color(0.98, 0.96, 0.90)
const PAPER_INPUT_BG := Color(0.995, 0.985, 0.945)
const COVER_BG := Color(0.42, 0.27, 0.16)

const MOOD_CHOICES: Array[String] = [
	"Lega & Damai",
	"Lumayan Tenang",
	"Masih Sedikit Lelah",
]

const DAY_PROMPTS: Dictionary = {
	2: "Ceritakan momen van mogok, obrolan dengan Pak Budi, dan kesan pertamamu tiba di bukit kabin hari ini...",
	3: "Apa hal paling menenangkan yang kamu rasakan hari ini saat jauh dari sinyal dan keramaian kota?",
	4: "Bagaimana perasaanmu setelah ikut Ronda Malam, menangkap penyusup, dan mendengar cerita Bang Jaka?",
	5: "Apa yang berubah di pikiranmu setelah mematikan notifikasi kerja dan menikmati waktu bersama warga?",
	6: "Tuliskan kenangan paling berharga dari malam api unggun perpisahan bersama warga desa hari ini...",
	7: "Sebelum pulang ke kota, janji apa yang ingin kamu pegang agar hidupmu tetap tenang dan seimbang?",
}

var _overlay: ColorRect
var _day_hdr: Label
var _activity_list: VBoxContainer
var _history_box: VBoxContainer
var _prompt_lbl: Label
var _mood_btns: Array[Button] = []
var _journal_input: TextEdit
var _word_count_lbl: Label
var _word_bar: ProgressBar
var _word_bar_fill: StyleBoxFlat
var _save_btn: Button
var _status_lbl: Label

var _selected_mood: String = ""
var _on_closed: Callable = Callable()


func _ready() -> void:
	layer = 44
	_build_ui()
	_overlay.visible = false


func open_journal(on_closed: Callable = Callable()) -> void:
	_on_closed = on_closed
	_selected_mood = MOOD_CHOICES[0]
	_refresh_content()
	_overlay.visible = true
	GameManager.is_ui_locked = true
	AudioManager.play_sfx("interact", -5.0, 0.03)
	if not GameManager.has_journaled_today():
		_journal_input.grab_focus()


func _count_words(raw: String) -> int:
	var cleaned := raw.replace("\n", " ").replace("\t", " ").strip_edges()
	if cleaned.is_empty():
		return 0
	var parts := cleaned.split(" ", false)
	var valid_count: int = 0
	for tok in parts:
		# Hitung kata yang mengandung setidaknya 1 huruf atau angka
		var has_alnum := false
		for i in range(tok.length()):
			var code: int = tok.unicode_at(i)
			if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code > 127:
				has_alnum = true
				break
		if has_alnum:
			valid_count += 1
	return valid_count


func _refresh_content() -> void:
	var day := GameManager.current_day
	_day_hdr.text = "BUKU HARIAN RAKA | HARI KE-%d" % day
	_prompt_lbl.text = str(DAY_PROMPTS.get(day, "Tuliskan refleksi bebas tentang perjalanan & perasaanmu hari ini..."))

	# 1. Isi ringkasan kegiatan hari ini sebagai bahan inspirasi menulis
	for c in _activity_list.get_children():
		c.queue_free()

	if GameManager.daily_activities.is_empty():
		var empty_l := Label.new()
		empty_l.text = "• Menikmati udara bukit dan suasana tenang di sekitar kabin."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 13)
		empty_l.add_theme_color_override("font_color", Color(0.34, 0.30, 0.25))
		_activity_list.add_child(empty_l)
	else:
		for act in GameManager.daily_activities:
			var l := Label.new()
			l.text = "[v] " + act
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", Color(0.16, 0.44, 0.24))
			_activity_list.add_child(l)

	# 2. Isi arsip halaman sebelumnya
	for c in _history_box.get_children():
		c.queue_free()
	var today_saved_text := ""
	if GameManager.journal_entries.is_empty():
		var hl := Label.new()
		hl.text = "(Belum ada catatan dari hari sebelumnya)"
		hl.add_theme_font_size_override("font_size", 12)
		hl.add_theme_color_override("font_color", Color(0.45, 0.42, 0.38))
		_history_box.add_child(hl)
	else:
		for entry in GameManager.journal_entries:
			var d_num: int = int(entry.get("day", 2))
			var mood_s: String = str(entry.get("mood", ""))
			var ref_s: String = str(entry.get("reflection", ""))
			if d_num == day:
				today_saved_text = ref_s
			var l := Label.new()
			l.text = "Hari %d (%s):\n\"%s\"" % [d_num, mood_s, ref_s]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(0.24, 0.21, 0.19))
			_history_box.add_child(l)

	var already_done := GameManager.has_journaled_today()
	if already_done:
		_journal_input.text = today_saved_text
		_journal_input.editable = false
	else:
		_journal_input.text = ""
		_journal_input.editable = true

	_update_choice_highlights()
	_update_word_state()


func _update_word_state() -> void:
	var already_done := GameManager.has_journaled_today()
	var wc := _count_words(_journal_input.text)
	var est_relief := mini(4, 2 + mini(2, GameManager.daily_activities.size())) + (1 if GameManager.is_high_mood() else 0)
	if wc >= 35:
		est_relief += 1

	_word_bar.max_value = MIN_WORDS
	_word_bar.value = mini(wc, MIN_WORDS)

	if already_done:
		_word_count_lbl.text = "Jurnal Hari ke-%d tersimpan (%d kata)" % [GameManager.current_day, wc]
		_word_count_lbl.add_theme_color_override("font_color", Color(0.16, 0.50, 0.26))
		_word_bar_fill.bg_color = Color(0.24, 0.68, 0.36)
		_save_btn.disabled = true
		_save_btn.text = "JURNAL HARI INI SUDAH TERSIMPAN"
		_status_lbl.text = "Catatan hari ini sudah rapi di buku harian. Kamu sudah boleh tidur di kasur!"
		_status_lbl.add_theme_color_override("font_color", Color(0.18, 0.50, 0.28))
		return

	if wc >= MIN_WORDS:
		_word_count_lbl.text = "Kata tertulis: %d / %d kata (Siap disimpan!)" % [wc, MIN_WORDS]
		_word_count_lbl.add_theme_color_override("font_color", Color(0.16, 0.52, 0.26))
		_word_bar_fill.bg_color = Color(0.24, 0.72, 0.38)
		_save_btn.disabled = false
		_save_btn.text = "SIMPAN JURNAL HARI KE-%d (Stres -%d)" % [GameManager.current_day, est_relief]
		_status_lbl.text = "Bagus! Refleksimu sudah cukup lengkap. Klik Simpan agar bisa lanjut tidur ke hari berikutnya."
		_status_lbl.add_theme_color_override("font_color", Color(0.18, 0.50, 0.28))
	else:
		var remain := MIN_WORDS - wc
		_word_count_lbl.text = "Kata tertulis: %d / %d kata (kurang %d kata lagi)" % [wc, MIN_WORDS, remain]
		_word_count_lbl.add_theme_color_override("font_color", Color(0.68, 0.36, 0.10))
		_word_bar_fill.bg_color = Color(0.90, 0.62, 0.20)
		_save_btn.disabled = true
		_save_btn.text = "TULIS %d KATA LAGI UNTUK MENYIMPAN..." % remain
		_status_lbl.text = "Tuliskan minimal %d kata tentang pengalaman & perasaanmu hari ini sebelum tidur." % MIN_WORDS
		_status_lbl.add_theme_color_override("font_color", Color(0.56, 0.32, 0.12))


func _update_choice_highlights() -> void:
	for b in _mood_btns:
		var chosen := (b.text == _selected_mood)
		var st := b.get_theme_stylebox("normal") as StyleBoxFlat
		if st != null:
			st.bg_color = Color(0.99, 0.90, 0.64) if chosen else Color(0.95, 0.93, 0.88)
			st.border_color = Color(0.76, 0.48, 0.08) if chosen else Color(0.55, 0.50, 0.44)


func _on_save_pressed() -> void:
	if GameManager.has_journaled_today():
		return
	var entry_text := _journal_input.text.strip_edges()
	var wc := _count_words(entry_text)
	if wc < MIN_WORDS:
		_update_word_state()
		return

	var relief := GameManager.save_journal_entry(entry_text, "", _selected_mood)
	if wc >= 35:
		GameManager.change_stress(-1)
		relief += 1
	AudioManager.play_sfx("pickup", -2.5, 0.03)
	_refresh_content()
	_status_lbl.text = "Jurnal tersimpan (%d kata)! Hati terasa jauh lebih lega (Stres -%d)!" % [wc, relief]
	journal_saved.emit(relief)


func _close_journal() -> void:
	AudioManager.play_sfx("ui_click", -5.0, 0.04)
	_overlay.visible = false
	GameManager.is_ui_locked = false
	var cb := _on_closed
	_on_closed = Callable()
	if cb.is_valid():
		cb.call()


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.05, 0.06, 0.08, 0.74)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	# Sampul Buku Cokelat Tua
	var book := PanelContainer.new()
	book.custom_minimum_size = Vector2(880, 550)
	var bst := StyleBoxFlat.new()
	bst.bg_color = COVER_BG
	bst.border_color = INK
	bst.set_border_width_all(5)
	bst.set_corner_radius_all(16)
	bst.set_content_margin_all(14)
	book.add_theme_stylebox_override("panel", bst)
	center.add_child(book)

	var pages_h := HBoxContainer.new()
	pages_h.add_theme_constant_override("separation", 12)
	book.add_child(pages_h)

	# HALAMAN KIRI: Ringkasan Aktivitas & Arsip Jurnal
	var left_page := _make_page_panel()
	left_page.size_flags_stretch_ratio = 0.85
	pages_h.add_child(left_page)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_page.add_child(lv)

	_day_hdr = Label.new()
	_day_hdr.add_theme_font_size_override("font_size", 17)
	_day_hdr.add_theme_color_override("font_color", Color(0.42, 0.22, 0.12))
	lv.add_child(_day_hdr)

	var sub_l := Label.new()
	sub_l.text = "Kegiatan Hari Ini (Inspirasi Tulisan):"
	sub_l.add_theme_font_size_override("font_size", 13)
	sub_l.add_theme_color_override("font_color", INK)
	lv.add_child(sub_l)

	var act_scroll := ScrollContainer.new()
	act_scroll.custom_minimum_size = Vector2(0, 155)
	lv.add_child(act_scroll)
	_activity_list = VBoxContainer.new()
	_activity_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_activity_list.add_theme_constant_override("separation", 5)
	act_scroll.add_child(_activity_list)

	var sep := HSeparator.new()
	lv.add_child(sep)

	var hist_hdr := Label.new()
	hist_hdr.text = "Arsip Jurnal Sebelumnya:"
	hist_hdr.add_theme_font_size_override("font_size", 13)
	hist_hdr.add_theme_color_override("font_color", Color(0.36, 0.30, 0.24))
	lv.add_child(hist_hdr)

	var hist_scroll := ScrollContainer.new()
	hist_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(hist_scroll)
	_history_box = VBoxContainer.new()
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_box.add_theme_constant_override("separation", 8)
	hist_scroll.add_child(_history_box)

	# HALAMAN KANAN: Lembar Menulis Jurnal Bebas (Minimal 20 Kata)
	var right_page := _make_page_panel()
	right_page.size_flags_stretch_ratio = 1.15
	pages_h.add_child(right_page)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_page.add_child(rv)

	var r_hdr := Label.new()
	r_hdr.text = "Tulis Jurnal Harianmu (Minimal 20 Kata)"
	r_hdr.add_theme_font_size_override("font_size", 16)
	r_hdr.add_theme_color_override("font_color", Color(0.42, 0.22, 0.12))
	rv.add_child(r_hdr)

	_prompt_lbl = Label.new()
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_lbl.add_theme_font_size_override("font_size", 12)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.32, 0.28, 0.24))
	rv.add_child(_prompt_lbl)

	var m_hdr := Label.new()
	m_hdr.text = "Suasana Hati:"
	m_hdr.add_theme_font_size_override("font_size", 13)
	m_hdr.add_theme_color_override("font_color", INK)
	rv.add_child(m_hdr)

	var mood_row := HBoxContainer.new()
	mood_row.add_theme_constant_override("separation", 6)
	rv.add_child(mood_row)
	for m in MOOD_CHOICES:
		var m_txt: String = m
		var mb := _make_choice_btn(m_txt)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -6.0, 0.05)
			_selected_mood = m_txt
			_update_choice_highlights()
		)
		mood_row.add_child(mb)
		_mood_btns.append(mb)

	# Area Tulis Jurnal Asli (TextEdit)
	_journal_input = TextEdit.new()
	_journal_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_journal_input.placeholder_text = "Hari ini rasanya...\n\nTuliskan ceritamu hari ini minimal 20 kata. Misalnya apa yang membuatmu tenang, siapa yang kamu temui, atau hal yang kamu syukuri..."
	_journal_input.add_theme_font_size_override("font_size", 14)
	_journal_input.add_theme_color_override("font_color", INK)
	_journal_input.add_theme_color_override("font_readonly_color", Color(0.24, 0.20, 0.16))
	_journal_input.add_theme_color_override("font_placeholder_color", Color(0.52, 0.48, 0.42))
	_journal_input.add_theme_color_override("caret_color", Color(0.42, 0.22, 0.12))
	var tst := StyleBoxFlat.new()
	tst.bg_color = PAPER_INPUT_BG
	tst.border_color = Color(0.62, 0.52, 0.40)
	tst.set_border_width_all(2)
	tst.set_corner_radius_all(8)
	tst.set_content_margin_all(12)
	_journal_input.add_theme_stylebox_override("normal", tst)
	var tst_f := tst.duplicate() as StyleBoxFlat
	tst_f.border_color = Color(0.46, 0.28, 0.14)
	_journal_input.add_theme_stylebox_override("focus", tst_f)
	_journal_input.add_theme_stylebox_override("read_only", tst)
	_journal_input.text_changed.connect(_update_word_state)
	rv.add_child(_journal_input)

	# Counter & Progress Bar 20 Kata
	_word_count_lbl = Label.new()
	_word_count_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(_word_count_lbl)

	_word_bar = ProgressBar.new()
	_word_bar.custom_minimum_size = Vector2(0, 8)
	_word_bar.show_percentage = false
	var wbg := StyleBoxFlat.new()
	wbg.bg_color = Color(0.86, 0.82, 0.74)
	wbg.set_corner_radius_all(4)
	_word_bar.add_theme_stylebox_override("background", wbg)
	_word_bar_fill = StyleBoxFlat.new()
	_word_bar_fill.bg_color = Color(0.90, 0.62, 0.20)
	_word_bar_fill.set_corner_radius_all(4)
	_word_bar.add_theme_stylebox_override("fill", _word_bar_fill)
	rv.add_child(_word_bar)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 12)
	rv.add_child(_status_lbl)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	rv.add_child(action_row)

	_save_btn = Button.new()
	_save_btn.custom_minimum_size = Vector2(0, 42)
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.pressed.connect(_on_save_pressed)
	action_row.add_child(_save_btn)

	var close_btn := Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(96, 42)
	close_btn.pressed.connect(_close_journal)
	action_row.add_child(close_btn)


func _make_page_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = PAGE_BG
	st.border_color = Color(0.32, 0.24, 0.16)
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", st)
	return p


func _make_choice_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", INK)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.95, 0.93, 0.88)
	st.border_color = Color(0.55, 0.50, 0.44)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(5)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st.duplicate())
	b.add_theme_stylebox_override("pressed", st.duplicate())
	return b
