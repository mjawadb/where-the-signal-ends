class_name StudioIntro
extends Control
## Layar Pembuka Studio (ForEach() Dev.) sebelum masuk ke Main Menu.
## Menganimasikan kemunculan 3 pilar batu piksel satu per satu dari lantai,
## kilau marmer ter-masking di dalam tekstur pilar, suara paduan suara surgawi ("Aaaaah~"),
## dan transisi fade lembut menuju Main Menu.

const LOGO_PATH := "res://assets/awalan/logo_foreach_dev.png"
const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"

const BG_COLOR := Color(0.118, 0.118, 0.118, 1.0)
const LOGO_SCALE := 0.52

const PILLAR_RECTS: Array[Rect2i] = [
	Rect2i(318, 178, 121, 542),
	Rect2i(439, 178, 122, 542),
	Rect2i(561, 178, 124, 542),
]
const TEXT_RECT := Rect2i(236, 774, 550, 48)

const PILLAR_GLEAM_SHADER := """
shader_type canvas_item;
uniform float gleam_pos = -0.6;
uniform float gleam_width = 0.22;
uniform float gleam_strength = 0.48;

void fragment() {
	vec4 base = COLOR;
	float diag = UV.x * 0.72 + (1.0 - UV.y) * 0.28;
	float band = exp(-pow((diag - gleam_pos) / max(gleam_width, 0.01), 2.0));
	vec3 glow_col = vec3(1.0, 0.97, 0.84);
	COLOR = vec4(base.rgb + glow_col * gleam_strength * band * base.a, base.a);
}
"""

var _fade_curtain: ColorRect
var _logo_root: Control
var _pillar_wraps: Array[Control] = []
var _pillar_sprites: Array[TextureRect] = []
var _pillar_mats: Array[ShaderMaterial] = []
var _pillar_rects_screen: Array[Rect2] = []
var _glow_aura: _RadialGlow
var _text_sprite: TextureRect
var _skip_lbl: Label

var _dust_particles: Array[Dictionary] = []
var _dust_layer: _DustCanvas
var _transitioning: bool = false
var _skip_ready: bool = false


func _ready() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280.0, 720.0)

	_build_scene(vp)
	_start_intro_sequence()


func _process(delta: float) -> void:
	var any_alive := false
	for p in _dust_particles:
		var life: float = float(p.get("life", 0.0))
		var max_life: float = float(p.get("max_life", 1.0))
		if life < max_life:
			life += delta
			p["life"] = life
			var pos: Vector2 = p.get("pos", Vector2.ZERO)
			var vel: Vector2 = p.get("vel", Vector2.ZERO)
			pos += vel * delta
			vel.x *= maxf(0.0, 1.0 - 2.6 * delta)
			vel.y -= 18.0 * delta
			p["pos"] = pos
			p["vel"] = vel
			any_alive = true
	if is_instance_valid(_dust_layer) and (any_alive or not _dust_particles.is_empty()):
		_dust_layer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _skip_ready or _transitioning:
		return
	var skip := false
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		skip = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip = true
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_ESCAPE:
			skip = true

	if skip:
		get_viewport().set_input_as_handled()
		_go_to_main_menu()


