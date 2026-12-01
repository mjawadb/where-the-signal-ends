extends Area3D
## Prop Interaktif 2.5D — menampilkan prompt [E] melayang saat Player mendekat.

signal interacted(prop_id: String, prop_node: Node)

@export var prop_id: String = "prop"
@export var prompt_text: String = "[E] Interaksi"
@export var one_shot_collect: bool = false

@onready var prompt_label: Label3D = $PromptLabel

var _collected: bool = false
var _highlighted: bool = false


func _ready() -> void:
	prompt_label.text = prompt_text
	prompt_label.visible = false
	prompt_label.scale = Vector3.ONE * 0.01


func can_interact() -> bool:
	return not _collected


func set_highlighted(state: bool) -> void:
	if _collected:
		prompt_label.visible = false
		return
	if _highlighted == state:
		return
	_highlighted = state
	prompt_label.text = prompt_text
	if state:
		prompt_label.visible = true
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(prompt_label, "scale", Vector3.ONE, 0.16)
	else:
		var tw := create_tween()
		tw.tween_property(prompt_label, "scale", Vector3.ONE * 0.01, 0.10)
		tw.tween_callback(func(): prompt_label.visible = false)


func trigger_interact() -> void:
	if _collected:
		return
	AudioManager.play_sfx("interact", -6.0, 0.05)
	interacted.emit(prop_id, self)
	if one_shot_collect:
		mark_collected()


func mark_collected() -> void:
	_collected = true
	_highlighted = false
	prompt_label.visible = false
	visible = false
	monitoring = false
	monitorable = false
