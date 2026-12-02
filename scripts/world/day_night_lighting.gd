class_name DayNightLighting
extends Node
## Siklus pencahayaan 4 fase (PAGI, SIANG, SORE, MALAM) menggunakan
## DirectionalLight3D berbayang siluet real-time + contact shadow kaki + lampu malam.

const SUN_SHADOW_TEX := preload("res://assets/art/ui/shadow_blob.svg")

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var player: Node

var _shadows: Array[Dictionary] = []
var _night_lights: Array[Dictionary] = []
var _current_phase: String = "PAGI"
var _phase_tween: Tween


func setup(p_env: WorldEnvironment, p_sun: DirectionalLight3D, p_player: Node) -> void:
	world_env = p_env
	sun_light = p_sun
	player = p_player


func register_shadow(shadow: Sprite3D, base_pos: Vector3, base_scale: Vector3, stretch_weight: float = 1.0) -> void:
	if shadow == null or not is_instance_valid(shadow):
		return
	shadow.axis = Vector3.AXIS_Y
	shadow.rotation_degrees = Vector3.ZERO
	shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	shadow.shaded = false
	shadow.render_priority = 2
	shadow.texture = SUN_SHADOW_TEX
	shadow.position = Vector3(base_pos.x, 0.025, base_pos.z)
	shadow.scale = base_scale
	_shadows.append({
		"node": shadow,
		"base_pos": Vector3(base_pos.x, 0.025, base_pos.z),
		"base_scale": base_scale,
		"weight": stretch_weight,
	})


func register_night_light(light: OmniLight3D, pool: Sprite3D, base_energy: float = 2.0) -> void:
	_night_lights.append({
		"light": light,
		"pool": pool,
		"energy": base_energy,
	})


func get_current_phase() -> String:
	return _current_phase


