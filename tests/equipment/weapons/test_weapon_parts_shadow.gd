extends TestCase

const GUN_SCENE := "res://contexts/equipment/weapons/gun.tscn"
const PART_PATH := "Pistola/Visual/Armacao"
const SHADOW_ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const SHADOW_OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func test_parts_cast_no_shadow_by_default() -> void:
	var part := _spawn_part(false)
	assert_eq(part.cast_shadow, SHADOW_OFF, "nas outras cenas continua sem sombra")


func test_parts_cast_shadow_when_the_scene_asks() -> void:
	var part := _spawn_part(true)
	assert_eq(part.cast_shadow, SHADOW_ON, "uma peca escurece a outra")


func _spawn_part(casts_shadow: bool) -> MeshInstance3D:
	var packed_gun := load(GUN_SCENE) as PackedScene
	var gun := packed_gun.instantiate() as Gun
	gun.parts_cast_shadow = casts_shadow
	spawn(gun)
	return gun.get_node(PART_PATH) as MeshInstance3D
