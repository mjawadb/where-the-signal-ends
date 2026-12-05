class_name InteractableProp
extends Area3D
## Prop Interaktif 2.5D — menampilkan prompt [E] melayang sekaligus static registry prop dunia.

signal interacted(prop_id: String, prop_node: Node)

const INTERACT_SCENE := preload("res://scenes/world/interactable_prop.tscn")
const LIGHT_POOL_TEX := preload("res://assets/art/props/prop_light_pool.svg")

const TEX_VAN_BROKEN := preload("res://assets/art/props/prop_van_broken.svg")
const TEX_VAN_FIXED := preload("res://assets/art/props/prop_van_fixed.svg")
const TEX_CAMPFIRE_OFF := preload("res://assets/art/props/prop_campfire_off.png")
const TEX_CAMPFIRE_ON := preload("res://assets/art/props/prop_campfire_on.png")
const TEX_TEA := preload("res://assets/art/props/item_tea_leaf.svg")
const TEX_BUSH_TEA := preload("res://assets/art/props/prop_bush.png")
const TEX_WOOD := preload("res://assets/art/props/item_firewood.svg")
const TEX_MUSH := preload("res://assets/art/props/item_glow_mushroom.svg")
const TEX_KITE := preload("res://assets/art/props/item_kite.svg")
const TEX_CLUE := preload("res://assets/art/props/item_clue_track.svg")
const TEX_CRATE := preload("res://assets/art/props/item_stolen_crate.svg")

const TEX_PAK_BUDI := preload("res://assets/art/characters/npc_pak_budi.png")
const TEX_BU_SARI := preload("res://assets/art/characters/npc_bu_sari.png")
const TEX_MBAH_DARMO := preload("res://assets/art/characters/npc_mbah_darmo.png")
const TEX_KANG_ASEP := preload("res://assets/art/characters/npc_kang_asep.png")
const TEX_DITO := preload("res://assets/art/characters/npc_dito.png")
const TEX_OYEN := preload("res://assets/art/characters/npc_oyen.png")
const TEX_PAK_RT := preload("res://assets/art/characters/npc_pak_rt.svg")
const TEX_NENEK := preload("res://assets/art/characters/npc_nenek_ratna.svg")
const TEX_KANG_DIMAS := preload("res://assets/art/characters/npc_kang_dimas.svg")
const TEX_SLAMET := preload("res://assets/art/characters/npc_farmer_slamet.svg")
const TEX_BANG_JAKA := preload("res://assets/art/characters/npc_bang_jaka.svg")

const CAMPFIRE_OFF_HEIGHT := 0.75
const CAMPFIRE_ON_HEIGHT := 1.05
const OYEN_HEIGHT := 0.7

@export var prop_id: String = "prop"
@export var prompt_text: String = "[E] Interaksi"
@export var one_shot_collect: bool = false

@onready var prompt_label: Label3D = $PromptLabel
@onready var prompt_badge: Sprite3D = get_node_or_null("PromptBadge")

var visual_sprite: Sprite3D = null
var _collected: bool = false
var _highlighted: bool = false


func _ready() -> void:
	_sync_prompt_layout()
	prompt_label.visible = false
	prompt_label.scale = Vector3.ONE * 0.01
	if is_instance_valid(prompt_badge):
		prompt_badge.visible = false
		prompt_badge.scale = Vector3.ONE * 0.01


