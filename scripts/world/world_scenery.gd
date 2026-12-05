class_name WorldScenery
extends Node3D
## Membangun/mengikat seluruh bangunan, sumur desa, pagar kayu, bangku taman,
## kebun sayur, semak bunga, hutan pinus lebat, dan lampu jalan malam beserta bayangan 3D.
## Jika node sudah ada langsung di main_world.tscn, cukup mengikat bayangan, lampu, dan shader angin.

const TEX_CABIN := preload("res://assets/art/props/prop_cabin.svg")
const TEX_WARUNG := preload("res://assets/art/props/prop_warung.svg")
const TEX_HOUSE := preload("res://assets/art/props/prop_village_house.svg")
const TEX_POS_RONDA := preload("res://assets/art/props/prop_pos_ronda.png")
const TEX_OLD_SHACK := preload("res://assets/art/props/prop_old_shack.svg")
const TEX_STREET_LAMP := preload("res://assets/art/props/prop_street_lamp.png")
const TEX_PICNIC_TABLE := preload("res://assets/art/props/prop_picnic_table.png")
const TEX_TREE_TROP := preload("res://assets/art/props/prop_tree_1.png")
const TEX_TREE_PINE := preload("res://assets/art/props/prop_tree_3.png")
const TEX_TREE_TROP2 := preload("res://assets/art/props/prop_tree_2.png")
const TEX_PADDY := preload("res://assets/art/props/prop_rice_paddy.png")
const TEX_LIGHT_POOL := preload("res://assets/art/props/prop_light_pool.svg")
const TEX_WELL := preload("res://assets/art/props/prop_village_well.png")
const TEX_BENCH := preload("res://assets/art/props/prop_wooden_bench.png")
const TEX_FENCE := preload("res://assets/art/props/prop_wooden_fence.png")
const TEX_BUSH_FLOWER := preload("res://assets/art/props/prop_bush_flower.png")
const TEX_BUSH := preload("res://assets/art/props/prop_bush.png")
const TEX_VEGGIE := preload("res://assets/art/props/prop_veggie_patch.png")


var _atmosphere: WorldAtmosphere
var _current_group: Node3D = null


func build(lighting: DayNightLighting, atmosphere: WorldAtmosphere = null) -> void:
	_atmosphere = atmosphere
	if get_child_count() > 0:
		_bind_existing_children(self, lighting)
		return
	_build_in_group("Buildings", func(): _build_buildings(lighting))
	_build_in_group("FurnitureAndFences", func(): _build_village_furniture_and_fences(lighting))
	_build_in_group("Sawah", func(): _build_sawah_bundles(lighting))
	_build_in_group("Trees", func(): _build_forest_and_trees(lighting))
	_build_in_group("Bushes", func(): _build_flower_bushes(lighting))
	_build_in_group("StreetLamps", func(): _build_street_lamps(lighting))


func _build_in_group(group_name: String, fn: Callable) -> void:
	var grp := Node3D.new()
	grp.name = group_name
	add_child(grp)
	_current_group = grp
	fn.call()
	_current_group = null


func _bind_existing_children(parent_node: Node, lighting: DayNightLighting) -> void:
	for child in parent_node.get_children():
		if child.get_node_or_null("Visual") != null:
			_bind_existing_prop(child as Node3D, lighting)
		elif child.get_child_count() > 0:
			_bind_existing_children(child, lighting)


func _bind_existing_prop(root: Node3D, lighting: DayNightLighting) -> void:
	if root == null:
		return
	var node_name := root.name
	var sp := root.get_node_or_null("Visual") as Sprite3D
	if sp != null and _atmosphere != null and _is_foliage_name(node_name):
		var is_bush := node_name.begins_with("FlowerBush_") or node_name.begins_with("NewBush_")
		var is_trop := node_name.begins_with("TropTree_") or node_name.begins_with("NewTree_")
		var sway_amp := 1.8 if is_bush else (1.55 if is_trop else 1.25)
		var trunk_cut := 0.90 if is_bush else (0.56 if is_trop else 0.78)
		_atmosphere.register_sway_sprite(sp, sway_amp, trunk_cut)

	var sh := root.get_node_or_null("Shadow") as Sprite3D
	if sh != null and lighting != null:
		var sh_scale: Vector3 = root.get_meta("shadow_scale", Vector3(1.4, 1.0, 1.0))
		var sh_weight: float = float(root.get_meta("shadow_weight", 0.65))
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), sh_scale, sh_weight)

	var light := root.get_node_or_null("Light") as OmniLight3D
	var pool := root.get_node_or_null("LightPool") as Sprite3D
	if light != null and pool != null and lighting != null:
		lighting.register_night_light(light, pool, 2.2)


