class_name Campfire
extends Node3D

const FIRE_COLOR := Color(1.0, 0.56, 0.27)
const LIGHT_HEIGHT := 0.85
const BENCH_DISTANCE := 1.95
const BENCH_ANGLES: Array[float] = [0.55, 2.5]
const STONE_RING_RADIUS := 0.75
const STONE_RING_HEIGHT := 0.4
const BURNED_GROUND_SIZE := 3.6
const FIRE_SHADOW_LAYER := 2

@export var random_seed := 4
@export var light_energy := 4.6
@export var light_range := 17.0

var _light := OmniLight3D.new()
var _flicker: FireFlicker
var _seconds := 0.0


func _ready() -> void:
	var models := CampfireModels.new()
	_add_stone_ring(models)
	_add_benches(models)
	_add_burned_ground()
	var wood := CampfireWood.new()
	wood.name = "Wood"
	add_child(wood)
	wood.build(models, random_seed)
	var flames := CampfireFlames.new()
	flames.name = "Flames"
	add_child(flames)
	flames.build(random_seed)
	var particles := CampfireParticles.new()
	particles.name = "Particles"
	add_child(particles)
	particles.build()
	add_child(CampfireSound.new())
	_add_light()


func _process(delta: float) -> void:
	_seconds += delta
	_light.light_energy = _flicker.energy_at(_seconds)
	_light.position = Vector3.UP * LIGHT_HEIGHT + _flicker.offset_at(_seconds)


func light() -> OmniLight3D:
	return _light


func _add_stone_ring(models: CampfireModels) -> void:
	var tint := Color(0.8, 0.76, 0.72)
	var ring := _add_mesh("StoneRing", models.mesh_named("fire_pit"), "fire_pit", tint)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape := CylinderShape3D.new()
	shape.radius = STONE_RING_RADIUS
	shape.height = STONE_RING_HEIGHT
	_add_collision(shape, Transform3D(Basis(), Vector3.UP * STONE_RING_HEIGHT * 0.5))


func _add_benches(models: CampfireModels) -> void:
	for angle: float in BENCH_ANGLES:
		var spot := Vector3(cos(angle), 0.0, sin(angle)) * BENCH_DISTANCE
		var facing := Basis(Vector3.UP, -angle + PI * 0.5)
		var shaped := facing * Basis.from_scale(Vector3(0.62, 1.15, 1.15))
		var placement := Transform3D(shaped, spot + Vector3.UP * 0.13)
		var bench := _add_mesh("Bench", models.mesh_named("bench_log"), "firewood", Color.WHITE)
		bench.transform = placement
		bench.set_layer_mask_value(FIRE_SHADOW_LAYER, true)
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.88, 0.32, 0.32)
		_add_collision(shape, Transform3D(facing, placement.origin))


func _add_mesh(node_name: String, mesh: Mesh, texture_name: String, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = CampfireModels.plain_material(texture_name, tint)
	add_child(node)
	node.name = node_name
	return node


func _add_collision(shape: Shape3D, placement: Transform3D) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.transform = placement
	add_child(body)


func _add_burned_ground() -> void:
	var decal := Decal.new()
	decal.name = "BurnedGround"
	decal.size = Vector3(BURNED_GROUND_SIZE, 1.0, BURNED_GROUND_SIZE)
	decal.texture_albedo = BurnedGroundTexture.build()
	decal.modulate = Color(0.55, 0.5, 0.46)
	decal.cull_mask = 1
	add_child(decal)


func _add_light() -> void:
	_flicker = FireFlicker.new(random_seed)
	_flicker.base_energy = light_energy
	_flicker.sway_distance = 0.07
	_light.name = "FireLight"
	_light.light_color = FIRE_COLOR
	_light.omni_range = light_range
	_light.omni_attenuation = 1.15
	_light.light_size = 0.12
	_light.light_volumetric_fog_energy = 1.4
	_light.shadow_enabled = true
	_light.shadow_bias = 0.05
	_light.shadow_caster_mask = 1 << (FIRE_SHADOW_LAYER - 1)
	_light.position = Vector3.UP * LIGHT_HEIGHT
	add_child(_light)
