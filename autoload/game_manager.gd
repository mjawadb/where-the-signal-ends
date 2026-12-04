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
signal boss_popup_requested(popup_count: int, duration: float, callback: Callable, difficulty: String)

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

# Progres Jurnal & Statistik Perjalanan 7 Hari (untuk Jurnal Harian & 3 Ending)
var daily_activities: Array[String] = []
var journal_entries: Array[Dictionary] = []
var journaled_days: Array[int] = []
var talked_villagers_today: Array[String] = []
var total_fish_caught: int = 0
var total_boss_wins: int = 0
var total_breath_sessions: int = 0

var inventory: Array[String] = []
var is_ui_locked: bool = false

# Progres khusus Hari 1 (Kamar)
var day1_van_rented: bool = false
var day1_destination: String = ""
var day1_has_backpack: bool = false
var day1_has_food: bool = false
var day1_window_checked: bool = false
var day1_boss_tutorial_done: bool = false

var _transition_layer: CanvasLayer
var _transition_curtain: ColorRect
var _transition_tween: Tween
var _is_scene_transitioning: bool = false


func _ready() -> void:
	# Pasang NunitoSemiBold sebagai fallback simbol untuk seluruh ketebalan Fredoka (500/600/700)
	var fallback_font := load("res://assets/fonts/NunitoSemiBold.ttf") as Font
	if fallback_font != null:
		var fb: Array[Font] = [fallback_font]
		for fpath: String in [
			"res://assets/fonts/FredokaMedium.ttf",
			"res://assets/fonts/FredokaSemiBold.ttf",
			"res://assets/fonts/FredokaBold.ttf",
		]:
			var ff := load(fpath) as FontFile
			if ff != null:
				ff.fallbacks = fb
	_build_transition_curtain()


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
		stress = 80
	else:
		stress = clampi(stress, 76, 84)
	energy = 62
	inventory.clear()
	inventory.append("Bekal & Ransel Cuti")
	daily_activities.clear()
	journal_entries.clear()
	journaled_days.clear()
	talked_villagers_today.clear()
	total_fish_caught = 0
	total_boss_wins = 0
	total_breath_sessions = 0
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
	daily_activities.clear()
	talked_villagers_today.clear()
	airplane_mode_unlocked = (new_day >= 5)
	day_changed.emit(current_day)
	energy_changed.emit(energy)


func is_high_mood() -> bool:
	return energy >= 75


func is_low_mood() -> bool:
	return energy < 30


func apply_relax_relief(base_amount: int) -> int:
	var bonus := 1 if (is_high_mood() and base_amount >= 2) else 0
	var total := base_amount + bonus
	change_stress(-total)
	return total


func reward_villager_chat(npc_id: String) -> bool:
	if npc_id == "" or talked_villagers_today.has(npc_id):
		return false
	talked_villagers_today.append(npc_id)
	change_energy(6)
	var relief := 3 if npc_id == "npc_oyen" else 2
	change_stress(-relief)
	return true


func log_activity(desc: String) -> void:
	var clean := desc.strip_edges()
	if clean != "" and not daily_activities.has(clean):
		daily_activities.append(clean)


func has_journaled_today() -> bool:
	return journaled_days.has(current_day)


func save_journal_entry(reflection_tag: String, note: String, mood_label: String) -> int:
	if has_journaled_today():
		return 0
	journaled_days.append(current_day)
	var entry := {
		"day": current_day,
		"activities": daily_activities.duplicate(),
		"reflection": reflection_tag,
		"note": note.strip_edges(),
		"mood": mood_label,
		"stress_after": 0,
	}
	# Penurunan stres seimbang (-2, atau -3 jika Semangat Tinggi >= 75)
	var base_relief := 2
	var relief := apply_relax_relief(base_relief)
	change_energy(12)
	entry["stress_after"] = stress
	journal_entries.append(entry)
	return relief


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


func trigger_boss_popup(popup_count: int = 4, duration: float = 12.0, callback: Callable = Callable(), difficulty: String = "") -> void:
	boss_popup_requested.emit(popup_count, duration, callback, difficulty)


func trigger_boss_typing(difficulty: String = "medium", callback: Callable = Callable()) -> void:
	boss_popup_requested.emit(0, 0.0, callback, difficulty)


func _build_transition_curtain() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 120
	_transition_layer.visible = false
	add_child(_transition_layer)

	_transition_curtain = ColorRect.new()
	_transition_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_curtain.color = Color(0.02, 0.02, 0.03, 0.0)
	_transition_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_transition_curtain)


func clear_black_curtain_instant() -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_is_scene_transitioning = false
	if is_instance_valid(_transition_curtain):
		_transition_curtain.color.a = 0.0
		_transition_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_transition_layer):
		_transition_layer.visible = false


func transition_to_scene(scene_path: String, fade_out_sec: float = 0.45, fade_in_sec: float = 0.65, keep_for_custom_enter: bool = false) -> void:
	if _is_scene_transitioning:
		return
	_is_scene_transitioning = true
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()

	_transition_layer.visible = true
	_transition_curtain.mouse_filter = Control.MOUSE_FILTER_STOP

	if fade_out_sec > 0.0 and _transition_curtain.color.a < 0.99:
		_transition_tween = create_tween()
		_transition_tween.tween_property(_transition_curtain, "color:a", 1.0, fade_out_sec).set_trans(Tween.TRANS_SINE)
		await _transition_tween.finished
	else:
		_transition_curtain.color.a = 1.0

	await get_tree().process_frame
	if not is_inside_tree():
		_is_scene_transitioning = false
		return

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame

	if keep_for_custom_enter:
		return

	if fade_in_sec > 0.0:
		_transition_tween = create_tween()
		_transition_tween.tween_property(_transition_curtain, "color:a", 0.0, fade_in_sec).set_trans(Tween.TRANS_SINE)
		await _transition_tween.finished

	clear_black_curtain_instant()
