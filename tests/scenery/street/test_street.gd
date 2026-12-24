extends TestCase

const STREET := preload("res://contexts/scenery/street/street.tscn")
const HALF_WIDTH := 3.4
const LENGTH := 120.0


func test_lamps_stand_beside_the_road_with_yellow_light() -> void:
	var street := _built_street()
	var lamps := street.lamps()
	assert_true(lamps.size() >= 6, "fileira de postes")
	for lamp: StreetLamp in lamps:
		assert_true(absf(lamp.position.z) > HALF_WIDTH, "poste fora do asfalto")
	var light := StreetLamp.LIGHT_COLOR
	assert_true(light.r > light.g and light.g > light.b * 2.0, "luz amarela")


func test_lamp_reacts_to_the_creature_that_walks_by() -> void:
	var street := _built_street()
	var lamp := street.lamps()[0]
	for _frame: int in 40:
		tree.call_group(StreetLamp.THREATENED_GROUP, "sentir_presenca", lamp.global_position)
		lamp.call("_process", 1.0 / 60.0)
	assert_true(lamp.current_brightness() < 0.1, "a luz falha com a criatura embaixo dela")


func test_asphalt_is_solid() -> void:
	var street := _built_street()
	await tree.physics_frame
	await tree.physics_frame
	var ray := PhysicsRayQueryParameters3D.create(Vector3(60.0, 3.0, 1.0), Vector3(60.0, -3.0, 1.0))
	var hit := street.get_world_3d().direct_space_state.intersect_ray(ray)
	assert_true(not hit.is_empty(), "da para andar no asfalto")


func test_wires_hang_between_the_poles() -> void:
	var from := Vector3(0.0, 7.0, 0.0)
	var to := Vector3(25.0, 7.0, 0.0)
	assert_eq(PowerLine.hanging_point(from, to, 0.0), from, "preso na primeira ponta")
	assert_eq(PowerLine.hanging_point(from, to, 1.0), to, "preso na segunda ponta")
	assert_true(PowerLine.hanging_point(from, to, 0.5).y < 6.8, "o meio do fio cai")


func _built_street() -> Street:
	var path := Curve2D.new()
	path.add_point(Vector2.ZERO)
	path.add_point(Vector2(LENGTH, 0.0))
	var street := STREET.instantiate() as Street
	spawn(street)
	var flat_road := func(_distance: float) -> float: return 0.0
	var flat_ground := func(_place: Vector3) -> float: return 0.0
	street.build(path, flat_road, flat_ground, HALF_WIDTH, Vector2(60.0, 0.0))
	return street
