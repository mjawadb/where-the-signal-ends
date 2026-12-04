class_name Day5Handler
extends DayHandler

var _returned_crate: bool = false
var _fished_today: bool = false


func enter_day() -> void:
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"

	GameManager.set_day_phase("PAGI", "08:00", "Hari ke-5 • Rekonsiliasi")
	apply_lighting("PAGI")
	GameManager.set_todo("Kembalikan Peti Barang Desa ke Pak RT / Pak Budi")

	if not world.is_inside_cabin():
		await get_tree().create_timer(0.85).timeout
		if GameManager.current_day == 5 and not _returned_crate:
			play_morning_orientation()


func play_morning_orientation() -> void:
	if GameManager.current_day != 5 or _returned_crate:
		return
	GameManager.show_dialogue("Raka", [
		"Selamat pagi Hari ke-5... suasana bukit pagi ini terasa lebih ringan.",
		"Saatnya turun ke Alun-Alun Desa menemui Pak RT dan Pak Budi untuk membereskan urusan kemarin, lalu menikmati puncak hutan & danau!"
	], Callable())


func can_sleep() -> Dictionary:
	if not _returned_crate:
		return {"allowed": false, "reason": "Kembalikan Peti Barang Desa ke Pak RT / Pak Budi di Alun-Alun sebelum beristirahat!"}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, _prop_node: Node) -> bool:
	match prop_id:
		"npc_pak_budi", "npc_pak_rt":
			if world.crate_recovered and not _returned_crate:
				_complete_return()
				return true
			return false

		"npc_bang_jaka":
			GameManager.show_dialogue("Bang Jaka", [
				"Terima kasih sekali, Mas Raka. Pak Budi menerima saya bekerja membantu di bengkel desa.",
				"Rasanya jauh lebih bermakna menolong orang langsung daripada terus tertekan di kota."
			], Callable())
			return true

		"overlook":
			if not world.has_visited_overlook_today():
				world.mark_overlook_visited()
				AudioManager.play_sfx("pickup", -4.0, 0.04)
				var ov_rel := GameManager.apply_relax_relief(2)
				GameManager.change_energy(8)
				if GameManager.day_phase != "MALAM":
					GameManager.set_day_phase("SORE", "17:05", "Hari ke-5 • Senja Puncak")
					apply_lighting("SORE")
					GameManager.set_todo("Mancing Sore di Dermaga Danau Ranu Asri atau istirahat malam di Kabin")
				var first_lines := OverlookPOVController.get_phase_monologue("overlook", GameManager.day_phase, true, ov_rel)
				world.enter_overlook_pov("Raka", first_lines)
			else:
				var repeat_lines := OverlookPOVController.get_phase_monologue("overlook", GameManager.day_phase, false, 0)
				world.enter_overlook_pov("Raka", repeat_lines)
			return true

		"lake_dock":
			if GameManager.day_phase == "SORE" and not _fished_today:
				world.start_daily_fishing(func():
					_fished_today = true
					GameManager.set_day_phase("MALAM", "20:00", "Hari ke-5 • Malam Tenang")
					apply_lighting("MALAM")
					GameManager.set_todo("Makan malam lalu masuk Kabin untuk menulis jurnal & tidur!")
					GameManager.show_dialogue("Raka", [
						"Ikan besar berhasil didapat di cahaya senja! Hati terasa makin lega."
					], Callable())
				)
				return true
			return false

	return false


func _complete_return() -> void:
	_returned_crate = true
	world._boss_cooldown = 2.2
	GameManager.remove_items_matching("Peti Perkakas & Beras Desa")
	AudioManager.play_sfx("pickup", -2.5, 0.04)
	GameManager.change_stress(-3)
	GameManager.set_day_phase("SIANG", "12:30", "Hari ke-5 • Desa Damai")
	apply_lighting("SIANG")
	GameManager.set_todo("Nikmati Puncak Hutan Utara & Mancing Sore di Dermaga Danau")
	GameManager.show_dialogue("Pak RT & Pak Budi", [
		"Semua barang kembali utuh, dan yang paling berharga: kita nggak kehilangan rasa percaya satu sama lain.",
		"Bang Jaka sekarang resmi ikut membantu bengkel Pak Budi. Kadang orang salah langkah cuma butuh jembatan kedua, bukan hukuman yang mematikan.",
		"Terima kasih banyak, Mas Raka. Nikmatilah Puncak Hutan dan Danau hari ini, kamu sudah mengajar kami arti tenang di tengah badai!"
	], Callable())
