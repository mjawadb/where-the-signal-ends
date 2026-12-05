extends CanvasLayer
## HUD Signature V2 — Kartu Cuti Karyawan (dengan Portrait Raka), Kalender Spiral, HP di Kanan, dan Tas Cuti.

const PORT_STRESSED := preload("res://assets/art/characters/port_mc_stressed.png")
const PORT_NEUTRAL := preload("res://assets/art/characters/port_mc_neutral.png")
const PORT_HAPPY := preload("res://assets/art/characters/port_mc_happy.png")

const SIG_4G := preload("res://assets/art/ui/signal_4g.png")
const SIG_2_BAR := preload("res://assets/art/ui/signal_2bar.png")
const SIG_1_BAR := preload("res://assets/art/ui/signal_1bar.png")
const SIG_NO_SERVICE := preload("res://assets/art/ui/signal_no_service.png")
const SIG_AIRPLANE := preload("res://assets/art/ui/signal_no_service.png")

const CALENDAR_TEXS: Array[Texture2D] = [
	preload("res://assets/art/ui/calendar_1.png"),
	preload("res://assets/art/ui/calendar_2.png"),
	preload("res://assets/art/ui/calendar_3.png"),
	preload("res://assets/art/ui/calendar_4.png"),
	preload("res://assets/art/ui/calendar_5.png"),
	preload("res://assets/art/ui/calendar_6.png"),
	preload("res://assets/art/ui/calendar_7.png"),
]

const SIG_ICON_SIZE := Vector2(56, 44)

@onready var stress_bar: ProgressBar = %StressBar
@onready var stress_value_label: Label = %StressValueLabel
@onready var energy_bar: ProgressBar = %EnergyBar
@onready var energy_value_label: Label = %EnergyValueLabel
@onready var day_number_label: Label = %DayNumberLabel
@onready var signal_badge: Label = %SignalBadge
@onready var todo_label: Label = %TodoLabel
@onready var bag_button: Button = %BagButton
@onready var bag_panel: PanelContainer = %BagPanel
@onready var bag_list_label: Label = %BagListLabel
@onready var portrait_tex: TextureRect = %PortraitTex

@onready var location_label: Label = $Root/PhonePanel/VBox/TopStatus/Location
@onready var clock_label: Label = $Root/PhonePanel/VBox/BigClock
@onready var date_sub_label: Label = $Root/PhonePanel/VBox/DateSub
@onready var todo_header_label: Label = $Root/PhonePanel/VBox/TodoCard/VBox/Header
@onready var tip_note_label: Label = $Root/PhonePanel/VBox/TipNote
@onready var wasd_hint_group: Control = $Root/WASDHintGroup
@onready var top_left_hbox: HBoxContainer = $Root/TopLeftHBox

var _signal_icon_tex: TextureRect
var _calendar_icon_tex: TextureRect
var _analog_clock: _AnalogClockWidget
var _bag_items_vbox: VBoxContainer
var _time_phase_badge: Label
var _time_clock_label: Label
var _time_panel_style: StyleBoxFlat


func _ready() -> void:
	bag_panel.visible = false
	bag_button.pressed.connect(_on_bag_button_pressed)
	_build_top_status_widgets()

	GameManager.stress_changed.connect(_on_stress_changed)
	GameManager.energy_changed.connect(_on_energy_changed)
	GameManager.day_changed.connect(_on_day_changed)
	GameManager.signal_changed.connect(_on_signal_changed)
	GameManager.todo_changed.connect(_on_todo_changed)
	GameManager.inventory_changed.connect(_on_inventory_changed)
	GameManager.time_changed.connect(_on_time_changed)
	GameManager.zone_changed.connect(_on_zone_changed)
	GameManager.phase_changed.connect(_on_phase_changed)

	_on_stress_changed(GameManager.stress)
	_on_energy_changed(GameManager.energy)
	_on_day_changed(GameManager.current_day)
	_on_signal_changed(GameManager.signal_strength)
	_on_todo_changed(GameManager.current_todo)
	_on_inventory_changed(GameManager.inventory)
	_on_time_changed(GameManager.clock_text, GameManager.date_sub_text)
	_on_zone_changed(GameManager.zone_label)
	_on_phase_changed(GameManager.day_phase)


