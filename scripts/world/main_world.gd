extends Node3D
## Dunia Utama 4-Zona (Selatan, Lembah Sungai, Bukit Kabin Terpencil, Hutan Lebat & Danau Utara)
## Orkestrator kamera, zona sinyal, transisi hari, serta pendelegasian ke DayHandler (Hari 2-7).

const DAY_HANDLERS := {
	2: preload("res://scripts/world/days/day2_handler.gd"),
	3: preload("res://scripts/world/days/day3_handler.gd"),
	4: preload("res://scripts/world/days/day4_handler.gd"),
	5: preload("res://scripts/world/days/day5_handler.gd"),
	6: preload("res://scripts/world/days/day6_handler.gd"),
	7: preload("res://scripts/world/days/day7_handler.gd"),
}


@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var cam: Camera3D = $Camera3D
@onready var player: CharacterBody3D = $Player25D
@onready var interactables_root: Node3D = $Interactables
@onready var lighting: DayNightLighting = $LightingController
@onready var wildlife: WildlifeManager = $WildlifeManager
@onready var scenery: WorldScenery = $SceneryBuilder
@onready var hud: CanvasLayer = $HUD
@onready var dialogue_box: CanvasLayer = $DialogueBox
@onready var boss_popup: CanvasLayer = $BossPopupAttack
@onready var timing_minigame: CanvasLayer = $TimingMinigame


var _props: Dictionary = {}
var _day_handler: DayHandler

# State lintas hari (dipakai Day 4 -> Day 5 -> Day 7)
var crate_recovered: bool = false
var airplane_triggered: bool = false
var airplane_active: bool = false

# Batas harian anti-spam (makan maks 1x/fase & 2x/hari, mancing 2x/hari, Oyen & Overlook 1x/hari)
var _meals_eaten_phases: Array[String] = []
var _fishes_caught_today: int = 0
var _petted_oyen_today: bool = false
var _visited_overlook_today: bool = false

var _current_zone: String = ""
var _boss_cooldown: float = 16.0
var _atmosphere: WorldAtmosphere
var _cabin_interior: CabinInterior
var _overlook_pov: OverlookPOVController
var _waypoint_hud: QuestWaypointHUD
var _morning_overlay: CanvasLayer
var _morning_title: Label
var _morning_sub: Label
var _pending_orientation_day: int = 0
var _pre_cabin_todo: String = ""


func _ready() -> void:
	if GameManager.current_day < 2:
		GameManager.start_village_journey()

	lighting.setup(world_env, sun_light, player)
	if player.has_method("get_shadow_node"):
		lighting.register_shadow(player.get_shadow_node(), Vector3(0.0, 0.025, 0.0), Vector3(1.05, 1.0, 0.90), 0.55)
	if player.has_method("set_surface_sampler"):
		player.set_surface_sampler(Callable(self, "sample_world_surface"))

	_atmosphere = WorldAtmosphere.new()
	_atmosphere.name = "WorldAtmosphere"
	add_child(_atmosphere)
	_atmosphere.setup(player, self)

	_cabin_interior = CabinInterior.new()
	_cabin_interior.name = "CabinInterior"
	add_child(_cabin_interior)
	_cabin_interior.setup(self)
	_cabin_interior.exited_cabin.connect(_on_exited_cabin)
	_cabin_interior.sleep_requested.connect(_handle_cabin_sleep)

	_overlook_pov = OverlookPOVController.new()
	_overlook_pov.name = "OverlookPOVController"
	add_child(_overlook_pov)
	_overlook_pov.setup(self, player, cam, hud)

	scenery.build(lighting, _atmosphere)
	wildlife.populate(lighting)
	_props = InteractableProp.spawn_world_props(interactables_root, lighting, _on_prop_interacted)
	_waypoint_hud = QuestWaypointHUD.new()
	_waypoint_hud.name = "QuestWaypointHUD"
	add_child(_waypoint_hud)
	_waypoint_hud.setup(self, player, cam, _props)
	_build_morning_banner_ui()

	AudioManager.play_bgm_village()
	if not GameManager.stress_changed.is_connected(_on_world_stress_changed):
		GameManager.stress_changed.connect(_on_world_stress_changed)
	if hud.has_method("set_outdoor_mode"):
		hud.set_outdoor_mode(true)

	_setup_day_state(GameManager.current_day)
	lighting.apply_phase(GameManager.day_phase, true)
	_atmosphere.apply_phase(GameManager.day_phase, true)
	wildlife.set_phase(GameManager.day_phase)
	_update_player_zone(true)
	_on_world_stress_changed(GameManager.stress)

	if OS.is_debug_build():
		var dev_menu := DevDebugMenu.new()
		add_child(dev_menu)
		dev_menu.setup(self)


