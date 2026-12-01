extends CanvasLayer
## Kotak Dialog Bawah bergaya komik outline hitam tebal.

@onready var panel: PanelContainer = %DialogPanel
@onready var speaker_label: Label = %SpeakerLabel
@onready var text_label: RichTextLabel = %BodyLabel
@onready var next_hint: Label = %NextHint

var _lines: Array[String] = []
var _index: int = 0
var _callback: Callable = Callable()
var _active: bool = false


func _ready() -> void:
	panel.visible = false
	GameManager.dialogue_requested.connect(_start_dialogue)


func _start_dialogue(speaker: String, lines: Array[String], callback: Callable) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	_callback = callback
	_active = true
	GameManager.is_ui_locked = true
	speaker_label.text = speaker
	panel.visible = true
	_show_current_line()


func _show_current_line() -> void:
	AudioManager.play_sfx("dialogue", -8.0, 0.08)
	text_label.text = _lines[_index]
	if _index >= _lines.size() - 1:
		next_hint.text = "[E / Spasi / Klik] Tutup"
	else:
		next_hint.text = "[E / Spasi / Klik] Lanjut (%d/%d)" % [_index + 1, _lines.size()]


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var advance := false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if advance:
		get_viewport().set_input_as_handled()
		_index += 1
		if _index >= _lines.size():
			_close_dialogue()
		else:
			_show_current_line()


func _close_dialogue() -> void:
	_active = false
	panel.visible = false
	GameManager.is_ui_locked = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call()
