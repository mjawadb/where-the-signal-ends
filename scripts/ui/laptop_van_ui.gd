extends CanvasLayer
## Laptop Hari 1 — Browser "JelajahIn": auto-search diurutkan rating bintang,
## pilih 1 dari 3 destinasi (gambar + ulasan pengunjung), lalu sewa van di "SewaVan.id".
## API untuk day1_room.gd: open_laptop(), signal van_rented(destination), signal closed.

signal van_rented(destination: String)
signal closed

const INK := Color(0.10, 0.09, 0.09)
const PAPER := Color(0.97, 0.96, 0.93)
const GREEN := Color(0.27, 0.62, 0.40)
const BLUE := Color(0.23, 0.42, 0.66)
const MUTED := Color(0.38, 0.36, 0.33)

const STAR_FULL := "res://assets/art/ui/icon_star_full.svg"
const STAR_EMPTY := "res://assets/art/ui/icon_star_empty.svg"
const VAN_IMAGE := "res://assets/art/ui/laptop/van_rental.jpg"
const SEARCH_QUERY := "wisata alam tenang jauh dari kantor"
const SEARCH_STATUS := "Mencari tempat paling tenang"

const DESTINATIONS: Array[Dictionary] = [
	{
		"id": "sawah",
		"name": "Desa Wisata Sawah Lestari",
		"image": "res://assets/art/ui/laptop/dest_sawah.jpg",
		"rating": 4.9,
		"reviews_count": "1.284",
		"tagline": "Hamparan sawah hijau, udara segar, warga ramah.",
		"distance": "± 3 jam dari kota",
		"signal": "Sinyal: kadang hilang",
		"desc": "Desa kecil di kaki bukit dengan sawah bertingkat, warung kopi tradisional, dan suara jangkrik tiap malam. Cocok buat yang mau benar-benar jeda dari kerjaan.",
		"reviews": [
			{"name": "Nadia P.", "stars": 5, "text": "Bangun pagi lihat kabut di atas sawah... rasanya kayak reset otak. HP sampai lupa kubuka!"},
			{"name": "Bayu A.", "stars": 5, "text": "Warganya ramah banget, diajak ikut panen sama Mbah petani. Wajib coba kopi tubruknya."},
			{"name": "Sinta R.", "stars": 4, "text": "Sinyal susah, tapi justru itu enaknya. Bawa powerbank dan buku aja."}
		]
	},
	{
		"id": "pinus",
		"name": "Lembah Pinus Sunyi",
		"image": "res://assets/art/ui/laptop/dest_pinus.jpg",
		"rating": 4.8,
		"reviews_count": "986",
		"tagline": "Hutan pinus berkabut, sunyi, dan sejuk.",
		"distance": "± 4 jam dari kota",
		"signal": "Sinyal: hampir tidak ada",
		"desc": "Lembah sejuk dengan jalur setapak di antara pohon pinus. Pagi hari berkabut, malam hari langitnya penuh bintang. Surga buat yang butuh sunyi.",
		"reviews": [
			{"name": "Rizky M.", "stars": 5, "text": "Jalan di antara pohon pinus jam 6 pagi, wanginya bikin tenang. Healing beneran."},
			{"name": "Maya L.", "stars": 5, "text": "Malamnya bintang kelihatan jelas banget. Nggak ada notif kantor, cuma suara angin."},
			{"name": "Dimas K.", "stars": 4, "text": "Jalannya agak menanjak, siapin kendaraan yang kuat ya. Tapi worth it!"}
		]
	},
	{
		"id": "danau",
		"name": "Danau Teduh Ranu Asri",
		"image": "res://assets/art/ui/laptop/dest_danau.jpg",
		"rating": 4.7,
		"reviews_count": "1.042",
		"tagline": "Danau jernih, cocok mancing dan api unggun.",
		"distance": "± 3,5 jam dari kota",
		"signal": "Sinyal: lemah",
		"desc": "Danau tenang dikelilingi bukit hijau, lengkap dengan dermaga kayu untuk memancing dan area api unggun. Sunset di sini jadi favorit pengunjung.",
		"reviews": [
			{"name": "Fajar S.", "stars": 5, "text": "Mancing dari dermaga kayu sambil ngopi. Sore harinya sunset-nya cantik parah."},
			{"name": "Lala W.", "stars": 4, "text": "Bikin api unggun bareng pengunjung lain, ngobrol sampai malam. Hangat!"},
			{"name": "Hendro T.", "stars": 5, "text": "Tempat terbaik buat kabur dari deadline. Airnya tenang, pikiran ikut tenang."}
		]
	}
]

