class_name RakaStatusVFX
extends Node3D
## Efek visual (partikel kilau, cincin aura tenang, teks melayang, & kilas warna) di sekitar Raka
## setiap kali Stres berkurang/bertambah atau Semangat meningkat agar perubahan terasa nyata.

const RING_TEX := preload("res://assets/art/props/prop_light_pool.svg")
const WORLD_FONT := preload("res://assets/fonts/FredokaSemiBold.ttf")

static var _star_tex: ImageTexture = null

var _player_sprite: Sprite3D
var _last_stress: int = 85
var _last_energy: int = 90
var _ready_delay: float = 0.45
var _mood_cooldown: float = 0.0


func setup(p_sprite: Sprite3D) -> void:
	_player_sprite = p_sprite
	_last_stress = GameManager.stress
	_last_energy = GameManager.energy
	_ready_delay = 0.45
	if not GameManager.stress_changed.is_connected(_on_stress_changed):
		GameManager.stress_changed.connect(_on_stress_changed)
	if not GameManager.energy_changed.is_connected(_on_energy_changed):
		GameManager.energy_changed.connect(_on_energy_changed)


func _exit_tree() -> void:
	if GameManager.stress_changed.is_connected(_on_stress_changed):
		GameManager.stress_changed.disconnect(_on_stress_changed)
	if GameManager.energy_changed.is_connected(_on_energy_changed):
		GameManager.energy_changed.disconnect(_on_energy_changed)


func _process(delta: float) -> void:
	if _mood_cooldown > 0.0:
		_mood_cooldown = maxf(0.0, _mood_cooldown - delta)
	if _ready_delay > 0.0:
		_ready_delay = maxf(0.0, _ready_delay - delta)
		_last_stress = GameManager.stress
		_last_energy = GameManager.energy


func _on_stress_changed(new_stress: int) -> void:
	var diff := new_stress - _last_stress
	_last_stress = new_stress
	if _ready_delay > 0.0 or diff == 0 or not is_visible_in_tree():
		return
	# Abaikan lompatan debug/reset drastis (> 25 poin)
	if abs(diff) > 25:
		return

	if diff < 0:
		play_relief_burst(abs(diff))
	else:
		play_tension_burst(diff)


func _on_energy_changed(new_energy: int) -> void:
	var diff := new_energy - _last_energy
	_last_energy = new_energy
	if _ready_delay > 0.0 or diff < 6 or not is_visible_in_tree():
		return
	if diff > 50 or _mood_cooldown > 0.0:
		return
	_mood_cooldown = 0.35
	play_mood_burst(diff)


func play_relief_burst(amount: int) -> void:
	# 1. Cincin aura mint-hijau mengembang jelas di bawah kaki Raka
	_spawn_ground_ring(Color(0.36, 0.98, 0.70, 0.90), 2.20, 1.05)
	_spawn_ground_ring(Color(0.82, 1.0, 0.78, 0.72), 1.55, 0.72)

	# 2. 16 partikel kilau tenang melayang naik memutari Raka (terlihat jelas di siang maupun malam)
	var palette: Array[Color] = [
		Color(0.42, 1.0, 0.70, 1.0),
		Color(0.55, 0.96, 1.0, 1.0),
		Color(1.0, 0.95, 0.56, 1.0),
	]
	for i in range(16):
		var col: Color = palette[i % palette.size()]
		var angle := (TAU / 16.0) * float(i) + randf_range(-0.22, 0.22)
		var rad := randf_range(0.38, 1.05)
		var start_p := Vector3(cos(angle) * rad, randf_range(0.22, 1.05), sin(angle) * rad * 0.65)
		var end_p := start_p + Vector3(cos(angle) * 0.35, randf_range(1.25, 2.05), sin(angle) * 0.18)
		_spawn_sparkle(start_p, end_p, col, randf_range(0.020, 0.030), randf_range(1.05, 1.55), i * 0.028)

	# 3. Teks melayang jelas di atas kepala Raka
	_spawn_floating_label("-%d Stres" % amount, Color(0.45, 1.0, 0.68, 1.0), Vector3(-0.18, 2.15, 0.22))

	# 4. Kilas warna segar lembut di sprite Raka
	_pulse_player_tint(Color(0.80, 1.18, 0.92, 1.0), 0.52)


