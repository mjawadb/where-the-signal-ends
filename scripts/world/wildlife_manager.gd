class_name WildlifeManager
extends Node
## Menggerakkan anak-anak desa yang bermain di alun-alun, kelinci hutan yang melompat,
## rusa yang berjalan santai di hutan utara, dan kunang-kunang malam.

const TEX_RABBIT := preload("res://assets/art/characters/animal_rabbit.png")
const TEX_DEER := preload("res://assets/art/characters/animal_deer.png")
const TEX_KID_BIMA := preload("res://assets/art/characters/npc_kid_bima.svg")
const TEX_KID_RANI := preload("res://assets/art/characters/npc_kid_rani.svg")
const TEX_LIGHT_POOL := preload("res://assets/art/props/prop_light_pool.svg")

var _rabbits: Array[Dictionary] = []
var _deers: Array[Dictionary] = []
var _kids: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _is_night: bool = false
var _elapsed: float = 0.0


func populate(lighting: DayNightLighting) -> void:
	_spawn_playing_kids(lighting)
	_spawn_rabbits(lighting)
	_spawn_deers(lighting)
	_spawn_fireflies()


func set_phase(phase: String) -> void:
	_is_night = (phase.to_upper() == "MALAM")
	for k in _kids:
		var root: Node3D = k["root"]
		if is_instance_valid(root):
			root.visible = not _is_night
	for f in _fireflies:
		var sp: Sprite3D = f["sprite"]
		if is_instance_valid(sp):
			sp.visible = _is_night


func _process(delta: float) -> void:
	_elapsed += delta
	_update_kids(delta)
	_update_rabbits(delta)
	_update_deers(delta)
	if _is_night:
		_update_fireflies(delta)


func _spawn_playing_kids(lighting: DayNightLighting) -> void:
	var kid_specs := [
		{"name": "KidBimaAmbient", "tex": TEX_KID_BIMA, "center": Vector3(5.2, 0.0, 37.8), "rx": 2.4, "rz": 1.5, "phase": 0.0, "speed": 1.30},
		{"name": "KidRaniAmbient", "tex": TEX_KID_RANI, "center": Vector3(5.8, 0.0, 38.2), "rx": 2.2, "rz": 1.6, "phase": 2.7, "speed": 1.38},
	]
	for spec in kid_specs:
		var root := Node3D.new()
		root.name = spec["name"]
		root.position = spec["center"]
		add_child(root)

		var sp := Sprite3D.new()
		sp.texture = spec["tex"]
		sp.pixel_size = 0.0038
		sp.position = Vector3(0.0, 0.58, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		root.add_child(sp)

		var sh := Sprite3D.new()
		sh.pixel_size = 0.0052
		root.add_child(sh)
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), Vector3(0.85, 1.0, 0.85), 0.55)

		_kids.append({
			"root": root,
			"sprite": sp,
			"center": spec["center"],
			"rx": spec["rx"],
			"rz": spec["rz"],
			"phase": spec["phase"],
			"speed": spec["speed"],
		})


func _spawn_rabbits(lighting: DayNightLighting) -> void:
	var anchors: Array[Vector3] = [
		Vector3(-18.0, 0.0, -24.0),
		Vector3(-30.0, 0.0, -34.0),
		Vector3(-8.0, 0.0, -36.0),
		Vector3(5.0, 0.0, -28.0),
		Vector3(-14.0, 0.0, -14.0),
		Vector3(-22.0, 0.0, -4.0),
	]
	for i in range(anchors.size()):
		var root := Node3D.new()
		root.name = "Rabbit_%d" % i
		root.position = anchors[i]
		add_child(root)

		var sp := Sprite3D.new()
		sp.texture = TEX_RABBIT
		sp.pixel_size = 0.55 / maxf(1.0, float(TEX_RABBIT.get_height()))
		sp.position = Vector3(0.0, 0.24, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		root.add_child(sp)

		var sh := Sprite3D.new()
		sh.pixel_size = 0.0040
		root.add_child(sh)
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), Vector3(0.75, 1.0, 0.75), 0.35)

		_rabbits.append({
			"root": root,
			"sprite": sp,
			"anchor": anchors[i],
			"start_pos": anchors[i],
			"target_pos": anchors[i],
			"wait_timer": float(i) * 0.65,
			"hop_progress": 1.0,
		})


func _spawn_deers(lighting: DayNightLighting) -> void:
	var paths := [
		[Vector3(-24.0, 0.0, -38.0), Vector3(-16.0, 0.0, -40.0), Vector3(-20.0, 0.0, -32.0)],
		[Vector3(-4.0, 0.0, -42.0), Vector3(4.0, 0.0, -40.0), Vector3(0.0, 0.0, -34.0)],
	]
	for i in range(paths.size()):
		var pts: Array = paths[i]
		var root := Node3D.new()
		root.name = "Deer_%d" % i
		root.position = pts[0]
		add_child(root)

		var sp := Sprite3D.new()
		sp.texture = TEX_DEER
		sp.pixel_size = 1.25 / maxf(1.0, float(TEX_DEER.get_height()))
		sp.position = Vector3(0.0, 0.56, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		root.add_child(sp)

		var sh := Sprite3D.new()
		sh.pixel_size = 0.0065
		root.add_child(sh)
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), Vector3(1.10, 1.0, 0.85), 0.65)

		_deers.append({
			"root": root,
			"sprite": sp,
			"points": pts,
			"idx": 0,
			"pause": 1.2 + float(i) * 0.8,
		})


