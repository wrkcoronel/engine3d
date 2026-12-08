extends TestCase

const FOLDERS: Array[String] = [
	"res://assets/textures/forest_leaf_litter/",
	"res://assets/textures/pale_bark/",
	"res://assets/textures/rotten_bark/",
	"res://assets/textures/birch_log/",
]


func test_every_texture_folder_has_all_four_maps() -> void:
	for folder: String in FOLDERS:
		var textures := PbrTextureSet.load_folder(folder)
		assert_true(textures.color != null, "cor em " + folder)
		assert_true(textures.normal != null, "relevo em " + folder)
		assert_true(textures.roughness != null, "aspereza em " + folder)
		assert_true(textures.ambient_occlusion != null, "sombra de canto em " + folder)


func test_triplanar_material_uses_the_textures() -> void:
	var material := PbrTextureSet.triplanar_material(FOLDERS[1], Color.WHITE, 0.5)
	assert_true(material.uv1_triplanar, "a textura cobre o tronco sem UV")
	assert_true(material.normal_enabled, "o relevo fica ligado")
	assert_true(material.albedo_texture != null, "a cor vem da textura")
	assert_near(material.uv1_scale.x, 2.0, 0.001, "meio metro por repeticao")
