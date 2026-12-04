class_name VillageDialogues
extends RefCounted
## Kumpulan dialog warga yang berbobot, reflektif, dan kontekstual terhadap tema "Back to Basic"
## (perbandingan ritme hidup kota vs desa, makna istirahat, batas kerja, & koneksi antarmanusia).

static var _talk_counts: Dictionary = {}


static func show_villager_dialogue(prop_id: String, day: int, phase: String, stress: int, world: Node = null) -> bool:
	var got_first_chat_bonus := false
	if prop_id.begins_with("npc_"):
		got_first_chat_bonus = GameManager.reward_villager_chat(prop_id)
		if got_first_chat_bonus:
			AudioManager.play_sfx("pickup", -4.0, 0.04)

	var bonus_suffix := " (Stres -2, Semangat +6)" if got_first_chat_bonus else ""

	if day >= 7 and _show_day7_farewell(prop_id, stress, bonus_suffix):
		return true

	var key := "%s_%d" % [prop_id, day]
	var count: int = int(_talk_counts.get(key, 0))
	_talk_counts[key] = count + 1

	match prop_id:
		"npc_pak_budi":
			var lines_budi: Array[String] = []
			if count % 2 == 0:
				lines_budi = [
					"Di bengkel ini saya sering lihat mesin jebol gara-gara pemiliknya mikir kendaraan nggak butuh berhenti.",
					"Lucunya, manusia juga sering memperlakukan kepalanya lebih kejam daripada mesin van, Mas Raka.",
					"Berhenti sejenak itu bukan tanda kalah sama keadaan — justru itu cara memastikan kamu masih punya tenaga buat pulang dengan utuh."
				]
			else:
				lines_budi = [
					"Tahu kenapa orang kota gampang cemas pas sesuatu melambat? Karena kalian terbiasa mengukur harga diri dari seberapa cepat semuanya selesai.",
					"Di desa, kalau baut karatan, kita rendam dulu semalaman. Nggak semua masalah selesai kalau dipaksa malam ini juga."
				]
			_speak_with_reply("Pak Budi", lines_budi, "Raka", _raka_reply_for("npc_pak_budi", stress), bonus_suffix)
			return true

		"npc_bu_sari":
			var lines_sari: Array[String] = []
			if count % 2 == 0:
				lines_sari = [
					"Saya perhatikan tamu-tamu dari kota sering makan sambil matanya menempel ke ponsel. Perutnya kenyang, tapi pikirannya tetap lapar.",
					"Di warung ini, nasi liwet panas paling enak disantap waktu kamu benar-benar sadar lagi mengunyah, bukan sambil baca pesan kerjaan.",
					"Meja makan di warung maupun di kabin selalu terbuka, Mas. Anggap saja tempat menaruh beban sebelum malam turun."
				]
			else:
				lines_sari = [
					"Mas Raka pernah sadar nggak, kapan terakhir kali makan tanpa merasa bersalah karena meninggalkan laptop lima menit?",
					"Rezeki nggak akan lari cuma gara-gara kamu duduk menikmati teh hangat lima belas menit, Mas."
				]
			_speak_with_reply("Bu Sari", lines_sari, "Raka", _raka_reply_for("npc_bu_sari", stress), bonus_suffix)
			return true

		"npc_pak_rt":
			var lines_rt: Array[String] = []
			if count % 2 == 0:
				lines_rt = [
					"Orang sering tanya kenapa desa ini tetap tenang meski jauh dari pusat keramaian dan sinyal kencang.",
					"Rahasianya sederhana, Mas: di sini, kalau tetangga lagi susah, yang datang duluan itu orangnya — bukan notifikasi grup chat.",
					"Kehadiran fisik tanpa gangguan layar itu barang mahal sekarang. Nikmatilah selama Mas Raka di sini." + bonus_suffix
				]
			else:
				lines_rt = [
					"Kadang yang bikin seseorang kelelahan di kota bukan banyaknya kerjaan, tapi perasaan harus selalu siap sedia 24 jam buat semua orang.",
					"Desa ini nggak menuntutmu jadi serba cepat, Mas Raka. Cukup jadi tetangga yang saling menyapa." + bonus_suffix
				]
			GameManager.show_dialogue("Pak RT", lines_rt, Callable())
			return true

		"npc_nenek_ratna":
			var lines_ratna: Array[String] = []
			if phase != "MALAM":
				lines_ratna = [
					"Anak-anak muda zaman sekarang seperti takut sekali pada keheningan, Nak Raka.",
					"Begitu suasana sepi lima detik saja, tangannya langsung refleks mencari layar bercahaya untuk mengisi kepala dengan suara orang lain.",
					"Padahal, justru saat dunia di luar diam, suara hatimu sendiri yang selama ini ketimbun bising baru berani bicara pelan."
				]
			else:
				lines_ratna = [
					"Lihat lampu-lampu jalan bukit di malam hari ini, Nak. Cahayanya nggak menyilaukan seperti neon kota, tapi cukup menuntun langkah pulang.",
					"Malam diciptakan supaya manusia berhenti mengejar hari kemarin dan berdamai sebelum esok datang."
				]
			_speak_with_reply("Nenek Ratna", lines_ratna, "Raka", _raka_reply_for("npc_nenek_ratna", stress), bonus_suffix)
			return true

		"npc_kids":
			GameManager.show_dialogue("Bima & Rani", [
				"Kak Raka! Tadi kami lomba menebak bentuk awan di atas sawah — katanya awan sore itu mirip naga tidur!",
				"Waktu main nggak pakai HP itu rasanya hari jalan lebih panjang ya, Kak? Kok orang dewasa sering kelihatan buru-buru terus sih?",
				"Jangan lupa main ke alun-alun lagi sebelum pulang ke kota ya, Kak Raka!" + bonus_suffix
			], Callable())
			return true

		"npc_mbah_darmo":
			var lines_darmo: Array[String] = []
			if count % 2 == 0:
				lines_darmo = [
					"Benih padi yang baru ditanam pagi ini nggak bakal bisa dipanen sore nanti, biarpun diteriaki rapat darurat sama mandor paling galak sedunia.",
					"Alam punya hukum tumbuhnya sendiri, Le. Pohon pinus tumbuh pelan, tapi akarnya kuat menahan badai.",
					"Kamu bekerja keras boleh, tapi jangan lupa kasih waktu buat jiwamu ikut bertumbuh, bukan cuma target kantormu."
				]
			else:
				lines_darmo = [
					"Kalau pagi-pagi kabut masih turun di pematang sawah, saya nggak langsung cangkul tanah. Saya duduk dulu mendengar burung bangun.",
					"Orang kota sering mengira diam itu nggak produktif. Padahal tanpa jeda, sawah pun bakal kehabisan hara."
				]
			_speak_with_reply("Mbah Darmo", lines_darmo, "Raka", _raka_reply_for("npc_mbah_darmo", stress), bonus_suffix)
			return true

		"npc_farmer_slamet":
			GameManager.show_dialogue("Pak Slamet", [
				"Kata Mbah Darmo, beda orang bekerja sampai cukup dengan bekerja tanpa ujung itu cuma satu: tahu kapan harus pulang.",
				"Di sawah, begitu matahari condong ke barat, cangkul ditaruh. Besok pasti masih ada hari lagi.",
				"Semoga selama di kabin, Mas Raka ketemu lagi rasanya punya batas jam kerja yang sehat ya!" + bonus_suffix
			], Callable())
			return true

		"npc_kang_dimas":
			var lines_dimas: Array[String] = [
				"Jembatan kecil ini sering saya anggap batas dua dunia, Mas.",
				"Di arah desa sana sinyal 4G penuh — semua urusan kota gampang masuk. Naik ke bukit dan hutan sini mulai turun ke 2 bar, 1 bar, sampai No Service.",
				"Anehnya, makin sedikit bar sinyal di layar HP, makin jelas obrolan saya sama keluarga di rumah."
			]
			_speak_with_reply("Kang Dimas", lines_dimas, "Raka", "Benar juga, Kang... di kota sinyal penuh, tapi rasanya malah paling sulit terhubung dengan diri sendiri.", bonus_suffix)
			return true

		"npc_dito":
			var is_ap: bool = world != null and world.get("airplane_active") == true
			if is_ap:
				GameManager.show_dialogue("Dito", [
					"Wih, Mode Pesawatnya sudah nyala! Gimana rasanya, Mas? Sunyi tapi justru bikin napas lega kan?",
					"Cuti 'Back to Basic' itu intinya bukan membuang teknologi selamanya, tapi mengembalikan siapa tuannya: kita yang pegang HP, bukan HP yang menjajah hidup kita." + bonus_suffix
				], Callable())
			else:
				var lines_dito: Array[String] = [
					"Mas Raka tahu nggak hal tersulit bagi orang kota pas pertama kali menginap di Bukit Kabin?",
					"Bukan soal nggak ada AC atau sinyal lemah — tapi rasa bersalah waktu nggak ngapa-ngapain.",
					"Padahal di desa ini, duduk di depan perapian, mancing di danau, dan nulis jurnal malam hari sudah cukup bikin hidup terasa lengkap."
				]
				_speak_with_reply("Dito", lines_dito, "Raka", _raka_reply_for("npc_dito", stress), bonus_suffix)
			return true

		"npc_kang_asep":
			var lines_asep: Array[String] = [
				"Banyak tamu datang ke Danau Ranu Asri sambil mengeluh bosan menunggu umpan dimakan ikan.",
				"Padahal memancing itu latihan paling jujur buat ngilangin kebiasaan pengen serba instan, Kang.",
				"Di sini sinyalnya nol besar. Yang ada cuma riak air, angin gunung, dan pikiranmu sendiri yang pelan-pelan jernih. (Maks 2x mancing/hari)"
			]
			_speak_with_reply("Kang Asep", lines_asep, "Raka", "Iya, Kang... di pinggir danau ini baru kerasa tenangnya menunggu tanpa dikejar timer rapat.", bonus_suffix)
			return true

		"npc_bang_jaka":
			GameManager.show_dialogue("Bang Jaka", [
				"Dulu di pabrik kota, saya kira kalau kerja sampai lupa waktu dan pulang malam terus, hidup keluarga pasti bakal aman.",
				"Begitu di-PHK mendadak, baru sadar saya cuma dianggap angka absensi. Hampir saja keputusasaan bikin saya merusak hidup orang lain di sini.",
				"Pak Budi dan warga desa menerima saya apa adanya sebagai manusia. Itu hal yang nggak pernah saya dapat selama lima tahun di kota." + bonus_suffix
			], Callable())
			return true

	return false


