class_name BreathingMinigame
extends CanvasLayer
## Minigame Mindful Breathing & Teh Hangat di dalam Kabin (Back to Basic).
## Pemain menahan SPASI saat lingkaran mengembang (Tarik Napas), tahan sejenak, lalu lepaskan (Hembuskan).

const INK := Color(0.10, 0.09, 0.09)
const PAPER := Color(0.97, 0.96, 0.91)

enum Phase { INHALE, HOLD, EXHALE }

var _overlay: ColorRect
var _ring_view: Control
var _phase_lbl: Label
var _sub_lbl: Label
var _cycle_lbl: Label
var _hold_btn: Button

var _active: bool = false
var _phase: int = Phase.INHALE
var _phase_time: float = 0.0
var _cycle: int = 0
var _total_cycles: int = 2
var _ring_radius_norm: float = 0.25 # 0.25 .. 1.0
var _btn_held: bool = false
var _was_inhaling: bool = false
var _exhale_sfx_played: bool = false
var _callback: Callable = Callable()


func _ready() -> void:
	layer = 42
	_build_ui()
	_overlay.visible = false


func start_breathing(on_complete: Callable) -> void:
	_callback = on_complete
	_active = true
	_phase = Phase.INHALE
	_phase_time = 0.0
	_cycle = 0
	_ring_radius_norm = 0.28
	_btn_held = false
	_was_inhaling = false
	_exhale_sfx_played = false
	_overlay.visible = true
	GameManager.is_ui_locked = true
	AudioManager.duck_bgm(true)
	AudioManager.play_sfx("interact", -6.0, 0.02)
	_refresh_labels()


func _process(delta: float) -> void:
	if not _active:
		return

	var holding := Input.is_key_pressed(KEY_SPACE) or _btn_held
	var target_dur := 3.0 if _phase != Phase.HOLD else 1.4

	var aligned := false
	match _phase:
		Phase.INHALE:
			aligned = holding
			if aligned:
				if not _was_inhaling:
					_was_inhaling = true
					AudioManager.play_breath_sfx("breath_inhale", -13.0)
				_phase_time += delta
				_ring_radius_norm = lerpf(0.28, 1.0, clampf(_phase_time / target_dur, 0.0, 1.0))
			else:
				if _was_inhaling:
					_was_inhaling = false
					AudioManager.stop_breath_sfx()
				_ring_radius_norm = maxf(0.28, _ring_radius_norm - delta * 0.25)
		Phase.HOLD:
			aligned = holding
			if aligned:
				_phase_time += delta
				_ring_radius_norm = 1.0
		Phase.EXHALE:
			aligned = not holding
			if aligned:
				if not _exhale_sfx_played:
					_exhale_sfx_played = true
					AudioManager.play_breath_sfx("breath_exhale", -12.5)
				_phase_time += delta
				_ring_radius_norm = lerpf(1.0, 0.28, clampf(_phase_time / target_dur, 0.0, 1.0))

	_ring_view.queue_redraw()

	if _phase_time >= target_dur:
		_phase_time = 0.0
		_was_inhaling = false
		_exhale_sfx_played = false
		if _phase == Phase.INHALE:
			_phase = Phase.HOLD
			AudioManager.play_breath_sfx("breath_hold", -14.5)
		elif _phase == Phase.HOLD:
			_phase = Phase.EXHALE
		else:
			_cycle += 1
			if _cycle >= _total_cycles:
				_finish_breathing()
				return
			_phase = Phase.INHALE
		_refresh_labels()


func _refresh_labels() -> void:
	_cycle_lbl.text = "Putaran Napas Tenang: %d / %d" % [_cycle + 1, _total_cycles]
	match _phase:
		Phase.INHALE:
			_phase_lbl.text = "TARIK NAPAS PERLAHAN..."
			_phase_lbl.add_theme_color_override("font_color", Color(0.18, 0.56, 0.42))
			_sub_lbl.text = "TAHAN tombol [SPASI] atau tekan-tahan tombol di bawah"
		Phase.HOLD:
			_phase_lbl.text = "TAHAN SEJENAK..."
			_phase_lbl.add_theme_color_override("font_color", Color(0.76, 0.54, 0.12))
			_sub_lbl.text = "Tetap tahan [SPASI] — rasakan aroma teh hangat"
		Phase.EXHALE:
			_phase_lbl.text = "HEMBUSKAN LEGA..."
			_phase_lbl.add_theme_color_override("font_color", Color(0.24, 0.48, 0.72))
			_sub_lbl.text = "LEPASKAN [SPASI] dan biarkan beban pikiran turun"


func _finish_breathing() -> void:
	_active = false
	AudioManager.stop_breath_sfx()
	AudioManager.duck_bgm(false)
	AudioManager.play_sfx("pickup", -3.0, 0.02)
	_phase_lbl.text = "PIKIRAN JAUH LEBIH TENANG!"
	_phase_lbl.add_theme_color_override("font_color", Color(0.18, 0.64, 0.36))
	_sub_lbl.text = "Napas teratur & secangkir teh hangat menenangkan pikiran (-3 Stres, +15 Semangat)"
	await get_tree().create_timer(1.1).timeout
	_overlay.visible = false
	GameManager.is_ui_locked = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call()


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.05, 0.08, 0.07, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 400)
	var st := StyleBoxFlat.new()
	st.bg_color = PAPER
	st.border_color = INK
	st.set_border_width_all(4)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "TEH HANGAT & LATIHAN NAPAS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", INK)
	v.add_child(hdr)

	_cycle_lbl = Label.new()
	_cycle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cycle_lbl.add_theme_font_size_override("font_size", 13)
	_cycle_lbl.add_theme_color_override("font_color", Color(0.35, 0.36, 0.38))
	v.add_child(_cycle_lbl)

	_ring_view = Control.new()
	_ring_view.custom_minimum_size = Vector2(200, 170)
	_ring_view.draw.connect(_draw_breath_ring)
	v.add_child(_ring_view)

	_phase_lbl = Label.new()
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.add_theme_font_size_override("font_size", 20)
	v.add_child(_phase_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color(0.30, 0.30, 0.32))
	v.add_child(_sub_lbl)

	_hold_btn = Button.new()
	_hold_btn.text = "TAHAN [SPASI] / KLIK-TAHAN DI SINI"
	_hold_btn.custom_minimum_size = Vector2(300, 42)
	_hold_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hold_btn.button_down.connect(func(): _btn_held = true)
	_hold_btn.button_up.connect(func(): _btn_held = false)
	v.add_child(_hold_btn)


func _draw_breath_ring() -> void:
	var c := _ring_view.size * 0.5
	var max_r := 72.0
	var r := max_r * _ring_radius_norm
	# Lingkaran panduan luar
	_ring_view.draw_arc(c, max_r, 0.0, TAU, 48, Color(0.75, 0.74, 0.68), 3.0)
	var col := Color(0.28, 0.74, 0.52, 0.42)
	var border := Color(0.16, 0.54, 0.36)
	if _phase == Phase.HOLD:
		col = Color(0.96, 0.80, 0.32, 0.48)
		border = Color(0.76, 0.56, 0.10)
	elif _phase == Phase.EXHALE:
		col = Color(0.34, 0.66, 0.88, 0.42)
		border = Color(0.20, 0.46, 0.70)
	_ring_view.draw_circle(c, r, col)
	_ring_view.draw_arc(c, r, 0.0, TAU, 48, border, 4.0)
