class_name Day3Handler
extends DayHandler

const POS_DITO_CABIN := Vector3(-23.0, 0.0, -5.8)
const POS_DITO_NEAR_BIMO := Vector3(7.4, 0.0, 38.0)
const SECRET_TEA_BUSH_ID := "tea_2"

enum Stage {
	INTRO_DITO,
	FIND_KITE,
	RETURN_KITE,
	FIND_SECRET_TEA,
	BREW_AT_WARUNG,
	DONE
}

var _stage: int = Stage.INTRO_DITO
var _checked_bushes: Dictionary = {}
var _petted_oyen: bool = false
var _breath_ui: BreathingMinigame


func enter_day() -> void:
	_stage = Stage.INTRO_DITO
	_checked_bushes.clear()
	_petted_oyen = false

	InteractableProp.set_group_active(props, ["tea_1", "tea_2", "tea_3"], true)
	InteractableProp.set_prop_active(props, "quest_kite", true)

	if props.has("npc_dito"):
		props["npc_dito"].position = POS_DITO_CABIN
		props["npc_dito"].prompt_text = "[E] Bicara ke Dito"

	GameManager.set_day_phase("PAGI", "07:30", "Hari ke-3 • Pagi Damai")
	apply_lighting("PAGI")
	GameManager.set_todo("Bicara dengan Dito di depan kabin")

	if not world.is_inside_cabin():
		await get_tree().create_timer(0.85).timeout
		if GameManager.current_day == 3 and _stage == Stage.INTRO_DITO:
			play_morning_orientation()


func play_morning_orientation() -> void:
	if GameManager.current_day == 3 and _stage == Stage.INTRO_DITO:
		_start_dito_cabin_dialogue()