func _process(delta: float) -> void:
	if is_instance_valid(_cabin_interior) and _cabin_interior.is_inside_cabin():
		return
	if is_instance_valid(_overlook_pov) and _overlook_pov.is_active():
		return

	var target_cam := Vector3(
		clampf(player.global_position.x, -43.0, 43.0),
		5.4,
		clampf(player.global_position.z + 11.2, -49.0, 66.5)
	)
	cam.global_position = cam.global_position.lerp(target_cam, 6.5 * delta)

	if is_instance_valid(_day_handler):
		_day_handler.tick(delta)

	_update_player_zone(false)

	if not GameManager.is_ui_locked and not airplane_active:
		_boss_cooldown -= delta
		if _boss_cooldown <= 0.0 and GameManager.day_phase != "MALAM":
			if GameManager.current_day >= 5 and not airplane_triggered and _current_zone != "UTARA":
				# Pastikan momen klimaks Mode Pesawat Hari ke-5 pasti terpicu di zona mana pun yg masih ada sinyal!
				_trigger_village_boss_spam(false)
			elif _current_zone == "SELATAN":
				_trigger_village_boss_spam(false)
			elif _current_zone == "LEMBAH_SUNGAI" and randf() < 0.35:
				_trigger_village_boss_spam(true)
			elif _current_zone == "BUKIT_KABIN":
				# Sinyal 1 bar: masih bisa sesekali tembus spam bos, tapi sangat jarang & level ringan!
				if randf() < 0.14:
					_trigger_village_boss_spam(true, true)
				else:
					_boss_cooldown = randf_range(32.0, 46.0)
			else:
				_boss_cooldown = 18.0


func _update_player_zone(force: bool) -> void:
	var p := player.global_position
	var next_zone := "SELATAN"
	var z_label := "Desa Selatan"
	var sig := "4G"

	if p.z < -18.0 or (p.z < -12.0 and p.x > 6.0):
		next_zone = "UTARA"
		z_label = "Hutan & Danau"
		sig = "No Service"
	elif p.z <= 4.0 and p.x < 6.0:
		next_zone = "BUKIT_KABIN"
		z_label = "Bukit Kabin"
		sig = "1 Bar"
	elif p.z <= 20.0:
		next_zone = "LEMBAH_SUNGAI"
		z_label = "Lembah Sungai"
		sig = "2 Bar"

	if airplane_active:
		sig = "Mode Pesawat"

	if force or next_zone != _current_zone or sig != GameManager.signal_strength:
		_current_zone = next_zone
		GameManager.set_zone_display(z_label, sig)


func _trigger_village_boss_spam(weak_signal: bool = false, very_weak: bool = false) -> void:
	_boss_cooldown = randf_range(58.0, 78.0) if very_weak else randf_range(34.0, 48.0)
	if GameManager.current_day >= 5 and not airplane_triggered:
		airplane_triggered = true
		GameManager.airplane_mode_unlocked = true
		GameManager.show_dialogue("Raka", [
			"HP bergetar lagi di desa... Bos tetap saja mencari-cari di waktu cuti!",
			"Sudah cukup! Mulai hari ke-5 ini, saatnya tekan tombol MODE PESAWAT!"
		], func():
			GameManager.trigger_boss_typing("extreme", func(_ok: bool):
				airplane_active = true
				_update_player_zone(true)
				GameManager.show_dialogue("Raka", [
					"Mode Pesawat aktif! Notifikasi kerja terputus total.",
					"Sekarang sore hari di desa terasa jauh lebih ringan!"
				], Callable())
			)
		)
	else:
		var diff := ""
		if very_weak:
			diff = "easy"
		elif weak_signal:
			diff = "easy" if GameManager.current_day <= 3 else "medium"
		GameManager.trigger_boss_typing(diff, Callable())


