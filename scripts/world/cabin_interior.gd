class_name CabinInterior
extends Node3D
## Interior Kabin Bukit 2.5D yang nyaman (berdiri di y = -35 agar state MainWorld tetap utuh!).
## Dilengkapi bayangan lembut furnitur & karakter, jendela dinamis sesuai fase (PAGI/SIANG/SORE/MALAM),
## sorotan cahaya jendela, serta pendar perapian & lampu meja yang hangat terutama saat malam hari.

signal exited_cabin
signal sleep_requested

const PLAYER_SCENE := preload("res://scenes/player/player_25d.tscn")
const INTERACT_SCENE := preload("res://scenes/world/interactable_prop.tscn")
const TEX_RAKA_VILL := preload("res://assets/art/characters/mc_raka_village.png")
const TEX_FLOOR := preload("res://assets/art/maps/cabin_floor_wood.svg")
const TEX_WALL := preload("res://assets/art/maps/cabin_back_wall.svg")
const TEX_WIN_DAY := preload("res://assets/art/maps/cabin_window_day.svg")
const TEX_WIN_SORE := preload("res://assets/art/maps/cabin_window_sore.svg")
const TEX_WIN_MALAM := preload("res://assets/art/maps/cabin_window_malam.svg")
const TEX_DESK := preload("res://assets/art/props/prop_cabin_desk.svg")
const TEX_FIREPLACE := preload("res://assets/art/props/prop_cabin_fireplace.svg")
const TEX_BED := preload("res://assets/art/props/prop_bed_2d.svg")
const TEX_PLANT := preload("res://assets/art/props/prop_plant_pot.svg")
const TEX_LIGHT_POOL := preload("res://assets/art/props/prop_light_pool.svg")
const TEX_SUNBEAM := preload("res://assets/art/props/fx_window_sunbeam.svg")
const TEX_SHADOW := preload("res://assets/art/ui/shadow_blob.svg")

var _world: Node
var _cam: Camera3D
var _player: CharacterBody3D
var _journal_ui: JournalUI
var _breath_ui: BreathingMinigame
var _is_inside: bool = false
var _breathed_day: int = -1
var _flicker_t: float = 0.0

# Visual elemen kabin yang merespons fase waktu (PAGI / SIANG / SORE / MALAM)
var _floor_sp: Sprite3D
var _wall_sp: Sprite3D
var _window_sky_sp: Sprite3D
var _window_beam_sp: Sprite3D
var _hearth_glow_sp: Sprite3D
var _desk_glow_sp: Sprite3D
var _night_shade_sprites: Array[Sprite3D] = []
var _hearth_base_alpha: float = 0.42
var _desk_base_alpha: float = 0.25


func setup(world_node: Node) -> void:
	_world = world_node
	position = Vector3(0.0, -35.0, 0.0)
	visible = false
	_build_room_diorama()
	_build_interior_player()
	_build_interactables()

	_journal_ui = JournalUI.new()
	add_child(_journal_ui)
	_breath_ui = BreathingMinigame.new()
	add_child(_breath_ui)

	if not GameManager.phase_changed.is_connected(_apply_cabin_phase_visuals):
		GameManager.phase_changed.connect(_apply_cabin_phase_visuals)
	_apply_cabin_phase_visuals(GameManager.day_phase)


func is_inside_cabin() -> bool:
	return _is_inside


func open_journal_direct() -> void:
	if is_instance_valid(_journal_ui):
		_journal_ui.open_journal(Callable())


func open_breathing_direct() -> void:
	if _breathed_day == GameManager.current_day:
		GameManager.show_dialogue("Teko Teh Hangat", [
			"Kamu sudah menikmati sesi teh hangat & latihan napas hari ini. Rasanya badan sudah cukup rileks!"
		], Callable())
		return
	if is_instance_valid(_breath_ui):
		_breath_ui.start_breathing(func():
			_breathed_day = GameManager.current_day
			GameManager.apply_relax_relief(2)
			GameManager.change_energy(15)
			GameManager.total_breath_sessions += 1
			GameManager.log_activity("Latihan napas tenang & teh hangat di Kabin")
		)


