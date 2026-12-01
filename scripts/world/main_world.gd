extends Node3D
## Dunia Utama 4-Zona (Selatan, Lembah Sungai, Bukit Kabin Terpencil, Hutan Lebat & Danau Utara)
## Siklus Pagi-Siang-Sore-Malam, Bayangan Dinamis, Ritual Makan/Mancing, Misi Malam,
## serta Konflik Kemalingan Desa & Rekonsiliasi Hari 2-7.

const INTERACT_SCENE := preload("res://scenes/world/interactable_prop.tscn")
const SHADOW_TEX := preload("res://assets/art/ui/shadow_blob.svg")
const LIGHT_POOL_TEX := preload("res://assets/art/props/prop_light_pool.svg")

const TEX_VAN_BROKEN := preload("res://assets/art/props/prop_van_broken.svg")
const TEX_VAN_FIXED := preload("res://assets/art/props/prop_van_fixed.svg")
const TEX_CAMPFIRE_OFF := preload("res://assets/art/props/prop_campfire_off.svg")
const TEX_CAMPFIRE_ON := preload("res://assets/art/props/prop_campfire_on.svg")
const TEX_TEA := preload("res://assets/art/props/item_tea_leaf.svg")
const TEX_WOOD := preload("res://assets/art/props/item_firewood.svg")
const TEX_MUSH := preload("res://assets/art/props/item_glow_mushroom.svg")
const TEX_KITE := preload("res://assets/art/props/item_kite.svg")
const TEX_CLUE := preload("res://assets/art/props/item_clue_track.svg")
const TEX_CRATE := preload("res://assets/art/props/item_stolen_crate.svg")

const TEX_PAK_BUDI := preload("res://assets/art/characters/npc_pak_budi.png")
const TEX_BU_SARI := preload("res://assets/art/characters/npc_bu_sari.png")
const TEX_MBAH_DARMO := preload("res://assets/art/characters/npc_mbah_darmo.png")
const TEX_KANG_ASEP := preload("res://assets/art/characters/npc_kang_asep.png")
const TEX_DITO := preload("res://assets/art/characters/npc_dito.png")
const TEX_OYEN := preload("res://assets/art/characters/npc_oyen.png")
const TEX_PAK_RT := preload("res://assets/art/characters/npc_pak_rt.svg")
const TEX_NENEK := preload("res://assets/art/characters/npc_nenek_ratna.svg")
const TEX_KANG_DIMAS := preload("res://assets/art/characters/npc_kang_dimas.svg")
const TEX_SLAMET := preload("res://assets/art/characters/npc_farmer_slamet.svg")
const TEX_BANG_JAKA := preload("res://assets/art/characters/npc_bang_jaka.svg")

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
var _prop_sprites: Dictionary = {}
var _campfire_light: OmniLight3D
var _campfire_pool: Sprite3D
var _campfire_burning: bool = false

# Status progres per hari
var _van_repaired: bool = false
var _day_stage: int = 0
var _ate_meal_today: bool = false
var _tea_count: int = 0
var _wood_count: int = 0
var _mush_count: int = 0
var _kite_found: bool = false
var _kite_returned: bool = false
var _fished_today: bool = false
var _clues_found: int = 0
var _crate_recovered: bool = false
var _jaka_confronted: bool = false
var _day4_asked_budi: bool = false
var _day4_asked_sari: bool = false
var _day5_returned_crate: bool = false
var _day5_visited_overlook: bool = false
var _airplane_triggered: bool = false
var _airplane_active: bool = false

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
	_spawn_all_interactables()
	_build_morning_banner_ui()

	AudioManager.play_bgm_village()
	if hud.has_method("set_outdoor_mode"):
		hud.set_outdoor_mode(true)

	_setup_day_state(GameManager.current_day)
	lighting.apply_phase(GameManager.day_phase, true)
	wildlife.set_phase(GameManager.day_phase)
	_update_player_zone(true)

	if GameManager.current_day == 2:
		await get_tree().create_timer(0.35).timeout
		GameManager.show_dialogue("Raka", [
			"Akhinya sampai di " + GameManager.day1_destination + "!",
			"Waduh... baru masuk jalan desa, mobil van sewaan tiba-tiba mogok berasap.",
			"Sinyal di zona Selatan masih 4G penuh! Sebaiknya segera cek Van dan temui Pak Budi di bengkel."
		], func():
			GameManager.set_todo("Periksa Van mogok (-14, 51) lalu bicara ke Pak Budi di Bengkel Barat Daya.")
		)



func _process(delta: float) -> void:
	var target_cam := Vector3(
		clampf(player.global_position.x, -43.0, 43.0),
		5.4,
		clampf(player.global_position.z + 11.2, -49.0, 66.5)
	)
	cam.global_position = cam.global_position.lerp(target_cam, 6.5 * delta)

	_update_player_zone(false)

	if not GameManager.is_ui_locked and not _airplane_active:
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

	if _airplane_active:
		sig = "Mode Pesawat"

	if force or next_zone != _current_zone or sig != GameManager.signal_strength:
		_current_zone = next_zone
		GameManager.set_zone_display(z_label, sig)


