class_name Day7Handler
extends DayHandler

const REQUIRED_FAREWELLS: Array[String] = [
	"npc_bu_sari",
	"npc_pak_budi",
	"npc_dito",
	"npc_mbah_darmo",
	"npc_kang_asep"
]

var _farewelled: Dictionary = {}
var _petted_oyen: bool = false


func enter_day() -> void:
	_farewelled.clear()
	_petted_oyen = false

	InteractableProp.set_van_repaired(props, true)
	InteractableProp.set_prop_active(props, "workshop_sign", false)
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Pamitan ke Bang Jaka"

	GameManager.set_day_phase("PAGI", "09:00", "Hari ke-7 • Kepulangan")
	apply_lighting("PAGI")
	GameManager.set_todo("Pamitan ke 5 warga (0/%d), lalu naik Van di depan Bengkel Pak Budi" % REQUIRED_FAREWELLS.size())

	if not world.is_inside_cabin():
		await get_tree().create_timer(0.85).timeout
		if GameManager.current_day == 7 and _farewelled.is_empty():
			play_morning_orientation()


func play_morning_orientation() -> void:
	if GameManager.current_day == 7 and _farewelled.is_empty():
		GameManager.show_dialogue("Raka", [
			"Hari ketujuh... tas sudah beres dan van di depan Bengkel Pak Budi (pintu masuk desa) juga sudah selesai diperbaiki.",
			"Sebelum menyalakan mesin pulang ke kota, aku mau pamitan dulu ke Dito di depan kabin, Kang Asep di dermaga danau, lalu Bu Sari, Pak Budi, dan Mbah Darmo di desa."
		], Callable())


func can_sleep() -> Dictionary:
	return {"allowed": false, "reason": "Hari ke-7 waktunya pulang! Pamitan ke warga lalu jalan ke Van di depan Bengkel Pak Budi."}


func handle_interaction(prop_id: String, _prop_node: Node) -> bool:
	match prop_id:
		"npc_bu_sari":
			_mark_farewell(prop_id)
			GameManager.show_dialogue("Bu Sari", [
				"Hati-hati di jalan pulang ya, Mas Raka. Ini Ibu bawakan sedikit teh gunung kering buat diseduh kalau kerjaan di kantor mulai bikin pusing."
			], Callable())
			return true

		"npc_pak_budi":
			_mark_farewell(prop_id)
			GameManager.show_dialogue("Pak Budi", [
				"Mesin van sudah halus kembali, Mas. Kalau kepala mulai berasap kayak van kemarin, jangan ragu rem sejenak!"
			], Callable())
			return true

		"npc_dito":
			_mark_farewell(prop_id)
			GameManager.show_dialogue("Dito", [
				"Sampai jumpa lagi, Mas Raka! Pintu kabin bukit selalu terbuka kalau Mas butuh kabur sebentar dari sinyal kota!"
			], Callable())
			return true

		"npc_mbah_darmo":
			_mark_farewell(prop_id)
			GameManager.show_dialogue("Mbah Darmo", [
				"Sugeng tindak, Le Raka. Bawa pulang ketenangan sawah ini ke kotamu, jangan ditinggal semua di sini."
			], Callable())
			return true

		"npc_kang_asep":
			_mark_farewell(prop_id)
			GameManager.show_dialogue("Kang Asep", [
				"Hati-hati nyetirnya, Kang Raka! Kapan-kapan kita mancing bareng lagi di danau!"
			], Callable())
			return true

		"npc_bang_jaka":
			GameManager.show_dialogue("Bang Jaka", [
				"Terima kasih sudah memberi saya kesempatan kedua, Mas Raka. Semoga perjalanan pulang Mas lancar!"
			], Callable())
			return true

		"npc_oyen":
			if not _petted_oyen:
				_petted_oyen = true
				GameManager.change_stress(-3)
				AudioManager.play_sfx("voice_cat", -2.5, 0.04)
				GameManager.show_dialogue("Oyen", [
					"Mrrrrow~ ♥ (Oyen mengusapkan kepalanya ke tanganmu seolah mengucapkan selamat jalan. Stres -3)"
				], Callable())
			else:
				AudioManager.play_sfx("voice_cat", -4.0, 0.05)
				GameManager.show_dialogue("Oyen", [
					"Meong~ (Oyen duduk manis melepas kepergianmu.)"
				], Callable())
			return true

		"van":
			if _farewelled.size() < REQUIRED_FAREWELLS.size():
				var missing_names: PackedStringArray = []
				if not _farewelled.has("npc_dito"):
					missing_names.append("Dito (depan kabin)")
				if not _farewelled.has("npc_kang_asep"):
					missing_names.append("Kang Asep (dermaga danau)")
				if not _farewelled.has("npc_bu_sari"):
					missing_names.append("Bu Sari (warung desa)")
				if not _farewelled.has("npc_pak_budi"):
					missing_names.append("Pak Budi (bengkel)")
				if not _farewelled.has("npc_mbah_darmo"):
					missing_names.append("Mbah Darmo (sawah kanan desa)")
				GameManager.show_dialogue("Raka", [
					"Sebentar, masih ada warga yang belum kupamiti: " + ", ".join(missing_names) + "."
				], Callable())
				return true
			world.trigger_ending_sequence()
			return true

	return false


func _mark_farewell(npc_id: String) -> void:
	if not REQUIRED_FAREWELLS.has(npc_id):
		return
	_farewelled[npc_id] = true
	AudioManager.play_sfx("interact", -3.5, 0.04)
	if _farewelled.size() >= REQUIRED_FAREWELLS.size():
		GameManager.set_todo("Semua warga sudah dipamiti! Naik ke Van di depan Bengkel Pak Budi")
	else:
		GameManager.set_todo("Pamitan ke warga (%d/%d), lalu naik Van di depan Bengkel Pak Budi" % [_farewelled.size(), REQUIRED_FAREWELLS.size()])
