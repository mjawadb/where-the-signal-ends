class_name WorldAtmosphere
extends Node
## Atmosfer visual Main World: post-process painterly (bayangan awan melayang, grading sage/krem,
## kabut jarak, bloom lembut, tekstur kertas) di layer 5 (di bawah HUD) + goyangan angin pepohonan.
## Preset per fase ada di AtmospherePresets (scripts/world/atmosphere_presets.gd).

const ATMO_SHADER := preload("res://shaders/world_atmosphere.gdshader")
const FOLIAGE_WIND_SHADER := preload("res://shaders/foliage_wind.gdshader")
const PRESETS := preload("res://scripts/world/atmosphere_presets.gd")

var _shader_mat: ShaderMaterial
var _phase_tween: Tween
var _stress_tween: Tween
var _elapsed: float = 0.0
var _sway_nodes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _current_phase: String = "PAGI"
var _is_interior: bool = false
var _fixed_preset: String = ""


func setup(_p_player: Node3D, _parent_3d: Node3D) -> void:
	_rng.randomize()
	_build_shader_layer()


func register_sway_sprite(sp: Sprite3D, amplitude: float = 1.6, trunk_cutoff: float = 0.56) -> void:
	if sp == null or not is_instance_valid(sp) or sp.texture == null:
		return
	# Gunakan shader angin khusus daun: batang bawah diam 100%, hanya tajuk daun atas yang bergoyang!
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE_WIND_SHADER
	mat.set_shader_parameter("albedo_tex", sp.texture)
	mat.set_shader_parameter("trunk_cutoff", clampf(trunk_cutoff, 0.15, 0.96))
	mat.set_shader_parameter("sway_amount", clampf(amplitude * 0.011, 0.006, 0.032))
	mat.set_shader_parameter("flutter_amount", clampf(amplitude * 0.0032, 0.002, 0.010))
	mat.set_shader_parameter("wind_speed", _rng.randf_range(1.15, 1.75))
	mat.set_shader_parameter("wind_phase", _rng.randf_range(0.0, TAU))
	sp.material_override = mat


func _build_shader_layer() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WorldAtmosphereLayer"
	layer.layer = 5 # Di bawah HUD (layer 10) agar UI tetap tajam!
	add_child(layer)

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = ATMO_SHADER
	rect.material = _shader_mat
	layer.add_child(rect)

	# Inisialisasi semua uniform eksplisit agar tween tidak berangkat dari nilai null
	_shader_mat.set_shader_parameter("stress_mood", 0.0)
	_shader_mat.set_shader_parameter("dizzy_amount", 0.0)
	_apply_preset(_current_phase, 0.0)


func set_fixed_preset(preset_name: String) -> void:
	_fixed_preset = preset_name.to_upper()
	if _shader_mat != null:
		_apply_preset(_fixed_preset, 0.0)


func apply_phase(phase: String, immediate: bool = false) -> void:
	if _shader_mat == null or _fixed_preset != "":
		return
	_current_phase = phase.to_upper()
	var target_preset := _get_interior_preset_for_phase(_current_phase) if _is_interior else _current_phase
	_apply_preset(target_preset, 0.0 if immediate else 0.95)


func _get_interior_preset_for_phase(phase: String) -> String:
	match phase.to_upper():
		"MALAM":
			return "INTERIOR_MALAM"
		"SORE":
			return "INTERIOR_SORE"
		_:
			return "INTERIOR_DAY"


func _apply_preset(preset_name: String, dur: float) -> void:
	var preset: Dictionary = PRESETS.get_preset(preset_name)
	if _phase_tween != null and is_instance_valid(_phase_tween):
		_phase_tween.kill()

	if dur <= 0.01:
		for key in preset:
			_shader_mat.set_shader_parameter(str(key), preset[key])
		return

	_phase_tween = create_tween().set_parallel(true)
	_phase_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for key in preset:
		_phase_tween.tween_property(_shader_mat, "shader_parameter/" + str(key), preset[key], dur)


func set_stress_mood(level: float, duration: float = 0.9, dizzy: float = 0.0) -> void:
	if _shader_mat == null:
		return
	var target := clampf(level, 0.0, 1.0)
	var target_dizzy := clampf(dizzy, 0.0, 1.0)
	if _stress_tween != null and is_instance_valid(_stress_tween):
		_stress_tween.kill()
	if duration <= 0.01:
		_shader_mat.set_shader_parameter("stress_mood", target)
		_shader_mat.set_shader_parameter("dizzy_amount", target_dizzy)
		return
	_stress_tween = create_tween().set_parallel(true)
	_stress_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stress_tween.tween_property(_shader_mat, "shader_parameter/stress_mood", target, duration)
	_stress_tween.tween_property(_shader_mat, "shader_parameter/dizzy_amount", target_dizzy, duration)


func _process(delta: float) -> void:
	_elapsed += delta
	for item in _sway_nodes:
		var sp: Sprite3D = item["sprite"]
		if is_instance_valid(sp):
			sp.rotation_degrees.z = sin(_elapsed * float(item["speed"]) + float(item["seed"])) * float(item["amp"])
	_update_camera_uniforms()


func _update_camera_uniforms() -> void:
	if _shader_mat == null or _fixed_preset != "":
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return

	# Kamera ortogonal = sedang di dalam Kabin -> pakai grading interior sesuai fase (siang/sore/malam!)
	var interior: bool = cam.projection == Camera3D.PROJECTION_ORTHOGONAL
	if interior != _is_interior:
		_is_interior = interior
		var target := _get_interior_preset_for_phase(_current_phase) if interior else _current_phase
		_apply_preset(target, 0.55)
	if interior:
		return

	var b: Basis = cam.global_transform.basis
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_shader_mat.set_shader_parameter("cam_pos", cam.global_position)
	_shader_mat.set_shader_parameter("cam_right", b.x.normalized())
	_shader_mat.set_shader_parameter("cam_up", b.y.normalized())
	_shader_mat.set_shader_parameter("cam_forward", -b.z.normalized())
	_shader_mat.set_shader_parameter("cam_tan_half_fov", tan(deg_to_rad(cam.fov) * 0.5))
	_shader_mat.set_shader_parameter("cam_aspect", vp_size.x / maxf(1.0, vp_size.y))