func _build_top_status_widgets() -> void:
	if not is_instance_valid(top_left_hbox):
		return

	var cal_wrap := top_left_hbox.get_node_or_null("CalendarWrap") as Control
	if is_instance_valid(cal_wrap):
		cal_wrap.custom_minimum_size = Vector2(118, 122)
		cal_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for ch in cal_wrap.get_children():
			ch.visible = false
		_calendar_icon_tex = TextureRect.new()
		_calendar_icon_tex.name = "CalendarIcon"
		_calendar_icon_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		_calendar_icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_calendar_icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_calendar_icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_calendar_icon_tex.texture = CALENDAR_TEXS[0]
		cal_wrap.add_child(_calendar_icon_tex)

	var status_col := VBoxContainer.new()
	status_col.name = "TopStatusWidgets"
	status_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_col.add_theme_constant_override("separation", 6)
	status_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Jam analog di atas
	_analog_clock = _AnalogClockWidget.new()
	_analog_clock.name = "AnalogClockTop"
	_analog_clock.custom_minimum_size = Vector2(56, 56)
	_analog_clock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_analog_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_analog_clock.set_clock_time(GameManager.clock_text)
	status_col.add_child(_analog_clock)

	# Bar sinyal tepat di bawah jam analog
	_signal_icon_tex = TextureRect.new()
	_signal_icon_tex.name = "SignalTopIcon"
	_signal_icon_tex.custom_minimum_size = SIG_ICON_SIZE
	_signal_icon_tex.pivot_offset = SIG_ICON_SIZE * 0.5
	_signal_icon_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_signal_icon_tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_signal_icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_signal_icon_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_signal_icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signal_icon_tex.texture = SIG_4G
	status_col.add_child(_signal_icon_tex)

	top_left_hbox.add_child(status_col)

	# Tombol Hamburger Menu di pojok kanan atas di sebelah kiri DEV [F9]
	var root_ctrl := get_node_or_null("Root") as Control
	if is_instance_valid(root_ctrl):
		var menu_btn := Button.new()
		menu_btn.name = "HamburgerMenuBtn"
		menu_btn.text = ""
		menu_btn.tooltip_text = "Menu Pause [ESC]"
		menu_btn.anchor_left = 1.0
		menu_btn.anchor_right = 1.0
		menu_btn.offset_left = -176.0
		menu_btn.offset_right = -132.0
		menu_btn.offset_top = 12.0
		menu_btn.offset_bottom = 48.0
		var st_norm := StyleBoxFlat.new()
		st_norm.bg_color = Color(0.953, 0.906, 0.808, 0.96)
		st_norm.border_color = Color(0.243, 0.173, 0.137, 1.0)
		st_norm.set_border_width_all(3)
		st_norm.set_corner_radius_all(8)
		menu_btn.add_theme_stylebox_override("normal", st_norm)
		var st_hov := st_norm.duplicate() as StyleBoxFlat
		st_hov.bg_color = Color(0.99, 0.94, 0.72, 1.0)
		menu_btn.add_theme_stylebox_override("hover", st_hov)
		menu_btn.add_theme_stylebox_override("pressed", st_hov)

		var bars_vbox := VBoxContainer.new()
		bars_vbox.set_anchors_preset(Control.PRESET_CENTER)
		bars_vbox.offset_left = -10.0
		bars_vbox.offset_right = 10.0
		bars_vbox.offset_top = -8.0
		bars_vbox.offset_bottom = 8.0
		bars_vbox.add_theme_constant_override("separation", 4)
		bars_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for _b in range(3):
			var bar := ColorRect.new()
			bar.custom_minimum_size = Vector2(20, 3)
			bar.color = Color(0.243, 0.173, 0.137, 1.0)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bars_vbox.add_child(bar)
		menu_btn.add_child(bars_vbox)
		menu_btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
			PauseMenu.pause_game()
		)
		root_ctrl.add_child(menu_btn)


func set_outdoor_mode(outdoor: bool) -> void:
	if outdoor and is_instance_valid(wasd_hint_group):
		wasd_hint_group.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(7.0)
		tw.tween_property(wasd_hint_group, "modulate:a", 0.0, 0.8)


func _on_stress_changed(val: int) -> void:
	stress_bar.value = val
	stress_value_label.text = str(val)
	if val >= 78:
		portrait_tex.texture = PORT_STRESSED
	elif val >= 42:
		portrait_tex.texture = PORT_NEUTRAL
	else:
		portrait_tex.texture = PORT_HAPPY


func _on_energy_changed(val: int) -> void:
	energy_bar.value = val
	energy_value_label.text = str(val)
	if val >= 70:
		energy_bar.modulate = Color(1.0, 1.0, 0.92, 1.0)
	elif val >= 30:
		energy_bar.modulate = Color(0.98, 0.86, 0.62, 1.0)
	else:
		energy_bar.modulate = Color(0.95, 0.52, 0.42, 1.0)


func _on_day_changed(day: int) -> void:
	day_number_label.text = str(day)
	todo_header_label.text = "To-Do Cuti Hari %d:" % day
	if is_instance_valid(_calendar_icon_tex):
		var idx := clampi(day, 1, CALENDAR_TEXS.size()) - 1
		_calendar_icon_tex.texture = CALENDAR_TEXS[idx]