func _format_prompt_text(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("[E]"):
		s = s.substr(3).strip_edges()
	elif s.begins_with("[e]"):
		s = s.substr(3).strip_edges()
	return s


func _sync_prompt_layout() -> void:
	prompt_label.text = _format_prompt_text(prompt_text)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector3(0.0, 2.04, 0.0)
	if is_instance_valid(prompt_badge):
		prompt_badge.position = Vector3(0.0, 1.60, 0.0)


func can_interact() -> bool:
	return not _collected


func set_highlighted(state: bool) -> void:
	if _collected:
		prompt_label.visible = false
		if is_instance_valid(prompt_badge):
			prompt_badge.visible = false
		return
	if _highlighted == state:
		return
	_highlighted = state
	_sync_prompt_layout()
	if state:
		prompt_label.visible = true
		if is_instance_valid(prompt_badge):
			prompt_badge.visible = true
		var tw := create_tween().set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(prompt_label, "scale", Vector3.ONE, 0.16)
		if is_instance_valid(prompt_badge):
			tw.tween_property(prompt_badge, "scale", Vector3.ONE, 0.16)
	else:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(prompt_label, "scale", Vector3.ONE * 0.01, 0.10)
		if is_instance_valid(prompt_badge):
			tw.tween_property(prompt_badge, "scale", Vector3.ONE * 0.01, 0.10)
		tw.chain().tween_callback(func():
			prompt_label.visible = false
			if is_instance_valid(prompt_badge):
				prompt_badge.visible = false
		)


func trigger_interact() -> void:
	if _collected:
		return
	AudioManager.play_sfx("interact", -6.0, 0.05)
	interacted.emit(prop_id, self)
	if one_shot_collect:
		mark_collected()


func mark_collected() -> void:
	_collected = true
	_highlighted = false
	prompt_label.visible = false
	if is_instance_valid(prompt_badge):
		prompt_badge.visible = false
	visible = false
	monitoring = false
	monitorable = false


# ------------------------------------------------------------------------------
# STATIC WORLD PROP REGISTRY HELPERS
# ------------------------------------------------------------------------------
static func _fit_sprite_height(sp: Sprite3D, tex: Texture2D, target_height_m: float) -> void:
	if not is_instance_valid(sp) or tex == null:
		return
	sp.texture = tex
	var h := float(tex.get_height())
	if h > 0.0:
		sp.pixel_size = target_height_m / h
	sp.position.y = target_height_m * 0.5


static func spawn_world_props(root: Node3D, lighting: DayNightLighting, on_interacted: Callable) -> Dictionary:
	var props: Dictionary = {}

	# Van & Papan Bengkel Day 2
	_spawn_one(props, root, lighting, on_interacted, "van", Vector3(-14.0, 0.0, 51.5), "[E] Periksa Van Sewaan", TEX_VAN_BROKEN, 0.014, 1.38, Vector3(2.2, 1.0, 1.25), 0.75)
	_spawn_one(props, root, lighting, on_interacted, "workshop_sign", Vector3(-17.0, 0.0, 43.0), "[E] Baca Papan Bengkel", null, 0.005, 0.0, Vector3.ZERO, 0.0)

	# Desa Selatan
	_spawn_one(props, root, lighting, on_interacted, "npc_pak_budi", Vector3(-18.2, 0.0, 42.2), "[E] Bicara ke Pak Budi", TEX_PAK_BUDI, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "npc_bu_sari", Vector3(9.2, 0.0, 33.4), "[E] Bicara ke Bu Sari", TEX_BU_SARI, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "warung_meal", Vector3(13.2, 0.0, 34.4), "[E] Makan di Meja Warung", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "npc_pak_rt", Vector3(-5.0, 0.0, 34.2), "[E] Bicara ke Pak RT", TEX_PAK_RT, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "npc_nenek_ratna", Vector3(17.8, 0.0, 33.4), "[E] Sapa Nenek Ratna", TEX_NENEK, 0.0044, 0.75, Vector3(0.95, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "npc_kids", Vector3(5.5, 0.0, 38.0), "[E] Sapa Bima & Rani", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "npc_mbah_darmo", Vector3(27.8, 0.0, 31.5), "[E] Sapa Mbah Darmo", TEX_MBAH_DARMO, 0.0054, 0.74, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "npc_farmer_slamet", Vector3(-27.8, 0.0, 33.0), "[E] Sapa Pak Slamet", TEX_SLAMET, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)

	_spawn_one(props, root, lighting, on_interacted, "npc_kang_dimas", Vector3(2.4, 0.0, 19.2), "[E] Sapa Kang Dimas", TEX_KANG_DIMAS, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "quest_kite", Vector3(-6.2, 0.0, 20.2), "[E] Ambil Layang-Layang Bimo", TEX_KITE, 0.0058, 0.72, Vector3(0.75, 1.0, 0.65), 0.35, true)
	_add_night_glow(props["quest_kite"], Color(1.0, 0.92, 0.45, 0.50))

	# Bukit Kabin Terpencil
	_spawn_one(props, root, lighting, on_interacted, "cabin_sleep", Vector3(-26.0, 0.0, -7.8), "[E] Masuk / Istirahat di Kabin", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "cabin_meal", Vector3(-22.5, 0.0, -4.4), "[E] Makan Hangat di Kabin", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "npc_dito", Vector3(-24.2, 0.0, -6.2), "[E] Bicara ke Dito", TEX_DITO, 0.0061, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)

	# Si Oyen & Perapian Kabin (diturunkan beberapa pixel lagi agar menapak pas di bayangan)
	_spawn_one(props, root, lighting, on_interacted, "npc_oyen", Vector3(-27.2, 0.0, -6.8), "[E] Elus Si Oyen", TEX_OYEN, 0.0030, -0.02, Vector3(0.55, 1.0, 0.46), 0.30)
	_fit_sprite_height(props["npc_oyen"].visual_sprite, TEX_OYEN, OYEN_HEIGHT)

	_spawn_one(props, root, lighting, on_interacted, "campfire", Vector3(-19.0, 0.0, -8.0), "[E] Cek Perapian Kabin", TEX_CAMPFIRE_OFF, 0.001, -0.02, Vector3(1.05, 1.0, 0.80), 0.40)
	_fit_sprite_height(props["campfire"].visual_sprite, TEX_CAMPFIRE_OFF, CAMPFIRE_OFF_HEIGHT)

	var fire_light := OmniLight3D.new()
	fire_light.name = "FireLight"
	fire_light.position = Vector3(0.0, 1.1, 0.2)
	fire_light.light_color = Color(1.0, 0.72, 0.36, 1.0)
	fire_light.light_energy = 2.4
	fire_light.omni_range = 11.0
	fire_light.visible = false
	props["campfire"].add_child(fire_light)

	var fire_pool := Sprite3D.new()
	fire_pool.name = "FirePool"
	fire_pool.texture = LIGHT_POOL_TEX
	fire_pool.pixel_size = 0.028
	fire_pool.position = Vector3(0.0, 0.028, 0.0)
	fire_pool.axis = Vector3.AXIS_Y
	fire_pool.modulate = Color(1.0, 0.78, 0.44, 0.52)
	fire_pool.shaded = false
	fire_pool.render_priority = 3
	fire_pool.visible = false
	props["campfire"].add_child(fire_pool)

	# Utara: Danau, Overlook, Koleksi & Gubuk Hutan
	_spawn_one(props, root, lighting, on_interacted, "npc_kang_asep", Vector3(13.8, 0.0, -32.0), "[E] Bicara ke Kang Asep", TEX_KANG_ASEP, 0.0058, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "lake_dock", Vector3(21.5, 0.0, -32.0), "[E] Mancing di Dermaga Danau", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "overlook", Vector3(2.0, 0.0, -45.2), "[E] Duduk & Nikmati Puncak", null, 0.005, 0.0, Vector3.ZERO, 0.0)

	# Seluruh Bangku Kayu lainnya di Desa, Tepi Sungai, & Bukit Kabin (bisa duduk & masuk POV Raka!)
	_spawn_one(props, root, lighting, on_interacted, "bench_0", Vector3(-3.4, 0.0, 37.3), "[E] Duduk di Bangku Alun-Alun", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_1", Vector3(3.4, 0.0, 37.3), "[E] Duduk di Bangku Alun-Alun", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_2", Vector3(-11.0, 0.0, 41.7), "[E] Duduk di Bangku Taman", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_3", Vector3(15.5, 0.0, 41.7), "[E] Duduk di Bangku Taman", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_4", Vector3(-6.8, 0.0, 22.9), "[E] Duduk di Bangku Tepi Sungai", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_5", Vector3(7.2, 0.0, 22.9), "[E] Duduk di Bangku Tepi Sungai", null, 0.005, 0.0, Vector3.ZERO, 0.0)
	_spawn_one(props, root, lighting, on_interacted, "bench_6", Vector3(-21.2, 0.0, -9.8), "[E] Duduk di Bangku Kabin", null, 0.005, 0.0, Vector3.ZERO, 0.0)

	var tea_pts: Array[Vector3] = [
		Vector3(-27.2, 0.45, -27.5),
		Vector3(-13.4, 0.45, -36.8),
		Vector3(3.6, 0.45, -33.5)
	]
	for i in range(tea_pts.size()):
		_spawn_one(props, root, lighting, on_interacted, "tea_%d" % (i + 1), tea_pts[i], "[E] Periksa Semak Rimba", TEX_BUSH_TEA, 0.0064, 0.0, Vector3(0.85, 1.0, 0.65), 0.35, false)

	# 3 Tumpukan Kayu Bakar di area hutan di belakang kabin (jalur menuju danau & puncak)
	var wood_pts: Array[Vector3] = [
		Vector3(-28.0, 0.0, -24.0), # Dekat jalur masuk hutan di belakang kabin
		Vector3(-12.0, 0.0, -32.0), # Di tengah jalur hutan menuju arah danau
		Vector3(6.5, 0.0, -28.0)    # Di tepi hutan sebelum dermaga danau
	]
	for i in range(wood_pts.size()):
		var wid := "wood_%d" % (i + 1)
		_spawn_one(props, root, lighting, on_interacted, wid, wood_pts[i], "[E] Ambil Kayu Bakar Kering", TEX_WOOD, 0.0065, 0.38, Vector3(0.75, 1.0, 0.60), 0.30, true)
		_add_night_glow(props[wid], Color(1.0, 0.82, 0.42, 0.45))

	# clue_1 = Tumpukan ranting penyumbat parit tepat di pematang sawah sebelah Mbah Darmo!
	var clue_pts: Array[Vector3] = [
		Vector3(31.2, 0.0, 29.8),
		Vector3(-14.0, 0.0, 0.0),
		Vector3(-31.0, 0.0, -30.0)
	]
	for i in range(clue_pts.size()):
		var id := "clue_%d" % (i + 1)
		_spawn_one(props, root, lighting, on_interacted, id, clue_pts[i], "[E] Periksa Jejak Sepatu Berlumpur", TEX_CLUE, 0.0062, 0.44, Vector3(0.65, 1.0, 0.55), 0.30, true)
		_add_night_glow(props[id], Color(1.0, 0.88, 0.45, 0.55))

	var mush_pts: Array[Vector3] = [Vector3(-29.0, 0.0, -26.0), Vector3(-21.0, 0.0, -39.0), Vector3(-6.0, 0.0, -31.0), Vector3(9.0, 0.0, -38.0)]
	for i in range(mush_pts.size()):
		var id := "mush_%d" % (i + 1)
		_spawn_one(props, root, lighting, on_interacted, id, mush_pts[i], "[E] Petik Jamur Bercahaya", TEX_MUSH, 0.0052, 0.44, Vector3(0.65, 1.0, 0.55), 0.30, true)
		_add_night_glow(props[id], Color(0.45, 0.96, 0.92, 0.48))

	_spawn_one(props, root, lighting, on_interacted, "npc_bang_jaka", Vector3(-36.5, 0.0, -44.2), "[E] Temui Sosok di Gubuk", TEX_BANG_JAKA, 0.0044, 0.75, Vector3(1.0, 1.0, 0.85), 0.55)
	_spawn_one(props, root, lighting, on_interacted, "stolen_crate", Vector3(-39.5, 0.0, -44.5), "[E] Amankan Peti Barang Desa", TEX_CRATE, 0.0062, 0.48, Vector3(0.95, 1.0, 0.75), 0.40, true)

	return props


static func _spawn_one(
	props: Dictionary,
	root: Node3D,
	lighting: DayNightLighting,
	on_interacted: Callable,
	id: String,
	world_pos: Vector3,
	prompt: String,
	tex: Texture2D,
	px_size: float,
	sprite_y: float,
	shadow_scale: Vector3,
	shadow_weight: float,
	one_shot: bool = false
) -> void:
	var prop := INTERACT_SCENE.instantiate() as InteractableProp
	prop.name = id
	prop.position = world_pos
	prop.prop_id = id
	prop.prompt_text = prompt
	prop.one_shot_collect = one_shot
	root.add_child(prop)
	prop.interacted.connect(on_interacted)
	props[id] = prop

	if tex != null:
		var sp := Sprite3D.new()
		sp.name = "Visual"
		sp.texture = tex
		sp.pixel_size = px_size
		sp.position = Vector3(0.0, sprite_y, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		prop.add_child(sp)
		prop.visual_sprite = sp

		if shadow_scale != Vector3.ZERO:
			var sh := Sprite3D.new()
			sh.pixel_size = 0.0065
			prop.add_child(sh)
			lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), shadow_scale, shadow_weight)


static func _add_night_glow(parent_prop: Node3D, col: Color) -> void:
	var pool := Sprite3D.new()
	pool.texture = LIGHT_POOL_TEX
	pool.pixel_size = 0.011
	pool.position = Vector3(0.0, 0.028, 0.0)
	pool.axis = Vector3.AXIS_Y
	pool.modulate = col
	pool.shaded = false
	pool.render_priority = 3
	parent_prop.add_child(pool)


static func set_prop_active(props: Dictionary, id: String, active: bool) -> void:
	if not props.has(id):
		return
	var p := props[id] as InteractableProp
	p.visible = active
	p._collected = not active
	p.monitoring = active
	p.monitorable = active
	if not active:
		p._highlighted = false
		if is_instance_valid(p.prompt_label):
			p.prompt_label.visible = false
		if is_instance_valid(p.prompt_badge):
			p.prompt_badge.visible = false
	var col := p.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		col.disabled = not active


static func set_group_active(props: Dictionary, ids: Array, active: bool) -> void:
	for id in ids:
		set_prop_active(props, str(id), active)


static func set_prompt(props: Dictionary, id: String, text: String) -> void:
	if props.has(id):
		props[id].prompt_text = text


static func set_van_repaired(props: Dictionary, fixed: bool) -> void:
	if not props.has("van"):
		return
	var p := props["van"] as InteractableProp
	if is_instance_valid(p.visual_sprite):
		p.visual_sprite.texture = TEX_VAN_FIXED if fixed else TEX_VAN_BROKEN
	p.prompt_text = "[E] Van Wisata (Siap Jalan)" if fixed else "[E] Periksa Van Mogok"


static func set_campfire_burning(props: Dictionary, burning: bool) -> void:
	if not props.has("campfire"):
		return
	var p := props["campfire"] as InteractableProp
	if is_instance_valid(p.visual_sprite):
		if burning:
			p.visual_sprite.position.y = 0.0
			_fit_sprite_height(p.visual_sprite, TEX_CAMPFIRE_ON, CAMPFIRE_ON_HEIGHT)
		else:
			p.visual_sprite.position.y = -0.02
			_fit_sprite_height(p.visual_sprite, TEX_CAMPFIRE_OFF, CAMPFIRE_OFF_HEIGHT)
	var light := p.get_node_or_null("FireLight") as OmniLight3D
	if is_instance_valid(light):
		light.visible = burning
	var pool := p.get_node_or_null("FirePool") as Sprite3D
	if is_instance_valid(pool):
		pool.visible = burning
