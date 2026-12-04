extends Node3D
## Scene Kamar Hari 1 (Prolog) — Where the Signal Ends

@onready var laptop_ui: CanvasLayer = $LaptopVanUI

@onready var prop_laptop: Area3D = $Interactables/LaptopInteract
@onready var prop_backpack: Area3D = $Interactables/BackpackInteract
@onready var prop_food: Area3D = $Interactables/FoodInteract
@onready var prop_bed: Area3D = $Interactables/BedInteract
@onready var prop_window: Area3D = $Interactables/WindowInteract

@onready var transition_layer: CanvasLayer = $TransitionLayer
@onready var transition_rect: ColorRect = %TransitionRect
@onready var transition_box: VBoxContainer = %TransitionBox


func _ready() -> void:
	GameManager.reset_day1()
	var atmo := WorldAtmosphere.new()
	atmo.name = "RoomAtmosphere"
	add_child(atmo)
	atmo.setup(null, self)
	atmo.set_fixed_preset("ROOM_DAY1")

	var player_node := get_node_or_null("Player25D")
	if is_instance_valid(player_node):
		player_node.default_surface = "hard"

	transition_layer.visible = true
	transition_box.visible = false
	transition_rect.modulate.a = 0.0

	var blind_curtain := _WindowBlindCurtain.new()
	transition_layer.add_child(blind_curtain)
	GameManager.clear_black_curtain_instant()

	prop_laptop.interacted.connect(_on_prop_interacted)
	prop_backpack.interacted.connect(_on_prop_interacted)
	prop_food.interacted.connect(_on_prop_interacted)
	prop_bed.interacted.connect(_on_prop_interacted)
	prop_window.interacted.connect(_on_prop_interacted)

	laptop_ui.van_rented.connect(_on_van_rented)

	if OS.is_debug_build():
		var dev_menu := DevDebugMenu.new()
		add_child(dev_menu)
		dev_menu.setup(self)

	AudioManager.set_world_stress_bgm(85)
	AudioManager.play_bgm_room()

	GameManager.is_ui_locked = true
	var vp_h := get_viewport().get_visible_rect().size.y
	if vp_h <= 0.0:
		vp_h = 720.0
	var blind_tw := create_tween()
	blind_tw.tween_interval(0.16)
	blind_tw.tween_property(blind_curtain, "position:y", -(vp_h + blind_curtain.teeth_height + 16.0), 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await blind_tw.finished
	blind_curtain.queue_free()
	transition_layer.visible = false
	GameManager.is_ui_locked = false

	GameManager.show_dialogue("Raka", [
		"Huh... akhirnya cuti 7 hari disetujui juga. Kepala rasanya mau meledak lihat spreadsheet terus.",
		"Malam ini aku harus cari tempat alam & sewa mobil van di laptop, terus ambil ransel sama kotak bekal sebelum tidur!",
		"(Gunakan tombol WASD untuk jalan, dan tekan E di dekat barang untuk berinteraksi.)"
	])


func _on_prop_interacted(prop_id: String, _prop_node: Node) -> void:
	match prop_id:
		"laptop":
			laptop_ui.open_laptop()

		"backpack":
			AudioManager.play_sfx("pickup", -3.0, 0.03)
			GameManager.day1_has_backpack = true
			GameManager.add_item("Ransel & Baju Santai")
			GameManager.change_energy(-5)
			GameManager.update_day1_todo()
			GameManager.show_dialogue("Raka", [
				"Ransel sudah masuk! Baju santai, jaket, senter... semoga gak ada yang ketinggalan."
			])

		"food":
			AudioManager.play_sfx("pickup", -3.0, 0.03)
			GameManager.day1_has_food = true
			GameManager.add_item("Bekal Makanan & Termos Kopi")
			GameManager.change_energy(-5)
			GameManager.update_day1_todo()
			GameManager.show_dialogue("Raka", [
				"Kotak bekal sama termos kopi aman. Lumayan buat ganjal perut selama nyetir van besok!"
			])

		"window":
			if not GameManager.day1_window_checked:
				GameManager.day1_window_checked = true
				GameManager.change_stress(-5)
				GameManager.show_dialogue("Raka", [
					"Lampu gedung kantor di luar masih terang benderang jam segini...",
					"Tujuh hari ke depan, aku mau jauh-jauh dulu dari semua ini. Tarik napas... (Stres -5)"
				])
			else:
				GameManager.show_dialogue("Raka", [
					"Malam sudah larut. Besok pagi saatnya berangkat ke alam!"
				])

		"bed":
			_try_sleep()


func _on_van_rented(destination: String) -> void:
	AudioManager.play_sfx("pickup", -2.5, 0.02)
	GameManager.day1_van_rented = true
	GameManager.day1_destination = destination
	GameManager.add_item("Tiket Sewa Mobil Van")
	GameManager.change_energy(-10)
	GameManager.update_day1_todo()

	if not GameManager.day1_boss_tutorial_done:
		GameManager.day1_boss_tutorial_done = true
		GameManager.show_dialogue("Raka", [
			"Sip! Mobil van untuk ke " + destination + " sudah beres dipesan buat besok pagi!",
			"Tunggu... kok HP di kanan tiba-tiba bergetar terus?! Oh tidak, Pak Hendra!!"
		], func():
			GameManager.trigger_boss_typing("easy", _on_tutorial_popup_finished)
		)
	else:
		GameManager.show_dialogue("Raka", [
			"Mobil van sudah dipesan untuk besok pagi."
		])


func _on_tutorial_popup_finished(success: bool) -> void:
	if success:
		GameManager.show_dialogue("Raka", [
			"Fiuuh... gila, baru mau cuti aja udah dispam chat sama telpon kantor!",
			"Untung cepat kututup semua. Besok aku HARUS cari tempat yang sinyalnya hilang sekalian..."
		])
	else:
		GameManager.show_dialogue("Raka", [
			"Aduh, kepalaku makin pusing kena spam Pak Hendra... (Stres naik!)",
			"Pokoknya besok pagi aku langsung cabut naik van! Sekarang beresin sisa barang dulu."
		])


func _try_sleep() -> void:
	if not GameManager.is_day1_ready_to_sleep():
		var missing: PackedStringArray = []
		if not GameManager.day1_van_rented:
			missing.append("sewa mobil van di Laptop")
		if not GameManager.day1_has_backpack:
			missing.append("ambil Ransel")
		if not GameManager.day1_has_food:
			missing.append("ambil Kotak Bekal")
		GameManager.show_dialogue("Raka", [
			"Belum bisa tidur dulu... aku masih harus: " + ", ".join(missing) + "."
		])
		return

	GameManager.show_dialogue("Raka", [
		"Sewa van sudah beres, ransel siap, bekal juga aman.",
		"Saatnya tidur... besok pagi aku berangkat menuju ketenangan!"
	], _go_to_day2)


func _go_to_day2() -> void:
	GameManager.is_ui_locked = true
	AudioManager.duck_bgm(true)
	AudioManager.play_sfx("sleep", -3.0, 0.0)
	transition_box.visible = false
	transition_layer.visible = true

	var tw := create_tween()
	tw.tween_property(transition_rect, "modulate:a", 1.0, 0.95).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		AudioManager.duck_bgm(false)
		GameManager.is_ui_locked = false
		GameManager.start_village_journey()
		GameManager.transition_to_scene("res://scenes/world/main_world.tscn", 0.0, 0.85, false)
	)


class _WindowBlindCurtain extends Control:
	var teeth_height: float = 46.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var sz := size
		if sz.x <= 0.0 or sz.y <= 0.0:
			sz = get_viewport_rect().size
		var col := Color(0.02, 0.02, 0.03, 1.0)
		draw_rect(Rect2(Vector2.ZERO, sz), col, true)
		var teeth_count := 10
		var step_w := sz.x / float(teeth_count)
		for i in range(teeth_count):
			var x0 := float(i) * step_w
			var x1 := x0 + step_w
			var xm := (x0 + x1) * 0.5
			var poly := PackedVector2Array([
				Vector2(x0 - 1.0, sz.y - 2.0),
				Vector2(x1 + 1.0, sz.y - 2.0),
				Vector2(xm, sz.y + teeth_height),
			])
			draw_colored_polygon(poly, col)