var _root: Control
var _address_label: Label
var _pages: Dictionary = {}
var _query_label: Label
var _caret: Label
var _chip_rating: PanelContainer
var _search_status: Label
var _results_grid: HBoxContainer
var _detail_box: HBoxContainer
var _rental_box: VBoxContainer
var _selected: Dictionary = {}
var _run_id: int = 0
var _busy: bool = false
var _caret_time: float = 0.0


func _ready() -> void:
	_build_ui()
	_root.visible = false


func _process(delta: float) -> void:
	if _root.visible and _caret != null and _caret.is_visible_in_tree():
		_caret_time += delta
		_caret.modulate.a = 1.0 if fmod(_caret_time, 1.0) < 0.55 else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		return
	if event.is_action_pressed("ui_cancel") and not _busy:
		get_viewport().set_input_as_handled()
		close_laptop()


# ===================== PUBLIC API =====================

func open_laptop() -> void:
	_run_id += 1
	_busy = false
	GameManager.is_ui_locked = true
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.35)
	AudioManager.play_sfx("ui_click", -6.0, 0.03)
	if GameManager.day1_van_rented:
		_show_already_booked()
	else:
		_run_auto_search(_run_id)


func close_laptop() -> void:
	_run_id += 1
	var my_id := _run_id
	_busy = false
	AudioManager.play_sfx("ui_click", -6.0, 0.03)
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.25)
	await tw.finished
	if my_id != _run_id:
		return
	_root.visible = false
	GameManager.is_ui_locked = false
	closed.emit()


# ===================== FLOW =====================

func _run_auto_search(run_id: int) -> void:
	_show_page("search")
	_set_address("https://jelajahin.id")
	_query_label.text = ""
	_search_status.text = ""
	_set_chip_active(_chip_rating, false)
	await get_tree().create_timer(0.6).timeout
	if run_id != _run_id:
		return
	for i in SEARCH_QUERY.length():
		_query_label.text = SEARCH_QUERY.substr(0, i + 1)
		if i % 2 == 0:
			AudioManager.play_sfx("ui_click", -18.0, 0.15)
		await get_tree().create_timer(0.05).timeout
		if run_id != _run_id:
			return
	await get_tree().create_timer(0.35).timeout
	if run_id != _run_id:
		return
	_set_chip_active(_chip_rating, true)
	AudioManager.play_sfx("ui_click", -8.0, 0.03)
	_search_status.text = "Mengurutkan berdasarkan rating bintang tertinggi..."
	await get_tree().create_timer(0.5).timeout
	if run_id != _run_id:
		return
	for dots in [" .", " . .", " . . ."]:
		_search_status.text = SEARCH_STATUS + dots
		await get_tree().create_timer(0.3).timeout
		if run_id != _run_id:
			return
	_set_address("https://jelajahin.id/cari?q=" + SEARCH_QUERY.replace(" ", "+") + "&urut=rating")
	_show_results()


func _show_results() -> void:
	_show_page("results")
	for c in _results_grid.get_children():
		c.queue_free()
	var i := 0
	for dest in DESTINATIONS:
		var card := _make_result_card(dest)
		_results_grid.add_child(card)
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_property(card, "modulate:a", 1.0, 0.3)
		i += 1


func _on_card_selected(dest: Dictionary) -> void:
	if _busy:
		return
	AudioManager.play_sfx("ui_click", -6.0, 0.04)
	_selected = dest
	_set_address("https://jelajahin.id/tempat/" + str(dest["id"]))
	_build_detail(dest)
	_show_page("detail")


