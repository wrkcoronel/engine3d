class_name Companion
extends StaticBody3D

const SKIN_COLOR := Color(0.72, 0.54, 0.43)
const HAIR_COLOR := Color(0.16, 0.11, 0.08)
const PANTS_COLOR := Color(0.16, 0.17, 0.22)
const BODY_RADIUS := 0.28
const BODY_HEIGHT := 1.75
const SIDES: Array[float] = [-1.0, 1.0]

@export var display_name := ""
@export var shirt_color := Color(0.5, 0.5, 0.5)


func _ready() -> void:
	_add_collision()
	_add_legs()
	_add_torso_and_arms()
	_add_head()


func _add_collision() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = BODY_HEIGHT * 0.5
	add_child(collision)


func _add_legs() -> void:
	for side: float in SIDES:
		_add_capsule(Vector3(side * 0.1, 0.45, 0.0), 0.085, 0.9, PANTS_COLOR)


func _add_torso_and_arms() -> void:
	_add_capsule(Vector3(0.0, 1.17, 0.0), 0.2, 0.68, shirt_color)
	for side: float in SIDES:
		_add_capsule(Vector3(side * 0.26, 1.13, 0.0), 0.065, 0.66, shirt_color)


func _add_head() -> void:
	_add_sphere(Vector3(0.0, 1.64, 0.0), 0.14, SKIN_COLOR)
	_add_sphere(Vector3(0.0, 1.69, 0.03), 0.135, HAIR_COLOR)


func _add_capsule(center: Vector3, radius: float, height: float, color: Color) -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	_add_part(capsule, center, color)


func _add_sphere(center: Vector3, radius: float, color: Color) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	_add_part(sphere, center, color)


func _add_part(mesh: PrimitiveMesh, center: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = center
	add_child(part)
