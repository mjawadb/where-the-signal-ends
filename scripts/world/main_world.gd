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

var _current_zone: String = ""
var _boss_cooldown: float = 16.0
var _morning_overlay: CanvasLayer
var _morning_title: Label
var _morning_sub: Label


func _ready() -> void:
	if GameManager.current_day < 2:
		GameManager.start_village_journey()

	lighting.setup(world_env, sun_light, player)
	if player.has_method("get_shadow_node"):
		lighting.register_shadow(player.get_shadow_node(), Vector3(0.0, 0.025, 0.0), Vector3(1.05, 1.0, 0.90), 0.55)

	scenery.build(lighting)
	wildlife.populate(lighting)
	_props = InteractableProp.spawn_world_props(interactables_root, lighting, _on_prop_interacted)
	_build_morning_banner_ui()

	AudioManager.play_bgm_village()
	if hud.has_method("set_outdoor_mode"):
		hud.set_outdoor_mode(true)

	_setup_day_state(GameManager.current_day)
	lighting.apply_phase(GameManager.day_phase, true)
	wildlife.set_phase(GameManager.day_phase)
	_update_player_zone(true)


func _process(delta: float) -> void:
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
			if _current_zone == "SELATAN":
				_trigger_village_boss_spam(false)
			elif _current_zone == "LEMBAH_SUNGAI" and randf() < 0.35:
				_trigger_village_boss_spam(true)
			else:
				_boss_cooldown = 18.0


func _update_player_zone(force: bool) -> void:
	var p := player.global_position
	var next_zone := "SELATAN"
	var z_label := "Selatan • Jalan & Alun-Alun"
	var sig := "4G"

	if p.z < -18.0 or (p.z < -12.0 and p.x > 6.0):
		next_zone = "UTARA"
		z_label = "Utara • Hutan Lebat & Danau"
		sig = "No Service"
	elif p.z <= 4.0 and p.x < 6.0:
		next_zone = "BUKIT_KABIN"
		z_label = "Bukit Kabin Terpencil"
		sig = "1 Bar"
	elif p.z <= 20.0:
		next_zone = "LEMBAH_SUNGAI"
		z_label = "Lembah & Jembatan Sungai"
		sig = "2 Bar"

	if airplane_active:
		sig = "Mode Pesawat"

	if force or next_zone != _current_zone or sig != GameManager.signal_strength:
		_current_zone = next_zone
		GameManager.set_zone_display(z_label, sig)


func _trigger_village_boss_spam(weak_signal: bool = false) -> void:
	_boss_cooldown = randf_range(34.0, 48.0)
	if GameManager.current_day >= 5 and not airplane_triggered:
		airplane_triggered = true
		GameManager.airplane_mode_unlocked = true
		GameManager.show_dialogue("Raka", [
			"HP bergetar lagi di desa... Bos tetap saja mencari-cari di waktu cuti!",
			"Sudah cukup! Mulai hari ke-5 ini, saatnya tekan tombol MODE PESAWAT!"
		], func():
			var n := randi_range(5, 8)
			GameManager.trigger_boss_popup(n, 11.0 + float(n) * 0.85, func(_ok: bool):
				airplane_active = true
				_update_player_zone(true)
				GameManager.change_stress(-8)
				GameManager.show_dialogue("Raka", [
					"Mode Pesawat aktif! Notifikasi kerja terputus total.",
					"Sekarang sore hari di desa terasa jauh lebih ringan!"
				], Callable())
			)
		)
	else:
		var count := randi_range(2, 4) if weak_signal else randi_range(4, 8)
		var dur := 9.5 + float(count) * 0.95
		GameManager.trigger_boss_popup(count, dur, Callable())


# ------------------------------------------------------------------------------
# DAY HANDLER SETUP & LIGHTING
# ------------------------------------------------------------------------------
func _setup_day_state(day: int) -> void:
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
	wildlife.set_phase(phase)
	InteractableProp.set_prop_active(_props, "npc_kids", phase != "MALAM")