func _on_back_to_results() -> void:
	if _busy:
		return
	AudioManager.play_sfx("ui_click", -6.0, 0.04)
	_set_address("https://jelajahin.id/cari?q=" + SEARCH_QUERY.replace(" ", "+") + "&urut=rating")
	_show_page("results")


func _on_destination_chosen() -> void:
	if _busy:
		return
	_busy = true
	var run_id := _run_id
	AudioManager.play_sfx("ui_click", -6.0, 0.04)
	_set_address("https://sewavan.id/sewa?tujuan=" + str(_selected["id"]))
	_clear(_rental_box)
	var loading := _label("Memuat SewaVan.id . . .", 18, BLUE)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rental_box.add_child(loading)
	_show_page("rental")
	await get_tree().create_timer(0.8).timeout
	if run_id != _run_id:
		return
	_build_rental_form()
	_busy = false


func _on_rent_pressed(btn: Button) -> void:
	if _busy:
		return
	_busy = true
	var run_id := _run_id
	btn.disabled = true
	btn.text = "Memproses pembayaran..."
	AudioManager.play_sfx("ui_click", -6.0, 0.03)
	await get_tree().create_timer(0.9).timeout
	if run_id != _run_id:
		return
	_build_rental_success()
	await get_tree().create_timer(1.6).timeout
	if run_id != _run_id:
		return
	_finish_booking(run_id)


func _finish_booking(run_id: int) -> void:
	var dest_name: String = str(_selected.get("name", ""))
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	await tw.finished
	if run_id != _run_id:
		return
	_root.visible = false
	_busy = false
	GameManager.is_ui_locked = false
	van_rented.emit(dest_name)


