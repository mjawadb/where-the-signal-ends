class_name Day6Handler
extends DayHandler

var _wood_count: int = 0
var _campfire_burning: bool = false
var _campfire_ui: CampfireMinigame


func enter_day() -> void:
	_wood_count = 0
	_campfire_burning = false

	InteractableProp.set_group_active(props, ["wood_1", "wood_2", "wood_3"], true)
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"

	GameManager.set_day_phase("PAGI", "08:30", "Hari ke-6 • Malam Perpisahan")
	apply_lighting("PAGI")
	GameManager.set_todo("Kumpulkan 3 Kayu Bakar di hutan belakang kabin menuju danau (0/3)")

	if not world.is_inside_cabin():
		await get_tree().create_timer(0.85).timeout
		if GameManager.current_day == 6 and _wood_count == 0 and not _campfire_burning:
			play_morning_orientation()


func play_morning_orientation() -> void:
	if GameManager.current_day == 6 and _wood_count == 0 and not _campfire_burning:
		_start_day6_morning_dialogue()


func can_sleep() -> Dictionary:
	if not _campfire_burning:
		return {"allowed": false, "reason": "Kumpulkan 3 kayu bakar dan nyalakan tungku api unggun di halaman depan kabin dulu."}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_dito":
			if _wood_count < 3:
				GameManager.show_dialogue("Dito", [
					"Tiga ikat kayu bakar keringnya tersebar di jalan setapak hutan pinus di belakang kabin sampai jalur menuju dermaga danau (%d/3). Nanti malam kita nyalakan tungku di halaman kabin ini!" % _wood_count
				], Callable())
			elif not _campfire_burning:
				GameManager.show_dialogue("Dito", [
					"Kayu bakarnya pas! Langsung susun dan nyalakan di tungku batu di halaman depan kabin ini agar semua warga bisa berkumpul!"
				], Callable())
			else:
				GameManager.show_dialogue("Dito", [
					"Api unggun malam ini hangat banget, Mas. Jangan lupa main lagi ke desa kalau penat sama kerjaan kota ya!"
				], Callable())
			return true

		"npc_pak_budi":
			GameManager.show_dialogue("Pak Budi", [
				"Van-mu sudah mulus lagi di depan bengkel, Mas Raka. Besok pagi tinggal starter dan pulang dengan kepala dingin."
			], Callable())
			return true

		"campfire":
			if _wood_count >= 3 and not _campfire_burning:
				_start_campfire_minigame()
				return true
			elif _wood_count < 3:
				GameManager.show_dialogue("Tungku Api Unggun", [
					"Kayu bakarnya belum cukup (%d/3). Cari dulu di hutan pinus di belakang kabin menuju arah danau." % _wood_count
				], Callable())
				return true
			return false

		_:
			if prop_id.begins_with("wood_"):
				prop_node.mark_collected()
				_wood_count += 1
				AudioManager.play_sfx("pickup", -3.5, 0.06)
				if _wood_count >= 3:
					GameManager.add_item("Kayu Bakar Hutan (3/3)")
					GameManager.set_day_phase("SORE", "17:20", "Hari ke-6 • Persiapan Api Unggun")
					apply_lighting("SORE")
					GameManager.set_todo("Nyalakan Tungku Api Unggun di halaman depan Kabin")
					GameManager.show_dialogue("Dito", [
						"Tiga ikat kayu bakar kering sudah pas! Ayo balik ke halaman depan kabin dan nyalakan tungku api unggunnya."
					], Callable())
				else:
					GameManager.set_todo("Kumpulkan 3 Kayu Bakar di hutan belakang kabin menuju danau (%d/3)" % _wood_count)
				return true

	return false


func _start_day6_morning_dialogue() -> void:
	GameManager.show_dialogue("Pak Budi", [
		"Pagi, Mas Raka! Kabar baik: paket sparepart van sudah datang tadi subuh, sore ini van-mu di depan bengkel sudah beres seperti semula."
	], func():
		GameManager.show_dialogue("Dito", [
			"Berarti besok Mas Raka sudah bisa pulang ya! Kalau begitu malam ini warga mau bikin api unggun perpisahan di halaman depan kabin ini.",
			"Ayo bantu saya kumpulkan 3 ikat kayu bakar kering di sepanjang hutan pinus belakang kabin sampai jalan arah danau sebelum sore!"
		], Callable())
	)


func _start_campfire_minigame() -> void:
	if not is_instance_valid(_campfire_ui):
		_campfire_ui = CampfireMinigame.new()
		add_child(_campfire_ui)
	_campfire_ui.start_minigame(func(relief: int, grade: String, used_fish: bool):
		GameManager.remove_items_matching("Kayu Bakar Hutan (3/3)")
		if used_fish:
			GameManager.remove_items_matching("Ikan Segar Danau")
		_campfire_burning = true
		InteractableProp.set_campfire_burning(props, true)
		GameManager.set_day_phase("MALAM", "20:00", "Hari ke-6 • Malam Api Unggun")
		apply_lighting("MALAM")
		GameManager.change_stress(-maxi(20, relief))
		var dish := "Ikan Bakar Danau" if used_fish else "Jagung Bakar Desa"
		GameManager.log_activity("Menyalakan Api Unggun Perpisahan & memasak %s (%s)" % [dish, grade])
		AudioManager.play_sfx("pickup", -2.5, 0.04)
		GameManager.set_todo("Masuk Kabin untuk istirahat terakhir -> Hari ke-7")

		GameManager.show_dialogue("Api Unggun Perpisahan", [
			"Api unggun menyala hangat di bawah langit berbintang! %s buatanmu terasa %s" % [dish, grade],
			"Bu Sari, Pak Budi, Dito, Mbah Darmo, Kang Asep, Pak RT, dan Bang Jaka duduk melingkar tanpa satu pun menatap layar ponsel.",
			"Malam ini Raka siap pulang dengan batas kerja yang sehat. (Stres -%d)" % maxi(20, relief)
		], Callable())
	)
