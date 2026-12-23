extends TestCase


func test_every_level_of_a_cell_switches_at_the_same_distance() -> void:
	var planter := _planter_with_one_cell()
	planter.streamer().show_around(Vector3.ZERO)
	var groups := planter.find_children("*", "MultiMeshInstance3D", true, false)
	assert_eq(groups.size(), 3, "duas malhas de perto e uma de longe")
	var first := groups[0] as MultiMeshInstance3D
	for node: Node in groups:
		var group := node as MultiMeshInstance3D
		assert_eq(group.custom_aabb, first.custom_aabb, "mesmos limites na celula")


func test_only_plants_around_the_viewer_are_loaded() -> void:
	var streamer := _planter_with_one_cell().streamer()
	streamer.show_around(Vector3(500.0, 0.0, 0.0))
	assert_eq(streamer.shown_count(), 0, "longe, nada carregado")
	streamer.show_around(Vector3.ZERO)
	assert_eq(streamer.shown_count(), streamer.group_count(), "perto, tudo carregado")
	streamer.show_around(Vector3(500.0, 0.0, 0.0))
	await tree.process_frame
	assert_eq(streamer.shown_count(), 0, "ao se afastar, descarrega")


func _planter_with_one_cell() -> UndergrowthPlanter:
	var planter := UndergrowthPlanter.new()
	spawn(planter)
	planter.streamer().set_process(false)
	var trail := SunlitTrail.new(PackedVector2Array([Vector2.ZERO, Vector2(0.0, 20.0)]))
	planter.setup(PlantLibrary.new(), SunlitTerrain.new(Vector2(180.0, 180.0), 7, trail), 1)
	var kind := PlantKind.new("teste", ["grass_a_near", "grass_b_near"], ["grass_a_mid"])
	planter.plant(kind, PackedVector2Array([Vector2(1.0, 1.0), Vector2(5.0, 6.0)]))
	return planter
