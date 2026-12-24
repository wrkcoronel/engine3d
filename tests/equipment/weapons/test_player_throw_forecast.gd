extends TestCase

const GAME_SCENE := "res://tests/support/small_game.tscn"
const THROW := Vector3(0.0, 3.0, 7.2)
const HELD_HEIGHT := 2.2


func _player() -> CharacterBody3D:
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	(game.get_node("Entity") as SpectralEntity).set_entity_enabled(false)
	var player := game.get_node("Player") as CharacterBody3D
	player.global_position.y = HELD_HEIGHT
	return player


func test_forecast_matches_the_real_throw() -> void:
	var player := _player()
	await tree.physics_frame
	var rig := player.get_node("Rig") as PlayerRig
	player.global_position.y = HELD_HEIGHT
	var forecast := PlayerThrowForecast.new(player, THROW).stopping_point()
	rig.captivity.throw_away(THROW)
	for frame: int in 400:
		await tree.physics_frame
		if not rig.captivity.is_active():
			break
	var error := player.global_position.distance_to(forecast)
	var places := "previsto %s, parou em %s" % [forecast, player.global_position]
	assert_true(error < 0.8, "a previsao erra pouco: %s" % places)


func test_stronger_throw_stops_farther() -> void:
	var player := _player()
	await tree.physics_frame
	var start := player.global_position
	var weak := PlayerThrowForecast.new(player, THROW).stopping_point()
	var strong := PlayerThrowForecast.new(player, THROW * 1.4).stopping_point()
	assert_true(strong.z - start.z > (weak.z - start.z) * 1.3, "acompanha a forca do arremesso")


func test_letting_go_falls_in_place() -> void:
	var player := _player()
	await tree.physics_frame
	var start := player.global_position
	var stop := PlayerThrowForecast.new(player, Vector3.ZERO).stopping_point()
	assert_near(stop.x, start.x, 0.01, "sem arremesso cai onde esta")
	assert_near(stop.z, start.z, 0.01, "sem arremesso cai onde esta")
	assert_true(stop.y < start.y - 0.5, "e desce ate o chao")
