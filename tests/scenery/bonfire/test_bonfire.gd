extends TestCase

const BONFIRE_SCENE := "res://contexts/scenery/bonfire/bonfire.tscn"
const MAIN_SCENE := "res://app/main.tscn"


func test_bonfire_has_wood_straw_fire_and_light() -> void:
	var bonfire := (load(BONFIRE_SCENE) as PackedScene).instantiate() as Bonfire
	spawn(bonfire)
	assert_true(bonfire.has_node("Wood"), "tem a pilha de madeira")
	assert_true(bonfire.has_node("Straw"), "tem palha")
	assert_true(bonfire.has_node("HayBale"), "tem fardo de feno")
	assert_true(bonfire.has_node("Collision"), "nao da para atravessar a fogueira")
	var flames := bonfire.get_node("Flames") as CPUParticles3D
	assert_true(flames.emitting, "ja comeca pegando fogo")
	assert_true(bonfire.has_node("FlameColumn"), "tem a coluna alta de fogo")
	assert_true(bonfire.has_node("CoalBed"), "tem brasa no meio da pilha")
	assert_true(bonfire.has_node("Embers"), "solta brasas")
	assert_true(bonfire.has_node("Smoke"), "solta fumaca")
	assert_true(bonfire.light().omni_range > 10.0, "a luz alcanca as arvores")
	var glow_range := bonfire.ground_glow().omni_range
	assert_true(glow_range < bonfire.light().omni_range, "o brilho no chao fica perto do fogo")


func test_light_flickers_inside_its_range() -> void:
	var flicker := FireFlicker.new(3)
	flicker.base_energy = 6.0
	var lowest := INF
	var highest := -INF
	for step: int in 200:
		var energy := flicker.energy_at(float(step) * 0.05)
		lowest = minf(lowest, energy)
		highest = maxf(highest, energy)
	assert_true(highest - lowest > 0.5, "a luz tremula")
	assert_true(lowest > 6.0 * (1.0 - flicker.flicker_amount) - 0.01, "nunca apaga")
	assert_true(flicker.offset_at(1.0).length() <= flicker.sway_distance * 1.5, "balanca pouco")


func test_pile_meshes_are_built() -> void:
	var wood := BonfirePileMesh.wood(5)
	assert_true(wood.get_aabb().size.y > 1.4, "pilha alta de madeira")
	assert_true(wood.get_aabb().size.x > 3.0, "pilha larga de galhos")
	var wood_format := wood.surface_get_format(0)
	var has_heat_colors := (wood_format & Mesh.ARRAY_FORMAT_COLOR) != 0
	assert_true(has_heat_colors, "cada galho guarda o seu calor")
	var straw := BonfirePileMesh.straw(5)
	assert_true(straw.get_aabb().size.y < 0.6, "palha fica no chao")


func test_flames_rise_far_above_the_pile() -> void:
	var bonfire := (load(BONFIRE_SCENE) as PackedScene).instantiate() as Bonfire
	spawn(bonfire)
	var column := bonfire.get_node("FlameColumn") as Node3D
	var wood := bonfire.get_node("Wood") as MeshInstance3D
	var pile_height := wood.mesh.get_aabb().size.y
	var flame_height := FlameSheets.tallest_flame(column)
	assert_true(flame_height > pile_height * 2.5, "o fogo sobe bem acima da pilha")


func test_main_puts_the_bonfire_in_the_forest_clearing() -> void:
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
	var bonfire := scene.get_node("Bonfire") as Node3D
	var clearing := forest.clearing_world_position()
	assert_near(bonfire.global_position.x, clearing.x, 0.01, "x da clareira")
	assert_near(bonfire.global_position.y, clearing.y, 0.01, "no chao da clareira")
	assert_near(bonfire.global_position.z, clearing.z, 0.01, "z da clareira")