func _on_time_changed(clk: String, sub: String) -> void:
	clock_label.text = clk
	date_sub_label.text = sub
	if is_instance_valid(_analog_clock):
		_analog_clock.set_clock_time(clk)


func _on_phase_changed(phase: String) -> void:
	if not is_instance_valid(_time_phase_badge) or not is_instance_valid(_time_panel_style):
		return
	_time_phase_badge.text = "[%s]" % phase
	match phase:
		"PAGI":
			_time_panel_style.bg_color = Color(0.98, 0.94, 0.78, 0.96)
			_time_phase_badge.add_theme_color_override("font_color", Color(0.68, 0.42, 0.08, 1.0))
			_time_clock_label.add_theme_color_override("font_color", Color(0.14, 0.15, 0.17, 1.0))
		"SIANG":
			_time_panel_style.bg_color = Color(0.88, 0.96, 1.0, 0.96)
			_time_phase_badge.add_theme_color_override("font_color", Color(0.14, 0.48, 0.72, 1.0))
			_time_clock_label.add_theme_color_override("font_color", Color(0.12, 0.16, 0.2, 1.0))
		"SORE":
			_time_panel_style.bg_color = Color(0.99, 0.84, 0.7, 0.96)
			_time_phase_badge.add_theme_color_override("font_color", Color(0.66, 0.26, 0.1, 1.0))
			_time_clock_label.add_theme_color_override("font_color", Color(0.18, 0.12, 0.1, 1.0))
		"MALAM":
			_time_panel_style.bg_color = Color(0.16, 0.2, 0.34, 0.96)
			_time_phase_badge.add_theme_color_override("font_color", Color(0.98, 0.85, 0.46, 1.0))
			_time_clock_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0))


func _on_zone_changed(zone_text: String) -> void:
	location_label.text = zone_text


func _on_signal_changed(sig: String) -> void:
	signal_badge.text = sig
	var target_tex: Texture2D = SIG_4G

	match sig:
		"4G":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.25, 0.22))
			tip_note_label.text = "Sinyal 4G kuat, rawan spam bos!"
			tip_note_label.add_theme_color_override("font_color", Color(0.95, 0.50, 0.45))
			target_tex = SIG_4G
		"2 Bar":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.72, 0.20))
			tip_note_label.text = "Sinyal 2 bar, notifikasi kadang masuk"
			tip_note_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
			target_tex = SIG_2_BAR
		"1 Bar":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.58, 0.18))
			tip_note_label.text = "Sinyal 1 bar, jarang ada chat tembus"
			tip_note_label.add_theme_color_override("font_color", Color(0.96, 0.70, 0.35))
			target_tex = SIG_1_BAR
		"No Service":
			signal_badge.add_theme_color_override("font_color", Color(0.25, 0.72, 0.38))
			tip_note_label.text = "Tanpa sinyal, aman dari kantor!"
			tip_note_label.add_theme_color_override("font_color", Color(0.45, 0.88, 0.56))
			target_tex = SIG_NO_SERVICE
		_:
			signal_badge.add_theme_color_override("font_color", Color(0.35, 0.68, 0.92))
			tip_note_label.text = "Mode Pesawat aktif, cuti tenang!"
			tip_note_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.98))
			target_tex = SIG_AIRPLANE

	if is_instance_valid(_signal_icon_tex):
		if _signal_icon_tex.texture != target_tex:
			_signal_icon_tex.texture = target_tex
			_signal_icon_tex.pivot_offset = _signal_icon_tex.size * 0.5
			_signal_icon_tex.scale = Vector2(1.16, 1.16)
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(_signal_icon_tex, "scale", Vector2.ONE, 0.22)


func _on_todo_changed(text: String) -> void:
	todo_label.text = text