func _build_scene(vp: Vector2) -> void:
	# 1. Latar studio gelap matching warna logo (#1E1E1E)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = BG_COLOR
	add_child(bg)

	# 2. Cahaya halo surgawi lembut di belakang bangunan pilar
	_glow_aura = _RadialGlow.new()
	_glow_aura.position = Vector2(vp.x * 0.5, vp.y * 0.44)
	_glow_aura.modulate.a = 0.0
	add_child(_glow_aura)

	# 3. Kontainer logo terpusat (1000x1000 diskalakan rapi)
	var box_sz := Vector2(1000.0, 1000.0) * LOGO_SCALE
	_logo_root = Control.new()
	_logo_root.size = box_sz
	_logo_root.position = (vp - box_sz) * 0.5
	_logo_root.pivot_offset = box_sz * 0.5
	add_child(_logo_root)

	# Ekstrak tekstur logo piksel & bersihkan latar belakang #1E1E1E jadi transparan
	var src_img := _load_transparent_logo_image()
	var gleam_shader := Shader.new()
	gleam_shader.code = PILLAR_GLEAM_SHADER

	# 3 Pilar Batu Pixel-Art dengan shader kilau ter-masking (tanpa kotak/garis nyasar!)
	for i in range(PILLAR_RECTS.size()):
		var r: Rect2i = PILLAR_RECTS[i]
		var tex := _crop_texture(src_img, r)
		var screen_pos := Vector2(r.position) * LOGO_SCALE
		var screen_sz := Vector2(r.size) * LOGO_SCALE
		_pillar_rects_screen.append(Rect2(screen_pos, screen_sz))

		var clip_box := Control.new()
		clip_box.position = screen_pos
		clip_box.size = screen_sz
		clip_box.clip_contents = true
		clip_box.pivot_offset = Vector2(screen_sz.x * 0.5, screen_sz.y)
		_logo_root.add_child(clip_box)
		_pillar_wraps.append(clip_box)

		var mat := ShaderMaterial.new()
		mat.shader = gleam_shader
		mat.set_shader_parameter("gleam_pos", -0.6)
		_pillar_mats.append(mat)

		var tr := TextureRect.new()
		tr.texture = tex
		tr.material = mat
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = screen_sz
		tr.position = Vector2(0.0, screen_sz.y + 12.0)
		tr.modulate.a = 0.0
		clip_box.add_child(tr)
		_pillar_sprites.append(tr)

	# Lapisan partikel debu batu piksel halus di pangkal pilar
	_dust_layer = _DustCanvas.new()
	_dust_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dust_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dust_layer.particles = _dust_particles
	_logo_root.add_child(_dust_layer)

	# Teks pixel-art "ForEach() Dev." dari asset studio asli
	var text_tex := _crop_texture(src_img, TEXT_RECT)
	_text_sprite = TextureRect.new()
	_text_sprite.texture = text_tex
	_text_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_text_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_text_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_text_sprite.size = Vector2(TEXT_RECT.size) * LOGO_SCALE
	_text_sprite.position = Vector2(TEXT_RECT.position) * LOGO_SCALE + Vector2(0.0, 14.0)
	_text_sprite.modulate.a = 0.0
	_logo_root.add_child(_text_sprite)

	# Petunjuk lewati halus di pojok kanan bawah
	_skip_lbl = Label.new()
	_skip_lbl.text = "[Spasi / Klik] Lewati"
	_skip_lbl.anchor_left = 1.0
	_skip_lbl.anchor_top = 1.0
	_skip_lbl.anchor_right = 1.0
	_skip_lbl.anchor_bottom = 1.0
	_skip_lbl.offset_left = -210.0
	_skip_lbl.offset_top = -38.0
	_skip_lbl.offset_right = -20.0
	_skip_lbl.offset_bottom = -14.0
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_lbl.add_theme_font_size_override("font_size", 12)
	_skip_lbl.add_theme_color_override("font_color", Color(0.62, 0.62, 0.65, 0.72))
	_skip_lbl.modulate.a = 0.0
	add_child(_skip_lbl)

	# Tirai hitam untuk fade-in pembuka dan fade-out menuju Main Menu
	_fade_curtain = ColorRect.new()
	_fade_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_curtain.color = Color(0.04, 0.04, 0.05, 1.0)
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_curtain)


