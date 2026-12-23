extends TestCase

const CAMPFIRE_SCENE := "res://contexts/scenery/campfire/campfire.tscn"


func test_campfire_has_fire_wood_and_smoke() -> void:
	var campfire := _spawn_campfire()
	var flame_count := CampfireFlames.LOW_FLAMES + CampfireFlames.TALL_FLAMES
	assert_eq(campfire.get_node("Flames").get_child_count(), flame_count, "todas as chamas")
	assert_true(campfire.has_node("Wood/Coals"), "tem brasas")
	assert_true(campfire.has_node("Particles/Sparks"), "tem fagulhas")
	assert_true(campfire.has_node("Particles/Smoke"), "tem fumaca")


func test_light_flickers_around_its_energy() -> void:
	var campfire := _spawn_campfire()
	var energies: Array[float] = []
	for _step: int in 20:
		campfire._process(0.1)
		energies.append(campfire.light().light_energy)
	assert_true(energies.max() > energies.min(), "a luz varia")
	assert_true(energies.min() > campfire.light_energy * 0.5, "a luz nunca apaga")


func test_burned_ground_does_not_paint_the_flames() -> void:
	var campfire := _spawn_campfire()
	var burned_ground := campfire.get_node("BurnedGround") as Decal
	for node: Node in campfire.get_node("Flames").get_children():
		var flame := node as MeshInstance3D
		assert_eq(flame.layers & burned_ground.cull_mask, 0, "decalque ignora a chama")


func test_embers_follow_the_campfire_when_it_moves() -> void:
	var campfire := _spawn_campfire()
	campfire.global_position = Vector3(12.0, 3.0, -7.0)
	await tree.process_frame
	var wood := campfire.get_node("Wood") as CampfireWood
	var expected := campfire.global_position + CampfireWood.FIRE_CENTER
	assert_near(wood.fire_center().distance_to(expected), 0.0, 0.01, "brasa no centro do fogo")


func _spawn_campfire() -> Campfire:
	var campfire := (load(CAMPFIRE_SCENE) as PackedScene).instantiate() as Campfire
	spawn(campfire)
	return campfire