func _is_foliage_name(node_name: String) -> bool:
	return (
		node_name.begins_with("TropTree_")
		or node_name.begins_with("PineTree_")
		or node_name.begins_with("NewTree_")
		or node_name.begins_with("FlowerBush_")
		or node_name.begins_with("NewBush_")
	)


func _build_buildings(lighting: DayNightLighting) -> void:
	# Selatan - Rumah & Fasilitas Desa (pintu ~1.86m, lebih tinggi dari Raka 1.50m!)
	_add_prop("BengkelPakBudi", TEX_HOUSE, Vector3(-20.0, 2.21, 39.2), 0.0150, lighting, Vector3(2.5, 1.0, 1.4), 0.8, Vector3(4.6, 2.8, 2.4))
	_add_prop("RumahWargaBarat", TEX_HOUSE, Vector3(-12.0, 2.21, 29.8), 0.0150, lighting, Vector3(2.5, 1.0, 1.4), 0.8, Vector3(4.6, 2.8, 2.4))
	_add_prop("PosRonda", TEX_POS_RONDA, Vector3(-5.2, 1.60, 30.8), 0.0140, lighting, Vector3(1.8, 1.0, 1.2), 0.7, Vector3(3.2, 2.4, 2.0))
	_add_prop("WarungBuSari", TEX_WARUNG, Vector3(9.0, 1.68, 29.8), 0.0145, lighting, Vector3(2.1, 1.0, 1.3), 0.8, Vector3(3.9, 2.4, 2.2))
	_add_prop("RumahNenekRatna", TEX_HOUSE, Vector3(18.0, 2.21, 29.8), 0.0150, lighting, Vector3(2.5, 1.0, 1.4), 0.8, Vector3(4.6, 2.8, 2.4))
	_add_prop("WarungDiningTable", TEX_PICNIC_TABLE, Vector3(13.6, 0.62, 33.2), 0.0082, lighting, Vector3(1.1, 1.0, 0.8), 0.4, Vector3(1.6, 1.0, 1.1))
	_add_prop("VillageWell", TEX_WELL, Vector3(0.0, 1.33, 36.2), 0.0110, lighting, Vector3(1.3, 1.0, 1.1), 0.6, Vector3(1.7, 2.0, 1.5))

	# Bukit Kabin Terpencil (NW)
	_add_prop("SecludedCabin", TEX_CABIN, Vector3(-26.0, 1.92, -11.0), 0.0165, lighting, Vector3(2.4, 1.0, 1.4), 0.8, Vector3(4.2, 2.6, 2.4))
	_add_prop("CabinDiningTable", TEX_PICNIC_TABLE, Vector3(-22.2, 0.62, -4.6), 0.0082, lighting, Vector3(1.1, 1.0, 0.8), 0.4, Vector3(1.6, 1.0, 1.1))

	# Utara - Gubuk Hutan Tersembunyi
	_add_prop("HiddenForestShack", TEX_OLD_SHACK, Vector3(-38.0, 1.72, -47.2), 0.0150, lighting, Vector3(2.1, 1.0, 1.3), 0.8, Vector3(3.8, 2.4, 2.2))