func _start_intro_sequence() -> void:
	var seq := create_tween()

	# 1. Buka tirai hitam lembut (0.0s - 0.55s)
	seq.set_parallel(true)
	seq.tween_property(_fade_curtain, "modulate:a", 0.0, 0.55)
	seq.tween_property(_glow_aura, "modulate:a", 0.55, 1.15)
	seq.tween_callback(func(): _skip_ready = true).set_delay(0.30)

	# 2. Bangun 3 pilar batu satu per satu naik dari dasar (kiri -> tengah -> kanan) + SFX beton naik
	var delays: Array[float] = [0.38, 0.72, 1.06]
	for i in range(3):
		var d: float = delays[i]
		var tr := _pillar_sprites[i]
		var wrap := _pillar_wraps[i]
		var pr: Rect2 = _pillar_rects_screen[i]

		seq.tween_callback(func():
			AudioManager.play_sfx("stone_rise", -7.0, 0.04)
		).set_delay(d)
		seq.tween_property(tr, "position:y", 0.0, 0.48).set_delay(d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		seq.tween_property(tr, "modulate:a", 1.0, 0.24).set_delay(d)
		seq.tween_property(wrap, "scale", Vector2(1.05, 0.95), 0.09).set_delay(d + 0.44)
		seq.tween_property(wrap, "scale", Vector2.ONE, 0.15).set_delay(d + 0.53).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		seq.tween_callback(_on_pillar_locked.bind(i, Vector2(pr.position.x + pr.size.x * 0.5, pr.position.y + pr.size.y))).set_delay(d + 0.43)

	# 3. Kilau emas lembut menyapu DI DALAM pilar + efek paduan suara "Aaaaah~" (God meme) + teks ForEach() Dev.
	var target_txt_y := float(TEXT_RECT.position.y) * LOGO_SCALE
	for i in range(3):
		var mat := _pillar_mats[i]
		var gd := 1.66 + float(i) * 0.11
		seq.tween_method(func(v: float): mat.set_shader_parameter("gleam_pos", v), -0.5, 1.6, 0.65).set_delay(gd).set_trans(Tween.TRANS_SINE)

	seq.tween_property(_glow_aura, "modulate:a", 1.15, 0.65).set_delay(1.66).set_trans(Tween.TRANS_CUBIC)
	seq.tween_property(_glow_aura, "scale", Vector2(1.12, 1.12), 0.85).set_delay(1.66).set_trans(Tween.TRANS_SINE)
	seq.tween_property(_text_sprite, "position:y", target_txt_y, 0.54).set_delay(1.74).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	seq.tween_property(_text_sprite, "modulate:a", 1.0, 0.40).set_delay(1.74)
	seq.tween_callback(func():
		AudioManager.play_sfx("angel_choir", -5.5, 0.0)
	).set_delay(1.68)

	seq.tween_property(_skip_lbl, "modulate:a", 1.0, 0.45).set_delay(0.75)

	# 4. Tahan lebih lama agar logo & "Aaaaah~" terasa megah sebelum fade lembut ke Main Menu
	seq.set_parallel(false)
	seq.tween_interval(3.85)
	seq.tween_callback(_go_to_main_menu)


func _on_pillar_locked(idx: int, base_center: Vector2) -> void:
	# Debu batu piksel halus di pangkal pilar saat berdiri kokoh
	for k in range(8):
		var side := -1.0 if (k % 2 == 0) else 1.0
		_dust_particles.append({
			"pos": base_center + Vector2(randf_range(-18.0, 18.0), randf_range(-6.0, 2.0)),
			"vel": Vector2(side * randf_range(28.0, 74.0), randf_range(-28.0, -6.0)),
			"size": randf_range(3.0, 5.5),
			"life": 0.0,
			"max_life": randf_range(0.45, 0.72),
			"col": Color(0.76, 0.77, 0.80, 0.72),
		})
	var _unused := idx


func _go_to_main_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	_skip_ready = false

	var out_tw := create_tween().set_parallel(true)
	out_tw.tween_property(_logo_root, "scale", Vector2(1.04, 1.04), 1.05).set_trans(Tween.TRANS_SINE)
	out_tw.tween_property(_logo_root, "modulate:a", 0.0, 0.95).set_trans(Tween.TRANS_SINE)
	out_tw.tween_property(_glow_aura, "modulate:a", 0.0, 0.90).set_trans(Tween.TRANS_SINE)
	out_tw.tween_property(_fade_curtain, "modulate:a", 1.0, 1.00).set_trans(Tween.TRANS_SINE)
	out_tw.tween_property(_skip_lbl, "modulate:a", 0.0, 0.35)
	out_tw.chain().tween_callback(func():
		GameManager.transition_to_scene(MAIN_MENU_PATH, 0.0, 0.60, false)
	)


func _load_transparent_logo_image() -> Image:
	var tex := load(LOGO_PATH) as Texture2D
	if tex == null:
		return Image.create(1000, 1000, false, Image.FORMAT_RGBA8)
	var img := tex.get_image()
	if img == null:
		return Image.create(1000, 1000, false, Image.FORMAT_RGBA8)
	img = img.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var bg_col := img.get_pixel(0, 0)
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var dr := absf(c.r - bg_col.r)
			var dg := absf(c.g - bg_col.g)
			var db := absf(c.b - bg_col.b)
			if dr < 0.035 and dg < 0.035 and db < 0.035:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
	return img


func _crop_texture(src: Image, region: Rect2i) -> ImageTexture:
	var sub := src.get_region(region)
	return ImageTexture.create_from_image(sub)


class _RadialGlow extends Control:
	func _draw() -> void:
		var steps := 56
		for step in range(steps, 0, -1):
			var t := float(step) / float(steps)
			var r := 330.0 * t
			var a := pow(1.0 - t, 2.2) * 0.036
			draw_circle(Vector2.ZERO, r, Color(0.96, 0.92, 0.80, a))


class _DustCanvas extends Control:
	var particles: Array[Dictionary] = []

	func _draw() -> void:
		for p in particles:
			var life: float = float(p.get("life", 0.0))
			var max_life: float = float(p.get("max_life", 1.0))
			if life >= max_life:
				continue
			var pos: Vector2 = p.get("pos", Vector2.ZERO)
			var sz: float = float(p.get("size", 4.0))
			var col: Color = p.get("col", Color.WHITE)
			var a := (1.0 - life / max_life) * col.a
			draw_rect(Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(col.r, col.g, col.b, a))