func _show_already_booked() -> void:
	_set_address("https://sewavan.id/pesanan-saya")
	_clear(_rental_box)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rental_box.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)
	var t := _label("Pemesanan kamu sudah beres!", 26, GREEN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _label("Van siap dijemput besok pagi untuk ke " + GameManager.day1_destination + ".", 15, MUTED)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b := _button("Tutup Laptop", BLUE, Color.WHITE)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(close_laptop)
	v.add_child(b)
	_show_page("rental")


# ===================== PAGE CONTENT =====================

func _make_result_card(dest: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(290, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style(Color.WHITE, INK, 3, 12, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	v.add_child(_make_image(str(dest["image"]), Vector2(0, 150)))
	var body := _margin(12, 6, 12, 12)
	v.add_child(body)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	body.add_child(bv)
	bv.add_child(_label(str(dest["name"]), 17, INK))
	bv.add_child(_rating_row(float(dest["rating"]), "%.1f  (%s ulasan)" % [dest["rating"], dest["reviews_count"]], 18))
	var tag := _label(str(dest["tagline"]), 13, MUTED)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(tag)
	bv.add_child(_label(str(dest["distance"]) + "  |  " + str(dest["signal"]), 12, BLUE))
	var btn := _button("Lihat Detail & Ulasan", BLUE, Color.WHITE)
	btn.pressed.connect(_on_card_selected.bind(dest))
	bv.add_child(btn)
	return card


func _build_detail(dest: Dictionary) -> void:
	_clear(_detail_box)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(420, 0)
	left.add_theme_constant_override("separation", 8)
	_detail_box.add_child(left)
	left.add_child(_make_image(str(dest["image"]), Vector2(420, 230)))
	left.add_child(_label(str(dest["name"]), 22, INK))
	left.add_child(_rating_row(float(dest["rating"]), "%.1f  dari %s ulasan" % [dest["rating"], dest["reviews_count"]], 20))
	var desc := _label(str(dest["desc"]), 13, MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(desc)
	left.add_child(_label(str(dest["distance"]) + "   |   " + str(dest["signal"]), 13, BLUE))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	_detail_box.add_child(right)
	right.add_child(_label("Ulasan Pengunjung", 18, INK))
	for r in dest["reviews"]:
		right.add_child(_make_review(r))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 10)
	right.add_child(btns)
	var back := _button("< Kembali", Color(0.86, 0.85, 0.81), INK)
	back.pressed.connect(_on_back_to_results)
	btns.add_child(back)
	var pick := _button("Pilih Destinasi Ini", GREEN, Color.WHITE)
	pick.pressed.connect(_on_destination_chosen)
	btns.add_child(pick)


func _make_review(r: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(0.99, 0.98, 0.95), Color(0.75, 0.72, 0.66), 2, 10, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(40, 40)
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	av.add_theme_stylebox_override("panel", _style(_avatar_color(str(r["name"])), INK, 2, 20, 0))
	var initial := _label(str(r["name"]).substr(0, 1), 18, Color.WHITE)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.add_child(initial)
	h.add_child(av)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(_label(str(r["name"]), 14, INK))
	top.add_child(_rating_row(float(r["stars"]), "", 13))
	v.add_child(top)
	var t := _label("\"" + str(r["text"]) + "\"", 12, MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	return p


func _build_rental_form() -> void:
	_clear(_rental_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	head.add_child(_label("Sewa", 28, GREEN))
	head.add_child(_label("Van.id", 28, INK))
	_rental_box.add_child(head)
	_rental_box.add_child(_label("Sewa van kemping untuk liburan tenangmu", 13, MUTED))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rental_box.add_child(row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(400, 0)
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	left.add_child(_make_image(VAN_IMAGE, Vector2(400, 220)))
	left.add_child(_label("Van Retro Kemping — Hijau Mint", 18, INK))
	var specs := _label("•  Muat 2 orang\n•  Kasur lipat & kompor portable\n•  Bensin penuh, siap jalan jauh", 13, MUTED)
	left.add_child(specs)

	var summary := PanelContainer.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	summary.add_theme_stylebox_override("panel", _style(Color.WHITE, INK, 3, 12, 16))
	row.add_child(summary)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	summary.add_child(sv)
	sv.add_child(_label("Ringkasan Pemesanan", 18, INK))
	sv.add_child(_summary_row("Tujuan", str(_selected.get("name", "-"))))
	sv.add_child(_summary_row("Berangkat", "Besok, 07.00 pagi"))
	sv.add_child(_summary_row("Durasi", "7 hari"))
	sv.add_child(_summary_row("Total", "Rp 2.450.000"))
	var rent := _button("Sewa Van Sekarang", GREEN, Color.WHITE)
	rent.custom_minimum_size = Vector2(0, 46)
	rent.pressed.connect(_on_rent_pressed.bind(rent))
	sv.add_child(rent)


func _build_rental_success() -> void:
	_clear(_rental_box)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rental_box.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	var t := _label("Pemesanan Berhasil!", 30, GREEN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _label("Van siap dijemput besok pagi untuk perjalanan ke " + str(_selected.get("name", "")) + ".", 15, INK)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var code := _label("Kode booking: SVN-0712", 13, MUTED)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(code)


func _summary_row(key: String, value: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var k := _label(key + ":", 14, MUTED)
	k.custom_minimum_size = Vector2(100, 0)
	h.add_child(k)
	var v := _label(value, 14, INK)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(v)
	return h


# ===================== UI BUILD =====================

func _build_ui() -> void:
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Monitor bezel + webcam dot
	var bezel := Panel.new()
	_root.add_child(bezel)
	bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bezel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.17, 0.19), Color(0.05, 0.05, 0.06), 6, 0, 0))
	var cam := Panel.new()
	_root.add_child(cam)
	cam.anchor_left = 0.5
	cam.anchor_right = 0.5
	cam.offset_left = -7.0
	cam.offset_right = 7.0
	cam.offset_top = 10.0
	cam.offset_bottom = 24.0
	cam.add_theme_stylebox_override("panel", _style(Color(0.93, 0.78, 0.30), INK, 2, 7, 0))

	# Screen with wallpaper
	var screen := Panel.new()
	_root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 34.0
	screen.offset_top = 34.0
	screen.offset_right = -34.0
	screen.offset_bottom = -30.0
	screen.clip_contents = true
	screen.add_theme_stylebox_override("panel", _style(Color(0.62, 0.80, 0.90), INK, 4, 6, 0))

	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.76, 0.90))
	grad.set_color(1, Color(0.86, 0.93, 0.95))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0, 0)
	gtex.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = gtex
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	screen.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grass := ColorRect.new()
	grass.color = Color(0.55, 0.74, 0.45)
	screen.add_child(grass)
	grass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grass.anchor_top = 0.74
	grass.offset_top = 0.0

	# Taskbar
	var taskbar := PanelContainer.new()
	screen.add_child(taskbar)
	taskbar.anchor_left = 0.0
	taskbar.anchor_right = 1.0
	taskbar.anchor_top = 1.0
	taskbar.anchor_bottom = 1.0
	taskbar.offset_top = -46.0
	taskbar.offset_bottom = 0.0
	var tb_style := _style(Color(0.24, 0.36, 0.56), INK, 0, 0, 6)
	tb_style.border_width_top = 3
	taskbar.add_theme_stylebox_override("panel", tb_style)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 8)
	taskbar.add_child(tb)
	tb.add_child(_task_icon("J", true))
	tb.add_child(_task_icon("M", false))
	tb.add_child(_task_icon("F", false))
	var tb_spacer := Control.new()
	tb_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.add_child(tb_spacer)
	var clock := _label("20:45", 16, Color.WHITE)
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tb.add_child(clock)

	# Browser window
	var win := PanelContainer.new()
	screen.add_child(win)
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.offset_left = 70.0
	win.offset_top = 22.0
	win.offset_right = -70.0
	win.offset_bottom = -62.0
	win.add_theme_stylebox_override("panel", _style(PAPER, INK, 4, 12, 0))
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 0)
	win.add_child(wv)

	var title := PanelContainer.new()
	var title_style := _style(Color(0.88, 0.86, 0.80), INK, 0, 0, 8)
	title_style.border_width_bottom = 3
	title_style.corner_radius_top_left = 9
	title_style.corner_radius_top_right = 9
	title.add_theme_stylebox_override("panel", title_style)
	wv.add_child(title)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	title.add_child(th)
	for col in [Color(0.90, 0.36, 0.32), Color(0.95, 0.76, 0.28), Color(0.40, 0.74, 0.42)]:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(13, 13)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", _style(col, INK, 2, 7, 0))
		th.add_child(dot)
	var tab := _label("   JelajahIn — Cari Liburan", 13, INK)
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tab)
	var x_btn := _button("X", Color(0.90, 0.36, 0.32), Color.WHITE)
	x_btn.custom_minimum_size = Vector2(34, 28)
	x_btn.pressed.connect(close_laptop)
	th.add_child(x_btn)

	var addr_margin := _margin(14, 8, 14, 4)
	wv.add_child(addr_margin)
	var addr := PanelContainer.new()
	addr.add_theme_stylebox_override("panel", _style(Color.WHITE, Color(0.62, 0.60, 0.55), 2, 14, 6))
	addr_margin.add_child(addr)
	_address_label = _label("https://jelajahin.id", 12, MUTED)
	addr.add_child(_address_label)

	var body_margin := _margin(18, 10, 18, 14)
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wv.add_child(body_margin)
	var body := Control.new()
	body_margin.add_child(body)

	_pages["search"] = _build_search_page()
	_pages["results"] = _build_results_page()
	_pages["detail"] = _build_detail_page()
	_pages["rental"] = _build_rental_page()
	for key in _pages:
		var page: Control = _pages[key]
		body.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = false


func _build_search_page() -> Control:
	var center := CenterContainer.new()
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	v.add_theme_constant_override("separation", 16)
	center.add_child(v)
	var logo := HBoxContainer.new()
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.add_theme_constant_override("separation", 0)
	logo.add_child(_label("Jelajah", 46, BLUE))
	logo.add_child(_label("In", 46, GREEN))
	v.add_child(logo)
	var sub := _label("Temukan tempat liburan terbaik, diurutkan dari rating pengunjung", 13, MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _style(Color.WHITE, INK, 3, 24, 12))
	v.add_child(bar)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 0)
	bar.add_child(bh)
	_query_label = _label("", 18, INK)
	bh.add_child(_query_label)
	_caret = _label("|", 18, BLUE)
	bh.add_child(_caret)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 8)
	v.add_child(chips)
	chips.add_child(_label("Urutkan:", 13, MUTED))
	chips.add_child(_make_chip("Relevansi", false))
	_chip_rating = _make_chip("Rating Bintang Tertinggi", true)
	chips.add_child(_chip_rating)
	chips.add_child(_make_chip("Terdekat", false))
	_search_status = _label("", 14, BLUE)
	_search_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_search_status)
	return center


