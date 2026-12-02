class_name Day2Handler
extends DayHandler

const POS_FRONT_VAN := Vector3(-13.5, 0.0, 53.6)
const POS_BUDI_FRONT_VAN := Vector3(-15.3, 0.0, 53.6)
const POS_BUDI_CABIN := Vector3(-23.2, 0.0, -6.5)
const POS_BUDI_WORKSHOP := Vector3(-18.2, 0.0, 42.2)

enum Stage {
	FIND_MECHANIC,
	LIGHT_CAMPFIRE,
	EAT_MEAL,
	READY_TO_SLEEP
}

var is_found_pak_budi: bool = false
var _stage: int = Stage.FIND_MECHANIC

var _dizzy_layer: CanvasLayer
var _dizzy_rect: ColorRect
var _is_dizzy: bool = false
var _dizzy_time: float = 0.0


func enter_day() -> void:
	is_found_pak_budi = false
	_stage = Stage.FIND_MECHANIC

	InteractableProp.set_van_repaired(props, false)
	InteractableProp.set_campfire_burning(props, false)
	InteractableProp.set_prop_active(props, "workshop_sign", true)

	# Tukang bengkel sedang berada di depan kabin di Bukit Kabin pada awal Day 2
	if props.has("npc_pak_budi"):
		props["npc_pak_budi"].position = POS_BUDI_CABIN
		props["npc_pak_budi"].prompt_text = "[E] Sapa Bapak di Depan Kabin"

	_build_dizzy_overlay()
	GameManager.set_day_phase("PAGI", "08:15", "Hari ke-2 • Tiba di Desa")
	apply_lighting("PAGI")
	_start_sequence()


func _exit_tree() -> void:
	if is_instance_valid(_dizzy_layer):
		_dizzy_layer.queue_free()
	if is_instance_valid(cam):
		cam.rotation.z = 0.0


func tick(delta: float) -> void:
	if _is_dizzy and is_instance_valid(cam):
		_dizzy_time += delta
		cam.rotation.z = sin(_dizzy_time * 1.8) * 0.018
		if is_instance_valid(_dizzy_rect):
			_dizzy_rect.color.a = 0.24 + sin(_dizzy_time * 2.4) * 0.06
	elif is_instance_valid(cam) and not is_zero_approx(cam.rotation.z):
		cam.rotation.z = lerpf(cam.rotation.z, 0.0, 4.0 * delta)


