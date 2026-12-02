class_name BossPopupCard
extends PanelContainer
## Kartu 1 jendela popup spam bos dengan keycap berwarna per tipe tombol
## (Huruf, Angka, Panah UP/DN/LT/RT, Spasi SPC), mode Darurat 2X, & bar waktu hidup.

signal expired(card: BossPopupCard)

const BOSS_AVATAR := preload("res://assets/art/characters/avatar_boss.png")

var combo: TypingCombo
var max_lifetime: float = 8.0
var time_left: float = 8.0
var is_closing: bool = false

var _card_style: StyleBoxFlat
var _base_bg_color: Color = Color(0.95, 0.35, 0.25)
var _focused: bool = false
var _keycap_panels: Array[PanelContainer] = []
var _keycap_glyphs: Array[Control] = []
var _life_bar: ProgressBar
var _life_fill_style: StyleBoxFlat
var _shake_offset: Vector2 = Vector2.ZERO
var _shake_time: float = 0.0
var _pulse_time: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_combo: TypingCombo, msg_data: Dictionary, lifetime: float) -> void:
	_rng.randomize()
	combo = p_combo
	var life_scale := 0.80 if combo.is_urgent else 1.0
	max_lifetime = maxf(2.6, lifetime * life_scale)
	time_left = max_lifetime
	_base_bg_color = Color(0.78, 0.09, 0.14) if combo.is_urgent else msg_data.get("color", Color(0.95, 0.45, 0.15))

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(390, 176)
	size = Vector2(390, 176)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = _base_bg_color
	_card_style.border_color = Color(1.0, 0.26, 0.20) if combo.is_urgent else Color(0.08, 0.08, 0.08)
	_card_style.set_border_width_all(5 if combo.is_urgent else 4)
	_card_style.set_corner_radius_all(12)
	_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	_card_style.shadow_size = 8
	_card_style.shadow_offset = Vector2(5, 5)
	add_theme_stylebox_override("panel", _card_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	# 1. Header Bar
	var hdr := PanelContainer.new()
	var hst := StyleBoxFlat.new()
	hst.bg_color = Color(1.0, 0.94, 0.80) if combo.is_urgent else Color(0.98, 0.98, 0.96)
	hst.border_color = Color(0.08, 0.08, 0.08)
	hst.border_width_bottom = 3
	hst.corner_radius_top_left = 8
	hst.corner_radius_top_right = 8
	hst.content_margin_left = 10
	hst.content_margin_right = 8
	hst.content_margin_top = 4
	hst.content_margin_bottom = 4
	hdr.add_theme_stylebox_override("panel", hst)
	vbox.add_child(hdr)

	var hbox := HBoxContainer.new()
	hdr.add_child(hbox)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "!! DARURAT VIDEO CALL BOS !!" if combo.is_urgent else str(msg_data.get("header", "BOS • 4G"))
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.add_theme_color_override("font_color", Color(0.82, 0.08, 0.08) if combo.is_urgent else Color(0.12, 0.12, 0.14))
	hdr_lbl.add_theme_font_size_override("font_size", 12)
	hbox.add_child(hdr_lbl)

	var mode_tag := Label.new()
	mode_tag.text = _get_mode_tag()
	mode_tag.add_theme_color_override("font_color", Color(0.84, 0.12, 0.12) if combo.is_urgent else Color(0.18, 0.44, 0.74))
	mode_tag.add_theme_font_size_override("font_size", 11)
	hbox.add_child(mode_tag)

	# 2. Body: Avatar + Pesan Bos
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 10)
	body_pad.add_theme_constant_override("margin_right", 10)
	body_pad.add_theme_constant_override("margin_top", 2)
	body_pad.add_theme_constant_override("margin_bottom", 4)
	vbox.add_child(body_pad)

	var body_v := VBoxContainer.new()
	body_v.add_theme_constant_override("separation", 8)
	body_pad.add_child(body_v)

	var msg_row := HBoxContainer.new()
	msg_row.add_theme_constant_override("separation", 10)
	body_v.add_child(msg_row)

	var avatar := TextureRect.new()
	avatar.texture = BOSS_AVATAR
	avatar.custom_minimum_size = Vector2(44, 44)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	msg_row.add_child(avatar)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 1)
	msg_row.add_child(text_col)

	var title_lbl := Label.new()
	title_lbl.text = str(msg_data.get("title", "REVISI SEKARANG!!"))
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.08))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.add_theme_font_size_override("font_size", 15)
	text_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "SKOR 2X! Jangan sampai habis waktu!" if combo.is_urgent else str(msg_data.get("sub", "Ketik tombol di bawah!"))
	sub_lbl.clip_text = true
	sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
	sub_lbl.add_theme_font_size_override("font_size", 11)
	text_col.add_child(sub_lbl)

	# 3. Deretan Keycap Keyboard (Huruf, Angka, Panah, Spasi)
	var keys_center := CenterContainer.new()
	body_v.add_child(keys_center)

	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 4)
	keys_center.add_child(key_row)

	var key_count := combo.keys.size()
	var base_w := 38 if key_count <= 6 else (32 if key_count <= 8 else 26)
	var base_font := 17 if key_count <= 6 else (15 if key_count <= 8 else 13)

	for token in combo.keys:
		var cap := PanelContainer.new()
		var w := base_w
		if token == "SPACE":
			w = maxi(base_w + 14, 48)
		elif TypingCombo.is_arrow_token(token):
			w = maxi(base_w, 36)
		cap.custom_minimum_size = Vector2(w, 38)

		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(0.98, 0.97, 0.93)
		cst.border_color = Color(0.10, 0.10, 0.12)
		cst.set_border_width_all(3)
		cst.border_width_bottom = 5
		cst.set_corner_radius_all(7)
		cap.add_theme_stylebox_override("panel", cst)

		var glyph: Control
		if TypingCombo.is_arrow_token(token):
			var arr := ArrowKeyIcon.new()
			arr.direction = token
			arr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			arr.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cap.add_child(arr)
			glyph = arr
		else:
			var lbl := Label.new()
			lbl.text = TypingCombo.display_token(token)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var fsize := base_font - 2 if token == "SPACE" else base_font
			lbl.add_theme_font_size_override("font_size", maxi(11, fsize))
			lbl.add_theme_color_override("font_color", Color(0.10, 0.10, 0.12))
			cap.add_child(lbl)
			glyph = lbl

		key_row.add_child(cap)
		_keycap_panels.append(cap)
		_keycap_glyphs.append(glyph)

	# 4. Lifetime Bar
	_life_bar = ProgressBar.new()
	_life_bar.custom_minimum_size = Vector2(0, 8)
	_life_bar.max_value = max_lifetime
	_life_bar.value = time_left
	_life_bar.show_percentage = false
	var bg_bar := StyleBoxFlat.new()
	bg_bar.bg_color = Color(0.12, 0.12, 0.15, 0.65)
	bg_bar.set_corner_radius_all(4)
	_life_bar.add_theme_stylebox_override("background", bg_bar)
	_life_fill_style = StyleBoxFlat.new()
	_life_fill_style.bg_color = Color(0.98, 0.88, 0.34)
	_life_fill_style.set_corner_radius_all(4)
	_life_bar.add_theme_stylebox_override("fill", _life_fill_style)
	body_v.add_child(_life_bar)

	refresh_combo_visuals()


