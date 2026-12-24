extends TestCase

const ENTITY_SCENE := "res://contexts/characters/entity/entity.tscn"
const TRACER_SCENE := "res://contexts/equipment/weapons/effects/tracer.tscn"
const IMPACT_SCENE := "res://contexts/equipment/weapons/effects/impact.tscn"


func test_entity_scene_loads_and_survives_the_first_hit() -> void:
	var entity := (load(ENTITY_SCENE) as PackedScene).instantiate() as SpectralEntity
	entity.random_seed = 42
	spawn(entity)
	await tree.process_frame
	assert_true(entity.has_node("Body"), "tem corpo espectral")
	var overlays := entity.find_children("*", "CanvasLayer", true, false)
	assert_true(overlays.is_empty(), "nao mexe na tela do jogador")
	assert_true(entity.has_node("Audio"), "tem audio procedural 3D")
	assert_eq(entity.current_mode(), EntityState.Mode.STARE, "comeca observando")

	var health_before := entity.remaining_health()
	entity.take_hit({}, Vector3.FORWARD, 25.0)
	assert_near(entity.remaining_health(), health_before - 25.0, 0.01, "o tiro tira vida")
	assert_eq(entity.current_mode(), EntityState.Mode.ATTACK, "levar tiro provoca a perseguicao")


func test_entity_vanishes_only_when_its_health_ends() -> void:
	var entity := _spawn_entity()
	var hits_to_die := ceili(EntityHealth.VULTO_HEALTH / 35.0)
	for _hit_index: int in hits_to_die - 1:
		entity.take_hit({}, Vector3.FORWARD, 35.0)
	assert_true(entity.current_mode() != EntityState.Mode.VANISHED, "aguenta ate o ultimo tiro")
	entity.take_hit({}, Vector3.FORWARD, 35.0)
	assert_eq(entity.current_mode(), EntityState.Mode.VANISHED, "some quando a vida zera")
	entity.take_hit({}, Vector3.FORWARD, 35.0)
	assert_near(entity.remaining_health(), 0.0, 0.01, "ignora tiro depois de sumir")


func test_entity_returns_with_full_health_only_after_dying() -> void:
	var entity := _spawn_entity()
	entity.set_hunter(true)
	entity.take_hit({}, Vector3.FORWARD, 1000.0)
	entity.call("_return_restored_after_death")
	assert_true(entity.is_hunter(), "volta a mesma criatura")
	assert_near(entity.remaining_health(), EntityHealth.HUNTER_HEALTH, 0.01, "volta com vida cheia")
	var brain: EntityBrain = entity.get("_brain")
	brain.mode = EntityState.Mode.STARE
	entity.take_hit({}, Vector3.FORWARD, 1.0)
	entity.call("_return_restored_after_death")
	var health_left := entity.remaining_health()
	assert_true(health_left < EntityHealth.HUNTER_HEALTH, "sumir sem morrer nao cura")


func _spawn_entity() -> SpectralEntity:
	var entity := (load(ENTITY_SCENE) as PackedScene).instantiate() as SpectralEntity
	entity.random_seed = 42
	spawn(entity)
	return entity


func test_gun_shooter_shots_wear_the_entity_down() -> void:
	var entity := (load(ENTITY_SCENE) as PackedScene).instantiate() as SpectralEntity
	entity.random_seed = 42
	entity.position = Vector3(0.0, 0.0, -8.0)
	spawn(entity)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.2, 0.0)
	spawn(camera)
	camera.make_current()

	var muzzle := Node3D.new()
	muzzle.position = Vector3(0.0, 1.2, -0.5)
	spawn(muzzle)

	var shooter := GunShooter.new()
	shooter.tracer_scene = load(TRACER_SCENE) as PackedScene
	shooter.impact_scene = load(IMPACT_SCENE) as PackedScene
	spawn(shooter)

	var stats := WeaponStats.new()
	stats.spread_aimed = 0.0
	stats.damage = EntityHealth.VULTO_HEALTH * 0.5

	await tree.physics_frame
	await tree.physics_frame
	shooter.fire_pellet(camera, muzzle, camera.global_basis, true, stats)
	assert_true(entity.current_mode() != EntityState.Mode.VANISHED, "aguenta o primeiro tiro real")
	shooter.fire_pellet(camera, muzzle, camera.global_basis, true, stats)
	assert_eq(entity.current_mode(), EntityState.Mode.VANISHED, "o segundo tiro real acaba com ela")
