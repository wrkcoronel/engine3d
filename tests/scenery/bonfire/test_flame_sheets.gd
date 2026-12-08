extends TestCase


func test_flame_column_is_tall_like_a_big_bonfire() -> void:
	var column := FlameSheets.build(BonfireMaterials.flame())
	spawn(column)
	var sheets := FlameSheets.sheets_of(column)
	assert_eq(String(column.name), FlameSheets.COLUMN_NAME, "nome da coluna de fogo")
	assert_true(sheets.size() >= 3, "varias camadas de chama")
	assert_true(FlameSheets.tallest_flame(column) > 4.0, "chama bem mais alta que a pilha")


func test_flame_sheets_do_not_cast_shadows() -> void:
	var column := FlameSheets.build(BonfireMaterials.flame())
	spawn(column)
	for sheet: MeshInstance3D in FlameSheets.sheets_of(column):
		var shadow_setting := sheet.cast_shadow
		var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		assert_eq(shadow_setting, no_shadow, "o fogo nao faz sombra")
		assert_true(sheet.custom_aabb.size.x > 0.0, "a caixa de corte cobre a chama girando")