func _on_inventory_changed(items: Array[String]) -> void:
	bag_button.text = "Tas Cuti (%d)" % items.size()
	if not is_instance_valid(_bag_items_vbox):
		var parent := bag_list_label.get_parent()
		if is_instance_valid(parent):
			_bag_items_vbox = VBoxContainer.new()
			_bag_items_vbox.name = "BagItemsVBox"
			_bag_items_vbox.add_theme_constant_override("separation", 5)
			parent.add_child(_bag_items_vbox)

	if is_instance_valid(_bag_items_vbox):
		for ch in _bag_items_vbox.get_children():
			ch.queue_free()

	if items.is_empty():
		bag_list_label.visible = true
		bag_list_label.text = "(Tas masih kosong)\nAmbil barang di kamar!"
		if is_instance_valid(_bag_items_vbox):
			_bag_items_vbox.visible = false
		return

	bag_list_label.visible = false
	if is_instance_valid(_bag_items_vbox):
		_bag_items_vbox.visible = true
		for item in items:
			if item == "Bekal & Ransel Cuti" or item == "Bekal Makanan & Termos Kopi":
				var btn := _make_bag_item_button("• %s  [Pakai: +25 Semangat, -1 Stres]" % item, Color(0.18, 0.52, 0.28))
				btn.pressed.connect(func():
					_use_bag_consumable(item, 25, -1, "Bekal Cuti", "Ransel Cuti" if item == "Bekal & Ransel Cuti" else "")
				)
				_bag_items_vbox.add_child(btn)
			elif item == "Ikan Segar Danau":
				var btn := _make_bag_item_button("• %s  [Pakai: +18 Semangat | Simpan u/ Day 6]" % item, Color(0.16, 0.44, 0.68))
				btn.pressed.connect(func():
					_use_bag_consumable(item, 18, -1, "Ikan Segar Danau", "")
				)
				_bag_items_vbox.add_child(btn)
			else:
				var tag := "[Perlengkapan]" if (item.contains("Ransel") or item.contains("Tiket")) else "[Quest]"
				var lbl := Label.new()
				lbl.text = "• %s  %s" % [item, tag]
				lbl.add_theme_font_size_override("font_size", 13)
				lbl.add_theme_color_override("font_color", Color(0.243, 0.173, 0.137, 0.92))
				_bag_items_vbox.add_child(lbl)


func _make_bag_item_button(txt: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", accent)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.95, 0.93, 0.86, 1.0)
	st.border_color = accent
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", st)
	var sth := st.duplicate() as StyleBoxFlat
	sth.bg_color = accent
	btn.add_theme_stylebox_override("hover", sth)
	btn.add_theme_stylebox_override("pressed", sth)
	return btn


func _use_bag_consumable(item_name: String, energy_gain: int, stress_delta: int, label_short: String, replacement_item: String) -> void:
	if not GameManager.inventory.has(item_name):
		return
	AudioManager.play_sfx("pickup", -3.0, 0.04)
	GameManager.remove_items_matching(item_name)
	if replacement_item != "":
		GameManager.add_item(replacement_item)
	GameManager.change_energy(energy_gain)
	GameManager.change_stress(stress_delta)
	GameManager.log_activity("Menyantap %s dari Tas Cuti" % label_short)
	bag_panel.visible = false
	GameManager.show_dialogue("Raka", [
		"Untung bawa %s di tas! Tenaga langsung pulih di perjalanan. (Semangat +%d, Stres %d)" % [label_short, energy_gain, stress_delta]
	], Callable())


func _on_bag_button_pressed() -> void:
	AudioManager.play_sfx("ui_click", -5.0, 0.05)
	bag_panel.visible = not bag_panel.visible


class _AnalogClockWidget extends Control:
	var _hour: int = 8
	var _minute: int = 0

	func set_clock_time(clk: String) -> void:
		var parts := clk.strip_edges().split(":")
		if parts.size() >= 2:
			_hour = int(parts[0])
			_minute = int(parts[1])
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.45
		var border_col := Color(0.243, 0.173, 0.137, 1.0)
		var face_col := Color(0.957, 0.914, 0.816, 1.0)

		# Bingkai & muka jam bergaya gambar tangan cozy
		draw_circle(center + Vector2(1.5, 2.0), radius + 2.5, Color(0.10, 0.08, 0.06, 0.25))
		draw_circle(center, radius + 2.5, border_col)
		draw_circle(center, radius - 1.5, face_col)

		# 12 tanda angka jam
		for i in range(12):
			var ang := float(i) * (TAU / 12.0) - PI * 0.5
			var is_major := (i % 3 == 0)
			var r_in := radius * (0.70 if is_major else 0.80)
			var r_out := radius * 0.90
			var p0 := center + Vector2(cos(ang), sin(ang)) * r_in
			var p1 := center + Vector2(cos(ang), sin(ang)) * r_out
			draw_line(p0, p1, border_col, 2.2 if is_major else 1.3, true)

		# Jarum jam & jarum menit sesuai waktu saat ini
		var min_ang := (float(_minute) / 60.0) * TAU - PI * 0.5
		var hr_ang := ((float(_hour % 12) + float(_minute) / 60.0) / 12.0) * TAU - PI * 0.5
		var hr_tip := center + Vector2(cos(hr_ang), sin(hr_ang)) * (radius * 0.50)
		var min_tip := center + Vector2(cos(min_ang), sin(min_ang)) * (radius * 0.72)
		draw_line(center, hr_tip, border_col, 3.2, true)
		draw_line(center, min_tip, Color(0.76, 0.24, 0.18, 1.0), 2.2, true)
		draw_circle(center, 3.0, border_col)