func can_sleep() -> Dictionary:
	match _stage:
		Stage.INTRO_DITO, Stage.FIND_KITE:
			return {"allowed": false, "reason": "Bantu ambilkan layang-layang Bimo di tepi sungai sebelah kanan jembatan dulu."}
		Stage.RETURN_KITE:
			return {"allowed": false, "reason": "Kasihkan layang-layangnya ke Bimo di dekat sumur alun-alun desa."}
		Stage.FIND_SECRET_TEA:
			return {"allowed": false, "reason": "Cari semak daun teh rahasia di hutan pinus di belakang kabin dulu."}
		Stage.BREW_AT_WARUNG:
			return {"allowed": false, "reason": "Bawa daun teh rahasia ke Warung Bu Sari di dekat alun-alun untuk diseduh."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_dito":
			match _stage:
				Stage.INTRO_DITO:
					_start_dito_cabin_dialogue()
				Stage.FIND_KITE:
					GameManager.show_dialogue("Dito", [
						"Dari kabin ini tinggal turun lewat jalan setapak, seberangi jembatan kayu, lalu belok kanan di tepi sungai dekat pagar kayu — layang-layang Bimo nyangkut di situ!"
					], Callable())
				Stage.RETURN_KITE:
					GameManager.show_dialogue("Dito", [
						"Nah itu ketemu! Langsung kasihkan ke Bimo yang berdiri di sebelahku ini, Mas!"
					], Callable())
				Stage.FIND_SECRET_TEA:
					GameManager.show_dialogue("Dito", [
						"Naik lagi ke bukit kabin lalu masuk ke jalan setapak hutan pinus di belakang kabin. Di antara pohon pinus besar, ada beberapa semak rimba — periksa satu per satu sampai ketemu daun teh wanginya!"
					], Callable())
				Stage.BREW_AT_WARUNG:
					GameManager.show_dialogue("Dito", [
						"Daun tehnya sudah di tangan! Turun ke Warung Bu Sari yang atapnya ramai di dekat sumur alun-alun ya, Mas."
					], Callable())
				Stage.DONE:
					GameManager.show_dialogue("Dito", [
						"Teh rahasia racikanmu bareng Bu Sari enak banget kan, Mas? Kalau sudah puas keliling desa, kabin selalu siap buat istirahat."
					], Callable())
			return true

		"quest_kite":
			if _stage == Stage.FIND_KITE:
				_stage = Stage.RETURN_KITE
				prop_node.mark_collected()
				GameManager.add_item("Layang-Layang Bimo")
				AudioManager.play_sfx("pickup", -3.5, 0.05)
				InteractableProp.set_prompt(props, "npc_kids", "[E] Kembalikan Layang-Layang Bimo")
				GameManager.set_todo("Kembalikan layang-layang ke Bimo di dekat sumur alun-alun")
				GameManager.show_dialogue("Raka", [
					"Dapat! Untung benangnya belum putus.",
					"Sekarang tinggal jalan sedikit masuk ke alun-alun desa dekat sumur, Bimo dan Dito sudah menunggu di sana."
				], Callable())
				return true
			return false

		"npc_kids":
			if _stage == Stage.RETURN_KITE:
				_return_kite_and_reveal_secret_tea()
			elif _stage == Stage.FIND_KITE:
				GameManager.show_dialogue("Bimo & Rani", [
					"Kak Raka! Layang-layang Bimo nyangkut di tepi sungai sebelah kanan jembatan kayu! Tolong ambilkan ya, Kak!"
				], Callable())
			else:
				GameManager.show_dialogue("Bima & Rani", [
					"Makasih banyak sudah ambilkan layang-layang Bimo, Kak Raka! Kapan-kapan kita main bareng lagi ya!"
				], Callable())
			return true

		"npc_bu_sari", "warung_meal":
			if _stage == Stage.BREW_AT_WARUNG:
				_start_tea_brewing_at_warung()
				return true
			if prop_id == "warung_meal":
				if not world.can_eat_now():
					return false
				AudioManager.play_sfx("pickup", -4.0, 0.05)
				GameManager.change_energy(30)
				GameManager.change_stress(-2)
				world.mark_meal_eaten(GameManager.day_phase)
				GameManager.show_dialogue("Raka", [
					"Makan masakan hangat di Warung Bu Sari bikin tenaga penuh lagi. (Stres -2, Semangat +30)"
				], Callable())
				return true
			return false

		"cabin_meal":
			if not world.can_eat_now():
				return false
			AudioManager.play_sfx("pickup", -4.0, 0.05)
			GameManager.change_energy(25)
			GameManager.change_stress(-1)
			world.mark_meal_eaten(GameManager.day_phase)
			GameManager.show_dialogue("Raka", [
				"Camilan di meja kabin lumayan mengganjal perut. (Stres -1, Semangat +25)"
			], Callable())
			return true

		"npc_oyen":
			if not _petted_oyen:
				_petted_oyen = true
				GameManager.change_stress(-3)
				AudioManager.play_sfx("voice_cat", -3.0, 0.04)
				GameManager.show_dialogue("Oyen", [
					"Mrrrrow~ (Oyen langsung berguling manja dan mendengkur pelan di kakimu. Stres -3)"
				], Callable())
			else:
				AudioManager.play_sfx("voice_cat", -4.0, 0.05)
				GameManager.show_dialogue("Oyen", [
					"Meong! (Oyen mengibaskan ekornya dengan santai.)"
				], Callable())
			return true

		_:
			if prop_id.begins_with("tea_"):
				_inspect_bush(prop_id, prop_node)
				return true

	return false


func _start_dito_cabin_dialogue() -> void:
	GameManager.show_dialogue("Dito", [
		"Pagi, Mas Raka! Gimana tidur pertamanya di kabin? Nyenyak banget kelihatannya.",
		"Oh iya, minta tolong sebentar ya: layang-layang Bimo nyangkut di tepi sungai tepat setelah jembatan kayu kalau belok ke kanan. Tanganku kurang tinggi buat meraihnya.",
		"Saya duluan ke dekat sumur alun-alun desa buat nemenin Bimo biar nggak nangis ya, Mas!"
	], func():
		_stage = Stage.FIND_KITE
		if props.has("npc_dito"):
			props["npc_dito"].position = POS_DITO_NEAR_BIMO
		GameManager.set_todo("Ambil layang-layang Bimo di tepi sungai (seberang jembatan belok kanan)")
	)


func _return_kite_and_reveal_secret_tea() -> void:
	_stage = Stage.FIND_SECRET_TEA
	GameManager.remove_items_matching("Layang-Layang Bimo")
	GameManager.change_stress(-3)
	GameManager.change_energy(8)
	AudioManager.play_sfx("pickup", -3.0, 0.04)
	InteractableProp.set_prompt(props, "npc_kids", "[E] Sapa Bimo & Rani")
	GameManager.set_day_phase("SIANG", "10:30", "Hari ke-3 • Menjelajah Hutan")
	apply_lighting("SIANG")
	GameManager.set_todo("Periksa semak rimba di hutan pinus di belakang kabin untuk mencari teh rahasia")

	GameManager.show_dialogue("Bimo & Rani", [
		"HOREEE!! Layang-layang Bimo kembali!! Makasih banyak, Kak Raka!!"
	], func():
		GameManager.show_dialogue("Dito", [
			"Makasih banyak sudah bantu Bimo, Mas Raka! Sebagai gantinya, saya kasih tahu satu rahasia desa:",
			"Coba balik naik ke arah kabin lalu terus masuk ke hutan pinus lebat di belakangnya. Di sana ada beberapa semak rimba — salah satunya menyimpan daun teh liar langka yang wanginya bikin kepala langsung enteng!",
			"Kalau sudah ketemu daun tehnya, bawa turun ke Warung Bu Sari di dekat alun-alun ini buat diseduh!"
		], Callable())
	)


func _inspect_bush(bush_id: String, prop_node: Node) -> void:
	if _stage < Stage.FIND_SECRET_TEA:
		GameManager.show_dialogue("Semak Rimba", [
			"Semak belukar liar di tepi jalur hutan pinus. Belum ada alasan untuk mengobrak-abriknya sekarang."
		], Callable())
		return

	if _stage > Stage.FIND_SECRET_TEA:
		GameManager.show_dialogue("Semak Rimba", [
			"Semak rimba hutan. Daun teh rahasianya sudah kamu simpan di tas."
		], Callable())
		return

	if bush_id == SECRET_TEA_BUSH_ID:
		_stage = Stage.BREW_AT_WARUNG
		prop_node.mark_collected()
		GameManager.add_item("Daun Teh Rahasia Hutan")
		AudioManager.play_sfx("pickup", -3.0, 0.05)
		GameManager.set_todo("Bawa Daun Teh Rahasia ke Warung Bu Sari di dekat alun-alun")
		GameManager.show_dialogue("Raka", [
			"Ketemu!! Di balik semak lebat di tengah hutan pinus ini tumbuh pucuk daun teh dengan wangi yang segar banget!",
			"Sekarang turun ke Warung Bu Sari di dekat sumur alun-alun untuk menyeduhnya."
		], Callable())
	else:
		if not _checked_bushes.has(bush_id):
			_checked_bushes[bush_id] = true
			AudioManager.play_sfx("interact", -4.0, 0.06)
		GameManager.show_dialogue("Semak Rimba", [
			"Cuma semak belukar biasa, tidak ada pucuk tehnya. Coba periksa semak rimba lain di sela pohon pinus!"
		], Callable())


func _start_tea_brewing_at_warung() -> void:
	GameManager.show_dialogue("Bu Sari", [
		"Wah, ini daun teh gunung langka yang diceritakan Dito! Sini duduk di bangku warung, Ibu bantu seduh.",
		"Sambil menunggu sarinya turun, tarik napas pelan-pelan hirup uap hangatnya... jangan buru-buru kayak dikejar tenggat kantor."
	], func():
		if not is_instance_valid(_breath_ui):
			_breath_ui = BreathingMinigame.new()
			add_child(_breath_ui)

		_breath_ui.start_breathing(func():
			GameManager.apply_relax_relief(3)
			GameManager.change_energy(15)
			GameManager.total_breath_sessions += 1
			GameManager.log_activity("Latihan napas tenang & teh hangat di Warung Bu Sari")
			_finish_tea_brewing()
		)
	)


func _finish_tea_brewing() -> void:
	_stage = Stage.DONE
	GameManager.remove_items_matching("Daun Teh Rahasia Hutan")
	AudioManager.play_sfx("pickup", -2.5, 0.04)
	GameManager.change_stress(-12)
	GameManager.set_day_phase("SORE", "16:30", "Hari ke-3 • Senja Hangat")
	apply_lighting("SORE")
	GameManager.set_todo("Kembali ke Kabin di bukit untuk beristirahat -> Hari ke-4")

	GameManager.show_dialogue("Raka", [
		"Hangat dan wangi banget, Bu... baru kali ini rasanya ada yang benar-benar peduli tanpa menuntut apa-apa. (Stres -15, Semangat +15)",
		"Hari sudah sore. Kalau sudah puas jalan-jalan, aku bisa balik naik ke kabin untuk tidur."
	], Callable())