func can_sleep() -> Dictionary:
	if not is_found_pak_budi:
		return {"allowed": false, "reason": "Kabin masih terkunci dan van di selatan mogok. Cari tukang bengkel dulu."}
	match _stage:
		Stage.LIGHT_CAMPFIRE:
			return {"allowed": false, "reason": "Udara mulai dingin. Nyalakan api unggun di depan kabin dulu."}
		Stage.EAT_MEAL:
			return {"allowed": false, "reason": "Perut masih keroncongan seharian. Cari makan dulu sebelum tidur."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, _prop_node: Node) -> bool:
	match prop_id:
		"van":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Raka", [
					"Kap mesinnya masih berasap tipis... Harus segera cari tukang bengkel di desa ini."
				], Callable())
			else:
				GameManager.show_dialogue("Raka", [
					"Van sudah dicek Pak Budi. Tinggal tunggu sparepart 5 hari sambil liburan di desa."
				], Callable())
			return true

		"workshop_sign":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Papan Bengkel Kosong", [
					"\"Bengkel tutup sebentar, sedang ada urusan keluar. Tanya warga saja kalau perlu.\""
				], Callable())
			else:
				GameManager.show_dialogue("Papan Bengkel Pak Budi", [
					"Bengkel Desa — Pak Budi. Papan tutupnya sudah dilepas."
				], Callable())
			return true

		# ------------------------------------------------------------------
		# DIALOG KHUSUS SELURUH NPC DI DAY 2 (Bergantung pada is_found_pak_budi)
		# ------------------------------------------------------------------
		"npc_pak_rt":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Pak RT", [
					"Selamat datang di desa, Mas! Loh, van di ujung jalan selatan itu punya Mas?",
					"Oalah, tukang bengkel satu-satunya di desa ini lagi keluar sejak pagi. Coba tanya Bu Sari di warung atau warga arah utara."
				], Callable())
			else:
				GameManager.show_dialogue("Pak RT", [
					"Syukurlah sudah ketemu Pak Budi dan dibantu menginap di kabin bukit. Anggap saja rumah sendiri selama di desa, Mas!"
				], Callable())
			return true

		"npc_bu_sari":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Bu Sari", [
					"Tukang bengkel ya, Mas? Oalah, orangnya lagi keluar bawa terpal ke arah utara.",
					"Coba susuri jalan lewat jembatan sungai ke arah bukit, tadi bilangnya mau mampir ke kabin atas."
				], Callable())
			else:
				GameManager.show_dialogue("Bu Sari", [
					"Sudah ketemu Pak Budi ya? Nah, kabin di atas bukit itu memang titipan saya. Kalau lapar setelah jalan jauh, mampir saja makan di meja warung atau meja kabin."
				], Callable())
			return true

		"npc_nenek_ratna":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Nenek Ratna", [
					"Mencari tukang bengkel, Nak? Tadi dia lewat depan sini sambil bawa kotak kunci ke arah jembatan utara.",
					"Jalannya santai saja, tidak usah terburu-buru."
				], Callable())
			else:
				GameManager.show_dialogue("Nenek Ratna", [
					"Pak Budi memang ringan tangan membantu tamu desa, Nak. Jangan lupa nyalakan perapian kabin dan makan hangat malam ini."
				], Callable())
			return true

		"npc_kids":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Bima & Rani", [
					"Bengkel ya, Kak? Oalah, tukang bengkelnya lagi keluar! Tadi jalan kaki lewat jembatan ke arah hutan sana!"
				], Callable())
			else:
				GameManager.show_dialogue("Bima & Rani", [
					"Wah Kak Raka menginap di kabin bukit atas saran Pak Budi ya! Besok main lagi ke alun-alun ya, Kak!"
				], Callable())
			return true

		"npc_mbah_darmo":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Mbah Darmo", [
					"Kalau cari tukang bengkel, bengkelnya memang di barat daya, Le. Tapi orangnya lagi keluar ke arah perbukitan utara.",
					"Seberangi saja jembatan sungai di tengah desa."
				], Callable())
			else:
				GameManager.show_dialogue("Mbah Darmo", [
					"Nah begitu, Le. Kalau mobil mogok dan disuruh menunggu oleh Pak Budi, tandanya memang disuruh istirahat menikmati udara desa dulu."
				], Callable())
			return true

		"npc_farmer_slamet":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Pak Slamet", [
					"Oalah, mobil Mas yang berasap di selatan tadi? Tukang bengkelnya lagi keluar mengecek kabin di atas bukit.",
					"Coba Mas jalan ke utara lewat jembatan."
				], Callable())
			else:
				GameManager.show_dialogue("Pak Slamet", [
					"Sudah beres urusan van-nya sama Pak Budi? Jangan lupa isi perut dulu sebelum istirahat malam di kabin ya, Mas Raka!"
				], Callable())
			return true

		"npc_kang_dimas":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Kang Dimas", [
					"Nyari tukang bengkel, Mas? Baru saja lewat jembatan ini naik ke jalur kiri menuju Bukit Kabin!"
				], Callable())
			else:
				GameManager.show_dialogue("Kang Dimas", [
					"Di atas bukit kabin itu sinyalnya tipis, Mas. Pas buat menenangkan pikiran selama menunggu sparepart dari Pak Budi."
				], Callable())
			return true

		"npc_dito":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Dito", [
					"Halo Mas! Kalau cari tukang bengkel, pas banget orangnya lagi berdiri di depan kabin sini tuh."
				], Callable())
			else:
				GameManager.show_dialogue("Dito", [
					"Selamat datang di Bukit Kabin, Mas Raka! Kata Pak Budi Mas bakal menginap di sini. Nyalakan api unggun di depan, terus makan malam di meja kabin ya."
				], Callable())
			return true

		"npc_kang_asep":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Kang Asep", [
					"Waduh kejauhan sampai danau, Kang! Tukang bengkelnya tadi berhenti di Bukit Kabin, turun sedikit ke arah barat daya dari sini."
				], Callable())
			else:
				GameManager.show_dialogue("Kang Asep", [
					"Oh, menginap 5 hari di kabin atas saran Pak Budi? Besok-besok mampir mancing di dermaga ini ya, Kang!"
				], Callable())
			return true

		# ------------------------------------------------------------------
		# INTERAKSI UTAMA PROGRES DAY 2
		# ------------------------------------------------------------------
		"npc_pak_budi":
			if not is_found_pak_budi:
				_meet_budi_and_teleport_to_van()
			else:
				GameManager.show_dialogue("Pak Budi", [
					"Pakai saja kabin titipan Bu Sari di atas bukit itu ya Mas. Nyalakan api unggunnya biar hangat."
				], Callable())
			return true

		"campfire":
			if not is_found_pak_budi:
				GameManager.show_dialogue("Perapian Kabin", [
					"Tungku kayu di depan kabin. Temui dulu bapak yang berdiri di depan kabin sebelum memakainya."
				], Callable())
			elif _stage == Stage.LIGHT_CAMPFIRE:
				_run_tutorial_campfire()
			else:
				GameManager.show_dialogue("Api Unggun", [
					"Api unggun menyala hangat di depan kabin."
				], Callable())
			return true

		"warung_meal", "cabin_meal":
			var place_name := "Meja Warung Bu Sari" if prop_id == "warung_meal" else "Meja Makan Kabin"
			if _stage == Stage.EAT_MEAL:
				_stage = Stage.READY_TO_SLEEP
				AudioManager.play_sfx("pickup", -4.0, 0.05)
				GameManager.change_energy(35)
				GameManager.change_stress(-6)
				_refresh_todo()
				GameManager.show_dialogue("Raka", [
					"Akhirnya makan hangat di " + place_name + "... badan rasanya jauh lebih segar. (Stres -6)",
					"Sekarang waktunya istirahat di dalam kabin untuk menyambut Hari ke-3."
				], Callable())
				return true
			elif _stage == Stage.READY_TO_SLEEP:
				GameManager.show_dialogue("Raka", [
					"Perut sudah kenyang. Pintu kabin sudah siap untuk tidur."
				], Callable())
				return true
			return false

	return false


