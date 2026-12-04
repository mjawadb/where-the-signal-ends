class_name Day4Handler
extends DayHandler

var _talked_darmo: bool = false
var _canal_checked: bool = false
var _watch_started: bool = false
var _thief_caught: bool = false
var _whack_ui: ThiefWhackMinigame


func enter_day() -> void:
	_talked_darmo = false
	_canal_checked = false
	_watch_started = false
	_thief_caught = false
	world.crate_recovered = false

	InteractableProp.set_prop_active(props, "clue_1", false)
	InteractableProp.set_prop_active(props, "npc_bang_jaka", false)

	GameManager.set_day_phase("PAGI", "07:45", "Hari ke-4 • Pagi di Sawah")
	apply_lighting("PAGI")
	GameManager.set_todo("Temui Mbah Darmo di area sawah (ujung kanan desa, lewat Warung Bu Sari)")

	if not world.is_inside_cabin():
		await get_tree().create_timer(0.85).timeout
		if GameManager.current_day == 4 and not _talked_darmo:
			play_morning_orientation()


func play_morning_orientation() -> void:
	if GameManager.current_day != 4 or _talked_darmo:
		return
	GameManager.show_dialogue("Pak RT", [
		"Pagi, Mas Raka! Wah, pagi ini desa agak ramai. Tadi subuh ada kabar karung padi hilang dicuri lagi, ditambah parit sawah Mbah Darmo mampet!",
		"Kalau Mas Raka sempat, tolong temui Mbah Darmo di persawahan ujung kanan desa (lewat Warung Bu Sari) ya!"
	], func():
		GameManager.show_dialogue("Raka", [
			"Siap, Pak RT! Suara Mbah Darmo juga sudah kedengaran dari arah kanan desa. Aku segera turun ke persawahan."
		], Callable())
	)