# ------------------------------------------------------------------------------
# DAY HANDLER SETUP & LIGHTING
# ------------------------------------------------------------------------------
func _setup_day_state(day: int) -> void:
	_meals_eaten_phases.clear()
	_fishes_caught_today = 0
	_petted_oyen_today = false
	_visited_overlook_today = false
	if is_instance_valid(_atmosphere):
		_atmosphere.set_stress_mood(0.0, 0.0)
	# Reset prop quest default sebelum handler hari aktif mengatur kebutuhannya
	InteractableProp.set_group_active(_props, [
		"workshop_sign", "quest_kite",
		"tea_1", "tea_2", "tea_3",
		"wood_1", "wood_2", "wood_3",
		"mush_1", "mush_2", "mush_3", "mush_4",
		"clue_1", "clue_2", "clue_3",
		"stolen_crate", "npc_bang_jaka"
	], false)
	InteractableProp.set_van_repaired(_props, day >= 3)
	InteractableProp.set_campfire_burning(_props, false)
	if _props.has("npc_pak_budi"):
		_props["npc_pak_budi"].position = Vector3(-18.2, 0.0, 42.2)

	if is_instance_valid(_day_handler):
		_day_handler.queue_free()
		_day_handler = null

	var clamped_day := clampi(day, 2, 7)
	var handler_script: GDScript = DAY_HANDLERS[clamped_day]
	_day_handler = handler_script.new()
	_day_handler.name = "Day%dHandler" % clamped_day
	add_child(_day_handler)
	_day_handler.setup(self, player, cam, _props)
	_day_handler.enter_day()


func _apply_phase_lighting(phase: String) -> void:
	lighting.apply_phase(phase, false)
	if is_instance_valid(_atmosphere):
		_atmosphere.apply_phase(phase, false)
	AudioManager.set_world_phase_bgm(phase)
	wildlife.set_phase(phase)
	InteractableProp.set_prop_active(_props, "npc_kids", phase != "MALAM")
	InteractableProp.set_prop_active(_props, "npc_nenek_ratna", phase != "MALAM")
	InteractableProp.set_prop_active(_props, "npc_farmer_slamet", phase != "MALAM")
	InteractableProp.set_prop_active(_props, "npc_mbah_darmo", phase != "MALAM" or GameManager.current_day == 4)
	# Dito tidak berkeliaran di luar kabin saat malam (kecuali Malam Api Unggun Hari ke-6)
	var dito_visible := phase != "MALAM" or GameManager.current_day == 6
	InteractableProp.set_prop_active(_props, "npc_dito", dito_visible)


# ------------------------------------------------------------------------------
# INTERACTION DISPATCHER
# ------------------------------------------------------------------------------
func _on_prop_interacted(prop_id: String, prop_node: Node) -> void:
	if GameManager.is_ui_locked:
		return

	if prop_id == "cabin_sleep":
		enter_cabin_interior()
		return

	if is_instance_valid(_day_handler) and _day_handler.handle_interaction(prop_id, prop_node):
		return

	if VillageDialogues.show_villager_dialogue(prop_id, GameManager.current_day, GameManager.day_phase, GameManager.stress, self):
		return

	# Fallback aksi lingkungan & properti umum
	match prop_id:
		"van":
			GameManager.show_dialogue("Raka", [
				"Van sewaan sudah terparkir rapi dan mesinnya sehat untuk hari kepulangan di Hari ke-7 nanti."
			], Callable())
		"npc_oyen":
			AudioManager.play_sfx("interact", -3.0, 0.08)
			if not _petted_oyen_today:
				_petted_oyen_today = true
				var oyen_rel := GameManager.apply_relax_relief(1)
				GameManager.change_energy(10)
				GameManager.log_activity("Mengelus Si Oyen di teras Kabin")
				GameManager.show_dialogue("Si Oyen", [
					"Meow~ *Oyen mendengkur hangat sambil mengusap kaki celanamu*",
					"(Stres -%d, Semangat +10! Bonus elus 1x per hari)" % oyen_rel
				], Callable())
			else:
				GameManager.show_dialogue("Si Oyen", [
					"Meow~ *Oyen sudah pulas mengantuk di teras kabin.*"
				], Callable())
		"campfire":
			GameManager.show_dialogue("Perapian Batu", [
				"Batu perapian kabin hangat. Cocok untuk menyeduh teh atau api unggun malam."
			], Callable())
		"lake_dock":
			start_daily_fishing(Callable())
		"overlook", "bench_0", "bench_1", "bench_2", "bench_3", "bench_4", "bench_5", "bench_6":
			var is_first_sit := not _visited_overlook_today
			var ov_rel := 0
			if is_first_sit:
				_visited_overlook_today = true
				AudioManager.play_sfx("pickup", -4.0, 0.04)
				ov_rel = GameManager.apply_relax_relief(2)
				GameManager.change_energy(8)
				GameManager.log_activity("Duduk santai menikmati pemandangan desa di bangku kayu")
			var pov_lines := OverlookPOVController.get_phase_monologue(prop_id, GameManager.day_phase, is_first_sit, ov_rel)
			enter_bench_pov(prop_id, "Raka", pov_lines)
		"warung_meal", "cabin_meal":
			var place_name := "Meja Warung Bu Sari" if prop_id == "warung_meal" else "Meja Makan Kabin"
			if not can_eat_now():
				var reason := "Perutku sudah kenyang banget untuk hari ini (maksimal 2x makan per hari)!" if _meals_eaten_phases.size() >= 2 else "Perutku masih kenyang dari makan barusan. Nanti makan lagi kalau sudah ganti waktu!"
				GameManager.show_dialogue("Raka", [reason], Callable())
			else:
				mark_meal_eaten()
				AudioManager.play_sfx("pickup", -4.0, 0.05)
				GameManager.change_energy(32)
				GameManager.change_stress(-1)
				GameManager.log_activity("Makan hangat santai di " + place_name)
				GameManager.show_dialogue("Raka", [
					"Makan hangat di " + place_name + " tanpa terburu-buru rapat... tenaga langsung pulih! (Stres -1, Semangat +32)"
				], Callable())