func enter_cabin() -> void:
	if _is_inside:
		return
	_is_inside = true
	visible = true
	_player.position = Vector3(0.0, 0.0, 1.25)
	_player.set_physics_process(true)
	_player.set_process_unhandled_input(true)
	_cam.current = true
	_apply_cabin_phase_visuals(GameManager.day_phase)
	AudioManager.play_sfx("interact", -4.0, 0.03)

	var sig := "Mode Pesawat" if _world.airplane_active else "1 Bar"
	GameManager.set_zone_display("Dalam Kabin Bukit • Nyaman", sig)

	if not GameManager.has_journaled_today():
		GameManager.show_dialogue("Raka", [
			"Hangatnya di dalam kabin... perapian menyala dan meja jurnal sudah siap.",
			"(Tulis Jurnal minimal 20 kata di meja kiri, seduh teh napas di perapian, atau tidur di kasur kanan!)"
		], Callable())


func wake_up_in_cabin() -> void:
	if not _is_inside:
		return
	_player.position = Vector3(1.55, 0.0, 0.45)
	if _player.has_node("Sprite3D"):
		(_player.get_node("Sprite3D") as Sprite3D).flip_h = true
	_player.set_physics_process(true)
	_player.set_process_unhandled_input(true)
	_cam.current = true
	_apply_cabin_phase_visuals(GameManager.day_phase)
	var sig := "Mode Pesawat" if _world.airplane_active else "1 Bar"
	GameManager.set_zone_display("Dalam Kabin Bukit | Nyaman", sig)
	GameManager.set_todo("Keluar dari pintu kabin untuk memulai hari ke-%d" % GameManager.current_day)


func exit_cabin(silent: bool = false) -> void:
	if not _is_inside:
		return
	_is_inside = false
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)
	_cam.current = false
	visible = false
	if not silent:
		AudioManager.play_sfx("interact", -4.0, 0.05)
	exited_cabin.emit()


func _process(delta: float) -> void:
	if not _is_inside:
		return
	_flicker_t += delta
	# Kedipan halus hangat api perapian & lampu meja
	if is_instance_valid(_hearth_glow_sp):
		var fl := sin(_flicker_t * 6.5) * 0.045 + sin(_flicker_t * 13.0) * 0.025
		_hearth_glow_sp.modulate.a = clampf(_hearth_base_alpha + fl, 0.15, 0.88)
		var sc := 1.0 + fl * 0.35
		_hearth_glow_sp.scale = Vector3(sc, sc, sc)
	if is_instance_valid(_desk_glow_sp):
		var dl := sin(_flicker_t * 2.8) * 0.018
		_desk_glow_sp.modulate.a = clampf(_desk_base_alpha + dl, 0.10, 0.72)


func _apply_cabin_phase_visuals(phase: String) -> void:
	var ph := phase.to_upper()
	var room_tint := Color(1.0, 0.98, 0.94)
	var player_tint := Color(1.0, 0.98, 0.95)
	var beam_col := Color(1.0, 0.95, 0.76, 0.24)
	var win_tex: Texture2D = TEX_WIN_DAY

	match ph:
		"PAGI":
			win_tex = TEX_WIN_DAY
			room_tint = Color(1.0, 0.98, 0.93)
			player_tint = Color(1.0, 0.98, 0.95)
			beam_col = Color(1.0, 0.95, 0.76, 0.26)
			_hearth_base_alpha = 0.36
			_desk_base_alpha = 0.20
		"SIANG":
			win_tex = TEX_WIN_DAY
			room_tint = Color(0.96, 0.96, 0.94)
			player_tint = Color(0.98, 0.98, 0.96)
			beam_col = Color(1.0, 0.98, 0.86, 0.20)
			_hearth_base_alpha = 0.30
			_desk_base_alpha = 0.16
		"SORE":
			win_tex = TEX_WIN_SORE
			room_tint = Color(0.95, 0.82, 0.72)
			player_tint = Color(0.98, 0.88, 0.78)
			beam_col = Color(1.0, 0.72, 0.42, 0.30)
			_hearth_base_alpha = 0.50
			_desk_base_alpha = 0.36
		"MALAM":
			win_tex = TEX_WIN_MALAM
			room_tint = Color(0.56, 0.58, 0.72)
			player_tint = Color(0.84, 0.82, 0.90)
			beam_col = Color(0.58, 0.72, 0.98, 0.14)
			_hearth_base_alpha = 0.76
			_desk_base_alpha = 0.62

	if is_instance_valid(_window_sky_sp):
		_window_sky_sp.texture = win_tex
	if is_instance_valid(_window_beam_sp):
		_window_beam_sp.modulate = beam_col
	for sp in _night_shade_sprites:
		if is_instance_valid(sp):
			sp.modulate = room_tint
	if is_instance_valid(_player) and _player.has_node("Sprite3D"):
		var p_sp := _player.get_node("Sprite3D") as Sprite3D
		if p_sp != null:
			p_sp.modulate = player_tint