static func _speak_with_reply(speaker: String, lines: Array[String], reply_who: String, reply_txt: String, bonus_suffix: String = "") -> void:
	if reply_txt.is_empty():
		var out_lines := lines.duplicate()
		if not out_lines.is_empty() and bonus_suffix != "":
			out_lines[out_lines.size() - 1] += bonus_suffix
		GameManager.show_dialogue(speaker, out_lines, Callable())
		return
	GameManager.show_dialogue(speaker, lines, func():
		GameManager.show_dialogue(reply_who, [reply_txt + bonus_suffix], Callable())
	)


static func _raka_reply_for(prop_id: String, stress: int) -> String:
	match prop_id:
		"npc_pak_budi":
			return "Olah... benar juga, Pak. Selama ini saya bangga dianggap tahan banting, padahal sebenarnya cuma kehabisan oli." if stress >= 40 else "Terima kasih pengingatnya, Pak Budi. Kepala saya memang baru terasa ringan beberapa hari terakhir ini."
		"npc_bu_sari":
			return "Bener banget, Bu Sari... di kantor makan siang pun sering sambil balas chat revisi. Rasanya baru kali ini makan beneran terasa nikmat."
		"npc_nenek_ratna":
			return "Saya baru sadar... ternyata selama ini saya isi sepi dengan kerjaan terus karena takut mendengar betapa lelahnya diri sendiri."
		"npc_mbah_darmo":
			return "Nasihatnya ngena sekali, Mbah. Tidak semua hal di hidup harus dipaksa selesai secepat target harian."
		"npc_dito":
			return "Kena banget itu, Dit... kemarin pas HP tenang sedikit saja, kepalaku malah otomatis mikir jangan-jangan ada yang kelewat."
	return ""