func _build_results_page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(_label("3 destinasi alam dengan rating bintang tertinggi", 18, INK))
	v.add_child(_label("Hasil untuk \"" + SEARCH_QUERY + "\" — diurutkan dari rating tertinggi", 12, MUTED))
	_results_grid = HBoxContainer.new()
	_results_grid.add_theme_constant_override("separation", 16)
	_results_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_results_grid)
	return v


func _build_detail_page() -> Control:
	_detail_box = HBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 22)
	return _detail_box


func _build_rental_page() -> Control:
	_rental_box = VBoxContainer.new()
	_rental_box.add_theme_constant_override("separation", 10)
	return _rental_box


# ===================== HELPERS =====================

func _show_page(page_name: String) -> void:
	for key in _pages:
		var p: Control = _pages[key]
		p.visible = (key == page_name)
	var target: Control = _pages[page_name]
	target.modulate.a = 0.0
	create_tween().tween_property(target, "modulate:a", 1.0, 0.22)


func _set_address(url: String) -> void:
	_address_label.text = url


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _style(bg: Color, border: Color, border_w: int, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


func _label(text: String, font_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", _style(bg, INK, 3, 9, 10))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.12), INK, 3, 9, 10))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.12), INK, 3, 9, 10))
	b.add_theme_stylebox_override("disabled", _style(Color(0.75, 0.74, 0.70), Color(0.45, 0.44, 0.42), 3, 9, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.30, 0.30, 0.30))
	return b


func _margin(l: int, t: int, r: int, btm: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", btm)
	return m


func _make_image(path: String, min_size: Vector2) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = min_size
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", _style(Color(0.78, 0.86, 0.74), INK, 0, 8, 0))
	if ResourceLoader.exists(path):
		var tex := TextureRect.new()
		tex.texture = load(path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(tex)
	return frame


func _star_icon(full: bool, px: int) -> TextureRect:
	var t := TextureRect.new()
	var path := STAR_FULL if full else STAR_EMPTY
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


func _rating_row(rating: float, text: String, star_px: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	var full := int(round(rating))
	for s in 5:
		h.add_child(_star_icon(s < full, star_px))
	if text != "":
		var l := _label("  " + text, 13, MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
	return h


func _make_chip(text: String, with_star: bool) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _style(Color.WHITE, Color(0.70, 0.68, 0.63), 2, 14, 7))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	chip.add_child(h)
	if with_star:
		h.add_child(_star_icon(true, 14))
	h.add_child(_label(text, 13, INK))
	return chip


func _set_chip_active(chip: PanelContainer, active: bool) -> void:
	if active:
		chip.add_theme_stylebox_override("panel", _style(Color(1.0, 0.85, 0.35), INK, 2, 14, 7))
	else:
		chip.add_theme_stylebox_override("panel", _style(Color.WHITE, Color(0.70, 0.68, 0.63), 2, 14, 7))


func _task_icon(letter: String, active: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(34, 30)
	var bg := Color(0.95, 0.85, 0.40) if active else Color(0.80, 0.84, 0.90)
	p.add_theme_stylebox_override("panel", _style(bg, INK, 2, 6, 0))
	var l := _label(letter, 15, INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _avatar_color(name_text: String) -> Color:
	var palette := [Color(0.85, 0.45, 0.35), Color(0.35, 0.60, 0.75), Color(0.50, 0.70, 0.40), Color(0.80, 0.60, 0.30), Color(0.60, 0.45, 0.75)]
	return palette[absi(name_text.hash()) % palette.size()]
