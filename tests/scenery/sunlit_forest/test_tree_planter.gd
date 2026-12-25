extends TestCase

const FAR_AWAY := Vector3(500.0, 0.0, 0.0)


func test_only_trees_around_the_viewer_are_built() -> void:
	var planter := _planter_with_two_trees()
	planter.streamer().show_around(FAR_AWAY)
	assert_eq(planter.streamer().shown_count(), 0, "longe, nenhuma arvore montada")
	planter.streamer().show_around(Vector3.ZERO)
	assert_eq(planter.streamer().shown_count(), 2, "perto, as duas aparecem")


func test_trunks_stay_solid_even_when_the_tree_is_not_built() -> void:
	var planter := _planter_with_two_trees()
	planter.streamer().show_around(FAR_AWAY)
	assert_eq(planter.get_node("Trunks").get_child_count(), 2, "o tronco sempre bloqueia")


func test_every_level_of_a_tree_switches_at_the_same_distance() -> void:
	var planter := _planter_with_two_trees()
	planter.streamer().show_around(Vector3.ZERO)
	var tree_node := planter.streamer().get_child(0)
	var first := tree_node.get_child(0) as MeshInstance3D
	for index: int in 5:
		var level := tree_node.get_child(index) as MeshInstance3D
		assert_eq(level.custom_aabb, first.custom_aabb, "mesmos limites em cada nivel")


func _planter_with_two_trees() -> TreePlanter:
	var planter := TreePlanter.new()
	spawn(planter)
	var trail := SunlitTrail.new(PackedVector2Array([Vector2.ZERO, Vector2(0.0, 20.0)]))
	planter.setup(PlantLibrary.new(), SunlitTerrain.new(Vector2(180.0, 180.0), 7, trail), 1)
	planter.streamer().set_process(false)
	var pines := PlantCatalog.trees()[0]
	planter.plant(pines, PackedVector2Array([Vector2(8.0, 1.0), Vector2(12.0, 6.0)]))
	return planter
