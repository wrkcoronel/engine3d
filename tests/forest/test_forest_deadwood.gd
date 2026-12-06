extends TestCase


func test_log_basis_lies_along_the_log() -> void:
	var log_start := Vector3(0.0, 0.0, 0.0)
	var log_end := Vector3(4.0, 0.0, 0.0)
	var basis := ForestDeadwood.log_basis(log_start, log_end, 0.0)
	assert_near(basis.x.x, 1.0, 0.001, "o comprimento segue o tronco")
	assert_near(basis.y.y, 1.0, 0.001, "o lado de cima fica para cima")
	assert_near(basis.determinant(), 1.0, 0.001, "sem espelhar")


func test_logs_get_collision_and_stay_off_the_trail() -> void:
	var terrain := ForestTerrain.new(Vector2(60.0, 60.0), 4, 2)
	var trail := PackedVector2Array([Vector2(-30.0, 0.0), Vector2(30.0, 0.0)])
	var deadwood := ForestDeadwood.new()
	spawn(deadwood)
	deadwood.build(terrain, 12, trail, 1.0, 7)
	assert_true(deadwood.log_count > 5, "coloca os troncos")
	var logs := deadwood.get_node("Logs") as StaticBody3D
	assert_eq(logs.get_child_count(), deadwood.log_count, "cada tronco tem colisao")
	var center_on_trail := false
	for child: Node in logs.get_children():
		var collision := child as CollisionShape3D
		if absf(collision.position.z) < 2.0:
			center_on_trail = true
	assert_true(not center_on_trail, "o meio do tronco nao fica na trilha")


func test_log_size_matches_the_mesh() -> void:
	var log_size := DeadwoodMeshes.fallen_log_size(3)
	var log_mesh := DeadwoodMeshes.fallen_log(3)
	assert_true(log_mesh.get_aabb().size.x >= log_size.x - 0.01, "malha do tamanho do tronco")
	assert_true(log_size.y > 0.1, "tronco grosso")


func test_stump_and_sticks_have_meshes() -> void:
	var stump := DeadwoodMeshes.stump(2)
	assert_true(stump.get_aabb().size.y < 1.5, "toco e baixo")
	var sticks := DeadwoodMeshes.stick_pile(2)
	assert_true(sticks.get_aabb().size.y < 0.3, "galhos ficam deitados")