static func _show_day7_farewell(prop_id: String, stress: int, bonus_suffix: String = "") -> bool:
	var calm := stress < 25
	var mid := stress <= 60
	match prop_id:
		"npc_dito":
			var msg := "Wajah Mas Raka kelihatan beda banget dibanding hari pertama turun dari van! Jauh lebih cerah dan santai!" if calm else ("Hari ketujuh sudah tiba ya, Mas. Walau beban kota belum 100% hilang, setidaknya sekarang Mas tahu jalan pulangnya." if mid else "Mas Raka kelihatan masih tegang ya... jangan lupa pegang pelajaran tenang dari bukit ini pas balik ke kantor nanti!")
			GameManager.show_dialogue("Dito", [
				msg,
				"Van sudah siap di depan Bengkel Pak Budi di jalan masuk desa. Jangan lupa sapa warga yang lain sebelum tancap gas!" + bonus_suffix
			], Callable())
			return true
		"npc_pak_budi":
			GameManager.show_dialogue("Pak Budi", [
				"Mesin van sudah saya setel rapi, olinya baru, remnya pakem, siap melaju pulang ke kota.",
				"Ingat pesan saya, Mas Raka: kalau nanti hidup terasa panas lagi, berhentilah menepi sebelum mesinnya jebol. Pintu bengkel ini selalu terbuka!" + bonus_suffix
			], Callable())
			return true
		"npc_bu_sari":
			GameManager.show_dialogue("Bu Sari", [
				"Sudah waktunya pulang ya, Mas Raka... rasanya kabin atas bukit bakal sepi lagi nih!",
				"Saya bungkusin rempeyek sama teh kering buat teman nyetir. Jangan lupa makan teratur di kota nanti ya, Mas!" + bonus_suffix
			], Callable())
			return true
		"npc_pak_rt":
			GameManager.show_dialogue("Pak RT", [
				"Atas nama seluruh warga desa, terima kasih banyak, Mas Raka! Dari bantu Bima, ronda malam, sampai mendamaikan Bang Jaka.",
				"Kalau penat kota datang lagi, ingat saja jalan ke desa ini. Di sini Mas selalu punya rumah kedua." + bonus_suffix
			], Callable())
			return true
		"npc_nenek_ratna":
			GameManager.show_dialogue("Nenek Ratna", [
				"Pulanglah dengan hati yang lapang, Nak. Jangan biarkan layar kecil di sakumu mencuri seluruh harimu lagi.",
				"Hati-hati di jalan, semoga kelak kembali membawa kabar bahagia." + bonus_suffix
			], Callable())
			return true
		"npc_bang_jaka":
			GameManager.show_dialogue("Bang Jaka", [
				"Selamat jalan, Mas Raka! Berkat ketenangan Mas waktu itu, saya bisa mulai hidup baru yang jujur di bengkel Pak Budi.",
				"Mas bukan cuma memperbaiki masalah desa ini — Mas ikut menyelamatkan hidup saya juga." + bonus_suffix
			], Callable())
			return true
		"npc_kang_asep":
			GameManager.show_dialogue("Kang Asep", [
				"Hati-hati di jalan pulang, Kang Raka! Jangan lupa kesabaran danau ini pas nanti menghadapi macet dan rapat kantor ya!" + bonus_suffix
			], Callable())
			return true
		"npc_mbah_darmo":
			GameManager.show_dialogue("Mbah Darmo", [
				"Ingat musimnya padi, Le: ada saat menanam, ada saat menyiangi, ada saat diam menunggu. Selamat jalan kembali ke kota!" + bonus_suffix
			], Callable())
			return true
		"npc_kids":
			GameManager.show_dialogue("Bima & Rani", [
				"Dadah Kak Raka!! Kapan-kapan liburan lagi ke sini ya, nanti kita main layang-layang yang lebih tinggi lagi!" + bonus_suffix
			], Callable())
			return true
	return false