func _build_village_furniture_and_fences(lighting: DayNightLighting) -> void:
	# Kebun sayur warga & kabin
	var gardens: Array[Vector3] = [
		Vector3(-16.5, 0.58, 30.8),
		Vector3(22.5, 0.58, 30.8),
		Vector3(-30.5, 0.58, -8.2),
	]
	for i in range(gardens.size()):
		_add_prop("VeggiePatch_%d" % i, TEX_VEGGIE, gardens[i], 0.0095, lighting, Vector3(1.1, 1.0, 0.7), 0.3, Vector3(2.0, 0.8, 1.0))

	# Bangku taman kayu di alun-alun, tepi sungai, kabin, & puncak pemandangan
	var benches: Array[Vector3] = [
		Vector3(-3.6, 0.49, 36.2),
		Vector3(3.6, 0.49, 36.2),
		Vector3(-11.0, 0.49, 40.6),
		Vector3(15.5, 0.49, 40.6),
		Vector3(-7.2, 0.49, 21.6),
		Vector3(7.4, 0.49, 21.6),
		Vector3(-21.2, 0.49, -11.0),
		Vector3(2.0, 0.49, -46.5),
	]
	for i in range(benches.size()):
		_add_prop("Bench_%d" % i, TEX_BENCH, benches[i], 0.0082, lighting, Vector3(0.95, 1.0, 0.65), 0.3, Vector3(1.5, 0.9, 0.8))

	# Pagar kayu sepanjang tepi sungai selatan + kabin + puncak
	var fences: Array[Vector3] = [
		Vector3(-22.0, 0.52, 18.6), Vector3(-18.0, 0.52, 18.6), Vector3(-14.0, 0.52, 18.6),
		Vector3(-10.0, 0.52, 18.6), Vector3(-5.8, 0.52, 18.6),
		Vector3(5.8, 0.52, 18.6), Vector3(10.0, 0.52, 18.6), Vector3(14.0, 0.52, 18.6),
		Vector3(18.0, 0.52, 18.6), Vector3(22.0, 0.52, 18.6),
		Vector3(-18.0, 0.52, -13.2), Vector3(-15.6, 0.52, -13.2),
		Vector3(-0.4, 0.52, -48.0), Vector3(2.0, 0.52, -48.0), Vector3(4.4, 0.52, -48.0),
	]
	for i in range(fences.size()):
		_add_prop("WoodFence_%d" % i, TEX_FENCE, fences[i], 0.0095, lighting, Vector3(1.0, 1.0, 0.5), 0.25, Vector3.ZERO)


func _build_sawah_bundles(lighting: DayNightLighting) -> void:
	var sawah_coords: Array[Vector3] = [
		Vector3(-42.0, 0.52, 28.0), Vector3(-34.0, 0.52, 28.0), Vector3(-29.0, 0.52, 34.0),
		Vector3(-42.0, 0.52, 39.0), Vector3(-34.0, 0.52, 39.0),
		Vector3(29.0, 0.52, 34.0), Vector3(34.0, 0.52, 28.0), Vector3(42.0, 0.52, 28.0),
		Vector3(34.0, 0.52, 39.0), Vector3(42.0, 0.52, 39.0),
	]
	for i in range(sawah_coords.size()):
		_add_prop("SawahBundle_%d" % i, TEX_PADDY, sawah_coords[i], 0.0076, lighting, Vector3(0.75, 1.0, 0.55), 0.3, Vector3.ZERO)


