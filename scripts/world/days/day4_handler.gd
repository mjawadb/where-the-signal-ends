class_name Day4Handler
extends DayHandler

var _ronda_started: bool = false
var _asked_budi: bool = false
var _asked_sari: bool = false
var _clues_found: int = 0
var _jaka_confronted: bool = false


func enter_day() -> void:
	GameManager.set_day_phase("PAGI", "07:45", "Hari ke-4 • Pagi Gaduh")
	apply_lighting("PAGI")
	GameManager.set_todo("Berita Kemalingan! Temui Pak RT & Pak Budi di Alun-Alun")


func can_sleep() -> Dictionary:
	if not world.crate_recovered:
		return {"allowed": false, "reason": "Warga sedang heboh kemalingan! Ikuti Ronda Malam bersama Pak RT dan amankan Peti Desa dulu."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_pak_budi":
			_asked_budi = true
			GameManager.show_dialogue("Pak Budi", [
				"Kacau sekali, Mas Raka! Kotak perkakas bengkel saya dan karung beras Bu Sari hilang semalam!",
				"Kata nenek Ratna, ada bayangan berjaket gelap melintas menyeberangi jembatan ke arah utara sebelum subuh."
			], func():
				_check_investigation_ready()
			)
			return true

		"npc_bu_sari":
			_asked_sari = true
			GameManager.show_dialogue("Bu Sari", [
				"Stok beras warung hilang dua karung pagi tadi, untung masih ada sisa buat masak.",
				"Pak RT mengajak Ronda Malam nanti pukul 21:00 di Pos Ronda untuk menyusuri jejaknya ke utara."
			], func():
				_check_investigation_ready()
			)
			return true

		"npc_pak_rt":
			if GameManager.day_phase != "MALAM" and not _ronda_started:
				if not (_asked_budi and _asked_sari):
					GameManager.show_dialogue("Pak RT", [
						"Pagi ini desa kecurian perkakas Pak Budi & beras warung Bu Sari!",
						"Tolong tanyai Pak Budi dan Bu Sari dulu, nanti sore kita kumpul persiapan Ronda Malam di sini."
					], Callable())
				else:
					GameManager.show_dialogue("Pak RT", [
						"Baik, keterangan Pak Budi dan Bu Sari sudah jelas: pelakunya lari ke arah jembatan utara!",
						"Matahari mulai turun. Ayo nyalakan lentera — saatnya RONDA MALAM menyusuri jejak berlumpur!"
					], func():
						_start_night_ronda()
					)
			else:
				GameManager.show_dialogue("Pak RT", [
					"Ikuti 3 titik jejak sepatu berlumpur dari Pos Ronda -> Utara Jembatan -> Hutan Lebat (-38, -46)!",
					"Hati-hati ya Mas Raka!"
				], Callable())
			return true

		"npc_bang_jaka":
			if not _jaka_confronted:
				_jaka_confronted = true
				GameManager.change_stress(-5)
				GameManager.show_dialogue("Bang Jaka", [
					"Ja-jangan mendekat!! Aku... aku cuma butuh uang obat ibuku setelah di-PHK dari pabrik kota...",
					"Aku belum menjual perkakas Pak Budi maupun beras Bu Sari... semuanya masih utuh di peti samping gubuk ini."
				], func():
					GameManager.show_dialogue("Raka", [
						"Tenang, Bang Jaka. Saya juga baru merasakan betapa beratnya tekanan hidup dan kerjaan kota.",
						"Pak RT dan Pak Budi bukan mau menghukum — besok pagi kita kembalikan peti ini baik-baik dan cari kerjaan bengkel bareng!"
					], func():
						InteractableProp.set_prompt(props, "npc_bang_jaka", "[E] Tenangkan Bang Jaka")
						GameManager.set_todo("Ambil Peti Barang Desa di sebelah gubuk (-39.5, -44.5) lalu tidur di Kabin")
					)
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
				GameManager.change_stress(-6)
				GameManager.set_todo("Konflik selesai! Tidur di Kabin (-26, -7.8) menuju Hari ke-5")
				GameManager.show_dialogue("Raka", [
					"Peti berisi perkakas Pak Budi & beras Bu Sari aman! Sekarang kembali ke Kabin untuk tidur sebelum pagi."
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
					GameManager.set_todo("Ronda Malam: Terus telusuri jejak ke Gubuk Hutan (-38, -46) (%d/3)" % _clues_found)
				)
				return true

	return false


func _check_investigation_ready() -> void:
	if _asked_budi and _asked_sari:
		GameManager.set_day_phase("SORE", "17:10", "Hari ke-4 • Sore Siaga")
		apply_lighting("SORE")
		GameManager.set_todo("Lapor ke Pak RT di Pos Ronda (-5, 33) untuk mulai RONDA MALAM")


func _start_night_ronda() -> void:
	_ronda_started = true
	GameManager.set_day_phase("MALAM", "21:15", "Hari ke-4 • Ronda Malam")
	apply_lighting("MALAM")
	InteractableProp.set_group_active(props, ["clue_1", "clue_2", "clue_3"], true)
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	InteractableProp.set_prop_active(props, "stolen_crate", true)
	GameManager.set_todo("RONDA MALAM: Ikuti 3 jejak kaki ke Gubuk Hutan Utara (-38, -46)!")