func can_fish_today() -> bool:
	return _fishes_caught_today < 2


func start_daily_fishing(on_after_catch: Callable = Callable()) -> void:
	if not can_fish_today():
		GameManager.show_dialogue("Dermaga Ranu Asri", [
			"Hari ini kamu sudah menangkap 2 ikan segar! Cukup dulu ya, besok kita mancing lagi supaya danau tetap lestari."
		], Callable())
		return
	var catch_idx := _fishes_caught_today + 1
	var diff_rounds := 3 if catch_idx == 1 else 4
	timing_minigame.start_minigame(
		"MANCING DI DANAU RANU ASRI (%d/2)" % catch_idx,
		"Bidik zona HIJAU / EMAS! Hindari zona MERAH!",
		diff_rounds,
		func():
			_fishes_caught_today += 1
			GameManager.total_fish_caught += 1
			AudioManager.play_sfx("fish_catch", -1.5, 0.04)
			var fish_rel := GameManager.apply_relax_relief(2)
			GameManager.change_energy(-4)
			GameManager.add_item("Ikan Segar Danau")
			GameManager.log_activity("Memancing santai di Danau Ranu Asri (%d/2)" % _fishes_caught_today)
			if on_after_catch.is_valid():
				on_after_catch.call()
			else:
				var bonus_txt := " (Bonus Semangat Tinggi!)" if fish_rel > 2 else ""
				GameManager.show_dialogue("Dermaga Ranu Asri", [
					"SPLASH!! Ikan segar berhasil ditarik! Suara gemericik air membuat kepala lebih adem. (Stres -%d%s | Mancing %d/2 hari ini)" % [fish_rel, bonus_txt, _fishes_caught_today]
				], Callable())
	)


func is_inside_cabin() -> bool:
	return is_instance_valid(_cabin_interior) and _cabin_interior.is_inside_cabin()