func _spawn_fireflies() -> void:
	var spots: Array[Vector3] = [
		Vector3(-22.0, 1.1, -26.0), Vector3(-28.0, 1.3, -34.0), Vector3(-35.0, 1.2, -43.0),
		Vector3(-15.0, 1.0, -30.0), Vector3(-10.0, 1.4, -40.0), Vector3(-4.0, 1.1, -35.0),
		Vector3(3.0, 1.3, -44.0), Vector3(11.0, 1.2, -32.0), Vector3(15.0, 1.0, -29.0),
		Vector3(15.2, 1.3, -35.0), Vector3(-24.0, 1.2, -14.0), Vector3(-16.0, 1.1, -9.0),
		Vector3(-40.0, 1.4, -30.0), Vector3(-6.0, 1.1, -24.0),
	]
	for i in range(spots.size()):
		var sp := Sprite3D.new()
		sp.name = "Firefly_%d" % i
		sp.texture = TEX_LIGHT_POOL
		sp.pixel_size = 0.0028
		sp.position = spots[i]
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.modulate = Color(0.82, 1.0, 0.52, 0.85)
		sp.visible = false
		add_child(sp)
		_fireflies.append({
			"sprite": sp,
			"base": spots[i],
			"seed": float(i) * 1.37,
		})


func _update_kids(_delta: float) -> void:
	if _is_night:
		return
	for k in _kids:
		var root: Node3D = k["root"]
		var sp: Sprite3D = k["sprite"]
		var t: float = _elapsed * float(k["speed"]) + float(k["phase"])
		var next_x: float = k["center"].x + cos(t) * float(k["rx"])
		var next_z: float = k["center"].z + sin(t) * float(k["rz"])
		var dx: float = next_x - root.position.x
		if absf(dx) > 0.002:
			sp.flip_h = dx < 0.0
		root.position = Vector3(next_x, 0.0, next_z)
		sp.position.y = 0.58 + absf(sin(t * 4.5)) * 0.12


func _update_rabbits(delta: float) -> void:
	for r in _rabbits:
		var root: Node3D = r["root"]
		var sp: Sprite3D = r["sprite"]
		if r["hop_progress"] < 1.0:
			r["hop_progress"] = minf(1.0, float(r["hop_progress"]) + delta * 2.4)
			var p: float = float(r["hop_progress"])
			root.position = (r["start_pos"] as Vector3).lerp(r["target_pos"] as Vector3, p)
			sp.position.y = 0.28 + sin(p * PI) * 0.38
		else:
			sp.position.y = 0.28
			r["wait_timer"] = float(r["wait_timer"]) - delta
			if float(r["wait_timer"]) <= 0.0:
				r["start_pos"] = root.position
				var offset := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-2.4, 2.4))
				var cand: Vector3 = (r["anchor"] as Vector3) + offset
				r["target_pos"] = cand
				sp.flip_h = cand.x > root.position.x
				r["hop_progress"] = 0.0
				r["wait_timer"] = randf_range(1.4, 3.2)


func _update_deers(delta: float) -> void:
	for d in _deers:
		var root: Node3D = d["root"]
		var sp: Sprite3D = d["sprite"]
		if float(d["pause"]) > 0.0:
			d["pause"] = float(d["pause"]) - delta
			sp.position.y = 0.60 + sin(_elapsed * 2.0) * 0.02
			continue
		var pts: Array = d["points"]
		var target: Vector3 = pts[int(d["idx"])]
		var to_target := target - root.position
		if to_target.length() < 0.15:
			d["idx"] = (int(d["idx"]) + 1) % pts.size()
			d["pause"] = randf_range(1.8, 3.5)
		else:
			var step := to_target.normalized() * 1.45 * delta
			root.position += step
			sp.flip_h = step.x < 0.0
			sp.position.y = 0.60 + absf(sin(_elapsed * 5.0)) * 0.05


func _update_fireflies(_delta: float) -> void:
	for f in _fireflies:
		var sp: Sprite3D = f["sprite"]
		var base: Vector3 = f["base"]
		var s: float = float(f["seed"])
		sp.position = base + Vector3(
			sin(_elapsed * 1.3 + s) * 0.85,
			sin(_elapsed * 2.1 + s * 1.7) * 0.32,
			cos(_elapsed * 1.1 + s * 0.9) * 0.85
		)
		sp.modulate.a = 0.45 + 0.45 * sin(_elapsed * 3.4 + s * 2.3)