# ------------------------------------------------------------------------------
# SEQUENCE & TRANSISI DAY 2
# ------------------------------------------------------------------------------
func _start_sequence() -> void:
	player.global_position = POS_FRONT_VAN
	cam.global_position = Vector3(POS_FRONT_VAN.x, 5.4, POS_FRONT_VAN.z + 11.2)

	await _play_three_slide_cutscene()

	_set_dizzy(true)
	GameManager.set_zone_display("Selatan • Jalan & Sawah", "4G")
	_refresh_todo()

	GameManager.show_dialogue("Raka", [
		"Serius?! Baru juga sampai desa... Bengkel, bengkel... mana ada bengkel di tengah sawah gini."
	], func():
		GameManager.trigger_boss_popup(2, 10.0, Callable())
	)


func _play_three_slide_cutscene() -> void:
	GameManager.is_ui_locked = true
	var slides := [
		{"color": Color(0.24, 0.48, 0.68), "text": "(1/3) Akhirnya cuti 7 hari! Raka menyetir van sewaan keluar dari hiruk-pikuk kota."},
		{"color": Color(0.32, 0.58, 0.34), "text": "(2/3) Hamparan sawah hijau dan angin desa yang sejuk menyambut di sepanjang jalan..."},
		{"color": Color(0.38, 0.32, 0.30), "text": "(3/3) BREBET... SSSSS! Kap mesin mengepulkan asap putih dan van mogok di pinggir jalan desa!"}
	]

	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	var caption := Label.new()
	caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -125
	caption.offset_bottom = -45
	caption.offset_left = 80
	caption.offset_right = -80
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 20)
	bg.add_child(caption)

	for slide in slides:
		bg.color = slide["color"]
		caption.text = slide["text"]
		await get_tree().process_frame
		while true:
			await get_tree().process_frame
			if Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				await get_tree().create_timer(0.22).timeout
				break

	layer.queue_free()
	GameManager.is_ui_locked = false