func _build_room_diorama() -> void:
	# Kamera ortogonal hangat seperti Day1Room
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 5.8
	_cam.position = Vector3(0.0, 6.2, 11.1)
	_cam.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	_cam.near = 0.1
	_cam.far = 40.0
	add_child(_cam)

	# Bingkai gelap hangat di kiri & kanan agar interior kabin terlihat rapi seperti diorama kamar
	var side_xs: Array[float] = [-5.8, 5.8]
	for sx: float in side_xs:
		var frame_mesh := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(4.6, 12.0)
		frame_mesh.mesh = q
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(0.10, 0.08, 0.07)
		frame_mesh.material_override = fmat
		frame_mesh.position = Vector3(sx, 1.2, 0.2)
		frame_mesh.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
		add_child(frame_mesh)

	# Lantai kayu hangat + collider
	_floor_sp = Sprite3D.new()
	_floor_sp.texture = TEX_FLOOR
	_floor_sp.axis = Vector3.AXIS_Y
	_floor_sp.pixel_size = 0.0112
	_floor_sp.shaded = false
	_floor_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(_floor_sp)
	_night_shade_sprites.append(_floor_sp)

	var bounds := StaticBody3D.new()
	add_child(bounds)
	_add_col_box(bounds, Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 6.5))
	_add_col_box(bounds, Vector3(0.0, 1.5, -2.55), Vector3(8.0, 3.0, 0.4))
	_add_col_box(bounds, Vector3(0.0, 1.5, 2.70), Vector3(8.0, 3.0, 0.4))
	_add_col_box(bounds, Vector3(-3.55, 1.5, 0.0), Vector3(0.4, 3.0, 6.5))
	_add_col_box(bounds, Vector3(3.55, 1.5, 0.0), Vector3(0.4, 3.0, 6.5))

	# Langit jendela dinamis (di belakang lubang jendela dinding kayu)
	_window_sky_sp = Sprite3D.new()
	_window_sky_sp.texture = TEX_WIN_DAY
	_window_sky_sp.pixel_size = 0.0096
	_window_sky_sp.position = Vector3(0.0, 2.40, -2.84)
	_window_sky_sp.scale = Vector3(1.0, 1.24, 1.0)
	_window_sky_sp.shaded = false
	add_child(_window_sky_sp)

	# Dinding kayu belakang dengan lubang jendela transparan
	_wall_sp = Sprite3D.new()
	_wall_sp.texture = TEX_WALL
	_wall_sp.pixel_size = 0.0090
	_wall_sp.position = Vector3(0.0, 1.80, -2.72)
	_wall_sp.scale = Vector3(1.0, 1.24, 1.0)
	_wall_sp.shaded = false
	_wall_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(_wall_sp)
	_night_shade_sprites.append(_wall_sp)

	# Sorotan sinar matahari / cahaya bulan dari jendela jatuh ke lantai
	_window_beam_sp = Sprite3D.new()
	_window_beam_sp.texture = TEX_SUNBEAM
	_window_beam_sp.axis = Vector3.AXIS_Y
	_window_beam_sp.pixel_size = 0.0105
	_window_beam_sp.position = Vector3(-0.15, 0.015, -0.40)
	_window_beam_sp.modulate = Color(1.0, 0.95, 0.76, 0.24)
	_window_beam_sp.shaded = false
	_window_beam_sp.render_priority = 1
	add_child(_window_beam_sp)

	# Bayangan kontak lembut di bawah semua furnitur
	_add_floor_shadow(Vector3(-2.10, 0.012, -1.68), Vector3(3.1, 1.0, 1.65), 0.56)
	_add_floor_shadow(Vector3(0.05, 0.012, -1.85), Vector3(2.8, 1.0, 1.55), 0.54)
	_add_floor_shadow(Vector3(2.15, 0.012, -0.15), Vector3(3.4, 1.0, 1.95), 0.58)
	_add_floor_shadow(Vector3(-3.0, 0.012, 1.72), Vector3(1.15, 1.0, 0.80), 0.52)
	_add_floor_shadow(Vector3(2.95, 0.012, -1.92), Vector3(1.15, 1.0, 0.80), 0.52)

	# Meja Jurnal (kiri belakang)
	var desk := Sprite3D.new()
	desk.texture = TEX_DESK
	desk.pixel_size = 0.0086
	desk.position = Vector3(-2.10, 0.92, -1.78)
	desk.shaded = false
	desk.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(desk)
	_night_shade_sprites.append(desk)
	_add_col_box(bounds, Vector3(-2.10, 0.7, -1.78), Vector3(2.2, 1.4, 1.0))

	# Pendar hangat lampu meja belajar (nyala ekstra hangat di malam hari!)
	_desk_glow_sp = Sprite3D.new()
	_desk_glow_sp.texture = TEX_LIGHT_POOL
	_desk_glow_sp.axis = Vector3.AXIS_Y
	_desk_glow_sp.pixel_size = 0.0135
	_desk_glow_sp.position = Vector3(-1.85, 0.022, -1.15)
	_desk_glow_sp.modulate = Color(1.0, 0.86, 0.52, 0.30)
	_desk_glow_sp.shaded = false
	_desk_glow_sp.render_priority = 2
	add_child(_desk_glow_sp)

	# Perapian Batu & Teko Teh (tengah belakang)
	var hearth := Sprite3D.new()
	hearth.texture = TEX_FIREPLACE
	hearth.pixel_size = 0.0088
	hearth.position = Vector3(0.05, 1.12, -1.96)
	hearth.shaded = false
	hearth.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(hearth)
	_night_shade_sprites.append(hearth)
	_add_col_box(bounds, Vector3(0.05, 0.9, -1.96), Vector3(1.9, 1.8, 0.9))

	# Pendar cahaya hangat berkedip dari perapian di lantai
	_hearth_glow_sp = Sprite3D.new()
	_hearth_glow_sp.texture = TEX_LIGHT_POOL
	_hearth_glow_sp.axis = Vector3.AXIS_Y
	_hearth_glow_sp.pixel_size = 0.022
	_hearth_glow_sp.position = Vector3(0.05, 0.024, -0.65)
	_hearth_glow_sp.modulate = Color(1.0, 0.72, 0.34, 0.45)
	_hearth_glow_sp.shaded = false
	_hearth_glow_sp.render_priority = 2
	add_child(_hearth_glow_sp)

	# Kasur Kabin Nyaman (kanan)
	var bed := Sprite3D.new()
	bed.texture = TEX_BED
	bed.pixel_size = 0.0082
	bed.position = Vector3(2.15, 0.92, -0.25)
	bed.shaded = false
	bed.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(bed)
	_night_shade_sprites.append(bed)
	_add_col_box(bounds, Vector3(2.15, 0.6, -0.25), Vector3(2.4, 1.2, 1.3))

	# Pot Tanaman Pojok
	var plant_pts: Array[Vector3] = [Vector3(-3.0, 0.56, 1.7), Vector3(2.95, 0.56, -1.95)]
	for pt: Vector3 in plant_pts:
		var pl := Sprite3D.new()
		pl.texture = TEX_PLANT
		pl.pixel_size = 0.0075
		pl.position = pt
		pl.shaded = false
		pl.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(pl)
		_night_shade_sprites.append(pl)


