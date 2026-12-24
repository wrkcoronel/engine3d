extends TestCase

const SAMPLES := 400
const GRAVITY := 9.8


func _random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	return random


func test_landing_goes_all_around_the_player_at_varied_distances() -> void:
	var random := _random()
	var quarters: Array[int] = [0, 0, 0, 0]
	var nearest := INF
	var farthest := 0.0
	for sample: int in SAMPLES:
		var spot := DropLanding.spot_around(Vector3.ZERO, random)
		nearest = minf(nearest, spot.length())
		farthest = maxf(farthest, spot.length())
		var angle := fposmod(atan2(spot.x, spot.z), TAU)
		quarters[int(angle / (TAU / 4.0)) % 4] += 1
	for amount: int in quarters:
		assert_true(amount > SAMPLES * 0.15, "cai em todas as direcoes")
	assert_true(nearest > GunDrop.PICK_UP_DISTANCE, "nunca cai ja ao alcance da mao")
	assert_true(nearest < 3.0, "as vezes cai perto")
	assert_true(farthest > 4.0, "as vezes cai mais longe")
	assert_true(farthest < 5.0, "mas nunca longe demais")


func test_launch_velocity_reaches_the_target() -> void:
	var from := Vector3(1.0, 2.0, 3.0)
	var target := Vector3(5.0, 0.0, -2.0)
	var velocity := DropLanding.launch_velocity(from, target, GRAVITY)
	var seconds := DropLanding.flight_seconds(from, target)
	var fall := Vector3.DOWN * GRAVITY * seconds * seconds * 0.5
	var arrival := from + velocity * seconds + fall
	assert_near(arrival.distance_to(target), 0.0, 0.001, "chega no ponto escolhido")


func test_landing_stays_out_of_the_plants_when_there_is_open_ground() -> void:
	var player := await _spawn_player_on_the_floor()
	var plants_on_the_right := func(place: Vector3) -> bool: return place.x > 0.0
	var landing := _landing_for(player, plants_on_the_right)
	for sample: int in 40:
		var place := landing.choose(player.global_position, player, Vector3.ZERO)
		assert_true(place.x <= 0.0, "cai fora das plantas")


func test_landing_still_finds_a_place_when_plants_are_everywhere() -> void:
	var player := await _spawn_player_on_the_floor()
	var plants_everywhere := func(_place: Vector3) -> bool: return true
	var landing := _landing_for(player, plants_everywhere)
	var place := landing.choose(player.global_position, player, Vector3.ZERO)
	var distance := Vector2(place.x, place.z).length()
	assert_near(place.y, 0.0, 0.01, "cai no chao")
	assert_true(distance > DropLanding.NEAREST_DISTANCE - 0.1, "sem cair no pe do jogador")


func _landing_for(player: CharacterBody3D, is_hidden: Callable) -> DropLanding:
	var ignored: Array[RID] = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	return DropLanding.new(space, _random(), GRAVITY, ignored, is_hidden)


func _spawn_player_on_the_floor() -> CharacterBody3D:
	var ground := StaticBody3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	ground.add_child(_collision_with(floor_box))
	ground.position.y = -0.5
	spawn(ground)
	var player := CharacterBody3D.new()
	player.add_child(_collision_with(CapsuleShape3D.new()))
	player.position.y = 1.05
	spawn(player)
	await tree.physics_frame
	await tree.physics_frame
	return player


func _collision_with(shape: Shape3D) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	return collision