func _meet_budi_and_teleport_to_van() -> void:
	is_found_pak_budi = true

	GameManager.show_dialogue("Bapak Tukang Bengkel", [
		"Oh, Mas yang van-nya mogok di jalan selatan ya? Saya Budi, tukang bengkel desa ini. Ayo kita tengok bareng ke depan van."
	], func():
		GameManager.is_ui_locked = true
		var fade := CanvasLayer.new()
		fade.layer = 44
		add_child(fade)
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.color = Color(0, 0, 0, 0)
		fade.add_child(rect)

		var tw := create_tween()
		tw.tween_property(rect, "color:a", 1.0, 0.45)
		tw.tween_callback(func():
			player.global_position = POS_FRONT_VAN
			if props.has("npc_pak_budi"):
				props["npc_pak_budi"].position = POS_BUDI_FRONT_VAN
				props["npc_pak_budi"].prompt_text = "[E] Bicara ke Pak Budi"
			cam.global_position = Vector3(POS_FRONT_VAN.x, 5.4, POS_FRONT_VAN.z + 11.2)
		)
		tw.tween_interval(0.25)
		tw.tween_property(rect, "color:a", 0.0, 0.45)
		tw.tween_callback(func():
			fade.queue_free()
			_play_van_dialogue()
		)
	)


func _play_van_dialogue() -> void:
	GameManager.show_dialogue("Pak Budi", [
		"Bisa sih Mas ini dibenerin. Cuma sparepart-nya harus nunggu kiriman dari kota, ya sekitar 5 hari."
	], func():
		GameManager.show_dialogue("Raka", [
			"HA?! 5 HARI?! Haduh, gagal deh liburan. Hufft..."
		], func():
			GameManager.show_dialogue("Pak Budi", [
				"Kalau mau liburan, kenapa gak di sini aja Mas? Kebetulan ada kabin kosong titipan Bu Sari di atas bukit utara, Mas boleh pakai."
			], func():
				_set_dizzy(false)
				_stage = Stage.LIGHT_CAMPFIRE
				GameManager.set_day_phase("SORE", "16:30", "Hari ke-2 • Senja Tenang")
				apply_lighting("SORE")

				GameManager.show_dialogue("Raka", [
					"Ya sudah, Pak. Daripada nginep di pinggir jalan. Terima kasih banyak."
				], func():
					GameManager.show_dialogue("Pak Budi", [
						"Sama-sama, Mas. Saya balik ke bengkel dulu ya. Kabinnya tinggal jalan lurus lewat jembatan sungai lalu naik ke bukit kiri."
					], func():
						# Pak Budi kembali ke bengkel, sementara Raka bebas eksplorasi jalan kaki ke kabin
						if props.has("npc_pak_budi"):
							props["npc_pak_budi"].position = POS_BUDI_WORKSHOP
						_refresh_todo()
					)
				)
			)
		)
	)


func _run_tutorial_campfire() -> void:
	# [MINIGAME HOOK] Nanti diganti: MinigameManager.start("campfire_tutorial")
	_stage = Stage.EAT_MEAL
	InteractableProp.set_campfire_burning(props, true)
	AudioManager.play_sfx("pickup", -3.0, 0.04)
	GameManager.change_stress(-5)
	_refresh_todo()

	GameManager.show_dialogue("Jurnal Raka", [
		"\"Api kecil di depan kabin menyala. Sinyal cuma 1 bar, dan kepala terasa jauh lebih ringan.\"",
		"\"Sekarang tinggal cari makan malam hangat sebelum istirahat.\""
	], Callable())


func _build_dizzy_overlay() -> void:
	_dizzy_layer = CanvasLayer.new()
	_dizzy_layer.layer = 15
	_dizzy_layer.visible = false
	add_child(_dizzy_layer)

	_dizzy_rect = ColorRect.new()
	_dizzy_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dizzy_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dizzy_rect.color = Color(0.55, 0.45, 0.25, 0.0)
	_dizzy_layer.add_child(_dizzy_rect)


func _set_dizzy(active: bool) -> void:
	_is_dizzy = active
	if not is_instance_valid(_dizzy_layer):
		return
	if active:
		_dizzy_layer.visible = true
	else:
		var tw := create_tween()
		tw.tween_property(_dizzy_rect, "color:a", 0.0, 0.8)
		tw.tween_callback(func():
			if is_instance_valid(_dizzy_layer):
				_dizzy_layer.visible = false
		)


func _refresh_todo() -> void:
	match _stage:
		Stage.FIND_MECHANIC:
			GameManager.set_todo("Cari tukang bengkel")
		Stage.LIGHT_CAMPFIRE:
			GameManager.set_todo("Pergi ke Bukit Kabin & nyalakan api unggun di depan kabin")
		Stage.EAT_MEAL:
			GameManager.set_todo("Cari makan hangat di Meja Kabin atau Warung Bu Sari")
		Stage.READY_TO_SLEEP:
			GameManager.set_todo("Masuk ke Kabin untuk tidur -> Hari 3")
