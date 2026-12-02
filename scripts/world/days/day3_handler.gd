class_name Day3Handler
extends DayHandler

var _stage: int = 0
var _tea_count: int = 0
var _mush_count: int = 0
var _kite_found: bool = false
var _kite_returned: bool = false
var _fished_today: bool = false


func enter_day() -> void:
	InteractableProp.set_group_active(props, ["tea_1", "tea_2", "tea_3"], true)
	InteractableProp.set_prop_active(props, "quest_kite", true)
	GameManager.set_day_phase("PAGI", "07:30", "Hari ke-3 • Pagi Damai")
	apply_lighting("PAGI")
	GameManager.set_todo("Sarapan di Meja Kabin / Warung, lalu bantu anak & petik 3 Daun Teh")


func can_sleep() -> Dictionary:
	if _mush_count < 3:
		if _stage < 3:
			return {"allowed": false, "reason": "Hari ke-3 masih panjang! Selesaikan dulu daun teh & mancing sore di Danau Ranu Asri."}
		return {"allowed": false, "reason": "Misi Malam mencari 3 Jamur Bercahaya di Hutan Utara belum selesai! (%d/3)" % _mush_count}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"warung_meal", "cabin_meal":
			if GameManager.day_phase == "PAGI" and _stage == 0:
				_stage = 1
				AudioManager.play_sfx("pickup", -4.0, 0.05)
				GameManager.change_energy(35)
				GameManager.change_stress(-6)
				GameManager.set_day_phase("SIANG", "11:30", "Hari ke-3 • Siang Sejuk")
				apply_lighting("SIANG")
				GameManager.set_todo("Ambil Layang-layang (-8.5, 22.0) & petik 3 Daun Teh di Hutan Utara")
				var place_name := "Meja Warung Bu Sari" if prop_id == "warung_meal" else "Meja Makan Kabin"
				GameManager.show_dialogue("Raka", [
					"Sarapan bubur hangat di " + place_name + " bikin badan segar! (Stres -6)",
					"Hari ini mau bantu cari Layang-layang Bima dekat sungai, lalu petik 3 Daun Teh di Hutan Utara."
				], Callable())
				return true
			return false

		"quest_kite":
			_kite_found = true
			prop_node.mark_collected()
			GameManager.add_item("Layang-Layang Bima")
			AudioManager.play_sfx("pickup", -3.5, 0.05)
			GameManager.show_dialogue("Raka", [
				"Ketemu! Layang-layang milik Bima tersangkut di pohon tepi sungai.",
				"Ayo kembalikan ke Bima & Rani di Alun-Alun Selatan!"
			], func():
				InteractableProp.set_prompt(props, "npc_kids", "[E] Kembalikan Layang-Layang Bima")
			)
			return true

		"npc_kids":
			if _kite_found and not _kite_returned:
				_kite_returned = true
				GameManager.remove_items_matching("Layang-Layang Bima")
				GameManager.change_stress(-6)
				AudioManager.play_sfx("pickup", -3.0, 0.04)
				InteractableProp.set_prompt(props, "npc_kids", "[E] Sapa Bima & Rani")
				GameManager.show_dialogue("Bima & Rani", [
					"HORE! Layang-layangku kembali!! Terima kasih banyak Kak Raka!",
					"Nanti sore kita main kejar-kejaran lagi di alun-alun ya!"
				], Callable())
			else:
				GameManager.show_dialogue("Bima & Rani", [
					"Kak Raka lagi liburan ya? Seru banget lari-larian di alun-alun tanpa main HP!",
					"Eh, kemarin layang-layang Bima putus jatuh dekat pohon tepi sungai sebelah barat jembatan (-8.5, 22.0)..."
				], Callable())
			return true

		"npc_dito", "campfire":
			if _tea_count >= 3 and _stage < 2:
				_brew_tea_and_start_evening()
				return true
			return false

		"lake_dock":
			if GameManager.day_phase == "SORE" and not _fished_today:
				world.timing_minigame.start_minigame(
					"MANCING SENJA DI DANAU RANU ASRI",
					"Tekan SPASI atau KLIK saat pelampung berada di zona hijau!",
					3,
					func():
						_fished_today = true
						_stage = 3
						AudioManager.play_sfx("pickup", -3.0, 0.04)
						GameManager.change_stress(-9)
						GameManager.add_item("Ikan Segar Danau")
						GameManager.set_day_phase("MALAM", "20:30", "Hari ke-3 • Malam Kunang-Kunang")
						apply_lighting("MALAM")
						InteractableProp.set_group_active(props, ["mush_1", "mush_2", "mush_3", "mush_4"], true)
						GameManager.set_todo("MISI MALAM: Kumpulkan 3 Jamur Bercahaya di Hutan Utara, lalu tidur di Kabin")
						GameManager.show_dialogue("Kang Asep", [
							"Tangkapan yang mantap, Kang! Lihat, matahari sudah tenggelam dan kunang-kunang mulai keluar!",
							"Mumpung malam tenang dan lenteramu menyala, coba kumpulkan 3 Jamur Bercahaya biru di Hutan Utara!"
						], Callable())
				)
				return true
			return false

		_:
			if prop_id.begins_with("tea_"):
				_collect_tea(prop_node)
				return true
			elif prop_id.begins_with("mush_"):
				_collect_mushroom(prop_node)
				return true

	return false


func _collect_tea(prop_node: Node) -> void:
	prop_node.mark_collected()
	_tea_count += 1
	AudioManager.play_sfx("pickup", -3.5, 0.06)
	if _tea_count >= 3:
		GameManager.add_item("Daun Teh Hutan (3/3)")
		GameManager.set_todo("Kembali ke Perapian / Dito di Kabin (-19, -8) untuk seduh Teh Sore!")
	else:
		GameManager.set_todo("Petik Daun Teh di Hutan Utara (%d/3)" % _tea_count)


func _brew_tea_and_start_evening() -> void:
	_stage = 2
	GameManager.remove_items_matching("Daun Teh Hutan (3/3)")
	GameManager.change_stress(-10)
	AudioManager.play_sfx("pickup", -3.0, 0.05)
	GameManager.set_day_phase("SORE", "16:45", "Hari ke-3 • Sore Senja")
	apply_lighting("SORE")
	GameManager.set_todo("Mancing Senja di Dermaga Danau Ranu Asri (+21.8, -32)")
	GameManager.show_dialogue("Dito", [
		"Harum teh gunung buatan sendiri! Stres langsung turun drastis (-10)!",
		"Langit mulai menguning oranye. Pas sekali kalau sekarang jalan ke Dermaga Danau Ranu Asri untuk mancing sore!"
	], Callable())


func _collect_mushroom(prop_node: Node) -> void:
	prop_node.mark_collected()
	_mush_count += 1
	AudioManager.play_sfx("pickup", -3.0, 0.06)
	GameManager.change_stress(-3)
	if _mush_count >= 3:
		InteractableProp.set_group_active(props, ["mush_1", "mush_2", "mush_3", "mush_4"], false)
		GameManager.add_item("Jamur Bercahaya (3/3)")
		GameManager.set_todo("Misi Malam selesai! Pulang makan & tidur di Kabin -> Hari ke-4")
		GameManager.show_dialogue("Raka", [
			"Ketiga jamur bercahaya malam berhasil didapat! Kunang-kunang ikut menemani jalan pulang.",
			"Sekarang tinggal tidur di Kabin menuju Hari ke-4!"
		], Callable())
	else:
		GameManager.set_todo("Misi Malam: Petik Jamur Bercahaya (%d/3)" % _mush_count)