func can_sleep() -> Dictionary:
	if not _talked_darmo:
		return {"allowed": false, "reason": "Temui Mbah Darmo di sawah ujung kanan desa dulu pagi ini."}
	if not _canal_checked:
		return {"allowed": false, "reason": "Bersihkan tumpukan ranting di parit sawah sebelah Mbah Darmo dulu."}
	if not _thief_caught:
		return {"allowed": false, "reason": "Bantu Mbah Darmo berjaga menangkap pencuri padi malam ini."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_mbah_darmo":
			if not _talked_darmo:
				_talked_darmo = true
				InteractableProp.set_prop_active(props, "clue_1", true)
				InteractableProp.set_prompt(props, "clue_1", "[E] Bersihkan Tumpukan Ranting Parit")
				GameManager.set_todo("Bersihkan tumpukan ranting di parit sawah (persis di sebelah kanan Mbah Darmo)")
				GameManager.show_dialogue("Mbah Darmo", [
					"Eh, Le Raka! Kebetulan lewat sini. Parit air ke sawah Mbah mampet ketutup tumpukan ranting dan lumpur — itu tuh, persis di pematang sebelah kanan Mbah berdiri ini.",
					"Mana beberapa malam terakhir karung padi di dekat bengkel Pak Budi juga sering hilang dicuri orang... Tolong bantu bersihkan tumpukan ranting di parit sebelah Mbah dulu ya, Le."
				], Callable())
			elif not _canal_checked:
				GameManager.show_dialogue("Mbah Darmo", [
					"Itu Le, tumpukan ranting yang menyala kuning di pematang persis sebelah kanan Mbah. Tinggal disingkirkan biar airnya mengalir lagi."
				], Callable())
			elif not _watch_started:
				_start_rice_field_watch()
			elif not _thief_caught:
				GameManager.show_dialogue("Mbah Darmo", [
					"Sst... bayangannya mengendap di area sawah & bengkel di ujung kiri desa (dekat jalan masuk van)! Ayo ke sana sebelum dia kabur!"
				], Callable())
			else:
				GameManager.show_dialogue("Mbah Darmo", [
					"Ingat pesan Mbah tadi ya, Le: berjalan pelan itu bukan berarti malas, tapi memastikan langkahmu tidak menginjak dirimu sendiri."
				], Callable())
			return true

		"clue_1":
			if _talked_darmo and not _canal_checked:
				_canal_checked = true
				prop_node.mark_collected()
				AudioManager.play_sfx("interact", -3.0, 0.05)
				GameManager.change_energy(-5)
				GameManager.set_todo("Bicara lagi ke Mbah Darmo di sebelahnya bahwa parit sudah bersih")
				GameManager.show_dialogue("Raka", [
					"Tumpukan ranting dan lumpur yang menyumbat parit sudah beres! Air irigasi langsung mengalir deras ke petak sawah.",
					"Sekarang kabari Mbah Darmo di sebelah."
				], Callable())
				return true
			return false

		"npc_bang_jaka":
			if _watch_started and not _thief_caught:
				GameManager.show_dialogue("Raka", [
					"Hei!! Berhenti di situ! Mau bawa ke mana karung padi Mbah Darmo?!",
					"Dia sembunyi di balik semak sawah! Ayo tangkap!"
				], func():
					_start_thief_whack_minigame()
				)
			else:
				GameManager.show_dialogue("Bang Jaka", [
					"Maafkan saya, Mbah Darmo... Mas Raka... besok pagi saya siap ikut kerja membantu di sawah dan bengkel."
				], Callable())
			return true

		"warung_meal", "cabin_meal":
			if not world.can_eat_now():
				return false
			AudioManager.play_sfx("pickup", -4.0, 0.05)
			GameManager.change_energy(35)
			GameManager.change_stress(-2)
			world.mark_meal_eaten(GameManager.day_phase)
			GameManager.show_dialogue("Raka", [
				"Makan siang hangat di desa rasanya nikmat sekali... (Stres -2, Semangat +35)"
			], Callable())
			return true

	return false


func _start_rice_field_watch() -> void:
	_watch_started = true
	GameManager.set_day_phase("MALAM", "20:30", "Hari ke-4 • Jaga Sawah")
	apply_lighting("MALAM")
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.5, 0.0, 48.0)
		props["npc_bang_jaka"].prompt_text = "[E] Sergap Sosok di Sawah"
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	GameManager.set_todo("Tangkap pencuri padi di dekat Bengkel Pak Budi & parkiran van (ujung kiri desa)")

	GameManager.show_dialogue("Mbah Darmo", [
		"Matur nuwun, Le! Air sawah sudah lancar lagi.",
		"Hari sudah gelap, barusan Mbah lihat bayangan mengendap membawa karung ke arah Bengkel Pak Budi dan parkiran van di sisi kiri desa. Ayo kita kejar ke sana!"
	], Callable())


func _start_thief_whack_minigame() -> void:
	if not is_instance_valid(_whack_ui):
		_whack_ui = ThiefWhackMinigame.new()
		add_child(_whack_ui)
	_whack_ui.start_minigame(44, 85.0, func():
		_thief_caught = true
		world.crate_recovered = true
		GameManager.change_stress(-15)
		GameManager.log_activity("Menangkap maling padi & mendengar wejangan Mbah Darmo")
		GameManager.set_todo("Kembali naik ke Kabin untuk beristirahat -> Hari ke-5")

		GameManager.show_dialogue("Bang Jaka", [
			"Aduh!! Ampun, Mas! Ampun, Mbah! Saya menyerah!!",
			"Saya baru kena PHK dari kota dan kehabisan ongkos berobat ibu... Padinya masih utuh di karung ini, belum saya jual."
		], func():
			GameManager.show_dialogue("Mbah Darmo", [
				"Sudah, sudah, Le... kalau butuh makan dan kerjaan, besok pagi bantu Mbah mencangkul di sawah daripada mengambil diam-diam.",
				"Dan kamu juga, Le Raka — orang kota sering tergesa-gesa sampai lupa bernapas. Ingat: hidup pelan itu bukan malas, tapi tahu kapan harus berhenti sejenak. (Stres -15)"
			], Callable())
		)
	)