func _get_mode_tag() -> String:
	var tag := "[HURUF]"
	match combo.mode:
		"WORD":
			tag = "[KATA]"
		"LETTERS":
			tag = "[HURUF]"
		"ARROW_SEQ":
			tag = "[PANAH]"
	return "[DARURAT 2X!] " + tag if combo.is_urgent else tag


func tick_card(delta: float) -> void:
	if is_closing:
		return

	_pulse_time += delta
	time_left = maxf(0.0, time_left - delta)
	_life_bar.value = time_left
	var ratio := get_lifetime_ratio()
	if ratio > 0.50:
		_life_fill_style.bg_color = Color(0.32, 0.90, 0.50)
	elif ratio > 0.25:
		_life_fill_style.bg_color = Color(0.98, 0.78, 0.20)
	else:
		_life_fill_style.bg_color = Color(1.0, 0.24, 0.24)

	if combo.is_urgent and not _focused:
		var pulse := 0.5 + 0.5 * sin(_pulse_time * 12.0)
		_card_style.border_color = Color(1.0, 0.20 + pulse * 0.72, 0.16)

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var mag := (_shake_time / 0.22) * 11.0
		_shake_offset = Vector2(_rng.randf_range(-mag, mag), _rng.randf_range(-mag * 0.5, mag * 0.5))
	else:
		_shake_offset = Vector2.ZERO

	if time_left <= 0.0:
		is_closing = true
		expired.emit(self)


