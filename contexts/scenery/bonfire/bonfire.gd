class_name Bonfire
extends Node3D

const GROUP := "bonfires"
const FIRE_COLOR := Color(1.0, 0.5, 0.22)
const GROUND_GLOW_COLOR := Color(1.0, 0.38, 0.12)
const LIGHT_HEIGHT := 2.2
const LIGHT_ATTENUATION := 0.9
const GROUND_GLOW_HEIGHT := 0.9
const GROUND_GLOW_ATTENUATION := 1.0

@export var random_seed := 21
@export var light_energy := 5.0
@export var light_range := 30.0
@export var ground_glow_energy := 1.5
@export var ground_glow_range := 6.0

var _light: OmniLight3D
var _ground_glow: OmniLight3D
var _flicker: FireFlicker
var _seconds := 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_add_pile()
	_add_hay_bales()
	_add_collision()
	_add_fire()
	_add_lights()


func _process(delta: float) -> void:
	_seconds += delta
	var energy := _flicker.energy_at(_seconds)
	var flicker_ratio := energy / light_energy
	_light.light_energy = energy
	_light.position = Vector3(0.0, LIGHT_HEIGHT, 0.0) + _flicker.offset_at(_seconds)
	_ground_glow.light_energy = ground_glow_energy * flicker_ratio


func light() -> OmniLight3D:
	return _light


func ground_glow() -> OmniLight3D:
	return _ground_glow


func _add_pile() -> void:
	_add_mesh("Wood", BonfirePileMesh.wood(random_seed), BonfireMaterials.charred_wood())
	_add_mesh("CoalBed", BonfirePileMesh.coal_bed(), BonfireMaterials.glowing_coals())
	_add_mesh("Straw", BonfirePileMesh.straw(random_seed + 1), BonfireMaterials.straw())
	var burnt := _add_mesh(
		"BurntStraw", BonfirePileMesh.straw(random_seed + 2), BonfireMaterials.burnt_straw()
	)
	burnt.scale = Vector3(0.6, 1.0, 0.6)


func _add_hay_bales() -> void:
	var bale_mesh := BonfirePileMesh.hay_bale()
	var bale_material := BonfireMaterials.hay_bale()
	var lying_bale := _add_mesh("HayBale", bale_mesh, bale_material)
	lying_bale.position = Vector3(3.1, 0.22, 0.9)
	lying_bale.rotation = Vector3(0.0, 0.5, 0.0)
	var tipped_bale := _add_mesh("HayBaleTipped", bale_mesh, bale_material)
	tipped_bale.position = Vector3(-2.4, 0.35, 2.2)
	tipped_bale.rotation = Vector3(0.0, -0.9, 0.35)


func _add_mesh(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	add_child(mesh_node)
	return mesh_node


func _add_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CylinderShape3D.new()
	shape.radius = 1.5
	shape.height = 1.9
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.95, 0.0)
	body.add_child(collision)
	add_child(body)


func _add_fire() -> void:
	add_child(FlameSheets.build(BonfireMaterials.flame()))
	var flames := FireParticles.flames()
	flames.name = "Flames"
	add_child(flames)
	var embers := FireParticles.embers()
	embers.name = "Embers"
	add_child(embers)
	var smoke := FireParticles.smoke()
	smoke.name = "Smoke"
	add_child(smoke)


func _add_lights() -> void:
	_flicker = FireFlicker.new(random_seed)
	_flicker.base_energy = light_energy
	var light_spot := Vector3(0.0, LIGHT_HEIGHT, 0.0)
	_light = _omni_light("Light", FIRE_COLOR, light_energy, light_range)
	_light.position = light_spot
	_light.omni_attenuation = LIGHT_ATTENUATION
	_light.shadow_enabled = true
	var glow_spot := Vector3(0.0, GROUND_GLOW_HEIGHT, 0.0)
	_ground_glow = _omni_light(
		"GroundGlow", GROUND_GLOW_COLOR, ground_glow_energy, ground_glow_range
	)
	_ground_glow.position = glow_spot
	_ground_glow.omni_attenuation = GROUND_GLOW_ATTENUATION


func _omni_light(light_name: String, color: Color, energy: float, reach: float) -> OmniLight3D:
	var omni := OmniLight3D.new()
	omni.name = light_name
	omni.light_color = color
	omni.light_energy = energy
	omni.omni_range = reach
	add_child(omni)
	return omni