func _trigger_village_boss_spam(weak_signal: bool = false) -> void:
	_boss_cooldown = randf_range(34.0, 48.0)
	if GameManager.current_day >= 5 and not _airplane_triggered:
		_airplane_triggered = true
		GameManager.airplane_mode_unlocked = true
		GameManager.show_dialogue("Raka", [
			"HP bergetar lagi di desa... Bos tetap saja mencari-cari di waktu cuti!",
			"Sudah cukup! Mulai hari ke-5 ini, saatnya tekan tombol MODE PESAWAT!"
		], func():
			var n := randi_range(5, 8)
			GameManager.trigger_boss_popup(n, 11.0 + float(n) * 0.85, func(_ok: bool):
				_airplane_active = true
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
# SPAWNING INTERACTABLES
# ------------------------------------------------------------------------------
func _spawn_all_interactables() -> void:
	# Van
	_add_interactable("van", Vector3(-14.0, 0.0, 51.5), "[E] Periksa Van Sewaan", TEX_VAN_BROKEN, 0.014, 1.38, Vector3(2.2, 1.0, 1.25), 0.75)

	# NPCs Desa Selatan (Tinggi dewasa selaras 1.49m - 1.50m sama persis dengan Raka!)
	_add_interactable("npc_pak_budi", Vector3(-18.2, 0.0, 42.2), "[E] Bicara ke Pak Budi", TEX_PAK_BUDI, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("npc_bu_sari", Vector3(9.2, 0.0, 33.4), "[E] Bicara ke Bu Sari", TEX_BU_SARI, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("warung_meal", Vector3(13.2, 0.0, 34.4), "[E] Makan di Meja Warung", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_add_interactable("npc_pak_rt", Vector3(-5.0, 0.0, 34.2), "[E] Bicara ke Pak RT", TEX_PAK_RT, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("npc_nenek_ratna", Vector3(17.8, 0.0, 33.4), "[E] Sapa Nenek Ratna", TEX_NENEK, 0.0044, 0.75, Vector3(0.95, 1.0, 0.85), 0.55)
	_add_interactable("npc_kids", Vector3(5.5, 0.0, 38.0), "[E] Sapa Bima & Rani", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_add_interactable("npc_mbah_darmo", Vector3(27.8, 0.0, 31.5), "[E] Sapa Mbah Darmo", TEX_MBAH_DARMO, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("npc_farmer_slamet", Vector3(-27.8, 0.0, 33.0), "[E] Sapa Pak Slamet", TEX_SLAMET, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)

	# Lembah & Jembatan Sungai
	_add_interactable("npc_kang_dimas", Vector3(2.4, 0.0, 19.2), "[E] Sapa Kang Dimas", TEX_KANG_DIMAS, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("quest_kite", Vector3(-8.5, 0.0, 22.0), "[E] Ambil Layang-Layang Bima", TEX_KITE, 0.0058, 0.72, Vector3(0.75, 1.0, 0.65), 0.35, true)

	# Bukit Kabin Terpencil
	_add_interactable("cabin_sleep", Vector3(-26.0, 0.0, -7.8), "[E] Masuk / Istirahat di Kabin", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_add_interactable("cabin_meal", Vector3(-22.5, 0.0, -4.4), "[E] Makan Hangat di Kabin", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_add_interactable("npc_dito", Vector3(-24.2, 0.0, -6.2), "[E] Bicara ke Dito", TEX_DITO, 0.0061, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("npc_oyen", Vector3(-27.2, 0.0, -6.8), "[E] Elus Si Oyen", TEX_OYEN, 0.0046, 0.21, Vector3(0.60, 1.0, 0.50), 0.30)
	_add_interactable("campfire", Vector3(-19.0, 0.0, -8.0), "[E] Cek Perapian Kabin", TEX_CAMPFIRE_OFF, 0.0074, 0.42, Vector3(1.15, 1.0, 0.85), 0.40)

	_campfire_light = OmniLight3D.new()
	_campfire_light.position = Vector3(0.0, 1.1, 0.2)
	_campfire_light.light_color = Color(1.0, 0.72, 0.36, 1.0)
	_campfire_light.light_energy = 2.4
	_campfire_light.omni_range = 11.0
	_campfire_light.visible = false
	_props["campfire"].add_child(_campfire_light)

	_campfire_pool = Sprite3D.new()
	_campfire_pool.texture = LIGHT_POOL_TEX
	_campfire_pool.pixel_size = 0.028
	_campfire_pool.position = Vector3(0.0, 0.028, 0.0)
	_campfire_pool.axis = Vector3.AXIS_Y
	_campfire_pool.modulate = Color(1.0, 0.78, 0.44, 0.52)
	_campfire_pool.shaded = false
	_campfire_pool.render_priority = 3
	_campfire_pool.visible = false
	_props["campfire"].add_child(_campfire_pool)

	# Utara: Danau, Overlook, Koleksi & Gubuk Hutan
	_add_interactable("npc_kang_asep", Vector3(13.8, 0.0, -32.0), "[E] Bicara ke Kang Asep", TEX_KANG_ASEP, 0.0058, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("lake_dock", Vector3(21.5, 0.0, -32.0), "[E] Mancing di Dermaga Danau", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_add_interactable("overlook", Vector3(2.0, 0.0, -45.2), "[E] Nikmati Pemandangan Puncak", null, 0.005, 0.0, Vector3.ZERO, 0.0)

	var tea_pts: Array[Vector3] = [Vector3(-26.0, 0.0, -28.0), Vector3(-12.0, 0.0, -36.0), Vector3(2.0, 0.0, -34.0)]
	for i in range(tea_pts.size()):
		_add_interactable("tea_%d" % (i + 1), tea_pts[i], "[E] Petik Daun Teh Segar", TEX_TEA, 0.0058, 0.42, Vector3(0.65, 1.0, 0.55), 0.30, true)

	var wood_pts: Array[Vector3] = [Vector3(-28.0, 0.0, -33.0), Vector3(-15.0, 0.0, -42.0), Vector3(11.0, 0.0, -24.0)]
	for i in range(wood_pts.size()):
		_add_interactable("wood_%d" % (i + 1), wood_pts[i], "[E] Ambil Kayu Bakar Kering", TEX_WOOD, 0.0062, 0.38, Vector3(0.75, 1.0, 0.60), 0.30, true)

	var mush_pts: Array[Vector3] = [Vector3(-29.0, 0.0, -26.0), Vector3(-21.0, 0.0, -39.0), Vector3(-6.0, 0.0, -31.0), Vector3(9.0, 0.0, -38.0)]
	for i in range(mush_pts.size()):
		var id := "mush_%d" % (i + 1)
		_add_interactable(id, mush_pts[i], "[E] Petik Jamur Bercahaya", TEX_MUSH, 0.0052, 0.44, Vector3(0.65, 1.0, 0.55), 0.30, true)
		_add_item_night_glow(_props[id], Color(0.45, 0.96, 0.92, 0.48))

	var clue_pts: Array[Vector3] = [Vector3(-2.0, 0.0, 29.0), Vector3(-14.0, 0.0, 0.0), Vector3(-31.0, 0.0, -30.0)]
	for i in range(clue_pts.size()):
		var id := "clue_%d" % (i + 1)
		_add_interactable(id, clue_pts[i], "[E] Periksa Jejak Sepatu Berlumpur", TEX_CLUE, 0.0055, 0.44, Vector3(0.65, 1.0, 0.55), 0.30, true)
		_add_item_night_glow(_props[id], Color(1.0, 0.88, 0.45, 0.48))

	_add_interactable("npc_bang_jaka", Vector3(-36.5, 0.0, -44.2), "[E] Temui Sosok di Gubuk", TEX_BANG_JAKA, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_add_interactable("stolen_crate", Vector3(-39.5, 0.0, -44.5), "[E] Amankan Peti Barang Desa", TEX_CRATE, 0.0062, 0.48, Vector3(0.95, 1.0, 0.75), 0.40, true)


func _add_interactable(
	id: String,
	world_pos: Vector3,
	prompt: String,
	tex: Texture2D,
	px_size: float,
	sprite_y: float,
	shadow_scale: Vector3,
	shadow_weight: float,
	one_shot: bool = false
) -> void:
	var prop := INTERACT_SCENE.instantiate()
	prop.name = id
	prop.position = world_pos
	prop.prop_id = id
	prop.prompt_text = prompt
	prop.one_shot_collect = one_shot
	interactables_root.add_child(prop)
	prop.interacted.connect(_on_prop_interacted)
	_props[id] = prop

	if tex != null:
		var sp := Sprite3D.new()
		sp.name = "Visual"
		sp.texture = tex
		sp.pixel_size = px_size
		sp.position = Vector3(0.0, sprite_y, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		prop.add_child(sp)
		_prop_sprites[id] = sp

		if shadow_scale != Vector3.ZERO:
			var sh := Sprite3D.new()
			sh.pixel_size = 0.0065
			prop.add_child(sh)
			lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), shadow_scale, shadow_weight)


func _add_item_night_glow(parent_prop: Node3D, col: Color) -> void:
	var pool := Sprite3D.new()
	pool.texture = LIGHT_POOL_TEX
	pool.pixel_size = 0.011
	pool.position = Vector3(0.0, 0.028, 0.0)
	pool.axis = Vector3.AXIS_Y
	pool.modulate = col
	pool.shaded = false
	pool.render_priority = 3
	parent_prop.add_child(pool)


# ------------------------------------------------------------------------------
# DAY STATE & QUEST VISIBILITY MANAGEMENT
# ------------------------------------------------------------------------------
func _setup_day_state(day: int) -> void:
	_day_stage = 0
	_ate_meal_today = false
	_fished_today = false
	_tea_count = 0
	_wood_count = 0
	_mush_count = 0
	_clues_found = 0
	_day4_asked_budi = false
	_day4_asked_sari = false

	_set_group_active(["tea_1", "tea_2", "tea_3"], day == 3)
	_set_group_active(["wood_1", "wood_2", "wood_3"], day == 6)
	_set_group_active(["mush_1", "mush_2", "mush_3", "mush_4"], false)
	_set_group_active(["clue_1", "clue_2", "clue_3"], false)
	_set_prop_active("stolen_crate", false)
	_set_prop_active("npc_bang_jaka", day >= 4 and not (day == 4))
	_set_prop_active("quest_kite", day == 3 and not _kite_found)

	if day == 2:
		_set_van_texture(_van_repaired)
		GameManager.set_day_phase("PAGI", "08:15", "Hari ke-2 • Tiba di Desa")
		GameManager.set_todo("Cek Van mogok (-14, 51) & minta tolong Pak Budi")
	elif day == 3:
		_set_van_texture(true)
		_van_repaired = true
		GameManager.set_day_phase("PAGI", "07:30", "Hari ke-3 • Pagi Damai")
		GameManager.set_todo("Sarapan di Meja Kabin / Warung, lalu bantu anak & petik 3 Daun Teh")
	elif day == 4:
		_set_van_texture(true)
		_van_repaired = true
		GameManager.set_day_phase("PAGI", "07:45", "Hari ke-4 • Pagi Gaduh")
		GameManager.set_todo("Berita Kemalingan! Temui Pak RT & Pak Budi di Alun-Alun")
	elif day == 5:
		_set_van_texture(true)
		_van_repaired = true
		_set_prop_active("npc_bang_jaka", true)
		_props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		_props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"
		GameManager.set_day_phase("PAGI", "08:00", "Hari ke-5 • Rekonsiliasi")
		GameManager.set_todo("Kembalikan Peti Barang Desa ke Pak RT / Pak Budi")
	elif day == 6:
		_set_van_texture(true)
		_van_repaired = true
		_set_prop_active("npc_bang_jaka", true)
		_props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		_props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"
		GameManager.set_day_phase("PAGI", "08:30", "Hari ke-6 • Persiapan Malam")
		GameManager.set_todo("Kumpulkan 3 Kayu Bakar di Hutan untuk Api Unggun Perpisahan")
	elif day >= 7:
		_set_van_texture(true)
		_van_repaired = true
		GameManager.set_day_phase("PAGI", "09:00", "Hari ke-7 • Kepulangan")
		GameManager.set_todo("Pamitan ke Dito / warga lalu pulang naik Van di Selatan (-14, 51)")

	_set_campfire_burning(day == 6 and _day_stage >= 1)
	_apply_phase_lighting(GameManager.day_phase)


func _apply_phase_lighting(phase: String) -> void:
	lighting.apply_phase(phase, false)
	wildlife.set_phase(phase)
	_set_prop_active("npc_kids", phase != "MALAM")


func _set_prop_active(id: String, active: bool) -> void:
	if _props.has(id):
		var p: Node3D = _props[id]
		p.visible = active
		var col := p.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			col.disabled = not active


func _set_group_active(ids: Array, active: bool) -> void:
	for id in ids:
		_set_prop_active(str(id), active)


func _set_van_texture(fixed: bool) -> void:
	if _prop_sprites.has("van"):
		(_prop_sprites["van"] as Sprite3D).texture = TEX_VAN_FIXED if fixed else TEX_VAN_BROKEN
	if _props.has("van"):
		_props["van"].prompt_text = "[E] Van Wisata (Siap Jalan)" if fixed else "[E] Periksa Van Mogok"


func _set_campfire_burning(burning: bool) -> void:
	_campfire_burning = burning
	if _prop_sprites.has("campfire"):
		(_prop_sprites["campfire"] as Sprite3D).texture = TEX_CAMPFIRE_ON if burning else TEX_CAMPFIRE_OFF
	if is_instance_valid(_campfire_light):
		_campfire_light.visible = burning
	if is_instance_valid(_campfire_pool):
		_campfire_pool.visible = burning


# ------------------------------------------------------------------------------
# INTERACTION DISPATCHER
# ------------------------------------------------------------------------------
func _on_prop_interacted(prop_id: String, prop_node: Node) -> void:
	if GameManager.is_ui_locked:
		return

	match prop_id:
		"van":
			_handle_van()
		"npc_pak_budi":
			_handle_pak_budi()
		"npc_bu_sari":
			_handle_bu_sari()
		"warung_meal", "cabin_meal":
			_handle_meal(prop_id)
		"npc_pak_rt":
			_handle_pak_rt()
		"npc_nenek_ratna":
			GameManager.show_dialogue("Nenek Ratna", [
				"Selamat datang di desa, Nak. Jangan terburu-buru melihat layar ponsel terus.",
				"Kalau malam nanti lampu-lampu jalan menyala, udara bukit terasa sangat menenangkan."
			], Callable())
		"npc_kids":
			_handle_kids()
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
			_handle_kang_dimas()
		"quest_kite":
			_kite_found = true
			prop_node.mark_collected()
			GameManager.add_item("Layang-Layang Bima")
			AudioManager.play_sfx("pickup", -3.5, 0.05)
			GameManager.show_dialogue("Raka", [
				"Ketemu! Layang-layang milik Bima tersangkut di pohon tepi sungai.",
				"Ayo kembalikan ke Bima & Rani di Alun-Alun Selatan!"
			], func():
				_props["npc_kids"].prompt_text = "[E] Kembalikan Layang-Layang Bima"
			)
		"npc_dito":
			_handle_dito()
		"npc_oyen":
			AudioManager.play_sfx("interact", -3.0, 0.08)
			GameManager.change_stress(-4)
			GameManager.show_dialogue("Si Oyen", [
				"Meow~ *Oyen mendengkur hangat sambil mengusap kaki celanamu*",
				"(Stres berkurang -4!)"
			], Callable())
		"campfire":
			_handle_campfire()
		"npc_kang_asep":
			GameManager.show_dialogue("Kang Asep", [
				"Di Dermaga Danau Ranu Asri ini sinyal 0 besar, Kang. Cuma ada suara air dan angin gunung.",
				"Kalau sudah sore, cobalah berdiri di ujung dermaga dan lempar kail pancingmu!"
			], Callable())
		"lake_dock":
			_handle_lake_dock()
		"overlook":
			_handle_overlook()
		"cabin_sleep":
			_handle_cabin_sleep()
		"npc_bang_jaka":
			_handle_bang_jaka()
		"stolen_crate":
			_handle_stolen_crate(prop_node)
		_:
			if prop_id.begins_with("tea_"):
				_collect_tea(prop_node)
			elif prop_id.begins_with("wood_"):
				_collect_wood(prop_node)
			elif prop_id.begins_with("mush_"):
				_collect_mushroom(prop_node)
			elif prop_id.begins_with("clue_"):
				_collect_clue(prop_node)


func _handle_van() -> void:
	if GameManager.current_day == 2 and not _van_repaired:
		GameManager.show_dialogue("Raka", [
			"Kap mesin agak hangat dan sabuk alternatornya longgar.",
			"Pak Budi ada di bengkel barat daya (-18, 42). Ayo minta tolong belikan & setel bareng!"
		], Callable())
		return
	if GameManager.current_day >= 7:
		_trigger_ending_sequence()
		return
	GameManager.show_dialogue("Raka", [
		"Van sewaan sudah terparkir rapi dan mesinnya sehat untuk hari kepulangan di Hari ke-7 nanti."
	], Callable())


func _handle_pak_budi() -> void:
	if GameManager.current_day == 2 and not _van_repaired:
		GameManager.show_dialogue("Pak Budi", [
			"Wah, mobil van tamu kabin bukit ya? Mesinnya cuma butuh setelan cepat kok.",
			"Ayo bantu pegang tuasnya pas jarum tepat di zona hijau!"
		], func():
			timing_minigame.start_minigame(
				"PERBAIKAN VAN WISATA",
				"Tekan SPASI atau KLIK saat jarum berada di zona hijau!",
				2,
				func():
					_van_repaired = true
					_set_van_texture(true)
					GameManager.change_stress(-8)
					GameManager.set_day_phase("SIANG", "12:15", "Hari ke-2 • Siang Cerah")
					_apply_phase_lighting("SIANG")
					GameManager.set_todo("Makan siang di Warung Bu Sari (+12.8, 33.5), lalu ke Bukit Kabin lewat Jembatan!")
					GameManager.show_dialogue("Pak Budi", [
						"Mantap, langsung halus suaranya! Kunci van sudah saya simpan aman.",
						"Mumpung sudah masuk siang, silakan makan hangat di Warung Bu Sari dulu, lalu lanjut ke Bukit Kabin lewat jembatan utara!"
					], Callable())
			)
		)
		return

	if GameManager.current_day == 4:
		_day4_asked_budi = true
		var lines: Array[String] = [
			"Kacau sekali, Mas Raka! Kotak perkakas bengkel saya dan karung beras Bu Sari hilang semalam!",
			"Kata nenek Ratna, ada bayangan berjaket gelap melintas menyeberangi jembatan ke arah utara sebelum subuh."
		]
		GameManager.show_dialogue("Pak Budi", lines, func():
			_check_day4_investigation_ready()
		)
		return

	if GameManager.current_day == 5 and _crate_recovered and not _day5_returned_crate:
		_complete_day5_return()
		return

	GameManager.show_dialogue("Pak Budi", [
		"Bengkel selalu buka buat warga. Senang melihat desa kembali rukun dan ramai!"
	], Callable())


func _handle_bu_sari() -> void:
	if GameManager.current_day == 4:
		_day4_asked_sari = true
		GameManager.show_dialogue("Bu Sari", [
			"Stok beras warung hilang dua karung pagi tadi, untung masih ada sisa buat masak.",
			"Pak RT mengajak Ronda Malam nanti pukul 21:00 di Pos Ronda untuk menyusuri jejaknya ke utara."
		], func():
			_check_day4_investigation_ready()
		)
		return

	GameManager.show_dialogue("Bu Sari", [
		"Halo Mas Raka! Nasi liwet dan teh hangat sudah saya hidangkan di meja samping warung.",
		"Jangan lupa sarapan pagi dan makan malam biar tenaga penuh terus ya!"
	], Callable())


func _handle_pak_rt() -> void:
	if GameManager.current_day == 4:
		if GameManager.day_phase != "MALAM" and _day_stage == 0:
			if not (_day4_asked_budi and _day4_asked_sari):
				GameManager.show_dialogue("Pak RT", [
					"Pagi ini desa kecurian perkakas Pak Budi & beras warung Bu Sari!",
					"Tolong tanyai Pak Budi dan Bu Sari dulu, nanti sore kita kumpul persiapan Ronda Malam di sini."
				], Callable())
			else:
				GameManager.show_dialogue("Pak RT", [
					"Baik, keterangan Pak Budi dan Bu Sari sudah jelas: pelakunya lari ke arah jembatan utara!",
					"Matahari mulai turun. Ayo nyalakan lentera — saatnya RONDA MALAM menyusuri jejak berlumpur!"
				], func():
					_start_day4_night_ronda()
				)
			return
		elif GameManager.day_phase == "MALAM":
			GameManager.show_dialogue("Pak RT", [
				"Ikuti 3 titik jejak sepatu berlumpur dari Pos Ronda -> Utara Jembatan -> Hutan Lebat (-38, -46)!",
				"Hati-hati ya Mas Raka!"
			], Callable())
			return

	if GameManager.current_day == 5 and _crate_recovered and not _day5_returned_crate:
		_complete_day5_return()
		return

	GameManager.show_dialogue("Pak RT", [
		"Terima kasih sudah ikut menjaga ketenteraman desa, Mas Raka. Warga merasa benar-benar terbantu!"
	], Callable())


func _check_day4_investigation_ready() -> void:
	if _day4_asked_budi and _day4_asked_sari:
		GameManager.set_day_phase("SORE", "17:10", "Hari ke-4 • Sore Siaga")
		_apply_phase_lighting("SORE")
		GameManager.set_todo("Lapor ke Pak RT di Pos Ronda (-5, 33) untuk mulai RONDA MALAM")


func _start_day4_night_ronda() -> void:
	_day_stage = 1
	GameManager.set_day_phase("MALAM", "21:15", "Hari ke-4 • Ronda Malam")
	_apply_phase_lighting("MALAM")
	_set_group_active(["clue_1", "clue_2", "clue_3"], true)
	_set_prop_active("npc_bang_jaka", true)
	_set_prop_active("stolen_crate", true)
	GameManager.set_todo("RONDA MALAM: Ikuti 3 jejak kaki ke Gubuk Hutan Utara (-38, -46)!")


func _handle_kids() -> void:
	if _kite_found and not _kite_returned:
		_kite_returned = true
		GameManager.remove_items_matching("Layang-Layang Bima")
		GameManager.change_stress(-6)
		AudioManager.play_sfx("pickup", -3.0, 0.04)
		_props["npc_kids"].prompt_text = "[E] Sapa Bima & Rani"
		GameManager.show_dialogue("Bima & Rani", [
			"HORE! Layang-layangku kembali!! Terima kasih banyak Kak Raka!",
			"Nanti sore kita main kejar-kejaran lagi di alun-alun ya!"
		], Callable())
		return
	GameManager.show_dialogue("Bima & Rani", [
		"Kak Raka lagi liburan ya? Seru banget lari-larian di alun-alun tanpa main HP!",
		"Eh, kemarin layang-layang Bima putus jatuh dekat pohon tepi sungai sebelah barat jembatan (-8.5, 22.0)..."
	], Callable())


func _handle_kang_dimas() -> void:
	GameManager.show_dialogue("Kang Dimas", [
		"Lewat jembatan ini, sinyal mulai melemah jadi 2 bar, dan di kabin barat laut cuma 1 bar!",
		"Kalau masuk hutan utara dan danau sana, dijamin 'No Service' total!"
	], Callable())


func _handle_meal(spot_id: String) -> void:
	AudioManager.play_sfx("pickup", -4.0, 0.05)
	GameManager.change_energy(35)
	GameManager.change_stress(-6)
	_ate_meal_today = true

	var place_name := "Meja Warung Bu Sari" if spot_id == "warung_meal" else "Meja Makan Kabin"
	if GameManager.current_day == 2 and _van_repaired and _day_stage == 0:
		_day_stage = 1
		GameManager.show_dialogue("Raka", [
			"Nikmatnya makan siang hangat di " + place_name + "! (Energi penuh, Stres -6)",
			"Sekarang waktunya menyeberangi Jembatan ke Bukit Kabin Terpencil (-26, -10) menemui Dito!"
		], func():
			GameManager.set_todo("Seberangi Jembatan Utara menuju Bukit Kabin (-26, -10)")
		)
		return

	if GameManager.current_day == 3 and GameManager.day_phase == "PAGI" and _day_stage == 0:
		_day_stage = 1
		GameManager.set_day_phase("SIANG", "11:30", "Hari ke-3 • Siang Sejuk")
		_apply_phase_lighting("SIANG")
		GameManager.set_todo("Ambil Layang-layang (-8.5, 22.0) & petik 3 Daun Teh di Hutan Utara")
		GameManager.show_dialogue("Raka", [
			"Sarapan bubur hangat di " + place_name + " bikin badan segar! (Stres -6)",
			"Hari ini mau bantu cari Layang-layang Bima dekat sungai, lalu petik 3 Daun Teh di Hutan Utara."
		], Callable())
		return

	GameManager.show_dialogue("Raka", [
		"Makan hangat di " + place_name + " tanpa terburu-buru rapat... rasanya damai sekali! (Stres -6)"
	], Callable())


func _handle_dito() -> void:
	if GameManager.current_day == 2:
		if GameManager.day_phase != "MALAM":
			GameManager.set_day_phase("SORE", "17:25", "Hari ke-2 • Senja di Bukit")
			_apply_phase_lighting("SORE")
		GameManager.show_dialogue("Dito", [
			"Selamat datang di Kabin Bukit Terpencil, Mas Raka! Jauh kan dari keramaian desa?",
			"Kabin dan teh sudah siap. Istirahatlah di pintu kabin kalau siap menyambut Hari ke-3!"
		], func():
			GameManager.set_todo("Makan malam di meja atau masuk Kabin (-26, -7.8) untuk tidur -> Hari 3")
		)
		return

	if GameManager.current_day == 3 and _tea_count >= 3 and _day_stage < 2:
		_brew_tea_and_start_evening()
		return

	if GameManager.current_day == 6 and _wood_count >= 3 and not _campfire_burning:
		GameManager.show_dialogue("Dito", [
			"Kayu bakarnya pas sekali! Langsung nyalakan api unggun di (-19, -8) agar semua bisa kumpul malam ini!"
		], Callable())
		return

	GameManager.show_dialogue("Dito", [
		"Nikmati ritme pagi, siang, sore, dan malam di sini, Mas. Nggak ada deadline yang mengejar."
	], Callable())


func _handle_campfire() -> void:
	if GameManager.current_day == 3 and _tea_count >= 3 and _day_stage < 2:
		_brew_tea_and_start_evening()
		return

	if GameManager.current_day == 6 and _wood_count >= 3 and not _campfire_burning:
		GameManager.remove_items_matching("Kayu Bakar Hutan (3/3)")
		_set_campfire_burning(true)
		_day_stage = 2
		GameManager.set_day_phase("MALAM", "20:00", "Hari ke-6 • Malam Api Unggun")
		_apply_phase_lighting("MALAM")
		GameManager.change_stress(-15)
		AudioManager.play_sfx("pickup", -2.5, 0.04)
		GameManager.set_todo("Nikmati malam api unggun & tidur di Kabin menuju Hari ke-7!")
		GameManager.show_dialogue("Api Unggun Perpisahan", [
			"Api unggun menyala hangat di bawah taburan bintang! Dito, Kang Asep, Pak Budi, Bu Sari, & Bang Jaka bernyanyi bersama.",
			"Untuk pertama kalinya setelah berbulan-bulan, kepala Raka terasa 100% ringan! (Stres -15)"
		], Callable())
		return

	GameManager.show_dialogue("Perapian Batu", [
		"Batu perapian kabin hangat. Cocok untuk menyeduh teh atau api unggun malam."
	], Callable())


func _brew_tea_and_start_evening() -> void:
	_day_stage = 2
	GameManager.remove_items_matching("Daun Teh Hutan (3/3)")
	GameManager.change_stress(-10)
	AudioManager.play_sfx("pickup", -3.0, 0.05)
	GameManager.set_day_phase("SORE", "16:45", "Hari ke-3 • Sore Senja")
	_apply_phase_lighting("SORE")
	GameManager.set_todo("Mancing Senja di Dermaga Danau Ranu Asri (+21.8, -32)")
	GameManager.show_dialogue("Dito", [
		"Harum teh gunung buatan sendiri! Stres langsung turun drastis (-10)!",
		"Langit mulai menguning oranye. Pas sekali kalau sekarang jalan ke Dermaga Danau Ranu Asri untuk mancing sore!"
	], Callable())


func _handle_lake_dock() -> void:
	if GameManager.day_phase == "SORE" and not _fished_today:
		timing_minigame.start_minigame(
			"MANCING SENJA DI DANAU RANU ASRI",
			"Tekan SPASI atau KLIK saat pelampung berada di zona hijau!",
			3,
			func():
				_fished_today = true
				AudioManager.play_sfx("pickup", -3.0, 0.04)
				GameManager.change_stress(-9)
				GameManager.add_item("Ikan Segar Danau")
				if GameManager.current_day == 3 and _day_stage < 3:
					_day_stage = 3
					GameManager.set_day_phase("MALAM", "20:30", "Hari ke-3 • Malam Kunang-Kunang")
					_apply_phase_lighting("MALAM")
					_set_group_active(["mush_1", "mush_2", "mush_3", "mush_4"], true)
					GameManager.set_todo("MISI MALAM: Kumpulkan 3 Jamur Bercahaya di Hutan Utara, lalu tidur di Kabin")
					GameManager.show_dialogue("Kang Asep", [
						"Tangkapan yang mantap, Kang! Lihat, matahari sudah tenggelam dan kunang-kunang mulai keluar!",
						"Mumpung malam tenang dan lenteramu menyala, coba kumpulkan 3 Jamur Bercahaya biru di Hutan Utara!"
					], Callable())
				else:
					GameManager.set_day_phase("MALAM", "20:00", "Hari ke-%d • Malam Tenang" % GameManager.current_day)
					_apply_phase_lighting("MALAM")
					GameManager.set_todo("Makan malam lalu tidur di Kabin (-26, -7.8) menuju esok hari!")
					GameManager.show_dialogue("Raka", [
						"Ikan besar berhasil didapat di cahaya senja! (Stres -9)"
					], Callable())
		)
	else:
		GameManager.show_dialogue("Dermaga Ranu Asri", [
			"Air danau tenang memantulkan pepohonan pinus.",
			"(Waktu paling pas untuk memancing adalah di fase SORE hari!)"
		], Callable())


func _handle_overlook() -> void:
	_day5_visited_overlook = true
	AudioManager.play_sfx("pickup", -4.0, 0.04)
	GameManager.change_stress(-6)
	if GameManager.current_day == 5 and GameManager.day_phase != "MALAM":
		GameManager.set_day_phase("SORE", "17:05", "Hari ke-5 • Senja Puncak")
		_apply_phase_lighting("SORE")
		GameManager.set_todo("Mancing Sore di Dermaga Danau (+21.8, -32) atau istirahat malam di Kabin")
	GameManager.show_dialogue("Puncak Hutan Utara", [
		"Dari sini terlihat bentangan pohon pinus, kabin kecil, hingga desa di kejauhan...",
		"Di tempat tanpa sinyal, dunia justru terasa paling utuh. (Stres -6)"
	], Callable())


func _collect_tea(prop_node: Node) -> void:
	prop_node.mark_collected()
	_tea_count += 1
	AudioManager.play_sfx("pickup", -3.5, 0.06)
	if _tea_count >= 3:
		GameManager.add_item("Daun Teh Hutan (3/3)")
		GameManager.set_todo("Kembali ke Perapian / Dito di Kabin (-19, -8) untuk seduh Teh Sore!")
	else:
		GameManager.set_todo("Petik Daun Teh di Hutan Utara (%d/3)" % _tea_count)


func _collect_wood(prop_node: Node) -> void:
	prop_node.mark_collected()
	_wood_count += 1
	AudioManager.play_sfx("pickup", -3.5, 0.06)
	if _wood_count >= 3:
		GameManager.add_item("Kayu Bakar Hutan (3/3)")
		GameManager.set_day_phase("SORE", "17:20", "Hari ke-6 • Persiapan Api Unggun")
		_apply_phase_lighting("SORE")
		GameManager.set_todo("Nyalakan Api Unggun di Bukit Kabin (-19, -8)!")
	else:
		GameManager.set_todo("Kumpulkan Kayu Bakar Hutan (%d/3)" % _wood_count)


func _collect_mushroom(prop_node: Node) -> void:
	prop_node.mark_collected()
	_mush_count += 1
	AudioManager.play_sfx("pickup", -3.0, 0.06)
	GameManager.change_stress(-3)
	if _mush_count >= 3:
		_set_group_active(["mush_1", "mush_2", "mush_3", "mush_4"], false)
		GameManager.add_item("Jamur Bercahaya (3/3)")
		GameManager.set_todo("Misi Malam selesai! Pulang makan & tidur di Kabin -> Hari ke-4")
		GameManager.show_dialogue("Raka", [
			"Ketiga jamur bercahaya malam berhasil didapat! Kunang-kunang ikut menemani jalan pulang.",
			"Sekarang tinggal tidur di Kabin menuju Hari ke-4!"
		], Callable())
	else:
		GameManager.set_todo("Misi Malam: Petik Jamur Bercahaya (%d/3)" % _mush_count)


func _collect_clue(prop_node: Node) -> void:
	prop_node.mark_collected()
	_clues_found += 1
	AudioManager.play_sfx("interact", -3.0, 0.05)
	GameManager.show_dialogue("Raka", [
		"Jejak sepatu berlumpur ke-%d ditemukan! Arahnya terus masuk ke Gubuk Tua di ujung Barat Laut (-38, -46)." % _clues_found
	], func():
		GameManager.set_todo("Ronda Malam: Terus telusuri jejak ke Gubuk Hutan (-38, -46) (%d/3)" % _clues_found)
	)


func _handle_bang_jaka() -> void:
	if GameManager.current_day == 4 and not _jaka_confronted:
		_jaka_confronted = true
		GameManager.change_stress(-5)
		GameManager.show_dialogue("Bang Jaka", [
			"Ja-jangan mendekat!! Aku... aku cuma butuh uang obat ibuku setelah di-PHK dari pabrik kota...",
			"Aku belum menjual perkakas Pak Budi maupun beras Bu Sari... semuanya masih utuh di peti samping gubuk ini."
		], func():
			GameManager.show_dialogue("Raka", [
				"Tenang, Bang Jaka. Saya juga baru merasakan betapa beratnya tekanan hidup dan kerjaan kota.",
				"Pak RT dan Pak Budi bukan mau menghukum — besok pagi kita kembalikan peti ini baik-baik dan cari kerjaan bengkel bareng!"
			], func():
				_props["npc_bang_jaka"].prompt_text = "[E] Tenangkan Bang Jaka"
				GameManager.set_todo("Ambil Peti Barang Desa di sebelah gubuk (-39.5, -44.5) lalu tidur di Kabin")
			)
		)
		return

	if GameManager.current_day >= 5:
		GameManager.show_dialogue("Bang Jaka", [
			"Terima kasih sekali, Mas Raka. Pak Budi menerima saya bekerja membantu di bengkel desa.",
			"Rasanya jauh lebih bermakna menolong orang langsung daripada terus tertekan di kota."
		], Callable())
		return

	GameManager.show_dialogue("Bang Jaka", [
		"Peti barangnya ada di sebelah sini, Mas. Besok pagi saya siap ikut menghadap Pak RT..."
	], Callable())


func _handle_stolen_crate(prop_node: Node) -> void:
	if not _jaka_confronted:
		GameManager.show_dialogue("Raka", [
			"Ada seseorang di depan gubuk sana... sebaiknya bicara dulu dengannya sebelum mengambil peti!"
		], Callable())
		return
	prop_node.mark_collected()
	_crate_recovered = true
	AudioManager.play_sfx("pickup", -3.0, 0.04)
	GameManager.add_item("Peti Perkakas & Beras Desa")
	GameManager.change_stress(-6)
	GameManager.set_todo("Konflik selesai! Tidur di Kabin (-26, -7.8) menuju Hari ke-5")
	GameManager.show_dialogue("Raka", [
		"Peti berisi perkakas Pak Budi & beras Bu Sari aman! Sekarang kembali ke Kabin untuk tidur sebelum pagi."
	], Callable())


func _complete_day5_return() -> void:
	_day5_returned_crate = true
	_boss_cooldown = 5.0
	GameManager.remove_items_matching("Peti Perkakas & Beras Desa")
	AudioManager.play_sfx("pickup", -2.5, 0.04)
	GameManager.change_stress(-8)
	GameManager.set_day_phase("SIANG", "12:30", "Hari ke-5 • Desa Damai")
	_apply_phase_lighting("SIANG")
	GameManager.set_todo("Nikmati Puncak Hutan (+2, -46) & Mancing Sore di Dermaga Danau")
	GameManager.show_dialogue("Pak RT & Pak Budi", [
		"Semua barang kembali utuh dan Bang Jaka mau jujur mengakui kesalahannya. Kami memberinya kesempatan membantu bengkel!",
		"Terima kasih banyak, Mas Raka! Nikmatilah sisa hari cutimu di Puncak Hutan dan Danau!"
	], Callable())


# ------------------------------------------------------------------------------
# SLEEP & DAY TRANSITIONS
# ------------------------------------------------------------------------------
func _handle_cabin_sleep() -> void:
	var day := GameManager.current_day
	if day == 2 and not _van_repaired:
		GameManager.show_dialogue("Raka", [
			"Van di selatan masih mogok! Perbaiki dulu bersama Pak Budi sebelum istirahat malam."
		], Callable())
		return
	if day == 3 and _mush_count < 3:
		if _day_stage < 3:
			GameManager.show_dialogue("Raka", [
				"Hari ke-3 masih panjang! Selesaikan dulu daun teh & mancing sore di Danau Ranu Asri."
			], Callable())
		else:
			GameManager.show_dialogue("Raka", [
				"Misi Malam mencari 3 Jamur Bercahaya di Hutan Utara belum selesai! (%d/3)" % _mush_count
			], Callable())
		return
	if day == 4 and not _crate_recovered:
		GameManager.show_dialogue("Raka", [
			"Warga sedang heboh kemalingan! Ikuti Ronda Malam bersama Pak RT dan amankan Peti Desa dulu."
		], Callable())
		return
	if day == 5 and not _day5_returned_crate:
		GameManager.show_dialogue("Raka", [
			"Kembalikan Peti Barang Desa ke Pak RT / Pak Budi di Alun-Alun sebelum beristirahat!"
		], Callable())
		return
	if day == 6 and not _campfire_burning:
		GameManager.show_dialogue("Raka", [
			"Kumpulkan 3 Kayu Bakar Hutan dan nyalakan Api Unggun Perpisahan di (-19, -8) malam ini!"
		], Callable())
		return
	if day >= 7:
		GameManager.show_dialogue("Raka", [
			"Hari ke-7 waktunya berkemas pulang! Berjalanlah ke Van di Jalan Raya Selatan (-14, 51.5)."
		], Callable())
		return

	_advance_to_next_day(day + 1)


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
func _trigger_ending_sequence() -> void:
	GameManager.is_ui_locked = true
	AudioManager.play_sfx("pickup", -2.0, 0.0)

	var ending_title := ""
	var ending_desc := ""
	var badge_col := Color(0.32, 0.78, 0.48, 1.0)

	if GameManager.stress <= 40 and _airplane_active and _crate_recovered:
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
