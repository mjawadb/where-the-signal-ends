class_name Day5Handler
extends DayHandler

var _talked_asep: bool = false
var _fished_today: bool = false
var _fed_oyen: bool = false


func enter_day() -> void:
	_talked_asep = false
	_fished_today = false
	_fed_oyen = false

	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"

	GameManager.set_day_phase("PAGI", "08:00", "Hari ke-5 • Danau Tenang")
	apply_lighting("PAGI")
	GameManager.set_todo("Pergi ke Dermaga Danau Ranu Asri (masuk hutan belakang kabin lalu belok kanan)")

	await get_tree().create_timer(0.85).timeout
	if GameManager.current_day == 5 and not _talked_asep:
		GameManager.show_dialogue("Raka", [
			"Hari ini pengen duduk diam jauh dari layar HP.",
			"Dari kabin ini tinggal jalan masuk ke hutan pinus lalu belok ke arah kanan menuju dermaga kayu Danau Ranu Asri — Kang Asep biasanya sudah nongkrong memancing di sana."
		], Callable())


func can_sleep() -> Dictionary:
	if not _talked_asep:
		return {"allowed": false, "reason": "Temui Kang Asep di Dermaga Danau Ranu Asri (hutan belakang kabin belok kanan) dulu."}
	if not _fished_today:
		return {"allowed": false, "reason": "Coba tangkap satu ikan di ujung dermaga danau bersama Kang Asep dulu."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, _prop_node: Node) -> bool:
	match prop_id:
		"npc_kang_asep":
			if not _talked_asep:
				_talked_asep = true
				GameManager.set_day_phase("SIANG", "11:00", "Hari ke-5 • Dermaga Danau")
				apply_lighting("SIANG")
				GameManager.set_todo("Berdiri di ujung dermaga kayu & tangkap 1 ikan")
				GameManager.show_dialogue("Kang Asep", [
					"Wah, akhirnya mampir ke dermaga juga, Kang Raka! Di tepi danau ini sinyal ponsel nggak bakal tembus.",
					"Memancing itu bukan soal buru-buru narik, tapi sabar nunggu momen. Maju saja ke ujung dermaga kayu di sebelahku lalu tekan [E] buat coba tangkap satu ikan!"
				], Callable())
			elif not _fished_today:
				GameManager.show_dialogue("Kang Asep", [
					"Berdiri saja di ujung papan dermaga kayu di sebelah ini dan tekan [E], Kang. Tarik pelan-pelan pas pelampungnya tenggelam!"
				], Callable())
			else:
				GameManager.show_dialogue("Kang Asep", [
					"Mantap pisan, Kang Raka! Baru pertama kali duduk diam lama tanpa melirik HP tapi kelihatan paling tenang."
				], Callable())
			return true

		"lake_dock":
			if not _talked_asep:
				GameManager.show_dialogue("Dermaga Danau", [
					"Joran pancing tersandar di ujung dermaga. Minta izin dan belajar caranya dulu ke Kang Asep yang berdiri di pangkal dermaga."
				], Callable())
				return true
			if not _fished_today:
				world.start_daily_fishing(func():
					_fished_today = true
					GameManager.add_item("Ikan Segar Danau")
					GameManager.change_stress(-20)
					GameManager.set_day_phase("SORE", "16:50", "Hari ke-5 • Senja Danau")
					apply_lighting("SORE")
					GameManager.set_todo("Kembali ke Kabin untuk beristirahat -> Hari ke-6")
					GameManager.show_dialogue("Kang Asep", [
						"Tangkapan yang bagus, Kang! Satu jam berlalu tanpa kamu sadar sama sekali. Kadang pikiran cuma butuh ruang kosong biar jernih lagi. (Stres -20)"
					], Callable())
				)
				return true
			return false

		"npc_oyen":
			if _fished_today and not _fed_oyen:
				_fed_oyen = true
				GameManager.remove_items_matching("Ikan Segar Danau")
				GameManager.change_stress(-4)
				AudioManager.play_sfx("voice_cat", -2.5, 0.04)
				GameManager.show_dialogue("Oyen", [
					"NYAM-NYAM!! Nyaaa~ (Oyen melahap ikan segar dari danau dengan mata berbinar! Stres -4)"
				], Callable())
				return true
			return false

		"overlook":
			if not world.has_visited_overlook_today():
				world.mark_overlook_visited()
				AudioManager.play_sfx("pickup", -4.0, 0.04)
				GameManager.change_stress(-3)
				GameManager.show_dialogue("Puncak Hutan", [
					"Angin sore berembus pelan di atas tebing kayu. Tidak ada notifikasi, hanya suara dedaunan. (Stres -3)"
				], Callable())
				return true
			return false

	return false
