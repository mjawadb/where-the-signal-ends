extends CharacterBody3D
## Player 2.5D Controller (WASD + Interaksi [E])
## Menggunakan 2D Art Sprite3D (`mc_raka_office.svg`). Artist bisa langsung ganti tekstur di Inspector!

@export var move_speed: float = 4.2
@export var can_sprint: bool = false
@export var sprint_multiplier: float = 1.52
@export var custom_texture: Texture2D
@export var sprite_pixel_size: float = 0.0050
@export var sprite_base_y: float = 0.94
@export var sprite_shaded: bool = false
@export var default_surface: String = "grass"

@onready var sprite: Sprite3D = $Sprite3D
@onready var shadow_sprite: Sprite3D = $ShadowBlob
@onready var interaction_area: Area3D = $InteractionArea

var _surface_sampler: Callable = Callable()

var _walk_time: float = 0.0
var _step_cooldown: float = 0.0
var _base_sprite_y: float = 0.92
var _nearby_interactables: Array[Node] = []
var _current_target: Node = null
var _lantern_light: OmniLight3D = null
var _lantern_pool: Sprite3D = null
var _is_sprinting: bool = false
var _sprint_drain_accum: float = 0.0


func _ready() -> void:
	sprite.pixel_size = sprite_pixel_size
	sprite.position.y = sprite_base_y
	sprite.shaded = sprite_shaded
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_base_sprite_y = sprite_base_y
	if custom_texture != null:
		sprite.texture = custom_texture

	interaction_area.area_entered.connect(_on_interact_area_entered)
	interaction_area.area_exited.connect(_on_interact_area_exited)

	var status_vfx := RakaStatusVFX.new()
	status_vfx.name = "RakaStatusVFX"
	add_child(status_vfx)
	status_vfx.setup(sprite)


func set_character_texture(tex: Texture2D, px_size: float = 0.0050) -> void:
	if tex != null and is_instance_valid(sprite):
		sprite.texture = tex
		sprite.pixel_size = px_size


func set_surface_sampler(cb: Callable) -> void:
	_surface_sampler = cb


func get_shadow_node() -> Sprite3D:
	return shadow_sprite


func set_night_lantern(enabled: bool) -> void:
	if _lantern_light == null:
		_lantern_light = OmniLight3D.new()
		_lantern_light.name = "PlayerNightLantern"
		_lantern_light.position = Vector3(0.0, 1.35, 0.25)
		_lantern_light.light_color = Color(1.0, 0.84, 0.54, 1.0)
		_lantern_light.light_energy = 1.45
		_lantern_light.omni_range = 8.5
		_lantern_light.omni_attenuation = 1.25
		add_child(_lantern_light)
	if _lantern_pool == null:
		_lantern_pool = Sprite3D.new()
		_lantern_pool.name = "PlayerLanternPool"
		_lantern_pool.texture = load("res://assets/art/props/prop_light_pool.svg")
		_lantern_pool.pixel_size = 0.019
		_lantern_pool.position = Vector3(0.0, 0.028, 0.0)
		_lantern_pool.axis = Vector3.AXIS_Y
		_lantern_pool.modulate = Color(1.0, 0.9, 0.65, 0.44)
		_lantern_pool.shaded = false
		_lantern_pool.render_priority = 3
		add_child(_lantern_pool)
	_lantern_light.visible = enabled
	_lantern_pool.visible = enabled


func _physics_process(delta: float) -> void:
	if GameManager.is_ui_locked:
		velocity = Vector3.ZERO
		_animate_idle(delta)
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_vec := Vector3(input_dir.x, 0.0, input_dir.y)

	if move_vec.length() > 0.01:
		move_vec = move_vec.normalized()
		var low_mood := GameManager.is_low_mood()
		_is_sprinting = can_sprint and not low_mood and Input.is_key_pressed(KEY_SHIFT)
		var spd := move_speed * (sprint_multiplier if _is_sprinting else (0.78 if low_mood else 1.0))
		if _is_sprinting:
			_sprint_drain_accum += 3.5 * delta
			if _sprint_drain_accum >= 1.0:
				var drop := int(floor(_sprint_drain_accum))
				_sprint_drain_accum -= float(drop)
				GameManager.change_energy(-drop)
		velocity.x = move_vec.x * spd
		velocity.z = move_vec.z * spd

		if absf(move_vec.x) > 0.05:
			sprite.flip_h = move_vec.x < 0.0

		_animate_walk(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 10.0 * delta)
		_animate_idle(delta)

	move_and_slide()
	_update_nearest_interactable()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_ui_locked:
		return
	if event.is_action_pressed("interact") and is_instance_valid(_current_target):
		if _current_target.has_method("trigger_interact"):
			get_viewport().set_input_as_handled()
			_current_target.trigger_interact()


func _animate_walk(delta: float) -> void:
	_walk_time += delta * (14.2 if _is_sprinting else 10.5)
	sprite.position.y = _base_sprite_y + absf(sin(_walk_time)) * (0.10 if _is_sprinting else 0.085)
	sprite.rotation_degrees.z = sin(_walk_time) * (4.8 if _is_sprinting else 3.8)

	_step_cooldown -= delta
	if _step_cooldown <= 0.0:
		var surf := default_surface
		if _surface_sampler.is_valid():
			surf = str(_surface_sampler.call(global_position))
		AudioManager.play_footstep(surf)
		_step_cooldown = 0.23 if _is_sprinting else 0.33


func _animate_idle(delta: float) -> void:
	_step_cooldown = 0.09
	_walk_time += delta * 2.4
	sprite.position.y = lerpf(sprite.position.y, _base_sprite_y + sin(_walk_time) * 0.015, 10.0 * delta)
	sprite.rotation_degrees.z = lerpf(sprite.rotation_degrees.z, 0.0, 12.0 * delta)


func _on_interact_area_entered(area: Area3D) -> void:
	if area.has_method("trigger_interact") and not _nearby_interactables.has(area):
		_nearby_interactables.append(area)


func _on_interact_area_exited(area: Area3D) -> void:
	if _nearby_interactables.has(area):
		_nearby_interactables.erase(area)
		if area.has_method("set_highlighted"):
			area.set_highlighted(false)
	if _current_target == area:
		_current_target = null


func _update_nearest_interactable() -> void:
	var best: Node = null
	var best_dist := INF

	for i in range(_nearby_interactables.size() - 1, -1, -1):
		var item := _nearby_interactables[i]
		if not is_instance_valid(item) or not item.visible:
			_nearby_interactables.remove_at(i)
			continue
		if item.has_method("can_interact") and not item.can_interact():
			if item.has_method("set_highlighted"):
				item.set_highlighted(false)
			continue
		var d := global_position.distance_squared_to(item.global_position)
		if d < best_dist:
			best_dist = d
			best = item

	if _current_target != best:
		if is_instance_valid(_current_target) and _current_target.has_method("set_highlighted"):
			_current_target.set_highlighted(false)
		_current_target = best
		if is_instance_valid(_current_target) and _current_target.has_method("set_highlighted"):
			_current_target.set_highlighted(true)