func apply_phase(phase: String, immediate: bool = false) -> void:
	_current_phase = phase.to_upper()
	var dur := 0.0 if immediate else 0.9

	var amb_color := Color(0.92, 0.95, 0.92, 1.0)
	var amb_energy := 0.66
	var bg_color := Color(0.58, 0.80, 0.95, 1.0)
	var sun_rot := Vector3(-40.0, -34.0, 0.0)
	var sun_col := Color(1.0, 0.94, 0.80, 1.0)
	var sun_energy := 0.36
	var sun_shadow_op := 0.62
	var sh_offset := Vector3(-0.18, 0.0, -0.10)
	var sh_alpha := 0.86
	var light_factor := 0.0

	match _current_phase:
		"PAGI":
			amb_color = Color(0.88, 0.92, 0.87, 1.0)
			amb_energy = 0.58
			bg_color = Color(0.54, 0.74, 0.86, 1.0)
			sun_rot = Vector3(-38.0, -36.0, 0.0)
			sun_col = Color(1.0, 0.93, 0.78, 1.0)
			sun_energy = 0.36
			sun_shadow_op = 0.70
			sh_offset = Vector3(-0.18, 0.0, -0.10)
			sh_alpha = 0.86
			light_factor = 0.0
		"SIANG":
			amb_color = Color(0.90, 0.91, 0.86, 1.0)
			amb_energy = 0.54
			bg_color = Color(0.50, 0.68, 0.80, 1.0)
			sun_rot = Vector3(-56.0, -18.0, 0.0)
			sun_col = Color(1.0, 0.95, 0.84, 1.0)
			sun_energy = 0.34
			sun_shadow_op = 0.72
			sh_offset = Vector3(-0.08, 0.0, -0.06)
			sh_alpha = 0.90
			light_factor = 0.0
		"SORE":
			amb_color = Color(0.92, 0.76, 0.62, 1.0)
			amb_energy = 0.52
			bg_color = Color(0.80, 0.56, 0.44, 1.0)
			sun_rot = Vector3(-31.0, 38.0, 0.0)
			sun_col = Color(1.0, 0.72, 0.44, 1.0)
			sun_energy = 0.40
			sun_shadow_op = 0.70
			sh_offset = Vector3(0.22, 0.0, -0.10)
			sh_alpha = 0.86
			light_factor = 0.35
		"MALAM":
			amb_color = Color(0.38, 0.46, 0.72, 1.0)
			amb_energy = 0.34
			bg_color = Color(0.08, 0.11, 0.22, 1.0)
			sun_rot = Vector3(-50.0, 18.0, 0.0)
			sun_col = Color(0.55, 0.68, 0.95, 1.0)
			sun_energy = 0.14
			sun_shadow_op = 0.40
			sh_offset = Vector3(0.06, 0.0, -0.05)
			sh_alpha = 0.62
			light_factor = 1.0

	if is_instance_valid(player) and player.has_method("set_night_lantern"):
		player.set_night_lantern(_current_phase == "MALAM")

	if _phase_tween != null and is_instance_valid(_phase_tween):
		_phase_tween.kill()

	if dur <= 0.01:
		_apply_instant(amb_color, amb_energy, bg_color, sun_rot, sun_col, sun_energy, sun_shadow_op, sh_offset, sh_alpha, light_factor)
		return

	_phase_tween = create_tween().set_parallel(true)
	if is_instance_valid(world_env) and world_env.environment != null:
		var env := world_env.environment
		_phase_tween.tween_property(env, "ambient_light_color", amb_color, dur)
		_phase_tween.tween_property(env, "ambient_light_energy", amb_energy, dur)
		_phase_tween.tween_property(env, "background_color", bg_color, dur)

	if is_instance_valid(sun_light):
		_phase_tween.tween_property(sun_light, "rotation_degrees", sun_rot, dur)
		_phase_tween.tween_property(sun_light, "light_color", sun_col, dur)
		_phase_tween.tween_property(sun_light, "light_energy", sun_energy, dur)
		_phase_tween.tween_property(sun_light, "shadow_opacity", sun_shadow_op, dur)

	for item in _shadows:
		var node: Sprite3D = item["node"]
		if not is_instance_valid(node):
			continue
		var w: float = item["weight"]
		var target_pos: Vector3 = (item["base_pos"] as Vector3) + sh_offset * w
		_phase_tween.tween_property(node, "position", target_pos, dur)
		_phase_tween.tween_property(node, "modulate:a", sh_alpha, dur)

	for nl in _night_lights:
		var light: OmniLight3D = nl["light"]
		var pool: Sprite3D = nl["pool"]
		var base_e: float = nl["energy"]
		if is_instance_valid(light):
			light.visible = light_factor > 0.02
			_phase_tween.tween_property(light, "light_energy", base_e * light_factor, dur)
		if is_instance_valid(pool):
			pool.visible = light_factor > 0.02
			_phase_tween.tween_property(pool, "modulate:a", 0.50 * light_factor, dur)


func _apply_instant(
	amb_color: Color,
	amb_energy: float,
	bg_color: Color,
	sun_rot: Vector3,
	sun_col: Color,
	sun_energy: float,
	sun_shadow_op: float,
	sh_offset: Vector3,
	sh_alpha: float,
	light_factor: float
) -> void:
	if is_instance_valid(world_env) and world_env.environment != null:
		var env := world_env.environment
		env.ambient_light_color = amb_color
		env.ambient_light_energy = amb_energy
		env.background_color = bg_color

	if is_instance_valid(sun_light):
		sun_light.rotation_degrees = sun_rot
		sun_light.light_color = sun_col
		sun_light.light_energy = sun_energy
		sun_light.shadow_opacity = sun_shadow_op

	for item in _shadows:
		var node: Sprite3D = item["node"]
		if not is_instance_valid(node):
			continue
		var w: float = item["weight"]
		node.position = (item["base_pos"] as Vector3) + sh_offset * w
		node.modulate.a = sh_alpha

	for nl in _night_lights:
		var light: OmniLight3D = nl["light"]
		var pool: Sprite3D = nl["pool"]
		var base_e: float = nl["energy"]
		if is_instance_valid(light):
			light.visible = light_factor > 0.02
			light.light_energy = base_e * light_factor
		if is_instance_valid(pool):
			pool.visible = light_factor > 0.02
			pool.modulate.a = 0.50 * light_factor
