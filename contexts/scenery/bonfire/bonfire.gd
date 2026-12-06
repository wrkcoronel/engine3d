class_name Bonfire
extends Node3D

const GROUP := "bonfires"
const FIRE_COLOR := Color(1.0, 0.55, 0.22)
const LIGHT_HEIGHT := 1.3

@export var random_seed := 21
@export var light_energy := 6.0
@export var light_range := 22.0

var _light: OmniLight3D
var _flicker: FireFlicker
var _seconds := 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_add_pile()
	_add_hay_bales()
	_add_collision()
	_add_fire()
	_add_light()


func _process(delta: float) -> void:
	_seconds += delta
	_light.light_energy = _flicker.energy_at(_seconds)
	_light.position = Vector3(0.0, LIGHT_HEIGHT, 0.0) + _flicker.offset_at(_seconds)


func light() -> OmniLight3D:
	return _light


func _add_pile() -> void:
	_add_mesh("Wood", BonfirePileMesh.wood(random_seed), BonfireMaterials.charred_wood())
	_add_mesh("Straw", BonfirePileMesh.straw(random_seed + 1), BonfireMaterials.straw())
	var burnt := _add_mesh(
		"BurntStraw", BonfirePileMesh.straw(random_seed + 2), BonfireMaterials.burnt_straw()
	)
	burnt.scale = Vector3(0.6, 1.0, 0.6)


func _add_hay_bales() -> void:
	var bale_mesh := BonfirePileMesh.hay_bale()
	var bale_material := BonfireMaterials.hay_bale()
	var lying_bale := _add_mesh("HayBale", bale_mesh, bale_material)
	lying_bale.position = Vector3(2.1, 0.2, 0.6)
	lying_bale.rotation = Vector3(0.0, 0.5, 0.0)
	var tipped_bale := _add_mesh("HayBaleTipped", bale_mesh, bale_material)
	tipped_bale.position = Vector3(-1.6, 0.35, 1.5)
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
	shape.radius = 1.2
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(collision)
	add_child(body)


func _add_fire() -> void:
	var flames := FireParticles.flames()
	flames.name = "Flames"
	add_child(flames)
	var embers := FireParticles.embers()
	embers.name = "Embers"
	add_child(embers)
	var smoke := FireParticles.smoke()
	smoke.name = "Smoke"
	add_child(smoke)


func _add_light() -> void:
	_flicker = FireFlicker.new(random_seed)
	_flicker.base_energy = light_energy
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = FIRE_COLOR
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = true
	_light.position = Vector3(0.0, LIGHT_HEIGHT, 0.0)
	add_child(_light)