func _add_floor_shadow(pos: Vector3, sc: Vector3, alpha: float) -> void:
	var sh := Sprite3D.new()
	sh.texture = TEX_SHADOW
	sh.axis = Vector3.AXIS_Y
	sh.pixel_size = 0.01
	sh.position = pos
	sh.scale = sc
	sh.modulate = Color(0.10, 0.08, 0.06, alpha)
	sh.shaded = false
	sh.render_priority = 1
	add_child(sh)


func _build_interior_player() -> void:
	_player = PLAYER_SCENE.instantiate() as CharacterBody3D
	_player.position = Vector3(0.0, 0.0, 1.25)
	_player.move_speed = 4.2
	_player.can_sprint = false
	_player.custom_texture = TEX_RAKA_VILL
	_player.sprite_pixel_size = 0.0046
	_player.sprite_base_y = 0.85
	_player.sprite_shaded = false
	_player.default_surface = "wood"
	add_child(_player)
	if _player.has_method("get_shadow_node"):
		var sh: Sprite3D = _player.get_shadow_node()
		if is_instance_valid(sh):
			sh.texture = TEX_SHADOW
			sh.axis = Vector3.AXIS_Y
			sh.position = Vector3(0.0, 0.02, 0.0)
			sh.scale = Vector3(1.1, 1.0, 0.85)
			sh.modulate = Color(0.08, 0.06, 0.05, 0.62)
			sh.render_priority = 2
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)


