class_name ForestLayers
extends RefCounted

const TREES := "trees"
const SAPLINGS := "saplings"
const BUSHES := "bushes"
const STICKS := "sticks"
const STUMPS := "stumps"
const PALE_BARK_TINT := Color(1.0, 0.98, 0.95)
const ROTTEN_WOOD_TINT := Color(0.8, 0.74, 0.68)
const PALE_BARK_FOLDER := "res://assets/textures/pale_bark/"
const ROTTEN_BARK_FOLDER := "res://assets/textures/rotten_bark/"
const BIRCH_LOG_FOLDER := "res://assets/textures/birch_log/"
const BIRCH_LOG_TINT := Color(1.0, 1.0, 1.0)
const BARK_METERS_PER_TILE := 0.8
const TREE_VARIANTS := 6
const BUSH_VARIANTS := 4
const STICK_VARIANTS := 4
const STUMP_VARIANTS := 3


static func trees(random_seed: int, tree_count: int, near: float, far: float) -> ForestLayer:
	var layer := _layer(TREES, tree_count, 1.6, _bark(PALE_BARK_FOLDER, PALE_BARK_TINT))
	for variant_index: int in TREE_VARIANTS:
		var variant_seed := random_seed * 100 + variant_index
		layer.meshes.append(BareTreeMesh.build(variant_seed, true))
		layer.far_meshes.append(BareTreeMesh.build(variant_seed, false))
	layer.near_distance = near
	layer.far_distance = far
	layer.min_scale = 0.8
	layer.max_scale = 1.2
	layer.sink_depth = 0.3
	layer.casts_shadow = true
	layer.collision_radius = 0.18
	layer.collision_height = 4.0
	return layer


static func saplings(random_seed: int, sapling_count: int) -> ForestLayer:
	var layer := _layer(SAPLINGS, sapling_count, 0.9, _bark(PALE_BARK_FOLDER, PALE_BARK_TINT))
	for variant_index: int in TREE_VARIANTS:
		var variant_seed := random_seed * 200 + variant_index
		layer.meshes.append(BareTreeMesh.build(variant_seed, true))
	layer.near_distance = 32.0
	layer.min_scale = 0.3
	layer.max_scale = 0.7
	return layer


static func bushes(random_seed: int, bush_count: int) -> ForestLayer:
	var layer := _layer(BUSHES, bush_count, 0.6, _bark(PALE_BARK_FOLDER, PALE_BARK_TINT))
	for variant_index: int in BUSH_VARIANTS:
		layer.meshes.append(TwigBushMesh.build(random_seed * 1000 + variant_index))
	layer.near_distance = 28.0
	layer.min_scale = 0.7
	layer.max_scale = 1.4
	return layer


static func sticks(random_seed: int, stick_count: int) -> ForestLayer:
	var layer := _layer(STICKS, stick_count, 0.8, _bark(ROTTEN_BARK_FOLDER, ROTTEN_WOOD_TINT))
	for variant_index: int in STICK_VARIANTS:
		layer.meshes.append(DeadwoodMeshes.stick_pile(random_seed * 3000 + variant_index))
	layer.near_distance = 20.0
	layer.follows_slope = true
	return layer


static func stumps(random_seed: int, stump_count: int) -> ForestLayer:
	var layer := _layer(STUMPS, stump_count, 3.0, _bark(ROTTEN_BARK_FOLDER, ROTTEN_WOOD_TINT))
	for variant_index: int in STUMP_VARIANTS:
		layer.meshes.append(DeadwoodMeshes.stump(random_seed * 4000 + variant_index))
	layer.near_distance = 45.0
	layer.min_scale = 0.8
	layer.max_scale = 1.3
	layer.collision_radius = 0.3
	layer.collision_height = 1.0
	return layer


static func birch_log_material() -> StandardMaterial3D:
	return _bark(BIRCH_LOG_FOLDER, BIRCH_LOG_TINT)


static func rotten_wood_material() -> StandardMaterial3D:
	return _bark(ROTTEN_BARK_FOLDER, ROTTEN_WOOD_TINT)


static func _layer(label: String, count: int, spacing: float, material: Material) -> ForestLayer:
	var layer := ForestLayer.new()
	layer.label = label
	layer.count = count
	layer.spacing = spacing
	layer.material = material
	return layer


static func _bark(folder: String, tint: Color) -> StandardMaterial3D:
	var material := PbrTextureSet.triplanar_material(folder, tint, BARK_METERS_PER_TILE)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