func _build_forest_and_trees(lighting: DayNightLighting) -> void:
	# Pohon Rindang Desa & Lembah (SEMUA dijaga jauh dari air sungai z=11.5..17.5 & jalan!)
	var trop_trees: Array[Vector3] = [
		Vector3(-32.0, 2.24, 46.8), Vector3(-24.5, 2.24, 46.8), Vector3(-6.8, 2.24, 46.8),
		Vector3(7.2, 2.24, 46.8), Vector3(17.5, 2.24, 46.8), Vector3(28.0, 2.24, 46.8),
		Vector3(-23.8, 2.24, 30.5), Vector3(-8.6, 2.24, 25.5), Vector3(4.8, 2.24, 25.5),
		Vector3(23.2, 2.24, 25.5),
		# Selatan sungai (aman di z >= 22.8, tidak menyentuh sungai!)
		Vector3(-34.0, 2.24, 22.8), Vector3(-20.5, 2.24, 22.8), Vector3(-8.5, 2.24, 23.2),
		Vector3(12.5, 2.24, 22.8), Vector3(26.5, 2.24, 22.8), Vector3(40.0, 2.24, 22.8),
		# Utara sungai (aman di z <= 8.5!)
		Vector3(-30.0, 2.24, 8.2), Vector3(-18.0, 2.24, 8.2), Vector3(-8.0, 2.24, 7.8),
		Vector3(9.0, 2.24, 8.0), Vector3(20.0, 2.24, 8.2), Vector3(34.0, 2.24, 8.2),
		# Sekeliling Bukit Kabin
		Vector3(-36.5, 2.24, -3.5), Vector3(-35.0, 2.24, -15.5), Vector3(-14.0, 2.24, -2.0),
		Vector3(-8.5, 2.24, -9.5),
	]
	for i in range(trop_trees.size()):
		var scale_var := 0.94 + float(i % 4) * 0.05
		_add_prop("TropTree_%d" % i, TEX_TREE_TROP, Vector3(trop_trees[i].x, 2.24 * scale_var, trop_trees[i].z), 0.0138 * scale_var, lighting, Vector3(1.55, 1.0, 1.15), 0.75, Vector3(0.95, 2.2, 0.85))

	# Variasi Pohon Baru (TEX_TREE_TROP2) untuk memperkaya keragaman siluet hutan & tepi jalur
	var new_trees: Array[Vector3] = [
		Vector3(-28.5, 2.24, 44.5), Vector3(22.5, 2.24, 44.5),
		Vector3(-14.5, 2.24, 24.5), Vector3(17.5, 2.24, 24.5),
		Vector3(-12.5, 2.24, 6.5), Vector3(14.5, 2.24, 6.2),
		Vector3(-33.5, 2.24, -10.5), Vector3(-15.5, 2.24, -15.0),
		Vector3(-26.0, 2.24, -26.5), Vector3(-14.5, 2.24, -25.0),
		Vector3(-7.0, 2.24, -34.5), Vector3(6.8, 2.24, -26.5),
		Vector3(-20.5, 2.24, -39.5), Vector3(10.5, 2.24, -42.5),
	]
	for i in range(new_trees.size()):
		var scale_var := 0.92 + float(i % 4) * 0.06
		_add_prop("NewTree_%d" % i, TEX_TREE_TROP2, Vector3(new_trees[i].x, 2.24 * scale_var, new_trees[i].z), 0.0138 * scale_var, lighting, Vector3(1.50, 1.0, 1.12), 0.75, Vector3(0.90, 2.2, 0.85))

	# Hutan Pinus Utara Sangat Lebat (~62 pohon merata mengelilingi jalur setapak, kabin, & danau)
	var pine_trees: Array[Vector3] = [
		Vector3(-49.0, 2.45, -6.0), Vector3(-43.0, 2.45, -11.0), Vector3(-48.0, 2.45, -18.0),
		Vector3(-41.0, 2.45, -19.0), Vector3(-31.0, 2.45, -18.5), Vector3(-19.0, 2.45, -17.5),
		Vector3(-49.0, 2.45, -25.0), Vector3(-43.0, 2.45, -28.0), Vector3(-36.5, 2.45, -24.5),
		Vector3(-24.5, 2.45, -23.0), Vector3(-18.5, 2.45, -27.5), Vector3(-11.5, 2.45, -22.5),
		Vector3(-5.0, 2.45, -21.0), Vector3(2.0, 2.45, -22.0), Vector3(12.5, 2.45, -19.0),
		Vector3(-48.5, 2.45, -34.0), Vector3(-42.0, 2.45, -36.5), Vector3(-38.0, 2.45, -32.0),
		Vector3(-28.0, 2.45, -31.0), Vector3(-22.0, 2.45, -35.0), Vector3(-15.0, 2.45, -34.0),
		Vector3(-8.5, 2.45, -30.5), Vector3(-1.5, 2.45, -29.5), Vector3(4.5, 2.45, -31.0),
		Vector3(-49.0, 2.45, -43.0), Vector3(-44.5, 2.45, -48.0), Vector3(-31.0, 2.45, -41.5),
		Vector3(-25.5, 2.45, -43.5), Vector3(-18.0, 2.45, -44.0), Vector3(-11.0, 2.45, -42.5),
		Vector3(-4.5, 2.45, -39.5), Vector3(6.2, 2.45, -40.2), Vector3(8.5, 2.45, -38.5),
		Vector3(-47.0, 2.45, -54.5), Vector3(-41.0, 2.45, -55.0), Vector3(-34.5, 2.45, -54.5),
		Vector3(-28.0, 2.45, -53.0), Vector3(-21.5, 2.45, -54.0), Vector3(-15.0, 2.45, -53.5),
		Vector3(-8.5, 2.45, -54.5), Vector3(-2.0, 2.45, -54.0), Vector3(5.0, 2.45, -53.5),
		Vector3(11.5, 2.45, -51.5), Vector3(18.5, 2.45, -50.5), Vector3(26.0, 2.45, -51.0),
		Vector3(34.0, 2.45, -50.5), Vector3(41.5, 2.45, -48.5), Vector3(46.5, 2.45, -42.0),
		Vector3(47.5, 2.45, -33.0), Vector3(46.5, 2.45, -23.0), Vector3(42.0, 2.45, -15.5),
		Vector3(34.0, 2.45, -14.5), Vector3(24.0, 2.45, -14.0), Vector3(16.0, 2.45, -13.0),
		Vector3(15.0, 2.45, -4.0), Vector3(26.0, 2.45, -3.0), Vector3(38.0, 2.45, -4.5),
		Vector3(-44.0, 2.45, 2.0), Vector3(-32.0, 2.45, 2.5), Vector3(44.0, 2.45, 4.0),
	]
	for i in range(pine_trees.size()):
		var scale_var := 0.90 + float(i % 5) * 0.06
		_add_prop("PineTree_%d" % i, TEX_TREE_PINE, Vector3(pine_trees[i].x, 2.45 * scale_var, pine_trees[i].z), 0.0142 * scale_var, lighting, Vector3(1.50, 1.0, 1.10), 0.80, Vector3(0.90, 2.4, 0.85))


