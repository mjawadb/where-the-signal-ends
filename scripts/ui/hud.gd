extends CanvasLayer
## HUD Signature V2 — Kartu Cuti Karyawan (dengan Portrait Raka), Kalender Spiral, HP di Kanan, dan Tas Cuti.

const PORT_STRESSED := preload("res://assets/art/characters/port_mc_stressed.png")
const PORT_NEUTRAL := preload("res://assets/art/characters/port_mc_neutral.png")
const PORT_HAPPY := preload("res://assets/art/characters/port_mc_happy.png")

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

var _signal_bars: Array[ColorRect] = []
var _signal_top_text: Label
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

	var status_row := HBoxContainer.new()
	status_row.name = "TopStatusWidgets"
	status_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	status_row.add_theme_constant_override("separation", 10)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Signal Bar Panel
	var sig_panel := PanelContainer.new()
	sig_panel.name = "SignalTopPanel"
	sig_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sig_style := StyleBoxFlat.new()
	sig_style.bg_color = Color(0.95, 0.93, 0.87, 0.94)
	sig_style.border_color = Color(0.18, 0.2, 0.22, 1.0)
	sig_style.set_border_width_all(3)
	sig_style.set_corner_radius_all(10)
	sig_style.set_content_margin_all(10)
	sig_panel.add_theme_stylebox_override("panel", sig_style)

	var sig_vbox := VBoxContainer.new()
	sig_vbox.add_theme_constant_override("separation", 4)
	var sig_hdr := Label.new()
	sig_hdr.text = "SINYAL HP"
	sig_hdr.add_theme_font_size_override("font_size", 11)
	sig_hdr.add_theme_color_override("font_color", Color(0.28, 0.3, 0.33, 1.0))
	sig_vbox.add_child(sig_hdr)

	var sig_mid := HBoxContainer.new()
	sig_mid.add_theme_constant_override("separation", 8)
	var bars_box := HBoxContainer.new()
	bars_box.custom_minimum_size = Vector2(38, 24)
	bars_box.size_flags_vertical = Control.SIZE_SHRINK_END
	bars_box.add_theme_constant_override("separation", 3)
	var heights: Array[float] = [7.0, 12.0, 17.0, 22.0]
	for h in heights:
		var bar_wrap := Control.new()
		bar_wrap.custom_minimum_size = Vector2(6, 22)
		var bar := ColorRect.new()
		bar.size = Vector2(6, h)
		bar.position = Vector2(0, 22.0 - h)
		bar.color = Color(0.32, 0.72, 0.42, 1.0)
		bar_wrap.add_child(bar)
		bars_box.add_child(bar_wrap)
		_signal_bars.append(bar)
	sig_mid.add_child(bars_box)

	_signal_top_text = Label.new()
	_signal_top_text.text = "4G"
	_signal_top_text.add_theme_font_size_override("font_size", 16)
	_signal_top_text.add_theme_color_override("font_color", Color(0.14, 0.16, 0.18, 1.0))
	sig_mid.add_child(_signal_top_text)
	sig_vbox.add_child(sig_mid)
	sig_panel.add_child(sig_vbox)
	status_row.add_child(sig_panel)

	# Time of Day Badge Panel
	var time_panel := PanelContainer.new()
	time_panel.name = "TimeTopPanel"
	time_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_panel_style = StyleBoxFlat.new()
	_time_panel_style.bg_color = Color(0.97, 0.92, 0.76, 0.95)
	_time_panel_style.border_color = Color(0.18, 0.2, 0.22, 1.0)
	_time_panel_style.set_border_width_all(3)
	_time_panel_style.set_corner_radius_all(10)
	_time_panel_style.set_content_margin_all(10)
	time_panel.add_theme_stylebox_override("panel", _time_panel_style)

	var time_vbox := VBoxContainer.new()
	time_vbox.add_theme_constant_override("separation", 2)
	_time_phase_badge = Label.new()
	_time_phase_badge.text = "[PAGI]"
	_time_phase_badge.add_theme_font_size_override("font_size", 12)
	_time_phase_badge.add_theme_color_override("font_color", Color(0.24, 0.28, 0.32, 1.0))
	time_vbox.add_child(_time_phase_badge)

	_time_clock_label = Label.new()
	_time_clock_label.text = "07:30"
	_time_clock_label.add_theme_font_size_override("font_size", 17)
	_time_clock_label.add_theme_color_override("font_color", Color(0.12, 0.14, 0.16, 1.0))
	time_vbox.add_child(_time_clock_label)
	time_panel.add_child(time_vbox)
	status_row.add_child(time_panel)

	top_left_hbox.add_child(status_row)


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


func _on_time_changed(clk: String, sub: String) -> void:
	clock_label.text = clk
	date_sub_label.text = sub
	if is_instance_valid(_time_clock_label):
		_time_clock_label.text = clk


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
	var active_bars := 4
	var active_color := Color(0.25, 0.75, 0.45, 1.0)
	match sig:
		"4G":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.25, 0.22))
			tip_note_label.text = "Sinyal 4G kuat — rawan spam bos!"
			tip_note_label.add_theme_color_override("font_color", Color(0.95, 0.50, 0.45))
			active_bars = 4
			active_color = Color(0.25, 0.75, 0.45, 1.0)
		"2 Bar":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.72, 0.20))
			tip_note_label.text = "Sinyal 2 bar — notifikasi kadang masuk"
			tip_note_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
			active_bars = 2
			active_color = Color(0.92, 0.65, 0.16, 1.0)
		"1 Bar":
			signal_badge.add_theme_color_override("font_color", Color(0.95, 0.58, 0.18))
			tip_note_label.text = "Sinyal 1 bar — jarang ada chat tembus"
			tip_note_label.add_theme_color_override("font_color", Color(0.96, 0.70, 0.35))
			active_bars = 1
			active_color = Color(0.88, 0.42, 0.22, 1.0)
		"No Service":
			signal_badge.add_theme_color_override("font_color", Color(0.25, 0.72, 0.38))
			tip_note_label.text = "Tanpa sinyal — aman dari kantor!"
			tip_note_label.add_theme_color_override("font_color", Color(0.45, 0.88, 0.56))
			active_bars = 0
			active_color = Color(0.75, 0.28, 0.28, 1.0)
		_:
			signal_badge.add_theme_color_override("font_color", Color(0.35, 0.68, 0.92))
			tip_note_label.text = "Mode Pesawat aktif — cuti tenang!"
			tip_note_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.98))
			active_bars = 0
			active_color = Color(0.35, 0.65, 0.92, 1.0)

	if is_instance_valid(_signal_top_text):
		_signal_top_text.text = sig
		_signal_top_text.add_theme_color_override("font_color", active_color.darkened(0.22) if active_bars > 0 else Color(0.35, 0.38, 0.42, 1.0))
	for i in range(_signal_bars.size()):
		if is_instance_valid(_signal_bars[i]):
			_signal_bars[i].color = active_color if i < active_bars else Color(0.76, 0.75, 0.72, 1.0)


func _on_todo_changed(text: String) -> void:
	todo_label.text = text


func _on_inventory_changed(items: Array[String]) -> void:
	if items.is_empty():
		bag_list_label.text = "(Tas masih kosong)\nAmbil barang di kamar!"
	else:
		var lines: PackedStringArray = []
		for item in items:
			lines.append("• " + item)
		bag_list_label.text = "\n".join(lines)
	bag_button.text = "Tas Cuti (%d)" % items.size()


func _on_bag_button_pressed() -> void:
	AudioManager.play_sfx("ui_click", -5.0, 0.05)
	bag_panel.visible = not bag_panel.visible
