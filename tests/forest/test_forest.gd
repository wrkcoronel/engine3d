extends TestCase

const FOREST_SCENE := "res://contexts/scenery/forest/forest.tscn"
const MAIN_SCENE := "res://app/main.tscn"


func _small_forest() -> Forest:
	var forest := (load(FOREST_SCENE) as PackedScene).instantiate() as Forest
	forest.area_size = Vector2(40.0, 40.0)
	forest.tree_count = 60
	forest.sapling_count = 40
	forest.bush_count = 80
	forest.stick_count = 40
	forest.stump_count = 6
	forest.log_count = 5
	forest.pit_count = 2
	return forest


func test_forest_plants_every_layer() -> void:
	var forest := _small_forest()
	spawn(forest)
	assert_true(forest.cell_count() > 1, "divide a floresta em celulas")
	assert_true(forest.total_count_of(ForestLayers.TREES) > 30, "planta as arvores")
	assert_true(forest.total_count_of(ForestLayers.SAPLINGS) > 20, "planta arvores novas")
	assert_true(forest.total_count_of(ForestLayers.BUSHES) > 40, "planta moitas")
	assert_true(forest.total_count_of(ForestLayers.STICKS) > 20, "espalha galhos no chao")
	assert_true(forest.total_count_of(ForestLayers.STUMPS) > 0, "tem tocos")
	assert_true(forest.deadwood().log_count > 0, "tem troncos caidos")
	assert_true(forest.has_node("Ground/LeafLitter"), "tem chao de folhas")
	assert_true(forest.has_node("Ground/Collision"), "o chao tem colisao")
	assert_true(forest.darkness() != null, "tem o filtro de escuro")
	assert_true(forest.is_in_group(Forest.GROUP), "entra no grupo das florestas")


func test_trees_sit_on_the_ground() -> void:
	var forest := _small_forest()
	spawn(forest)
	var lowest_gap := INF
	var highest_gap := -INF
	for child: Node in forest.get_children():
		var cell := child as ForestCell
		if cell == null:
			continue
		var trunks := cell.get_node_or_null("Trunks") as StaticBody3D
		if trunks == null:
			continue
		for shape_node: Node in trunks.get_children():
			var collision := shape_node as CollisionShape3D
			var cylinder := collision.shape as CylinderShape3D
			var bottom := collision.position.y - cylinder.height * 0.5
			var ground_point := Vector2(collision.position.x, collision.position.z)
			var gap := bottom - forest.terrain().height_at(ground_point)
			lowest_gap = minf(lowest_gap, gap)
			highest_gap = maxf(highest_gap, gap)
	assert_true(highest_gap <= 0.001, "nenhum tronco flutua")
	assert_true(lowest_gap > -0.5, "nenhum tronco afunda demais")


func test_clearing_has_no_trees_and_flat_ground() -> void:
	var forest := _small_forest()
	forest.clearing_center = Vector2(2.0, 3.0)
	forest.clearing_radius = 5.0
	spawn(forest)
	var tree_in_clearing := false
	for child: Node in forest.get_children():
		var trunks := child.get_node_or_null("Trunks") as StaticBody3D
		if trunks == null:
			continue
		for shape_node: Node in trunks.get_children():
			var collision := shape_node as CollisionShape3D
			var flat_point := Vector2(collision.position.x, collision.position.z)
			if flat_point.distance_to(forest.clearing_center) < forest.clearing_radius:
				tree_in_clearing = true
	assert_true(not tree_in_clearing, "nenhuma arvore na clareira")
	var center_height := forest.terrain().height_at(Vector2(2.0, 3.0))
	var near_center_height := forest.terrain().height_at(Vector2(3.5, 3.0))
	assert_near(near_center_height, center_height, 0.01, "chao plano na clareira")


func test_darkness_area_follows_forest_position() -> void:
	var forest := _small_forest()
	forest.position = Vector3(100.0, 0.0, 50.0)
	spawn(forest)
	var area := forest.world_area()
	assert_near(area.get_center().x, 100.0, 0.001, "centro x no mundo")
	assert_near(area.get_center().y, 50.0, 0.001, "centro z no mundo")
	assert_eq(forest.darkness().world_area, area, "filtro usa a area da floresta")


func test_main_includes_the_forest() -> void:
	var scene := (load(MAIN_SCENE) as PackedScene).instantiate() as Node3D
	var grass := scene.get_node("World/Grass") as GrassField
	grass.chunks_per_frame = 0
	grass.first_frame_chunks = 0
	var forest := scene.get_node("Forest") as Forest
	forest.tree_count = 10
	forest.sapling_count = 0
	forest.bush_count = 0
	forest.stick_count = 0
	spawn(scene)
	assert_true(scene.has_node("Forest"), "cena Main inclui a floresta")