func _build_flower_bushes(lighting: DayNightLighting) -> void:
	# Rumpun semak bunga liar (tanpa collider supaya bebas dilewati namun berbayang 3D!)
	var bushes: Array[Vector3] = [
		# Pulau taman Alun-Alun & halaman rumah
		Vector3(-12.2, 0.37, 39.2), Vector3(-9.8, 0.37, 39.2),
		Vector3(14.3, 0.37, 39.2), Vector3(16.7, 0.37, 39.2),
		Vector3(-14.8, 0.37, 31.2), Vector3(-8.8, 0.37, 31.2),
		Vector3(6.2, 0.37, 31.2), Vector3(15.0, 0.37, 31.2), Vector3(20.8, 0.37, 31.2),
		Vector3(-22.8, 0.37, 40.8), Vector3(-17.2, 0.37, 40.8),
		Vector3(-4.6, 0.37, 45.0), Vector3(4.6, 0.37, 45.0),
		# Sepanjang jalan jembatan & sungai (diberi jarak nyaman dari jalur jalan)
		Vector3(-4.6, 0.37, 27.0), Vector3(4.6, 0.37, 27.0),
		Vector3(-4.6, 0.37, 21.0), Vector3(4.6, 0.37, 21.0),
		Vector3(-12.0, 0.37, 19.6), Vector3(12.0, 0.37, 19.6),
		# Jalur bukit kabin & halaman kabin
		Vector3(-6.4, 0.37, 4.5), Vector3(-13.8, 0.37, -0.5),
		Vector3(-29.0, 0.37, -11.5), Vector3(-22.5, 0.37, -12.0), Vector3(-17.5, 0.37, -5.5),
		# Hutan utara, puncak & tepi danau
		Vector3(-27.5, 0.37, -20.5), Vector3(-32.5, 0.37, -29.0), Vector3(-35.5, 0.37, -41.0),
		Vector3(-20.0, 0.37, -30.0), Vector3(-11.0, 0.37, -35.0), Vector3(-3.0, 0.37, -45.0),
		Vector3(5.5, 0.37, -45.2), Vector3(9.5, 0.37, -26.0), Vector3(13.2, 0.37, -29.5),
		Vector3(13.5, 0.37, -35.0),
	]
	for i in range(bushes.size()):
		var pos := Vector3(bushes[i].x, 0.25, bushes[i].z)
		_add_prop("FlowerBush_%d" % i, TEX_BUSH_FLOWER, pos, 0.0025, lighting, Vector3(0.48, 1.0, 0.35), 0.2, Vector3.ZERO)

	# Variasi Semak Rimba Baru (TEX_BUSH) di tepi jalur hutan & bukit kabin (membaur dengan semak teh rahasia!)
	var new_bushes: Array[Vector3] = [
		Vector3(-31.2, 0.45, -13.5), Vector3(-16.2, 0.45, -14.2),
		Vector3(-29.5, 0.45, -24.0), Vector3(-23.5, 0.45, -28.5),
		Vector3(-17.2, 0.45, -22.5), Vector3(-9.5, 0.45, -26.8),
		Vector3(-17.8, 0.45, -37.5), Vector3(-5.2, 0.45, -36.5),
		Vector3(2.8, 0.45, -27.5), Vector3(8.8, 0.45, -33.2),
		Vector3(-24.8, 0.45, -41.8), Vector3(6.2, 0.45, -42.0),
	]
	for i in range(new_bushes.size()):
		_add_prop("NewBush_%d" % i, TEX_BUSH, new_bushes[i], 0.0064, lighting, Vector3(0.85, 1.0, 0.65), 0.35, Vector3.ZERO)