# ------------------------------------------------------------------------------
# INTERACTION DISPATCHER
# ------------------------------------------------------------------------------
func _on_prop_interacted(prop_id: String, prop_node: Node) -> void:
	if GameManager.is_ui_locked:
		return

	if prop_id == "cabin_sleep":
		_handle_cabin_sleep()
		return

	if is_instance_valid(_day_handler) and _day_handler.handle_interaction(prop_id, prop_node):
		return

	# Fallback dialog & aksi umum (berlaku di semua hari jika tidak di-override DayHandler)
	match prop_id:
		"van":
			GameManager.show_dialogue("Raka", [
				"Van sewaan sudah terparkir rapi dan mesinnya sehat untuk hari kepulangan di Hari ke-7 nanti."
			], Callable())
		"npc_pak_budi":
			GameManager.show_dialogue("Pak Budi", [
				"Bengkel selalu buka buat warga. Senang melihat desa kembali rukun dan ramai!"
			], Callable())
		"npc_bu_sari":
			GameManager.show_dialogue("Bu Sari", [
				"Halo Mas Raka! Nasi liwet dan teh hangat sudah saya hidangkan di meja samping warung.",
				"Jangan lupa sarapan pagi dan makan malam biar tenaga penuh terus ya!"
			], Callable())
		"npc_pak_rt":
			GameManager.show_dialogue("Pak RT", [
				"Terima kasih sudah ikut menjaga ketenteraman desa, Mas Raka. Warga merasa benar-benar terbantu!"
			], Callable())
		"npc_nenek_ratna":
			GameManager.show_dialogue("Nenek Ratna", [
				"Selamat datang di desa, Nak. Jangan terburu-buru melihat layar ponsel terus.",
				"Kalau malam nanti lampu-lampu jalan menyala, udara bukit terasa sangat menenangkan."
			], Callable())
		"npc_kids":
			GameManager.show_dialogue("Bima & Rani", [
				"Kak Raka lagi liburan ya? Seru banget lari-larian di alun-alun tanpa main HP!"
			], Callable())
		"npc_mbah_darmo":
			GameManager.show_dialogue("Mbah Darmo", [
				"Sawah timur dan barat sedang hijau-hijaunya, Le. Kerjaan kota bisa menunggu, tanaman tidak bisa dipaksa.",
				"Kabarnya di hutan utara sering kelihatan kelinci liar dan rusa kalau suasananya tenang."
			], Callable())
		"npc_farmer_slamet":
			GameManager.show_dialogue("Pak Slamet", [
				"Irigasi hari ini lancar jaya! Sempatkan sarapan atau makan malam bersama warga ya, Mas Raka."
			], Callable())
		"npc_kang_dimas":
			GameManager.show_dialogue("Kang Dimas", [
				"Lewat jembatan ini, sinyal mulai melemah jadi 2 bar, dan di kabin barat laut cuma 1 bar!",
				"Kalau masuk hutan utara dan danau sana, dijamin 'No Service' total!"
			], Callable())
		"npc_dito":
			GameManager.show_dialogue("Dito", [
				"Nikmati ritme pagi, siang, sore, dan malam di sini, Mas. Nggak ada deadline yang mengejar."
			], Callable())
		"npc_oyen":
			AudioManager.play_sfx("interact", -3.0, 0.08)
			GameManager.change_stress(-4)
			GameManager.show_dialogue("Si Oyen", [
				"Meow~ *Oyen mendengkur hangat sambil mengusap kaki celanamu*",
				"(Stres berkurang -4!)"
			], Callable())
		"campfire":
			GameManager.show_dialogue("Perapian Batu", [
				"Batu perapian kabin hangat. Cocok untuk menyeduh teh atau api unggun malam."
			], Callable())
		"npc_kang_asep":
			GameManager.show_dialogue("Kang Asep", [
				"Di Dermaga Danau Ranu Asri ini sinyal 0 besar, Kang. Cuma ada suara air dan angin gunung.",
				"Kalau sudah sore, cobalah berdiri di ujung dermaga dan lempar kail pancingmu!"
			], Callable())
		"lake_dock":
			GameManager.show_dialogue("Dermaga Ranu Asri", [
				"Air danau tenang memantulkan pepohonan pinus.",
				"(Waktu paling pas untuk memancing adalah di fase SORE hari!)"
			], Callable())
		"overlook":
			AudioManager.play_sfx("pickup", -4.0, 0.04)
			GameManager.change_stress(-6)
			GameManager.show_dialogue("Puncak Hutan Utara", [
				"Dari sini terlihat bentangan pohon pinus, kabin kecil, hingga desa di kejauhan...",
				"Di tempat tanpa sinyal, dunia justru terasa paling utuh. (Stres -6)"
			], Callable())
		"warung_meal", "cabin_meal":
			AudioManager.play_sfx("pickup", -4.0, 0.05)
			GameManager.change_energy(35)
			GameManager.change_stress(-6)
			var place_name := "Meja Warung Bu Sari" if prop_id == "warung_meal" else "Meja Makan Kabin"
			GameManager.show_dialogue("Raka", [
				"Makan hangat di " + place_name + " tanpa terburu-buru rapat... rasanya damai sekali! (Stres -6)"
			], Callable())