func sample_world_surface(pos: Vector3) -> String:
	# Map utama hanya punya 2 SFX lantai:
	# - "wood" (sfx_footstep_0..5.ogg, sama dengan Day 1): jembatan, dermaga, alun-alun brick, teras batu, puncak, & jalan utama
	# - "grass" (sfx_footstep_grass_0..5.ogg): rumput hijau, jalur tanah, sawah, hutan, & taman bunga alun-alun

	# 1. Jembatan Sungai & Dermaga Danau Ranu Asri
	if (absf(pos.x) <= 3.5 and pos.z >= 10.6 and pos.z <= 18.4) or (pos.x >= 14.4 and pos.x <= 23.6 and pos.z >= -33.5 and pos.z <= -30.5):
		return "wood"

	# 2a. 2 kotak taman rumput hijau di tengah alun-alun tetap pakai "grass"
	if pos.z >= 38.0 and pos.z <= 40.4 and ((pos.x >= -13.4 and pos.x <= -8.6) or (pos.x >= 13.1 and pos.x <= 17.9)):
		return "grass"

	# 2b. Jalan utama (aspal & trotoar selatan)
	if pos.z >= 47.6 and pos.z <= 58.4:
		return "wood"

	# 2c. Alun-alun paving brick Desa Selatan & jalur brick vertikal selatan-jembatan
	if (pos.x >= -15.5 and pos.x <= 20.5 and pos.z >= 31.8 and pos.z <= 41.6) or (absf(pos.x) <= 3.2 and pos.z >= 17.4 and pos.z <= 48.6):
		return "wood"

	# 2d. Teras batu rumah warga sekitar alun-alun
	if (pos.x >= -21.85 and pos.x <= -18.15 and pos.z >= 40.1 and pos.z <= 42.3) \
			or (pos.x >= -13.85 and pos.x <= -10.15 and pos.z >= 30.5 and pos.z <= 32.7) \
			or (pos.x >= 6.6 and pos.x <= 11.4 and pos.z >= 30.7 and pos.z <= 32.9) \
			or (pos.x >= 16.15 and pos.x <= 19.85 and pos.z >= 30.9 and pos.z <= 33.1):
		return "wood"

	# 2e. Pelataran batu melingkar Puncak Bukit Utara
	var dx_summit := (pos.x - 2.0) / 6.75
	var dz_summit := (pos.z + 46.0) / 4.6
	if dx_summit * dx_summit + dz_summit * dz_summit <= 1.0:
		return "wood"

	# 3. Semua tanah hijau, rumput, jalur tanah, sawah, & hutan -> "grass"
	return "grass"


func enter_cabin_interior() -> void:
	if is_instance_valid(_day_handler) and GameManager.current_day == 2:
		if _day_handler.get("is_found_pak_budi") == false:
			GameManager.show_dialogue("Raka", [
				"Kabin masih terkunci dan van di selatan mogok. Temui tukang bengkel dulu!"
			], Callable())
			return
	if is_instance_valid(_cabin_interior):
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
		cam.current = false
		_cabin_interior.enter_cabin()


func _on_exited_cabin() -> void:
	player.global_position = Vector3(-25.8, 0.0, -7.2)
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	cam.current = true
	_update_player_zone(true)

	if _pending_orientation_day == GameManager.current_day:
		_pending_orientation_day = 0
		if _pre_cabin_todo != "":
			GameManager.set_todo(_pre_cabin_todo)
			_pre_cabin_todo = ""
		if is_instance_valid(_day_handler):
			await get_tree().create_timer(0.28).timeout
			if is_instance_valid(_day_handler) and not is_inside_cabin():
				_day_handler.play_morning_orientation()


func can_eat_now() -> bool:
	if _meals_eaten_phases.size() >= 2:
		return false
	return not _meals_eaten_phases.has(GameManager.day_phase)


func mark_meal_eaten(phase_override: String = "") -> void:
	var ph := phase_override if phase_override != "" else GameManager.day_phase
	if not _meals_eaten_phases.has(ph):
		_meals_eaten_phases.append(ph)


func has_visited_overlook_today() -> bool:
	return _visited_overlook_today


func mark_overlook_visited() -> void:
	_visited_overlook_today = true


func enter_bench_pov(bench_id: String, speaker: String, lines: Array, on_after_dialogue: Callable = Callable(), on_stand_up: Callable = Callable()) -> void:
	if _props.has(bench_id):
		var bp := _props[bench_id] as InteractableProp
		if is_instance_valid(bp):
			bp.set_highlighted(false)
	var typed_lines: Array[String] = []
	for line in lines:
		typed_lines.append(str(line))
	if is_instance_valid(_overlook_pov):
		_overlook_pov.enter_bench_pov(bench_id, speaker, typed_lines, on_after_dialogue, on_stand_up)
	else:
		GameManager.show_dialogue(speaker, typed_lines, on_after_dialogue)


func enter_overlook_pov(speaker: String, lines: Array, on_after_dialogue: Callable = Callable(), on_stand_up: Callable = Callable()) -> void:
	enter_bench_pov("overlook", speaker, lines, on_after_dialogue, on_stand_up)


