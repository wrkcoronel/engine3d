extends TestCase


func _vertex_count(mesh: ArrayMesh) -> int:
	var arrays := mesh.surface_get_arrays(0)
	var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	return vertices.size()


func test_far_tree_is_lighter_than_near_tree() -> void:
	var near_tree := BareTreeMesh.build(4, true)
	var far_tree := BareTreeMesh.build(4, false)
	assert_true(_vertex_count(far_tree) > 0, "tronco tem malha")
	assert_true(_vertex_count(near_tree) > _vertex_count(far_tree) * 2, "galhos so de perto")


func test_trunk_is_the_same_in_both_levels() -> void:
	var near_tree := BareTreeMesh.build(8, true)
	var far_tree := BareTreeMesh.build(8, false)
	var near_height := near_tree.get_aabb().end.y
	var far_height := far_tree.get_aabb().end.y
	assert_true(far_height > 6.5, "tronco alto e fino")
	assert_true(near_height >= far_height - 0.01, "o tronco de longe e o mesmo de perto")


func test_point_along_follows_the_trunk() -> void:
	var points := PackedVector3Array([Vector3.ZERO, Vector3(0.0, 2.0, 0.0), Vector3(0.0, 4.0, 0.0)])
	var middle := BareTreeMesh.point_along(points, 0.5)
	assert_near(middle.y, 2.0, 0.001, "meio do tronco")
	var top := BareTreeMesh.point_along(points, 1.0)
	assert_near(top.y, 4.0, 0.001, "topo do tronco")


func test_bush_has_thin_stems() -> void:
	var bush := TwigBushMesh.build(2)
	var bush_size := bush.get_aabb().size
	assert_true(bush_size.y > 0.5, "galhos sobem do chao")
	assert_true(bush_size.y < 2.5, "moita baixa")