func _build_interactables() -> void:
	_add_station("cabin_journal_desk", Vector3(-2.10, 0.0, -0.95), "[E] Tulis Jurnal Cuti Hari Ini")
	_add_station("cabin_tea_hearth", Vector3(0.05, 0.0, -1.05), "[E] Seduh Teh & Latihan Napas")
	_add_station("cabin_bed", Vector3(1.45, 0.0, 0.55), "[E] Tidur ke Hari Berikutnya")
	_add_station("cabin_exit_door", Vector3(0.0, 0.0, 2.25), "[E] Keluar ke Bukit Kabin")


func _add_station(id: String, pos: Vector3, prompt: String) -> void:
	var p := INTERACT_SCENE.instantiate() as InteractableProp
	p.name = id
	p.position = pos
	p.prop_id = id
	p.prompt_text = prompt
	add_child(p)
	p.interacted.connect(_on_station_interacted)


func _on_station_interacted(prop_id: String, _prop_node: Node) -> void:
	if not _is_inside or GameManager.is_ui_locked:
		return

	match prop_id:
		"cabin_journal_desk":
			_journal_ui.open_journal(Callable())

		"cabin_tea_hearth":
			if _breathed_day == GameManager.current_day:
				GameManager.show_dialogue("Teko Teh Hangat", [
					"Kamu sudah menikmati sesi teh hangat & latihan napas hari ini. Rasanya badan sudah cukup rileks!"
				], Callable())
			else:
				_breath_ui.start_breathing(func():
					_breathed_day = GameManager.current_day
					GameManager.apply_relax_relief(2)
					GameManager.change_energy(15)
					GameManager.total_breath_sessions += 1
					GameManager.log_activity("Latihan napas tenang & teh hangat di Kabin")
				)

		"cabin_bed":
			if not GameManager.has_journaled_today() and GameManager.current_day < 7:
				GameManager.show_dialogue("Raka", [
					"Sebelum tidur ke hari berikutnya, aku mau tulis Jurnal Cuti hari ini dulu (minimal 20 kata) di meja kiri supaya pikiran lebih lega!"
				], Callable())
				return
			sleep_requested.emit()

		"cabin_exit_door":
			exit_cabin(false)


func _add_col_box(body: StaticBody3D, pos: Vector3, sz: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	cs.position = pos
	body.add_child(cs)
