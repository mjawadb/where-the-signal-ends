class_name Day6Handler
extends DayHandler

var _wood_count: int = 0
var _campfire_burning: bool = false
var _campfire_ui: CampfireMinigame


func enter_day() -> void:
	InteractableProp.set_group_active(props, ["wood_1", "wood_2", "wood_3"], true)
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"

	GameManager.set_day_phase("PAGI", "08:30", "Hari ke-6 • Persiapan Malam")
	apply_lighting("PAGI")
	GameManager.set_todo("Kumpulkan 3 Kayu Bakar di Hutan untuk Api Unggun Perpisahan")


func can_sleep() -> Dictionary:
	if not _campfire_burning:
		return {"allowed": false, "reason": "Kumpulkan 3 Kayu Bakar Hutan dan nyalakan Api Unggun Perpisahan di (-19, -8) malam ini!"}
	return {"allowed": true, "reason": ""}


func handle_interaction(prop_id: String, prop_node: Node) -> bool:
	match prop_id:
		"npc_bang_jaka":
			GameManager.show_dialogue("Bang Jaka", [
				"Terima kasih sekali, Mas Raka. Pak Budi menerima saya bekerja membantu di bengkel desa.",
				"Rasanya jauh lebih bermakna menolong orang langsung daripada terus tertekan di kota."
			], Callable())
			return true

		"npc_dito":
			if _wood_count >= 3 and not _campfire_burning:
				GameManager.show_dialogue("Dito", [
					"Kayu bakarnya pas sekali! Langsung nyalakan api unggun di (-19, -8) agar semua bisa kumpul malam ini!"
				], Callable())
				return true
			return false

		"campfire":
			if _wood_count >= 3 and not _campfire_burning:
				_start_campfire_minigame()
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
					GameManager.set_todo("Nyalakan Api Unggun di Bukit Kabin (-19, -8)!")
				else:
					GameManager.set_todo("Kumpulkan Kayu Bakar Hutan (%d/3)" % _wood_count)
				return true

	return false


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
		GameManager.change_stress(-relief)
		var dish := "Ikan Bakar Danau" if used_fish else "Jagung Bakar Desa"
		GameManager.log_activity("Menyalakan Api Unggun & memasak %s (%s)" % [dish, grade])
		AudioManager.play_sfx("pickup", -2.5, 0.04)
		GameManager.set_todo("Masuk Kabin (-26, -7.8) untuk menulis jurnal perpisahan & tidur -> Hari ke-7!")
		GameManager.show_dialogue("Api Unggun Perpisahan", [
			"Api unggun menyala terang di bawah langit penuh bintang! %s buatanmu terasa %s" % [dish, grade],
			"Dito, Kang Asep, Pak Budi, Bu Sari, Bang Jaka, & Nenek Ratna duduk melingkar tanpa satu pun yang memegang ponsel. Semua bercerita dan tertawa lepas.",
			"Malam ini Raka akhirnya mengerti: yang dicari manusia saat lelah bukanlah kemewahan — melainkan tempat di mana ia bisa merasa hadir sepenuhnya. (Stres -%d)" % relief
		], Callable())
	)
