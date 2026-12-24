extends TestCase

const ENTITY := preload("res://contexts/characters/entity/entity.tscn")
const FRAME := 1.0 / 60.0


class LightSpy:
	extends Node
	var strongest := 0.0

	func sense_threat(strength: float) -> void:
		strongest = maxf(strongest, strength)


func test_threat_grows_as_it_comes_closer() -> void:
	assert_near(EntityDread.threat_at(35.0, false), 0.0, 0.001, "longe nao pisca")
	var previous := 0.0
	for distance: float in [25.0, 18.0, 12.0, 6.0]:
		var threat := EntityDread.threat_at(distance, false)
		assert_true(threat > previous, "mais forte a %.0f m" % distance)
		previous = threat
	assert_near(EntityDread.threat_at(15.0, false), 0.6, 0.001, "forte aos 15 m")
	assert_near(EntityDread.threat_at(10.0, true), 1.0, 0.001, "total no bote")


func test_fear_rises_fast_and_calms_slowly() -> void:
	var rig := PlayerRig.new()
	spawn(rig)
	var dread := EntityDread.new()
	for frame: int in 30:
		dread.advance(tree, 1.0, 0.0, FRAME)
	assert_near(rig.fear, 1.0, 0.01, "medo cheio em meio segundo")
	for frame: int in 60:
		dread.advance(tree, 0.0, 0.0, FRAME)
	assert_true(rig.fear > 0.4, "um segundo depois ainda treme")
	for frame: int in 120:
		dread.advance(tree, 0.0, 0.0, FRAME)
	assert_near(rig.fear, 0.0, 0.01, "calmo depois de tres segundos")


func test_nothing_breaks_without_a_player() -> void:
	var dread := EntityDread.new()
	dread.advance(tree, 1.0, 1.0, FRAME)
	assert_true(dread.felt > 0.0, "segue contando sem jogador")
	assert_true(not EntityDread.is_player_captive(tree), "ninguem preso")


func test_close_hunter_scares_the_player_without_touching_the_screen() -> void:
	var rig := PlayerRig.new()
	spawn(rig)
	var light := LightSpy.new()
	light.add_to_group(EntityDread.LIGHTS_GROUP)
	spawn(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 0.0)
	spawn(camera)
	camera.make_current()
	var entity := ENTITY.instantiate() as SpectralEntity
	entity.random_seed = 42
	entity.starts_as_hunter = true
	entity.position = Vector3(0.0, 0.0, -9.0)
	spawn(entity)
	for frame: int in 20:
		await tree.physics_frame
	assert_true(rig.fear > 0.3, "o medo chega ao jogador")
	assert_true(light.strongest > 0.6, "a lanterna sente a ameaca")
	var overlays := entity.find_children("*", "CanvasLayer", true, false)
	assert_true(overlays.is_empty(), "nenhum efeito de tela")
	entity.set_entity_enabled(false)
	assert_near(rig.fear, 0.0, 0.001, "desligar acalma na hora")


func test_dead_hunter_sinks_before_disappearing() -> void:
	var entity := ENTITY.instantiate() as SpectralEntity
	entity.random_seed = 42
	entity.starts_as_hunter = true
	spawn(entity)
	var body := entity.get_node("Body") as EntityBody
	var brain: EntityBrain = entity.get("_brain")
	entity.take_hit({}, Vector3.FORWARD, 100000.0)
	assert_eq(brain.mode, EntityState.Mode.VANISHED, "morreu")
	body.update_visual(EntityBody.SINK_SECONDS * 0.5, brain, 0.0)
	assert_true(body.visible, "ainda afundando")
	assert_true(body.position.y < -0.5, "o corpo entra no chao")
	body.update_visual(EntityBody.SINK_SECONDS, brain, 0.0)
	assert_true(not body.visible, "sumiu")
	assert_near(body.position.y, 0.0, 0.001, "pronto para voltar")
