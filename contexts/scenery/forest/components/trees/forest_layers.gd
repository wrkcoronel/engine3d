class_name ForestLayers
extends RefCounted

const TREES := "trees"
const SAPLINGS := "saplings"
const BUSHES := "bushes"
const STICKS := "sticks"
const STUMPS := "stumps"
const PALE_BARK_COLOR := Color(0.62, 0.6, 0.56)
const ROTTEN_WOOD_COLOR := Color(0.33, 0.28, 0.23)
const TREE_VARIANTS := 6
const BUSH_VARIANTS := 4
const STICK_VARIANTS := 4
const STUMP_VARIANTS := 3


static func trees(random_seed: int, tree_count: int, near: float, far: float) -> ForestLayer:
	var layer := _layer(TREES, tree_count, 1.6, _bark(PALE_BARK_COLOR))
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
	var layer := _layer(SAPLINGS, sapling_count, 0.9, _bark(PALE_BARK_COLOR))
	for variant_index: int in TREE_VARIANTS:
		var variant_seed := random_seed * 200 + variant_index
		layer.meshes.append(BareTreeMesh.build(variant_seed, true))
	layer.near_distance = 32.0
	layer.min_scale = 0.25
	layer.max_scale = 0.5
	return layer


static func bushes(random_seed: int, bush_count: int) -> ForestLayer:
	var layer := _layer(BUSHES, bush_count, 0.6, _bark(PALE_BARK_COLOR))
	for variant_index: int in BUSH_VARIANTS:
		layer.meshes.append(TwigBushMesh.build(random_seed * 1000 + variant_index))
	layer.near_distance = 28.0
	layer.min_scale = 0.7
	layer.max_scale = 1.4
	return layer


static func sticks(random_seed: int, stick_count: int) -> ForestLayer:
	var layer := _layer(STICKS, stick_count, 0.8, _bark(ROTTEN_WOOD_COLOR))
	for variant_index: int in STICK_VARIANTS:
		layer.meshes.append(DeadwoodMeshes.stick_pile(random_seed * 3000 + variant_index))
	layer.near_distance = 20.0
	layer.follows_slope = true
	return layer


static func stumps(random_seed: int, stump_count: int) -> ForestLayer:
	var layer := _layer(STUMPS, stump_count, 3.0, _bark(ROTTEN_WOOD_COLOR))
	for variant_index: int in STUMP_VARIANTS:
		layer.meshes.append(DeadwoodMeshes.stump(random_seed * 4000 + variant_index))
	layer.near_distance = 45.0
	layer.min_scale = 0.8
	layer.max_scale = 1.3
	layer.collision_radius = 0.3
	layer.collision_height = 1.0
	return layer


static func rotten_wood_material() -> StandardMaterial3D:
	return _bark(ROTTEN_WOOD_COLOR)


static func _layer(label: String, count: int, spacing: float, material: Material) -> ForestLayer:
	var layer := ForestLayer.new()
	layer.label = label
	layer.count = count
	layer.spacing = spacing
	layer.material = material
	return layer


static func _bark(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