func _build_street_lamps(lighting: DayNightLighting) -> void:
	var lamp_positions: Array[Vector3] = [
		Vector3(-11.5, 0.0, 47.4), # Dekat Parkiran Van & Bengkel
		Vector3(-3.6, 0.0, 41.2),  # Alun-alun Barat
		Vector3(11.2, 0.0, 35.0),  # Depan Warung Bu Sari
		Vector3(3.6, 0.0, 19.0),   # Selatan Jembatan Sungai
		Vector3(-3.6, 0.0, 10.2),  # Utara Jembatan Sungai
		Vector3(-17.2, 0.0, -7.2), # Halaman Kabin Terpencil
		Vector3(13.8, 0.0, -30.2), # Pangkal Dermaga Danau
	]
	for i in range(lamp_positions.size()):
		var p: Vector3 = lamp_positions[i]
		var holder := Node3D.new()
		holder.name = "StreetLamp_%d" % i
		holder.position = p
		holder.set_meta("shadow_scale", Vector3(0.75, 1.0, 0.65))
		holder.set_meta("shadow_weight", 0.45)
		(_current_group if _current_group != null else self).add_child(holder)

		var sp := Sprite3D.new()
		sp.name = "Visual"
		sp.texture = TEX_STREET_LAMP
		sp.pixel_size = 0.0130
		sp.position = Vector3(0.0, 1.54, 0.0)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		holder.add_child(sp)

		var sh := Sprite3D.new()
		sh.name = "Shadow"
		sh.pixel_size = 0.0055
		holder.add_child(sh)
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), Vector3(0.75, 1.0, 0.65), 0.45)

		var light := OmniLight3D.new()
		light.name = "Light"
		light.position = Vector3(0.25, 2.65, 0.35)
		light.light_color = Color(1.0, 0.85, 0.54, 1.0)
		light.light_energy = 2.2
		light.omni_range = 11.5
		light.omni_attenuation = 1.2
		light.visible = false
		holder.add_child(light)

		var pool := Sprite3D.new()
		pool.name = "LightPool"
		pool.texture = TEX_LIGHT_POOL
		pool.pixel_size = 0.028
		pool.position = Vector3(0.25, 0.028, 0.15)
		pool.axis = Vector3.AXIS_Y
		pool.modulate = Color(1.0, 0.9, 0.62, 0.0)
		pool.shaded = false
		pool.render_priority = 3
		pool.visible = false
		holder.add_child(pool)

		lighting.register_night_light(light, pool, 2.2)


func _add_prop(
	node_name: String,
	tex: Texture2D,
	world_pos: Vector3,
	px_size: float,
	lighting: DayNightLighting,
	shadow_scale: Vector3,
	shadow_weight: float,
	collider_size: Vector3
) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = Vector3(world_pos.x, 0.0, world_pos.z)
	if shadow_scale != Vector3.ZERO:
		root.set_meta("shadow_scale", shadow_scale)
		root.set_meta("shadow_weight", shadow_weight)
	(_current_group if _current_group != null else self).add_child(root)

	var sp := Sprite3D.new()
	sp.name = "Visual"
	sp.texture = tex
	sp.pixel_size = px_size
	sp.position = Vector3(0.0, world_pos.y, 0.0)
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(sp)

	if _atmosphere != null and _is_foliage_name(node_name):
		var is_bush := node_name.begins_with("FlowerBush_") or node_name.begins_with("NewBush_")
		var sway_amp := 1.8 if is_bush else (1.55 if (node_name.begins_with("TropTree_") or node_name.begins_with("NewTree_")) else 1.25)
		var trunk_cut := 0.90 if is_bush else (0.56 if (node_name.begins_with("TropTree_") or node_name.begins_with("NewTree_")) else 0.78)
		_atmosphere.register_sway_sprite(sp, sway_amp, trunk_cut)

	if shadow_scale != Vector3.ZERO:
		var sh := Sprite3D.new()
		sh.name = "Shadow"
		sh.pixel_size = 0.0075
		root.add_child(sh)
		lighting.register_shadow(sh, Vector3(0.0, 0.025, 0.0), shadow_scale, shadow_weight)

	if collider_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.name = "Collider"
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		var box := BoxShape3D.new()
		box.size = collider_size
		cs.shape = box
		cs.position = Vector3(0.0, collider_size.y * 0.5, 0.0)
		sb.add_child(cs)
		root.add_child(sb)
