extends TestCase


func test_every_mesh_of_the_catalog_exists() -> void:
	var library := PlantLibrary.new()
	var kinds := PlantCatalog.trees() + PlantCatalog.undergrowth()
	for kind: PlantKind in kinds:
		for mesh_name: String in kind.near_meshes + kind.mid_meshes + kind.far_meshes:
			assert_true(library.has_mesh(mesh_name), "malha existe: " + mesh_name)


func test_every_surface_has_color_texture() -> void:
	var library := PlantLibrary.new()
	for mesh_name: String in ["pine_a_near", "broadleaf_near", "young_near", "grass_a_near"]:
		var mesh := library.mesh_named(mesh_name)
		for surface_index: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface_index)
			assert_true(_color_texture(material) != null, "textura de cor em " + mesh_name)


func _color_texture(material: Material) -> Texture2D:
	var leaf := material as ShaderMaterial
	if leaf != null:
		return leaf.get_shader_parameter("leaf_color") as Texture2D
	var solid := material as StandardMaterial3D
	return solid.albedo_texture
