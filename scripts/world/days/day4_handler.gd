class_name Day4Handler
extends DayHandler

var _ronda_started: bool = false
var _asked_budi: bool = false
var _asked_sari: bool = false
var _clues_found: int = 0
var _jaka_confronted: bool = false
var _whack_ui: ThiefWhackMinigame


func enter_day() -> void:
	_ronda_started = false
	_asked_budi = false
	_asked_sari = false
	_clues_found = 0
	_jaka_confronted = false
	world.crate_recovered = false

	GameManager.set_day_phase("PAGI", "07:45", "Hari ke-4 • Pagi Gaduh")
	apply_lighting("PAGI")
	GameManager.set_todo("Berita Kemalingan! Temui Pak Budi & Bu Sari di Alun-Alun")


func can_sleep() -> Dictionary:
	if not world.crate_recovered:
		return {"allowed": false, "reason": "Warga sedang heboh kemalingan! Ikuti Ronda Malam bersama Pak RT dan amankan Peti Desa dulu."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_pak_budi":
			if _ronda_started:
				GameManager.show_dialogue("Pak Budi", [
					"Ronda Malam sudah dimulai, Mas! Ikuti jejak berlumpur ke Gubuk Hutan Utara (-38, -46)!"
				], Callable())
				return true
			_asked_budi = true
			GameManager.show_dialogue("Pak Budi", [
				"Pagi ini kepala saya ikut pusing, Mas Raka... kotak perkakas andalan bengkel dan karung beras Bu Sari hilang semalam.",
				"Anehnya, yang hilang cuma barang kebutuhan dasar dan perkakas kerja — televisi atau uang kas warung malah nggak disentuh.",
				"Kata Nenek Ratna, ada bayangan berjaket gelap melintas menyeberangi jembatan ke arah utara sebelum subuh."
			], func():
				_check_investigation_ready()
			)
			return true

		"npc_bu_sari":
			if _ronda_started:
				GameManager.show_dialogue("Bu Sari", [
					"Hati-hati menyusuri hutan malam ini ya, Mas Raka! Pelakunya kelihatannya sembunyi di gubuk barat laut (-38, -46)."
				], Callable())
				return true
			_asked_sari = true
			GameManager.show_dialogue("Bu Sari", [
				"Beras warung memang hilang dua karung pagi tadi, Mas. Untung masih ada sisa buat masak warga dan tamu.",
				"Saya nggak langsung marah sih... rasanya aneh aja di desa serukun ini sampai ada yang nekat mencuri beras. Pasti dia lagi terdesak banget.",
				"Pak RT mengajak Ronda Malam pukul 21:00 nanti di Pos Ronda untuk menyusuri jejaknya bareng-bareng."
			], func():
				_check_investigation_ready()
			)
			return true

		"npc_pak_rt":
			if not _ronda_started:
				if not (_asked_budi and _asked_sari):
					GameManager.show_dialogue("Pak RT", [
						"Pagi ini desa kecurian perkakas Pak Budi & beras warung Bu Sari!",
						"Tolong tanyai Pak Budi dan Bu Sari dulu, nanti sore kita mulai Ronda Malam dari Pos Ronda ini."
					], Callable())
				else:
					GameManager.show_dialogue("Pak RT", [
						"Baik, keterangan Pak Budi dan Bu Sari sudah jelas: pelakunya lari ke arah jembatan utara!",
						"Matahari mulai turun. Ayo nyalakan lentera — saatnya RONDA MALAM menyusuri jejak berlumpur!"
					], func():
						_start_night_ronda()
					)
			elif not world.crate_recovered:
				GameManager.show_dialogue("Pak RT", [
					"Ikuti jejak sepatu berlumpur menuju Gubuk Tua di ujung Hutan Barat Laut (-38, -46)!",
					"Bang Jaka atau si pencuri pasti masih bersembunyi di depan gubuk sana. Hati-hati!"
				], Callable())
			else:
				GameManager.show_dialogue("Pak RT", [
					"Syukurlah peti desa aman dan tidak ada yang terluka! Istirahatlah dulu di Kabin, besok pagi kita selesaikan baik-baik."
				], Callable())
			return true

		"npc_bang_jaka":
			if not _jaka_confronted:
				GameManager.show_dialogue("Raka", [
					"Hei!! Siapa di depan gubuk tua itu?! Berhenti!",
					"Waduh, dia kabur sembunyi ke balik semak-semak gelap! Ayo tangkap sebelum lolos!"
				], func():
					_start_thief_whack_minigame()
				)
			else:
				GameManager.show_dialogue("Bang Jaka", [
					"Peti barangnya ada di sebelah sini, Mas. Besok pagi saya siap ikut menghadap Pak RT..."
				], Callable())
			return true

		"stolen_crate":
			if not _jaka_confronted:
				GameManager.show_dialogue("Raka", [
					"Ada seseorang di depan gubuk sana... sebaiknya bicara dulu dengannya sebelum mengambil peti!"
				], Callable())
			else:
				prop_node.mark_collected()
				world.crate_recovered = true
				AudioManager.play_sfx("pickup", -3.0, 0.04)
				GameManager.add_item("Peti Perkakas & Beras Desa")
				GameManager.change_stress(-3)
				GameManager.log_activity("Mengamankan Peti Perkakas & Beras Desa")
				GameManager.set_todo("Konflik selesai! Masuk Kabin (-26, -7.8) untuk menulis jurnal & tidur -> Hari 5")
				GameManager.show_dialogue("Raka", [
					"Peti berisi perkakas Pak Budi & beras Bu Sari aman! Sekarang kembali ke Kabin untuk menulis jurnal dan istirahat."
				], Callable())
			return true

		_:
			if prop_id.begins_with("clue_"):
				prop_node.mark_collected()
				_clues_found += 1
				AudioManager.play_sfx("interact", -3.0, 0.05)
				GameManager.show_dialogue("Raka", [
					"Jejak sepatu berlumpur ke-%d ditemukan! Arahnya terus masuk ke Gubuk Tua di ujung Barat Laut (-38, -46)." % _clues_found
				], func():
					GameManager.set_todo("Ronda Malam: Temui sosok di Gubuk Hutan Utara (-38, -46) (Jejak %d/3)" % _clues_found)
				)
				return true

	return false


func _check_investigation_ready() -> void:
	if _ronda_started:
		return
	if _asked_budi and _asked_sari:
		GameManager.set_day_phase("SORE", "17:10", "Hari ke-4 • Sore Siaga")
		apply_lighting("SORE")
		GameManager.set_todo("Lapor ke Pak RT di Pos Ronda (-5, 33) untuk mulai RONDA MALAM")


func _start_night_ronda() -> void:
	_ronda_started = true
	GameManager.set_day_phase("MALAM", "21:15", "Hari ke-4 • Ronda Malam")
	apply_lighting("MALAM")
	InteractableProp.set_group_active(props, ["clue_1", "clue_2", "clue_3"], true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-36.5, 0.0, -44.2)
		props["npc_bang_jaka"].prompt_text = "[E] Temui Sosok di Gubuk"
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	InteractableProp.set_prop_active(props, "stolen_crate", true)
	GameManager.set_todo("RONDA MALAM: Ikuti jejak berlumpur ke Gubuk Hutan Utara (-38, -46)!")


func _start_thief_whack_minigame() -> void:
	if not is_instance_valid(_whack_ui):
		_whack_ui = ThiefWhackMinigame.new()
		add_child(_whack_ui)
	_whack_ui.start_minigame(44, 85.0, func():
		_jaka_confronted = true
		GameManager.change_stress(-3)
		GameManager.log_activity("Menangkap penyusup di Gubuk Hutan & menenangkan Bang Jaka")
		GameManager.show_dialogue("Bang Jaka", [
			"Aduh!! Ampun, Mas! Jangan dipukul lagi!! Saya menyerah!!",
			"Saya... saya baru kena PHK sepihak dari pabrik kota bulan lalu. Ibu lagi sakit keras dan butuh biaya berobat...",
			"Saya belum menjual perkakas Pak Budi maupun beras Bu Sari... semuanya masih utuh di peti samping gubuk ini. Saya cuma putus asa."
		], func():
			GameManager.show_dialogue("Raka", [
				"Dengar, Bang Jaka... saya juga baru lari dari kota karena hampir hancur ditekan tuntutan hidup yang nggak ada habisnya.",
				"Keputusasaan memang bikin kepala gelap, tapi di desa ini orang tidak membiarkan tetangganya jatuh sendirian.",
				"Besok pagi kita kembalikan peti ini baik-baik. Saya bantu bicara ke Pak RT dan Pak Budi supaya Abang bisa mulai kerja jujur di bengkel!"
			], func():
				InteractableProp.set_prompt(props, "npc_bang_jaka", "[E] Tenangkan Bang Jaka")
				GameManager.set_todo("Ambil Peti Barang Desa di sebelah gubuk (-39.5, -44.5) lalu masuk Kabin")
			)
		)
	)
