extends TestCase

const HOUSE_SCENE := "res://contexts/scenery/house/house.tscn"
const MAIN_SCENE := "res://app/main.tscn"
const ROUTE_STEP := 0.1
const BODY_CLEARANCE := 0.38
const KNEE_HEIGHT := 0.35


func _spawn_house() -> House:
	var house := (load(HOUSE_SCENE) as PackedScene).instantiate() as House
	spawn(house)
	return house


func test_house_has_rooms_lights_dust_and_sounds() -> void:
	var house := _spawn_house()
	assert_true(house.is_in_group(House.GROUP), "entra no grupo das casas")
	for material_name: String in ["wallpaper", "linoleum", "carpet", "siding", "tv_static"]:
		assert_true(
			house.has_node(House.MESH_PREFIX + material_name), "tem malha de %s" % material_name
		)
	var collision := house.get_node("Collision") as StaticBody3D
	assert_true(collision.get_child_count() > 100, "paredes, moveis e degraus tem colisao")
	assert_true(house.lights().porch_light().omni_range > 5.0, "luz da varanda alcanca o quintal")
	assert_true(house.lights().tv_light() != null, "a TV chuviscando ilumina a sala")
	assert_eq(house.lights().microwave_clock().text, "12:00", "relogio do micro-ondas pisca 12:00")
	assert_true(house.atmosphere() != null, "tem o filtro de camera antiga")
	assert_true(house.get_node("Dust") is CPUParticles3D, "tem poeira no ar")
	for sound_name: String in ["FridgeHum", "ClockTick", "TvStatic"]:
		var sound := house.get_node(sound_name) as AudioStreamPlayer3D
		var stream := sound.stream as AudioStreamWAV
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s repete sem parar" % sound_name)
	assert_true(house.has_node("SliderBlinds"), "persianas da porta de correr balancam")
	assert_true(house.has_node("ShowerCurtain"), "cortina do chuveiro balanca")


func test_every_material_has_a_look() -> void:
	var palette := House.materials()
	for material_name: String in House.build_parts().material_names():
		assert_true(palette.has(material_name), "material %s existe" % material_name)


func test_house_is_rich_in_detail() -> void:
	var parts := House.build_parts()
	assert_true(parts.parts.size() > 1500, "mais de 1500 pecas")
	assert_true(parts.material_names().size() > 60, "mais de 60 materiais")


func test_player_can_walk_every_route() -> void:
	var blockers := _body_height_blockers(House.build_parts())
	for route: PackedVector2Array in HouseLayout.walk_routes():
		for point_index: int in range(route.size() - 1):
			var start := route[point_index]
			var end := route[point_index + 1]
			var steps := ceili(start.distance_to(end) / ROUTE_STEP)
			for step: int in range(steps + 1):
				var point := start.lerp(end, float(step) / float(steps))
				var hit := _first_hit(point, blockers)
				assert_eq(hit, "", "o jogador passa em %s" % point)


func test_lights_flicker_and_clock_blinks() -> void:
	var house := _spawn_house()
	var lights := house.lights()
	var lowest := INF
	var highest := -INF
	for step: int in range(120):
		lights.update_at(float(step) * 0.05)
		lowest = minf(lowest, lights.porch_light().light_energy)
		highest = maxf(highest, lights.porch_light().light_energy)
	assert_near(lowest, 0.0, 0.001, "a lampada da varanda apaga")
	assert_true(highest > 1.0, "e volta a acender")
	lights.update_at(0.3)
	assert_true(lights.microwave_clock().visible, "12:00 aceso")
	lights.update_at(0.9)
	assert_true(not lights.microwave_clock().visible, "12:00 apagado")


func test_main_has_the_house_without_grass_inside() -> void:
	var scene := (load(MAIN_SCENE) as PackedScene).instantiate() as Node3D
	var grass := scene.get_node("World/Grass") as GrassField
	grass.chunks_per_frame = 0
	grass.first_frame_chunks = 0
	var forest := scene.get_node("Forest") as Forest
	forest.tree_count = 10
	forest.sapling_count = 0
	forest.bush_count = 0
	forest.stick_count = 0
	spawn(scene)
	var house := scene.get_node("House") as House
	assert_true(house != null, "cena Main inclui a casa")
	assert_true(grass.extra_cleared_areas.has(house.yard_world_rect()), "sem capim no quintal")
	var forest_area := forest.world_area()
	assert_true(not forest_area.intersects(house.yard_world_rect()), "a casa fica fora da floresta")


func _body_height_blockers(parts: HouseParts) -> Array[AABB]:
	var body_bottom := HouseLayout.FLOOR_TOP + KNEE_HEIGHT
	var body_top := HouseLayout.FLOOR_TOP + HouseLayout.PLAYER_HEIGHT
	var blockers: Array[AABB] = []
	for box_collider: HouseCollider in parts.colliders:
		var bounds := box_collider.bounds()
		if bounds.end.y <= body_bottom:
			continue
		if bounds.position.y >= body_top:
			continue
		blockers.append(bounds)
	return blockers


func _first_hit(point: Vector2, blockers: Array[AABB]) -> String:
	var body_bottom := HouseLayout.FLOOR_TOP + KNEE_HEIGHT
	var body_height := HouseLayout.PLAYER_HEIGHT - KNEE_HEIGHT
	var low_corner := Vector3(point.x - BODY_CLEARANCE, body_bottom, point.y - BODY_CLEARANCE)
	var body := AABB(low_corner, Vector3(BODY_CLEARANCE * 2.0, body_height, BODY_CLEARANCE * 2.0))
	for blocker: AABB in blockers:
		if body.intersects(blocker):
			return str(blocker)
	return ""