func get_shake_offset() -> Vector2:
	return _shake_offset


func get_lifetime_ratio() -> float:
	return time_left / max_lifetime if max_lifetime > 0.0 else 0.0


func set_focused(focus_on: bool) -> void:
	_focused = focus_on
	if _focused:
		_card_style.border_color = Color(1.0, 0.94, 0.30)
		_card_style.set_border_width_all(6)
		z_index = 12
	else:
		_card_style.border_color = Color(1.0, 0.26, 0.20) if combo.is_urgent else Color(0.08, 0.08, 0.08)
		_card_style.set_border_width_all(5 if combo.is_urgent else 4)
		z_index = 2 if combo.is_urgent else 1
	refresh_combo_visuals()


func refresh_combo_visuals() -> void:
	if combo == null:
		return
	for i in range(_keycap_panels.size()):
		var cap: PanelContainer = _keycap_panels[i]
		var glyph: Control = _keycap_glyphs[i]
		var token: String = combo.keys[i]
		var cst := cap.get_theme_stylebox("panel") as StyleBoxFlat
		if cst == null:
			continue
		var fg_col := Color(0.16, 0.16, 0.20)
		if i < combo.current_index:
			cst.bg_color = Color(0.20, 0.78, 0.42)
			cst.border_color = Color(0.08, 0.34, 0.18)
			fg_col = Color.WHITE
		elif i == combo.current_index:
			cst.bg_color = Color(1.0, 0.88, 0.30) if _focused else Color(1.0, 0.95, 0.72)
			cst.border_color = Color(0.10, 0.08, 0.06)
			fg_col = Color(0.06, 0.06, 0.08)
		else:
			if TypingCombo.is_arrow_token(token):
				cst.bg_color = Color(0.80, 0.95, 1.0)
			elif TypingCombo.is_number_token(token):
				cst.bg_color = Color(0.92, 0.86, 1.0)
			elif token == "SPACE":
				cst.bg_color = Color(1.0, 0.92, 0.78)
			else:
				cst.bg_color = Color(0.96, 0.95, 0.92)
			cst.border_color = Color(0.18, 0.18, 0.20)

		if glyph is ArrowKeyIcon:
			(glyph as ArrowKeyIcon).set_color(fg_col)
		elif glyph is Label:
			(glyph as Label).add_theme_color_override("font_color", fg_col)


func play_key_hit_pop() -> void:
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.05, 1.05), 0.05)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08)


func play_wrong_shake() -> void:
	_shake_time = 0.22
	var tw := create_tween()
	tw.tween_property(_card_style, "bg_color", Color(0.98, 0.12, 0.14), 0.06)
	tw.tween_property(_card_style, "bg_color", _base_bg_color, 0.18)


func play_clear_animation() -> void:
	is_closing = true
	pivot_offset = size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.16, 1.16), 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(queue_free)


func play_expire_animation() -> void:
	is_closing = true
	pivot_offset = size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.82, 0.82), 0.16)
	tw.tween_property(self, "modulate", Color(1.0, 0.28, 0.28, 0.0), 0.18)
	tw.chain().tween_callback(queue_free)
