extends TestCase

const HEALTH := preload("res://contexts/characters/player/health/health.tscn")
const KIT := preload("res://contexts/characters/player/health/medkit.tscn")
const ENTITY := preload("res://contexts/characters/entity/entity.tscn")


func _game() -> Node3D:
	var world := Node3D.new()
	var player := CharacterBody3D.new()
	player.name = "Player"
	world.add_child(player)
	world.add_child(ENTITY.instantiate())
	world.add_child(HEALTH.instantiate())
	spawn(world)
	return world


func test_both_types_kill_in_three_contacts() -> void:
	var game := _game()
	var health := game.get_node("Health") as CanvasLayer
	var entity := game.get_node("Entity") as SpectralEntity
	assert_eq(health.get("health"), 100, "começa com vida cheia")
	entity.struck.emit(SpectralEntity.ATTACK_DAMAGE)
	assert_eq(health.get("health"), 62, "primeiro acerto do Vulto")
	entity.set_hunter(true)
	entity.struck.emit(SpectralEntity.ATTACK_DAMAGE)
	assert_eq(health.get("health"), 24, "a troca preserva ferimentos")
	entity.struck.emit(SpectralEntity.ATTACK_DAMAGE)
	assert_eq(health.get("health"), 0, "limita o dano a zero")
	assert_true(bool(health.get("dead")) and tree.paused, "morte bloqueia a partida")
	entity.struck.emit(SpectralEntity.ATTACK_DAMAGE)
	assert_eq(health.get("health"), 0, "ignora acertos após morrer")


func test_kit_requires_proximity_and_health_loss() -> void:
	var world := _game()
	var health := world.get_node("Health") as CanvasLayer
	var kit := KIT.instantiate() as Node3D
	world.add_child(kit)
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	health.call("_input", key)
	assert_true(not kit.is_queued_for_deletion(), "não gasta kit com vida cheia")
	health.call("hurt_player", 38)
	kit.position.x = 2.0
	health.call("_input", key)
	assert_eq(health.get("health"), 62, "não usa kit distante")
	kit.position.x = 1.0
	health.call("_input", key)
	assert_eq(health.get("health"), 92, "recupera 30")
	assert_true(kit.is_queued_for_deletion(), "consome kit")
	world.add_child(KIT.instantiate())
	health.call("_input", key)
	assert_eq(health.get("health"), 100, "não ultrapassa 100")
