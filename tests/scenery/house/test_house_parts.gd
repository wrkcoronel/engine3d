extends TestCase


func test_merger_makes_one_mesh_per_material() -> void:
	var parts := HouseParts.new()
	parts.box("wood", Vector3(0.0, 0.5, 0.0), Vector3.ONE)
	parts.box("wood", Vector3(3.0, 0.5, 0.0), Vector3.ONE)
	parts.cylinder("steel", Vector3.ZERO, 0.2, 1.0)
	var meshes := HouseMeshMerger.merge_by_material(parts.parts)
	assert_eq(meshes.size(), 2, "uma malha por material")
	var wood := meshes["wood"] as ArrayMesh
	assert_near(wood.get_aabb().size.x, 4.0, 0.001, "a malha junta as duas caixas")


func test_only_solid_parts_collide() -> void:
	var parts := HouseParts.new()
	parts.box("wood", Vector3.ZERO, Vector3.ONE)
	parts.solid_box("wood", Vector3(2.0, 0.0, 0.0), Vector3.ONE)
	parts.collider(Vector3(5.0, 0.0, 0.0), Vector3.ONE)
	assert_eq(parts.colliders.size(), 2, "so a caixa solida e a colisao pura")
	var shapes := HouseMeshMerger.collision_shapes(parts.colliders)
	assert_eq(shapes.size(), 2, "uma forma por colisao")
	for shape: CollisionShape3D in shapes:
		shape.free()


func test_lathe_has_the_profile_size() -> void:
	var cup := HouseLathe.build(HouseProfiles.open_cup(0.04, 0.05, 0.1, 0.005), 12)
	var size := cup.get_aabb().size
	assert_near(size.y, 0.1, 0.001, "altura do copo")
	assert_near(size.x, 0.1, 0.002, "largura da boca do copo")


func test_rod_goes_from_start_to_end() -> void:
	var parts := HouseParts.new()
	parts.rod("steel", Vector3.ZERO, Vector3(0.0, 0.0, 1.0), 0.01)
	var placement := parts.parts[0].placement
	assert_near(placement.origin.z, 0.5, 0.001, "no meio do caminho")
	assert_near(absf(placement.basis.y.z), 1.0, 0.001, "aponta para o fim")


func test_collider_bounds_follow_turn() -> void:
	var turned := HouseCollider.new(
		Vector3.ZERO, Vector3(2.0, 0.1, 0.1), Vector3(0.0, PI * 0.5, 0.0)
	)
	var bounds := turned.bounds()
	assert_near(bounds.size.z, 2.0, 0.001, "girada fica comprida em z")
	assert_near(bounds.size.x, 0.1, 0.001, "e fina em x")
