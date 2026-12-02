class_name Day7Handler
extends DayHandler


func enter_day() -> void:
	InteractableProp.set_prop_active(props, "npc_bang_jaka", true)
	if props.has("npc_bang_jaka"):
		props["npc_bang_jaka"].position = Vector3(-16.0, 0.0, 41.5)
		props["npc_bang_jaka"].prompt_text = "[E] Sapa Bang Jaka"

	GameManager.set_day_phase("PAGI", "09:00", "Hari ke-7 • Kepulangan")
	apply_lighting("PAGI")
	GameManager.set_todo("Pamitan ke Dito / warga lalu pulang naik Van di Selatan (-14, 51)")


func can_sleep() -> Dictionary:
	return {"allowed": false, "reason": "Hari ke-7 waktunya berkemas pulang! Berjalanlah ke Van di Jalan Raya Selatan (-14, 51.5)."}


func handle_interaction(prop_id: String, _prop_node: Node) -> bool:
	if prop_id == "van":
		world.trigger_ending_sequence()
		return true
	return false