func play_tension_burst(amount: int) -> void:
	_spawn_ground_ring(Color(0.96, 0.34, 0.30, 0.78), 1.75, 0.75)
	for i in range(8):
		var angle := (TAU / 8.0) * float(i) + randf_range(-0.2, 0.2)
		var start_p := Vector3(cos(angle) * 0.40, randf_range(0.7, 1.35), sin(angle) * 0.25)
		var end_p := start_p + Vector3(cos(angle) * 0.65, randf_range(0.45, 0.85), 0.0)
		_spawn_sparkle(start_p, end_p, Color(1.0, 0.40, 0.34, 1.0), 0.022, 0.85, i * 0.02)
	_spawn_floating_label("+%d Stres" % amount, Color(1.0, 0.44, 0.40, 1.0), Vector3(0.0, 2.25, 0.24))
	_pulse_player_tint(Color(1.22, 0.78, 0.76, 1.0), 0.42)


func play_mood_burst(amount: int) -> void:
	for i in range(8):
		var angle := (TAU / 8.0) * float(i) + 0.3
		var start_p := Vector3(cos(angle) * 0.50, randf_range(0.45, 1.15), sin(angle) * 0.3)
		var end_p := start_p + Vector3(0.0, randf_range(1.05, 1.65), 0.0)
		_spawn_sparkle(start_p, end_p, Color(1.0, 0.88, 0.30, 1.0), 0.020, 1.15, i * 0.035)
	_spawn_floating_label("+%d Semangat" % amount, Color(1.0, 0.91, 0.36, 1.0), Vector3(0.78, 2.38, 0.24))


func _spawn_ground_ring(col: Color, end_scale: float, duration: float) -> void:
	var ring := Sprite3D.new()
	ring.texture = RING_TEX
	ring.axis = Vector3.AXIS_Y
	ring.pixel_size = 0.017
	ring.position = Vector3(0.0, 0.055, 0.0)
	ring.scale = Vector3.ONE * 0.35
	ring.modulate = col
	ring.shaded = false
	ring.render_priority = 7
	add_child(ring)

	var tw := ring.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3.ONE * end_scale, duration)
	tw.tween_property(ring, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(ring.queue_free)


func _spawn_sparkle(start_pos: Vector3, end_pos: Vector3, col: Color, px_size: float, duration: float, delay: float) -> void:
	var sp := Sprite3D.new()
	sp.texture = _get_star_texture()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.pixel_size = px_size
	sp.position = start_pos
	sp.modulate = Color(col.r, col.g, col.b, 0.0)
	sp.scale = Vector3.ONE * 0.35
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 8
	add_child(sp)

	var tw := sp.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "position", end_pos, duration)
	tw.tween_property(sp, "scale", Vector3.ONE * 1.15, duration * 0.35)
	tw.tween_property(sp, "modulate:a", 0.96, duration * 0.22)
	tw.chain().set_parallel(true)
	tw.tween_property(sp, "scale", Vector3.ONE * 0.15, duration * 0.45)
	tw.tween_property(sp, "modulate:a", 0.0, duration * 0.45)
	tw.chain().tween_callback(sp.queue_free)


func _spawn_floating_label(text_str: String, col: Color, start_pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = text_str
	lbl.font = WORLD_FONT
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 42
	lbl.pixel_size = 0.0052
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.243, 0.173, 0.137, 0.96)
	lbl.modulate = col
	lbl.position = start_pos
	lbl.scale = Vector3.ONE * 0.35
	lbl.render_priority = 12
	add_child(lbl)

	var pop_tw := lbl.create_tween()
	pop_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tw.tween_property(lbl, "scale", Vector3.ONE * 1.0, 0.24)

	var drift_tw := lbl.create_tween().set_parallel(true)
	drift_tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drift_tw.tween_property(lbl, "position", start_pos + Vector3(0.0, 0.88, 0.0), 1.45)
	drift_tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.90)
	drift_tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.55).set_delay(0.90)
	drift_tw.chain().tween_callback(lbl.queue_free)


func _pulse_player_tint(target_col: Color, duration: float) -> void:
	if not is_instance_valid(_player_sprite):
		return
	var tw := _player_sprite.create_tween()
	tw.tween_property(_player_sprite, "modulate", target_col, duration * 0.30)
	tw.tween_property(_player_sprite, "modulate", Color.WHITE, duration * 0.70)


static func _get_star_texture() -> ImageTexture:
	if _star_tex != null:
		return _star_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(15.5, 15.5)
	for y in range(sz):
		for x in range(sz):
			var dx := absf(float(x) - center.x) / 14.0
			var dy := absf(float(y) - center.y) / 14.0
			var dist := sqrt(dx * dx + dy * dy)
			# Gabungan cahaya bulat lembut + bintang 4 sudut
			var glow := clampf(1.0 - dist * 1.15, 0.0, 1.0)
			var cross := clampf(1.0 - (minf(dx, dy) * 3.8 + maxf(dx, dy) * 0.95), 0.0, 1.0)
			var a := clampf(maxf(glow * glow * 0.85, cross), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex
