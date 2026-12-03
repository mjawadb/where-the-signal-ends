class_name VillageDialogues
extends RefCounted
## Kumpulan dialog warga yang hangat, lebih panjang, dan reflektif terhadap tema "Back to Basic"
## (ritme hidup kota vs desa, makna jeda, batas kerja yang sehat, & koneksi antarmanusia).

static var _talk_counts: Dictionary = {}


static func show_villager_dialogue(prop_id: String, day: int, phase: String, stress: int, world: Node = null) -> bool:
	if prop_id.begins_with("npc_"):
		GameManager.reward_villager_chat(prop_id)
	if day >= 7 and _show_day7_farewell(prop_id, stress):
		return true

	var key := "%s_%d" % [prop_id, day]
	var count: int = int(_talk_counts.get(key, 0))
	_talk_counts[key] = count + 1

	match prop_id:
		"npc_pak_budi":
			if count % 2 == 0:
				_play_turns([
					{"who": "Pak Budi", "lines": [
						"Di bengkel ini, hampir setiap minggu saya bongkar mesin yang jebol bukan karena kualitasnya jelek, Mas Raka.",
						"Kebanyakan jebol karena pemiliknya mikir kendaraan itu harus selalu kuat melaju kencang tanpa pernah dikasih waktu dingin.",
						"Lucunya, manusia juga sering memperlakukan kepalanya lebih kejam daripada mesin van tua."
					]},
					{"who": "Raka", "lines": [
						_raka_reply_for("npc_pak_budi", stress),
						"Di kantor, kalau kita bilang capek, rasanya langsung takut dianggap kurang berdedikasi atau gampang digantikan."
					]},
					{"who": "Pak Budi", "lines": [
						"Nah itu penyakit paling berbahaya: mengira harga dirimu cuma diukur dari seberapa parah kamu mengorbankan badan sendiri.",
						"Ingat ya, Mas, menepi sebentar buat isi oli dan dinginkan radiator itu bukan tanda kalah. Justru itu satu-satunya cara supaya kamu bisa pulang dengan utuh."
					]}
				])
			else:
				_play_turns([
					{"who": "Pak Budi", "lines": [
						"Tahu nggak, Mas, kenapa orang kota gampang panik begitu sesuatu berjalan pelan?",
						"Karena di sana semua hal dikejar hitungan menit. Pesan harus dibalas detik itu juga, kiriman harus sampai hari itu juga.",
						"Di bengkel sini, kalau saya ketemu baut berkarat yang keras banget, nggak saya paksa pakai tenaga kasar. Bisa patah dratnya."
					]},
					{"who": "Raka", "lines": [
						"Terus biasanya Bapak apakan baut yang macet begitu?",
						"Kalau di tempat kerja saya, biasanya langsung disuruh lembur sampai bautnya menyerah..."
					]},
					{"who": "Pak Budi", "lines": [
						"Hahaha, saya tetesin oli pelan-pelan, lalu saya tinggal ngopi dulu sampai besok pagi. Begitu dipegang lagi, eh, langsung muter mulus!",
						"Nggak semua masalah hidup harus dipaksa selesai malam ini juga, Mas Raka. Kadang yang kurang bukan tenaga kita, cuma waktu jeda."
					]}
				])
			return true

		"npc_bu_sari":
			if count % 2 == 0:
				_play_turns([
					{"who": "Bu Sari", "lines": [
						"Saya sering perhatikan tamu-tamu dari kota yang mampir ke warung ini, Mas Raka.",
						"Tangan kanannya nyendok nasi liwet panas, tapi tangan kirinya pegang ponsel, matanya terus gulir layar sambil keningnya berkerut.",
						"Perutnya memang penuh, tapi begitu selesai makan, wajahnya tetap kelihatan letih. Pikirannya masih tertinggal di ruang rapat."
					]},
					{"who": "Raka", "lines": [
						"Aduh... Bu Sari kayak lagi nyindir kebiasaan makan siang saya di meja kantor setiap hari nih.",
						"Rasanya baru di desa ini saya benar-benar mencium aroma daun pisang dan sambal hangat tanpa sambil mengetik balasan chat."
					]},
					{"who": "Bu Sari", "lines": [
						"Makan itu bukan sekadar isi bensin biar kuat kerja lagi, Mas. Makan hangat itu cara paling sederhana buat bilang 'terima kasih' ke badan sendiri.",
						"Meja di warung ini dan meja di kabin bukit selalu terbuka buat Mas Raka. Duduklah, kunyah pelan-pelan, dan taruh dulu beban kepalamu."
					]}
				])
			else:
				_play_turns([
					{"who": "Bu Sari", "lines": [
						"Mas Raka pernah menghitung nggak, kapan terakhir kali duduk minum teh hangat lima belas menit tanpa merasa bersalah?",
						"Banyak anak muda sekarang malah cemas kalau lagi santai, seolah-olah kalau nggak sibuk hidupnya langsung tertinggal."
					]},
					{"who": "Raka", "lines": [
						"Jujur, Bu... hari pertama di kabin pun tangan saya masih refleks cari HP tiap lima menit. Rasanya aneh banget saat nggak ada yang menyuruh-nyuruh."
					]},
					{"who": "Bu Sari", "lines": [
						"Rezeki dan masa depan nggak akan lari cuma gara-gara kamu tarik napas lima belas menit, Mas.",
						"Justru kalau hatimu tenang dan perutmu hangat, langkahmu ke depan nanti bakal jauh lebih jernih."
					]}
				])
			return true

		"npc_pak_rt":
			if count % 2 == 0:
				_play_turns([
					{"who": "Pak RT", "lines": [
						"Banyak tamu dari kota heran kenapa suasana desa ini terasa adem banget, padahal rumah kami sederhana dan sinyalnya pun sering hilang-hilangan.",
						"Dulu saya juga sempat mikir kami ketinggalan zaman. Tapi makin ke sini saya sadar, justru kami menyimpan sesuatu yang makin langka di kota.",
						"Di sini, kalau ada tetangga yang sakit atau kesusahan, yang datang duluan ke depan pintu itu orangnya bawa termos teh, bukan cuma stiker sedih di grup chat."
					]},
					{"who": "Raka", "lines": [
						"Iya, Pak RT... di kota, ratusan pesan masuk setiap hari, tapi pas benar-benar capek rasanya tetap sendirian di kamar kos."
					]},
					{"who": "Pak RT", "lines": [
						"Kehadiran yang utuh tanpa diganggu notifikasi itu barang paling mahal di zaman sekarang, Mas Raka.",
						"Selama cuti di sini, nggak usah mikir harus jadi orang hebat dulu. Cukup jadi tetangga yang saling menyapa pagi-pagi."
					]}
				])
			else:
				_play_turns([
					{"who": "Pak RT", "lines": [
						"Menurut pengamatan saya nih, Mas, yang bikin orang kota cepat habis tenaganya sering kali bukan banyaknya pekerjaan itu sendiri.",
						"Melainkan rasa harus selalu siap sedia dua puluh empat jam buat siapa saja yang mengirim pesan.",
						"Padahal penjaga pos ronda saja punya jadwal gantian shift, masa pikiran manusia disuruh jaga malam terus tanpa pernah libur?"
					]},
					{"who": "Raka", "lines": [
						"Haha, bener banget, Pak RT! Pos ronda aja ada jadwal giliran, sementara notifikasi kantor nggak kenal jam tidur."
					]},
					{"who": "Pak RT", "lines": [
						"Nah itu dia! Pelan-pelan belajar bikin batas ya, Mas Raka. Orang yang berani menutup pintu saat waktunya istirahat itu bukan egois, dia cuma menjaga agar besok masih bisa membantu orang lain."
					]}
				])
			return true

		"npc_nenek_ratna":
			if phase != "MALAM":
				_play_turns([
					{"who": "Nenek Ratna", "lines": [
						"Anak-anak muda zaman sekarang seperti takut sekali bertemu dengan keheningan, Nak Raka.",
						"Begitu suasana sepi lima detik saja, baik di antrean, di teras, maupun sebelum tidur, tangannya langsung refleks menyalakan layar kecil untuk mengisi kepala dengan keramaian orang lain.",
						"Nenek sering bertanya-tanya, apa yang sebenarnya sedang kalian hindari saat layar itu dimatikan?"
					]},
					{"who": "Raka", "lines": [
						"Saya baru kepikiran sekarang, Nek... jangan-jangan selama ini saya selalu isi kepala dengan kerjaan dan berita terus karena takut mendengar betapa lelahnya diri sendiri."
					]},
					{"who": "Nenek Ratna", "lines": [
						"Bisa jadi begitu, Nak. Suara hati itu sifatnya pemalu, dia nggak mau teriak-teriak bersaing sama dering ponsel.",
						"Dia baru berani bicara pelan waktu dunia di sekitarmu diam. Jadi kalau bukit kabin terasa sunyi, jangan buru-buru kabur darinya ya. Dengarkan saja dulu."
					]}
				])
			else:
				_play_turns([
					{"who": "Nenek Ratna", "lines": [
						"Coba lihat lampu-lampu jalan desa malam ini, Nak Raka. Cahayanya nggak menyilaukan seperti papan reklame kota yang bikin mata perih.",
						"Cahayanya hangat, kecil, tapi cukup untuk menunjukkan jalan pulang satu langkah demi satu langkah."
					]},
					{"who": "Raka", "lines": [
						"Enak banget dilihatnya, Nek... rasanya malam di sini benar-benar mengajak orang untuk melambat."
					]},
					{"who": "Nenek Ratna", "lines": [
						"Memang itu gunanya malam, Nak, supaya manusia berhenti mengejar hari kemarin, memaafkan hal-hal yang belum sempurna, dan tidur dengan hati yang ringan sebelum esok datang."
					]}
				])
			return true

		"npc_kids":
			_play_turns([
				{"who": "Bima & Rani", "lines": [
					"Kak Raka! Tadi kami tiduran di rumput sambil lomba menebak bentuk awan di atas sawah, kata Rani awan sore ini mirip naga yang lagi ngantuk!",
					"Di sini nggak ada sinyal kencang buat main game online, tapi anehnya sehari rasanya panjang banget dan seru terus!",
					"Kak Raka, kenapa sih orang-orang dewasa dari kota mukanya sering kelihatan cemberut dan jalan cepat-cepat terus?"
				]},
				{"who": "Raka", "lines": [
					"Haha, pertanyaan telak banget itu, Bima, Rani... mungkin karena orang dewasa sering lupa caranya main tanpa mikir ini bakal jadi apa besok.",
					"Melihat kalian lari-larian bebas tanpa HP gini bikin Kakak ingat lagi betapa serunya jadi anak kecil dulu."
				]},
				{"who": "Bima & Rani", "lines": [
					"Kalau gitu Kak Raka harus janji ya: pas balik ke kota nanti, sisain waktu buat lihat awan juga, jangan cuma lihat layar laptop terus!"
				]}
			])
			return true

		"npc_mbah_darmo":
			if count % 2 == 0:
				_play_turns([
					{"who": "Mbah Darmo", "lines": [
						"Benih padi yang baru ditanam pagi ini nggak bakal bisa dipanen sore nanti, Le, biarpun diteriaki rapat darurat sama mandor paling galak sedunia.",
						"Alam itu punya hukum tumbuhnya sendiri. Rumput liar memang tumbuh cepat, tapi sekali angin besar datang langsung rebah.",
						"Sebaliknya, pohon pinus di hutan utara sana tumbuhnya pelan sekali, tapi akarnya menghujam dalam menahan badai puluhan tahun."
					]},
					{"who": "Raka", "lines": [
						"Nasihatnya ngena sekali, Mbah... di kota, semua orang dipaksa tumbuh secepat mungkin sampai lupa memeriksa akarnya masih kuat atau nggak."
					]},
					{"who": "Mbah Darmo", "lines": [
						"Bekerja keras itu mulia, Le Raka. Tapi jangan sampai cuma target kantormu yang tumbuh tinggi sementara jiwamu sendiri kerontang nggak pernah disiram.",
						"Kasih tanahmu waktu buat bernapas, nanti panennya jauh lebih manis."
					]}
				])
			else:
				_play_turns([
					{"who": "Mbah Darmo", "lines": [
						"Kalau pagi-pagi kabut masih turun di pematang sawah, saya nggak langsung ayunkan cangkul, Le.",
						"Saya duduk dulu di pinggir selokan, dengar suara burung bangun dan air mengalir melewati batu."
					]},
					{"who": "Raka", "lines": [
						"Nggak takut pekerjaannya jadi selesai lebih sore, Mbah?"
					]},
					{"who": "Mbah Darmo", "lines": [
						"Orang kota sering mengira diam lima menit itu nggak produktif. Padahal tanpa masa bera atau masa istirahat tanah, sawah paling subur pun bakal kehabisan hara dan mati.",
						"Begitu juga kepalamu, Le. Jeda itu bagian dari kerja yang paling penting."
					]}
				])
			return true

		"npc_farmer_slamet":
			_play_turns([
				{"who": "Pak Slamet", "lines": [
					"Kata Mbah Darmo dulu, beda antara orang yang bekerja sampai 'cukup' dengan orang yang bekerja tanpa ujung itu cuma satu, Mas: tahu kapan harus pulang.",
					"Di sawah sini, secapek apa pun atau seberapa banyak pun rumput yang masih tersisa, begitu matahari condong ke barat, cangkul langsung kami taruh.",
					"Soalnya kami percaya, besok matahari masih terbit lagi. Kalau badan rusak hari ini, besok malah nggak bisa menanam apa-apa."
				]},
				{"who": "Raka", "lines": [
					"Di dunia kerja kantor, kata 'cukup' itu rasanya kayak kata yang hilang dari kamus, Pak Slamet. Selesai satu tugas, tiga tugas baru langsung muncul."
				]},
				{"who": "Pak Slamet", "lines": [
					"Makanya harus kita sendiri yang memasang patok batasnya, Mas Raka. Semoga selama cuti di kabin bukit ini, Mas nemu lagi rasanya menutup hari dengan tenang tanpa rasa bersalah."
				]}
			])
			return true

		"npc_kang_dimas":
			_play_turns([
				{"who": "Kang Dimas", "lines": [
					"Jembatan kayu di tengah lembah ini sering saya anggap perbatasan dua dunia yang sangat berbeda, Mas Raka.",
					"Di selatan sana sinyal 4G penuh, jadi semua urusan kota, kabar heboh, dan pesan kerjaan gampang banget menyerbu masuk.",
					"Begitu kaki melangkah ke utara jembatan ini, bar sinyal mulai turun ke dua bar, satu bar di Bukit Kabin, sampai nol besar di Hutan Pinus dan Danau."
				]},
				{"who": "Raka", "lines": [
					"Aneh juga ya, Kang... awalnya saya panik pas lihat sinyal menghilang. Tapi makin lama malah terasa lega setiap kali menyeberang ke utara."
				]},
				{"who": "Kang Dimas", "lines": [
					"Betul sekali, Mas! Makin sedikit bar sinyal di layar HP, makin jernih obrolan saya sama istri dan anak di rumah.",
					"Kadang kita memang harus memutus sinyal dunia luar sebentar supaya sinyal dengan diri sendiri bisa tersambung lagi."
				]}
			])
			return true

		"npc_dito":
			var is_ap: bool = world != null and world.get("airplane_active") == true
			if is_ap:
				_play_turns([
					{"who": "Dito", "lines": [
						"Wih, Mode Pesawatnya sudah nyala beneran! Gimana rasanya, Mas Raka? Sunyi, tapi dada kerasa jauh lebih longgar kan?",
						"Banyak orang salah paham soal tema 'Back to Basic', dikira kita harus musuhan sama teknologi dan pindah ke gua selamanya."
					]},
					{"who": "Raka", "lines": [
						"Iya juga ya, Dit... ternyata bukan soal membenci ponsel atau kerjaan. Tapi soal berani bilang 'sekarang waktunya aku hidup dulu'."
					]},
					{"who": "Dito", "lines": [
						"Tepat banget!! Intinya cuma mengembalikan siapa tuannya: kita yang pegang HP sebagai alat, bukan HP yang menjajah seluruh jam hidup kita!"
					]}
				])
			else:
				_play_turns([
					{"who": "Dito", "lines": [
						"Mas Raka tahu nggak, hal paling susah bagi tamu dari kota waktu pertama kali menginap di Bukit Kabin sini?",
						"Bukan soal nggak ada AC, bukan soal jalannya menanjak, dan bukan juga soal sinyal yang cuma satu bar.",
						"Yang paling bikin mereka gelisah justru rasa bersalah saat nggak sedang mengejar target apa-apa."
					]},
					{"who": "Raka", "lines": [
						"Kena banget itu, Dit... kemarin pas HP tenang sebentar saja, kepalaku malah otomatis mikir jangan-jangan ada email penting yang kelewat atau bos lagi marah."
					]},
					{"who": "Dito", "lines": [
						"Pelan-pelan aja, Mas. Otak yang terbiasa mode darurat memang butuh beberapa hari buat percaya kalau dia sudah aman.",
						"Coba duduk di depan perapian, mancing santai di danau, atau duduk di bangku Puncak Hutan. Lama-lama Mas bakal sadar, hidup sederhana begini ternyata sudah sangat cukup."
					]}
				])
			return true

		"npc_kang_asep":
			_play_turns([
				{"who": "Kang Asep", "lines": [
					"Banyak tamu dari kota datang ke Dermaga Ranu Asri ini cuma bertahan sepuluh menit, Kang Raka. Katanya bosan nunggu umpan dimakan ikan.",
					"Saya cuma senyum aja. Memancing itu sebenarnya bukan lomba siapa paling cepat dapat lauk, tapi latihan paling jujur buat menyembuhkan kebiasaan pengen serba instan.",
					"Di pinggir danau ini sinyalnya nol besar. Kamu nggak bisa mempercepat air mengalir, dan kamu nggak bisa kirim pesan mendesak ke ikannya."
				]},
				{"who": "Raka", "lines": [
					"Hahaha, bener juga, Kang! Nggak bisa kita kirim chat 'URGENT' ke ikan di dasar danau ya."
				]},
				{"who": "Kang Asep", "lines": [
					"Yang ada cuma riak air, angin pegunungan, dan pikiranmu sendiri yang pelan-pelan mengendap jernih seperti air danau pagi hari.",
					"Kalau kepala mulai penuh lagi, mampir aja mancing santai di dermaga ini ya, Kang! (Maksimal 2x mancing per hari biar danau tetap lestari)"
				]}
			])
			return true

		"npc_bang_jaka":
			_play_turns([
				{"who": "Bang Jaka", "lines": [
					"Dulu waktu masih kerja di pabrik kota, saya kira kalau saya lembur terus sampai lupa waktu dan pulang tengah malam tiap hari, hidup keluarga saya pasti aman.",
					"Begitu terkena PHK sepihak bulan lalu, baru kerasa pahitnya: di sana saya ternyata cuma dianggap angka di daftar absensi.",
					"Waktu ibu sakit dan tabungan habis, kepala saya gelap total... hampir saja keputusasaan bikin saya menghancurkan kepercayaan orang-orang baik di desa ini."
				]},
				{"who": "Raka", "lines": [
					"Saya paham betul rasanya terpojok sampai napas rasanya habis, Bang. Tapi Abang berani mengakui salah dan memilih jalan jujur hari ini, dan itu butuh keberanian besar."
				]},
				{"who": "Bang Jaka", "lines": [
					"Pak Budi, Bu Sari, Pak RT, dan Mas Raka menerima saya kembali sebagai manusia seutuhnya, bukan cuma kesalahan saya semalam.",
					"Kehangatan seperti itu nggak pernah saya temukan selama lima tahun mengejar hidup di kota. Terima kasih banyak, Mas Raka."
				]}
			])
			return true

	return false


