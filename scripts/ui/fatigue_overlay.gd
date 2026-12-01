extends CanvasLayer
## Efek layar kecapean (burnout). Intensitas mengikuti Stres; sesekali "kedip ngantuk".

@onready var rect: ColorRect = $FatigueRect

var _mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _blink_timer: float = 6.0
var _target_intensity: float = 1.0
var _intensity_tween: Tween


func _ready() -> void:
	_rng.randomize()
	_mat = rect.material as ShaderMaterial
	GameManager.stress_changed.connect(_on_stress_changed)
	_target_intensity = _stress_to_intensity(GameManager.stress)
	_mat.set_shader_parameter("intensity", _target_intensity)
	_mat.set_shader_parameter("eyelid", 0.0)
	_blink_timer = _rng.randf_range(5.0, 8.0)


func _stress_to_intensity(stress_val: int) -> float:
	return clampf((float(stress_val) - 20.0) / 65.0, 0.0, 1.0)


func _on_stress_changed(new_stress: int) -> void:
	_target_intensity = _stress_to_intensity(new_stress)
	if _intensity_tween and _intensity_tween.is_valid():
		_intensity_tween.kill()
	_intensity_tween = create_tween()
	_intensity_tween.tween_property(_mat, "shader_parameter/intensity", _target_intensity, 0.8)


func _process(delta: float) -> void:
	if _target_intensity < 0.4:
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = _rng.randf_range(7.0, 12.0)
		_play_drowsy_blink()


func _play_drowsy_blink() -> void:
	var tw := create_tween()
	tw.tween_property(_mat, "shader_parameter/eyelid", 0.6, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.15)
	tw.tween_property(_mat, "shader_parameter/eyelid", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