func set_world_stress_mood(level: float, duration: float = 0.9, dizzy: float = 0.0) -> void:
	if is_instance_valid(_atmosphere):
		_atmosphere.set_stress_mood(level, duration, dizzy)


func _on_world_stress_changed(new_stress: int) -> void:
	AudioManager.set_world_stress_bgm(new_stress)
	# Jangan timpa efek pusing khusus awal Hari ke-2 sebelum ketemu Pak Budi
	if GameManager.current_day == 2 and is_instance_valid(_day_handler) and _day_handler.get("is_found_pak_budi") == false:
		return
	# Di luar awal Hari ke-2: jika stres sangat tinggi (>=72%, selaras musik stres tinggi), tampilkan efek SUMPEK saja tanpa pusing!
	var sumpek := 0.0
	if new_stress >= 72:
		sumpek = clampf(inverse_lerp(70.0, 96.0, float(new_stress)) * 0.78, 0.0, 0.78)
	set_world_stress_mood(sumpek, 0.9, 0.0)


# ------------------------------------------------------------------------------
# SLEEP & DAY TRANSITIONS
# ------------------------------------------------------------------------------
func _handle_cabin_sleep() -> void:
	if is_instance_valid(_day_handler):
		var check := _day_handler.can_sleep()
		if not check.get("allowed", true):
			GameManager.show_dialogue("Raka", [check.get("reason", "Belum waktunya tidur.")], Callable())
			return

	# Tetap di dalam kabin saat tidur; pemain baru keluar lewat pintu kabin keesokan paginya
	_advance_to_next_day(GameManager.current_day + 1)


func _advance_to_next_day(next_day: int) -> void:
	GameManager.is_ui_locked = true
	AudioManager.play_sfx("sleep", -4.0, 0.03)

	_morning_title.text = "HARI KE-%d" % next_day
	_morning_sub.visible = false
	_morning_overlay.visible = true
	var root := _morning_overlay.get_child(0) as Control
	root.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.65)
	tw.tween_callback(func():
		AudioManager.set_cheerful_world_override(false)
		GameManager.advance_to_day(next_day)
		# Sebelum Mode Pesawat aktif (Hari 3-5), notifikasi kantor yang menumpuk semalam memberi tekanan ringan terukur
		if next_day == 3:
			GameManager.change_stress(3)
		elif next_day == 4:
			GameManager.change_stress(4)
		elif next_day == 5:
			GameManager.change_stress(2)
		elif next_day == 7:
			GameManager.change_stress(-2)
		_setup_day_state(next_day)
		if is_inside_cabin():
			_pending_orientation_day = next_day
			_pre_cabin_todo = GameManager.current_todo
			_cabin_interior.wake_up_in_cabin()
	)
	tw.tween_interval(1.6)
	tw.tween_property(root, "modulate:a", 0.0, 0.65)
	tw.tween_callback(func():
		_morning_overlay.visible = false
		GameManager.is_ui_locked = false
	)


func _build_morning_banner_ui() -> void:
	_morning_overlay = CanvasLayer.new()
	_morning_overlay.layer = 40
	_morning_overlay.visible = false
	add_child(_morning_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.11, 0.16, 0.94)
	_morning_overlay.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -380
	vbox.offset_right = 380
	vbox.offset_top = -70
	vbox.offset_bottom = 70
	vbox.add_theme_constant_override("separation", 12)
	bg.add_child(vbox)

	_morning_title = Label.new()
	_morning_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_morning_title.add_theme_font_size_override("font_size", 32)
	_morning_title.add_theme_color_override("font_color", Color(0.98, 0.89, 0.62, 1.0))
	vbox.add_child(_morning_title)

	_morning_sub = Label.new()
	_morning_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_morning_sub.add_theme_font_size_override("font_size", 18)
	_morning_sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94, 1.0))
	vbox.add_child(_morning_sub)


# ------------------------------------------------------------------------------
# DAY 7 ENDINGS SCREEN (3 Ending Modular berdasarkan Stres: <25%, 25-60%, >60%)
# ------------------------------------------------------------------------------
func trigger_ending_sequence(stress_override: int = -1) -> void:
	if is_instance_valid(_cabin_interior) and _cabin_interior.is_inside_cabin():
		_cabin_interior.exit_cabin(true)
	var ending_ui := EndingSequenceUI.new()
	add_child(ending_ui)
	ending_ui.start_ending(stress_override)