static func _play_turns(turns: Array) -> void:
	_play_turn_at(turns, 0)


static func _play_turn_at(turns: Array, idx: int) -> void:
	if idx >= turns.size():
		return
	var item: Dictionary = turns[idx]
	var who: String = str(item.get("who", "Warga"))
	var raw_lines: Array = item.get("lines", [])
	var typed_lines: Array[String] = []
	for s in raw_lines:
		typed_lines.append(str(s))
	if idx + 1 < turns.size():
		GameManager.show_dialogue(who, typed_lines, func():
			_play_turn_at(turns, idx + 1)
		)
	else:
		GameManager.show_dialogue(who, typed_lines, Callable())


static func _raka_reply_for(prop_id: String, stress: int) -> String:
	match prop_id:
		"npc_pak_budi":
			if stress >= 40:
				return "Oalah... benar juga, Pak Budi. Selama ini saya malah bangga dianggap tahan banting, padahal sebenarnya cuma kehabisan oli dan hampir mogok di tengah jalan."
			return "Terima kasih pengingatnya, Pak Budi. Kepala saya memang baru terasa jauh lebih ringan dan adem beberapa hari terakhir di desa ini."
	return ""


static func _show_day7_farewell(prop_id: String, stress: int) -> bool:
	var calm := stress < 25
	var mid := stress <= 60
	match prop_id:
		"npc_dito":
			var msg := "Wajah Mas Raka kelihatan beda banget dibanding hari pertama turun dari van! Jauh lebih cerah, santai, dan nggak kelihatan dikejar waktu lagi!"
			if not calm and mid:
				msg = "Hari ketujuh sudah tiba ya, Mas. Walau beban kerja di kota mungkin belum 100% hilang, setidaknya sekarang Mas tahu tombol remnya ada di mana."
			elif not calm and not mid:
				msg = "Mas Raka kelihatan masih menyimpan ketegangan ya... tolong pegang erat pelajaran tenang dari bukit ini begitu nanti kembali menghadapi hiruk-pikuk kantor!"
			_play_turns([
				{"who": "Dito", "lines": [
					msg,
					"Kabin bukit bakal terasa sepi tanpa langkah pagi Mas Raka sama Si Oyen yang nungguin di teras.",
					"Van sewaan sudah siap di Jalan Selatan. Jangan lupa pamitan ke warga lain sebelum tancap gas ya!"
				]},
				{"who": "Raka", "lines": [
					"Terima kasih banyak sudah jadi teman ngobrol terbaik di bukit ini, Dit. Aku pasti bakal kangen teh hangat sore dan suasana tenang di sini."
				]}
			])
			return true

		"npc_pak_budi":
			_play_turns([
				{"who": "Pak Budi", "lines": [
					"Mesin van sudah saya setel rapi, olinya baru, remnya pakem, siap mengantar Mas Raka pulang dengan selamat ke kota.",
					"Ingat pesan orang bengkel ini ya: kalau suatu hari hidup terasa terlalu panas dan berasap lagi, berhentilah menepi sebelum mesinnya jebol.",
					"Pintu bengkel dan bukit desa ini selalu terbuka kapan pun Mas Raka butuh tempat buat bernapas lagi."
				]},
				{"who": "Raka", "lines": [
					"Terima kasih banyak, Pak Budi! Gara-gara van mogok di sini, saya malah menemukan hal yang jauh lebih berharga daripada jadwal liburan di brosur."
				]}
			])
			return true

		"npc_bu_sari":
			_play_turns([
				{"who": "Bu Sari", "lines": [
					"Sudah hari ketujuh saja ya, Mas Raka... rasanya baru kemarin Mas datang ke warung dengan muka pucat mencari tukang bengkel.",
					"Ini saya bungkuskan rempeyek kacang sama daun teh gunung kering buat teman di perjalanan nanti.",
					"Janji sama Ibu ya: di kota nanti, kalau waktunya makan siang, taruh HP-nya dulu sebentar. Badanmu itu rumah satu-satunya yang kamu punya."
				]},
				{"who": "Raka", "lines": [
					"Siap, Bu Sari! Janji saya nggak akan makan siang sambil balas chat revisi lagi. Terima kasih banyak atas semua masakan hangatnya!"
				]}
			])
			return true

		"npc_pak_rt":
			_play_turns([
				{"who": "Pak RT", "lines": [
					"Atas nama seluruh warga desa, terima kasih banyak untuk tujuh hari yang luar biasa, Mas Raka!",
					"Dari membantu layang-layang Bima, ikut ronda malam di hutan, sampai membantu Bang Jaka menemukan jalan pulang yang jujur.",
					"Kalau suatu hari penat kota datang lagi, ingat saja jalan menyeberangi jembatan desa ini. Di sini Mas selalu punya rumah kedua."
				]},
				{"who": "Raka", "lines": [
					"Justru saya yang berterima kasih, Pak RT. Warga desa ini sudah mengingatkan saya lagi bagaimana rasanya hidup sebagai manusia, bukan cuma karyawan."
				]}
			])
			return true

		"npc_nenek_ratna":
			GameManager.show_dialogue("Nenek Ratna", [
				"Pulanglah dengan hati yang lapang dan langkah yang tidak tergesa-gesa, Nak Raka.",
				"Jangan biarkan layar kecil di sakumu mencuri seluruh harimu lagi. Simpan baik-baik keheningan desa ini di dalam dadamu.",
				"Hati-hati di jalan, Nak. Semoga kelak kamu kembali ke sini membawa cerita yang lebih bahagia."
			], Callable())
			return true

		"npc_bang_jaka":
			_play_turns([
				{"who": "Bang Jaka", "lines": [
					"Selamat jalan, Mas Raka! Pagi ini saya sudah mulai bantu Pak Budi merapikan perkakas bengkel dan antar pesanan warga.",
					"Berkat ketenangan Mas waktu di gubuk malam itu, saya bisa memulai hidup baru yang jujur tanpa harus sembunyi-sembunyi lagi.",
					"Mas Raka bukan cuma membantu menyelesaikan masalah desa ini, tapi juga ikut menyelamatkan hidup saya dan ibu saya."
				]},
				{"who": "Raka", "lines": [
					"Semangat terus ya, Bang Jaka! Salam hangat buat ibu di rumah. Saya senang sekali melihat Abang tersenyum lepas hari ini."
				]}
			])
			return true

		"npc_kang_asep":
			GameManager.show_dialogue("Kang Asep", [
				"Hati-hati di jalan pulang, Kang Raka! Rasanya dermaga bakal kangen sama teman mancing yang makin lama makin sabar ini.",
				"Jangan lupa bawa pulang ketenangan air Danau Ranu Asri pas nanti menghadapi macet kota dan rapat dadakan ya, Kang!"
			], Callable())
			return true

		"npc_mbah_darmo":
			GameManager.show_dialogue("Mbah Darmo", [
				"Ingat selalu hukumnya padi di sawah, Le Raka: ada musim menanam, ada musim merawat, dan ada musim membiarkan tanah beristirahat.",
				"Selamat jalan kembali ke kota. Jadilah pohon pinus yang akarnya tenang, bukan rumput yang mudah roboh diterpa angin."
			], Callable())
			return true

		"npc_kids":
			GameManager.show_dialogue("Bima & Rani", [
				"Dadah Kak Raka!! Terima kasih sudah ambilkan layang-layang Bima dan main sama kami di alun-alun!",
				"Kapan-kapan cuti ke desa lagi ya, Kak! Nanti kita lomba terbangkan layang-layang lebih tinggi lagi, tanpa HP!"
			], Callable())
			return true

	return false
