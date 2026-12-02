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
@onready var transition_title: Label = %TransitionTitle
@onready var transition_sub: Label = %TransitionSub
@onready var replay_btn: Button = %ReplayButton


func _ready() -> void:
	GameManager.reset_day1()
	var atmo := WorldAtmosphere.new()
	atmo.name = "RoomAtmosphere"
	add_child(atmo)
	atmo.setup(null, self)
	atmo.set_fixed_preset("ROOM_DAY1")

	transition_layer.visible = false
	transition_rect.modulate.a = 0.0
	transition_box.visible = false
	replay_btn.pressed.connect(_on_replay_pressed)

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
	await _play_intro_comic()

	AudioManager.play_bgm_room()
	var room_fade := create_tween()
	room_fade.tween_property(transition_rect, "modulate:a", 0.0, 0.85)
	await room_fade.finished
	transition_layer.visible = false

	GameManager.show_dialogue("Raka", [
		"Huh... akhirnya cuti 7 hari disetujui juga. Kepala rasanya mau meledak lihat spreadsheet terus.",
		"Malam ini aku harus cari tempat alam & sewa mobil van di laptop, terus ambil ransel sama kotak bekal sebelum tidur!",
		"(Gunakan tombol WASD untuk jalan, dan tekan E di dekat barang untuk berinteraksi.)"
	])


func _play_intro_comic() -> void:
	var panels: Array[Dictionary] = [
		{
			"tag": "PANEL 1 • MALAM DI KERETA KOMUTER",
			"text": "Pukul 21.40 malam. Setelah seharian menatap layar hingga mata perih, Raka berdiri berdesak-desakan di dalam gerbong transportasi umum yang pengap. Bahu saling bersinggungan, semua orang sama-sama kelelahan ingin segera pulang.",
			"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
		},
		{
			"tag": "PANEL 2 • NOTIFIKASI YANG TAK PERNAH BERHENTI",
			"text": "TING! TING! TING! Ponsel di saku Raka bergetar keras tanpa jeda. Pesan dari Pak Hendra terus masuk menanyakan revisi dadakan. Layar ponsel yang terang dan suara notifikasi berulang membuat penumpang di sebelah mulai melirik tidak nyaman.",
			"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
		},
		{
			"tag": "PANEL 3 • KESABARAN YANG SUDAH SIRNA",
			"text": "Keringat dingin menetes di pelipis Raka. Di tengah himpitan kerumunan dan tatapan canggung orang-orang di sekitar, dada terasa sesak—bahkan perjalanan pulang pun tidak lagi menjadi miliknya sendiri.",
			"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
		},
		{
			"tag": "PANEL 4 • KU INGIN KEMBALI KE MASA-MASA YANG TENANG",
			"text": "Dengan tangan sedikit gemetar, Raka membuka layar ponsel dan mengetik pesan pengajuan cuti 7 hari penuh kepada bosnya. Begitu tombol kirim ditekan dan balasan persetujuan muncul, Raka menghela napas panjang...",
			"texture": "res://assets/art/cutscenes/day_1_panel_4.jpg"
		}
	]

	var cutscene := ComicCutscene.new()
	add_child(cutscene)
	await cutscene.play_sequence(panels, true)

	transition_layer.visible = true
	transition_box.visible = false
	transition_rect.modulate.a = 1.0
	cutscene.queue_free()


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
	], _play_end_of_day1_transition)


func _play_end_of_day1_transition() -> void:
	GameManager.is_ui_locked = true
	AudioManager.duck_bgm(true)
	AudioManager.play_sfx("sleep", -3.0, 0.0)
	transition_layer.visible = true
	transition_title.text = "HARI 1 SELESAI"
	transition_sub.text = "Tujuan: %s\nSisa Stres: %d/100\n\nBerikutnya (Hari 2): Cutscene Berangkat Naik Mobil Van -> Mogok di Sawah!" % [
		GameManager.day1_destination,
		GameManager.stress
	]

	var tw := create_tween()
	tw.tween_property(transition_rect, "modulate:a", 1.0, 0.9)
	tw.tween_callback(func(): transition_box.visible = true)


func _on_replay_pressed() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	AudioManager.duck_bgm(false)
	GameManager.start_village_journey()
	get_tree().change_scene_to_file("res://scenes/world/main_world.tscn")
