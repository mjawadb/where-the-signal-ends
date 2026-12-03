extends CanvasLayer
## Kotak Dialog Bawah bergaya komik outline hitam tebal dengan:
## - Potret wajah karakter lawan bicara di sisi kiri kotak dialog
## - Efek ketik (typewriter) + suara ngobrol "bla-bla" khas tiap karakter (Animal Crossing style)

const PORTRAIT_BANK := preload("res://scripts/ui/dialogue_portrait_bank.gd")

@onready var panel: PanelContainer = %DialogPanel
@onready var speaker_label: Label = %SpeakerLabel
@onready var text_label: RichTextLabel = %BodyLabel
@onready var next_hint: Label = %NextHint

var _lines: Array[String] = []
var _index: int = 0
var _callback: Callable = Callable()
var _active: bool = false

var _portrait_frame: PanelContainer
var _portrait_style: StyleBoxFlat
var _portrait_clip: Control
var _portrait_tex: TextureRect

var _full_text: String = ""
var _visible_chars_f: float = 0.0
var _typing: bool = false
var _voice_key: String = "voice_mid"
var _voice_pitch: float = 1.0
var _voice_timer: float = 0.0
var _chars_per_sec: float = 48.0


func _ready() -> void:
	_setup_portrait_layout()
	panel.visible = false
	GameManager.dialogue_requested.connect(_start_dialogue)


func _setup_portrait_layout() -> void:
	# Perlebar sedikit kotak dialog agar muat potret wajah rapi di sisi kiri
	panel.offset_left = -385.0
	panel.offset_right = 355.0
	panel.offset_top = -164.0

	var orig_vbox := panel.get_node_or_null("VBox") as VBoxContainer
	if orig_vbox == null:
		return

	panel.remove_child(orig_vbox)
	var hbox := HBoxContainer.new()
	hbox.name = "ContentHBox"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 16)
	panel.add_child(hbox)

	# Bingkai Potret Wajah Pembicara
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(104, 104)
	_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_style = StyleBoxFlat.new()
	_portrait_style.bg_color = Color(0.92, 0.88, 0.78)
	_portrait_style.border_color = Color(0.243, 0.173, 0.137)
	_portrait_style.set_border_width_all(3)
	_portrait_style.set_corner_radius_all(12)
	_portrait_style.set_content_margin_all(4)
	_portrait_frame.add_theme_stylebox_override("panel", _portrait_style)
	hbox.add_child(_portrait_frame)

	_portrait_clip = Control.new()
	_portrait_clip.clip_contents = true
	_portrait_clip.custom_minimum_size = Vector2(92, 92)
	_portrait_frame.add_child(_portrait_clip)

	_portrait_tex = TextureRect.new()
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_clip.add_child(_portrait_tex)

	orig_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(orig_vbox)


func _start_dialogue(speaker: String, lines: Array[String], callback: Callable) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	_callback = callback
	_active = true
	GameManager.is_ui_locked = true
	speaker_label.text = speaker
	_apply_speaker_profile(speaker)
	panel.visible = true
	_show_current_line()


func _apply_speaker_profile(speaker: String) -> void:
	var prof: Dictionary = PORTRAIT_BANK.get_speaker_profile(speaker)
	var tex: Texture2D = prof["texture"] as Texture2D
	var is_fullbody: bool = bool(prof["is_fullbody"])
	_voice_key = str(prof["voice"])
	_voice_pitch = float(prof["pitch"])
	var bg_col: Color = prof["bg_color"] as Color

	if tex == null:
		_portrait_frame.visible = false
		return

	_portrait_frame.visible = true
	_portrait_style.bg_color = bg_col
	_portrait_tex.texture = tex
	if is_fullbody:
		# Zoom fokus ke wajah & bahu atas karakter full-body supaya ekspresinya terlihat jelas!
		_portrait_tex.position = Vector2(-28.0, 2.0)
		_portrait_tex.size = Vector2(148.0, 186.0)
	else:
		_portrait_tex.position = Vector2(2.0, 2.0)
		_portrait_tex.size = Vector2(88.0, 88.0)


func _show_current_line() -> void:
	_full_text = _lines[_index]
	text_label.text = _full_text
	text_label.visible_characters = 0
	_visible_chars_f = 0.0
	_typing = true
	_voice_timer = 0.0
	_play_voice_syllable()
	_update_hint()


func _process(delta: float) -> void:
	if not _active or not _typing:
		return

	_visible_chars_f += _chars_per_sec * delta
	var target_chars := mini(_full_text.length(), int(floor(_visible_chars_f)))
	if target_chars > text_label.visible_characters:
		text_label.visible_characters = target_chars

	# Suara ngobrol "bla-bla" berirama lembut selama karakter berbicara
	_voice_timer -= delta
	if _voice_timer <= 0.0 and target_chars > 0 and target_chars < _full_text.length():
		var ch := _full_text.substr(target_chars - 1, 1)
		if ch != " " and ch != "." and ch != "," and ch != "!" and ch != "?":
			_play_voice_syllable()
			_voice_timer = 0.095 if _voice_key == "voice_cat" else 0.078
		else:
			_voice_timer = 0.05

	if target_chars >= _full_text.length():
		_typing = false
		text_label.visible_characters = -1
		_update_hint()


func _play_voice_syllable() -> void:
	var vol := -9.5 if _voice_key == "dialogue" else -6.5
	var jitter := 0.11 if _voice_key.begins_with("voice_") else 0.06
	AudioManager.play_sfx(_voice_key, vol, jitter)


func _update_hint() -> void:
	if _typing:
		next_hint.text = "[E / Spasi / Klik] Percepat"
	elif _index >= _lines.size() - 1:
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
		if _typing:
			# Langsung selesaikan kalimat yang sedang diketik
			_typing = false
			text_label.visible_characters = -1
			_update_hint()
			return
		_index += 1
		if _index >= _lines.size():
			_close_dialogue()
		else:
			_show_current_line()


func _close_dialogue() -> void:
	_active = false
	_typing = false
	panel.visible = false
	GameManager.is_ui_locked = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call()
