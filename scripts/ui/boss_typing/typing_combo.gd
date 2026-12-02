class_name TypingCombo
extends RefCounted
## Merepresentasikan 1 urutan tombol keyboard (huruf, angka, panah, spasi, kata, atau hybrid)
## beserta flag urgent (2x skor jika tuntas, penalti skor jika kedaluwarsa).

var id: int = 0
var keys: Array[String] = []
var mode: String = "RANDOM" # "RANDOM" | "WORD" | "ALPHANUM" | "ARROW_SEQ" | "HYBRID"
var is_urgent: bool = false
var current_index: int = 0


func _init(p_id: int, p_keys: Array[String], p_mode: String = "RANDOM", p_urgent: bool = false) -> void:
	id = p_id
	keys = p_keys
	mode = p_mode
	is_urgent = p_urgent
	current_index = 0


func first_key() -> String:
	return keys[0] if not keys.is_empty() else ""


func expected_key() -> String:
	if current_index >= 0 and current_index < keys.size():
		return keys[current_index]
	return ""


func is_completed() -> bool:
	return current_index >= keys.size() and not keys.is_empty()


func advance() -> bool:
	if current_index < keys.size():
		current_index += 1
	return is_completed()


func reset() -> void:
	current_index = 0


static func display_token(token: String) -> String:
	match token:
		"UP":
			return "UP"
		"DOWN":
			return "DN"
		"LEFT":
			return "LT"
		"RIGHT":
			return "RT"
		"SPACE":
			return "SPC"
		_:
			return token


static func is_arrow_token(token: String) -> bool:
	return token == "UP" or token == "DOWN" or token == "LEFT" or token == "RIGHT"


static func is_number_token(token: String) -> bool:
	return token.length() == 1 and token >= "0" and token <= "9"