# ------------------------------------------------------------------------------
# SLEEP & DAY TRANSITIONS
# ------------------------------------------------------------------------------
func _handle_cabin_sleep() -> void:
	if is_instance_valid(_day_handler):
		var check := _day_handler.can_sleep()
		if not check.get("allowed", true):
			GameManager.show_dialogue("Raka", [check.get("reason", "Belum waktunya tidur.")], Callable())
			return

	_advance_to_next_day(GameManager.current_day + 1)


func _advance_to_next_day(next_day: int) -> void:
	GameManager.is_ui_locked = true
	AudioManager.play_sfx("sleep", -4.0, 0.03)

	var titles := {
		3: "HARI KE-3 • LANGIT BUKIT YANG TENANG",
		4: "HARI KE-4 • MISTERI KEMALINGAN DESA",
		5: "HARI KE-5 • MODE PESAWAT & REKONSILIASI",
		6: "HARI KE-6 • MALAM API UNGGUN",
		7: "HARI KE-7 • WAKTUNYA PULANG",
	}
	var subs := {
		3: "Sarapan hangat, layang-layang desa, memancing senja & jamur bercahaya",
		4: "Menyusuri jejak malam bersama Pak RT menuju hutan utara",
		5: "Memutus notifikasi kerja & mengembalikan kedamaian warga",
		6: "Malam terakhir bersama di bawah cahaya bintang",
		7: "Membawa pulang ketenangan — menuju Van Selatan",
	}

	_morning_title.text = titles.get(next_day, "HARI KE-%d" % next_day)
	_morning_sub.text = subs.get(next_day, "Pagi baru yang sejuk...")
	_morning_overlay.visible = true
	var root := _morning_overlay.get_child(0) as Control
	root.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.65)
	tw.tween_callback(func():
		GameManager.advance_to_day(next_day)
		GameManager.change_stress(-4)
		_setup_day_state(next_day)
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
# DAY 7 ENDINGS SCREEN
# ------------------------------------------------------------------------------
func trigger_ending_sequence() -> void:
	GameManager.is_ui_locked = true
	AudioManager.play_sfx("pickup", -2.0, 0.0)

	var ending_title := ""
	var ending_desc := ""
	var badge_col := Color(0.32, 0.78, 0.48, 1.0)

	if GameManager.stress <= 40 and airplane_active and crate_recovered:
		ending_title = "GOOD ENDING: SINYAL HATI TERHUBUNG"
		ending_desc = "Cuti 7 hari Raka benar-benar 'Back to Basic'.\nSaat sinyal HP dimatikan, kamu menemukan kehangatan warga, membantu menyelesaikan krisis desa, dan pulang dengan kepala jernih."
		badge_col = Color(0.34, 0.78, 0.48, 1.0)
	elif GameManager.stress <= 65:
		ending_title = "NEUTRAL ENDING: KEMBALI LEBIH BIJAK"
		ending_desc = "Perjalanan ini mengingatkanmu bahwa hidup tidak selalu harus terhubung 24 jam.\nMasih ada sisa kesibukan menunggu di kota, namun kini kamu tahu kapan harus berhenti sejenak."
		badge_col = Color(0.90, 0.68, 0.25, 1.0)
	else:
		ending_title = "BURNOUT WARNING: MASIH TERIKAT LAYAR"
		ending_desc = "Van melaju kembali ke kota, namun bayangan pesan kantor belum sepenuhnya hilang.\nJangan biarkan dirimu kehilangan momen nyata di sekitar hanya demi notifikasi."
		badge_col = Color(0.88, 0.36, 0.34, 1.0)

	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.08, 0.12, 0.92)
	layer.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -350
	card.offset_right = 350
	card.offset_top = -200
	card.offset_bottom = 200
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.96, 0.94, 0.89, 1.0)
	st.border_color = badge_col
	st.set_border_width_all(6)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", st)
	bg.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = ending_title
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", badge_col.darkened(0.2))
	vbox.add_child(hdr)

	var stats := Label.new()
	stats.text = "Stres Akhir: %d/100  |  Tujuan: %s" % [GameManager.stress, GameManager.day1_destination]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", Color(0.30, 0.32, 0.35, 1.0))
	vbox.add_child(stats)

	var body := Label.new()
	body.text = ending_desc
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", Color(0.16, 0.18, 0.20, 1.0))
	vbox.add_child(body)

	var btn := Button.new()
	btn.text = "Main Ulang Dari Hari ke-1"
	btn.custom_minimum_size = Vector2(260, 48)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func():
		GameManager.is_ui_locked = false
		GameManager.current_day = 1
		GameManager.stress = 85
		GameManager.energy = 80
		GameManager.airplane_mode_unlocked = false
		get_tree().change_scene_to_file("res://scenes/world/day1_room.tscn")
	)
	vbox.add_child(btn)
