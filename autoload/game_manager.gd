extends Node
## Global GameManager Autoload — Where the Signal Ends
## Menyimpan status hari, stres, energi, sinyal HP, jam, zona, inventory, dan progres quest.

signal stress_changed(new_stress: int)
signal energy_changed(new_energy: int)
signal day_changed(new_day: int)
signal signal_changed(new_signal: String)
signal todo_changed(new_todo: String)
signal inventory_changed(items: Array[String])
signal time_changed(clock_text: String, sub_text: String)
signal zone_changed(zone_label: String)
signal phase_changed(phase: String)
signal dialogue_requested(speaker: String, lines: Array[String], callback: Callable)
signal boss_popup_requested(popup_count: int, duration: float, callback: Callable)

var current_day: int = 1
var time_of_day: String = "Malam" # Pagi / Siang / Sore / Malam
var day_phase: String = "PAGI" # PAGI / SIANG / SORE / MALAM
var stress: int = 85
var energy: int = 90
var signal_strength: String = "4G" # "4G", "1 Bar", "No Service"
var current_todo: String = "Cek laptop untuk sewa van cuti"
var zone_label: String = "Kamar Raka"
var clock_text: String = "20:45"
var date_sub_text: String = "Malam Sebelum Cuti"
var airplane_mode_unlocked: bool = false

var inventory: Array[String] = []
var is_ui_locked: bool = false

# Progres khusus Hari 1 (Kamar)
var day1_van_rented: bool = false
var day1_destination: String = ""
var day1_has_backpack: bool = false
var day1_has_food: bool = false
var day1_window_checked: bool = false
var day1_boss_tutorial_done: bool = false


func reset_day1() -> void:
	current_day = 1
	time_of_day = "Malam"
	stress = 85
	energy = 90
	signal_strength = "4G"
	zone_label = "Kamar Raka"
	clock_text = "20:45"
	date_sub_text = "Malam Sebelum Cuti"
	airplane_mode_unlocked = false
	inventory.clear()
	is_ui_locked = false
	day1_van_rented = false
	day1_destination = ""
	day1_has_backpack = false
	day1_has_food = false
	day1_window_checked = false
	day1_boss_tutorial_done = false
	update_day1_todo()
	stress_changed.emit(stress)
	energy_changed.emit(energy)
	day_changed.emit(current_day)
	signal_changed.emit(signal_strength)
	time_changed.emit(clock_text, date_sub_text)
	zone_changed.emit(zone_label)
	inventory_changed.emit(inventory)


func start_village_journey() -> void:
	current_day = 2
	time_of_day = "Pagi"
	day_phase = "PAGI"
	is_ui_locked = false
	airplane_mode_unlocked = false
	if day1_destination == "":
		day1_destination = "Desa Wisata Sawah Lestari"
	if stress <= 0:
		stress = 72
	else:
		stress = clampi(stress - 8, 50, 78)
	energy = 100
	inventory.clear()
	inventory.append("Bekal & Ransel Cuti")
	set_time_display("08:15", "Hari ke-2 • Tiba di Desa")
	set_zone_display("Selatan • Jalan & Sawah", "4G")
	day_changed.emit(current_day)
	phase_changed.emit(day_phase)
	stress_changed.emit(stress)
	energy_changed.emit(energy)
	inventory_changed.emit(inventory)


func set_day_phase(new_phase: String, new_clock: String = "", new_sub: String = "") -> void:
	day_phase = new_phase.to_upper()
	match day_phase:
		"PAGI":
			time_of_day = "Pagi"
		"SIANG":
			time_of_day = "Siang"
		"SORE":
			time_of_day = "Sore"
		"MALAM":
			time_of_day = "Malam"
	if new_clock != "":
		set_time_display(new_clock, new_sub if new_sub != "" else date_sub_text)
	phase_changed.emit(day_phase)


func advance_to_day(new_day: int) -> void:
	current_day = new_day
	energy = 100
	airplane_mode_unlocked = (new_day >= 5)
	day_changed.emit(current_day)
	energy_changed.emit(energy)


func set_time_display(new_clock: String, new_sub: String) -> void:
	clock_text = new_clock
	date_sub_text = new_sub
	time_changed.emit(clock_text, date_sub_text)


func set_zone_display(new_zone: String, new_sig: String) -> void:
	zone_label = new_zone
	set_signal_strength(new_sig)
	zone_changed.emit(zone_label)


func change_stress(amount: int) -> void:
	stress = clampi(stress + amount, 0, 100)
	stress_changed.emit(stress)


func change_energy(amount: int) -> void:
	energy = clampi(energy + amount, 0, 100)
	energy_changed.emit(energy)


func set_signal_strength(level: String) -> void:
	if signal_strength != level:
		signal_strength = level
		signal_changed.emit(signal_strength)


func set_todo(text: String) -> void:
	current_todo = text
	todo_changed.emit(current_todo)


func add_item(item_name: String) -> void:
	if not inventory.has(item_name):
		inventory.append(item_name)
		inventory_changed.emit(inventory)


func remove_items_matching(substr: String) -> void:
	var changed := false
	for i in range(inventory.size() - 1, -1, -1):
		if inventory[i].contains(substr):
			inventory.remove_at(i)
			changed = true
	if changed:
		inventory_changed.emit(inventory)


func is_day1_ready_to_sleep() -> bool:
	return day1_van_rented and day1_has_backpack and day1_has_food


func update_day1_todo() -> void:
	if not day1_van_rented:
		set_todo("Buka Laptop: Cari tujuan & sewa van")
	elif not day1_has_backpack and not day1_has_food:
		set_todo("Ambil Ransel & Bekal perjalanan")
	elif not day1_has_backpack:
		set_todo("Ambil Ransel di dekat rak")
	elif not day1_has_food:
		set_todo("Ambil Kotak Bekal di meja makan")
	else:
		set_todo("Semua siap! Tidur di kasur -> Hari 2")


func show_dialogue(speaker: String, lines: Array[String], callback: Callable = Callable()) -> void:
	dialogue_requested.emit(speaker, lines, callback)


func trigger_boss_popup(popup_count: int = 4, duration: float = 12.0, callback: Callable = Callable()) -> void:
	boss_popup_requested.emit(popup_count, duration, callback)
