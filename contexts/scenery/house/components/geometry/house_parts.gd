class_name HouseParts
extends RefCounted

const ROUND_SIDES := 14
const ROD_SIDES := 8

var parts: Array[HousePart] = []
var colliders: Array[HouseCollider] = []


func box(material_name: String, center: Vector3, size: Vector3) -> void:
	add_mesh(material_name, _box_mesh(size), Transform3D(Basis.IDENTITY, center))


func solid_box(material_name: String, center: Vector3, size: Vector3) -> void:
	box(material_name, center, size)
	collider(center, size)


func span(material_name: String, low_corner: Vector3, high_corner: Vector3) -> void:
	var center := (low_corner + high_corner) * 0.5
	box(material_name, center, high_corner - low_corner)


func solid_span(material_name: String, low_corner: Vector3, high_corner: Vector3) -> void:
	var center := (low_corner + high_corner) * 0.5
	solid_box(material_name, center, high_corner - low_corner)


func turned_box(material_name: String, center: Vector3, size: Vector3, turn: Vector3) -> void:
	var placement := Transform3D(Basis.from_euler(turn), center)
	add_mesh(material_name, _box_mesh(size), placement)


func solid_turned_box(material_name: String, center: Vector3, size: Vector3, turn: Vector3) -> void:
	turned_box(material_name, center, size, turn)
	collider(center, size, turn)


func cylinder(material_name: String, base: Vector3, radius: float, height: float) -> void:
	var middle := base + Vector3.UP * height * 0.5
	var cylinder_mesh := _cylinder_mesh(radius, height, ROUND_SIDES)
	add_mesh(material_name, cylinder_mesh, Transform3D(Basis.IDENTITY, middle))


func rod(material_name: String, start: Vector3, end: Vector3, radius: float) -> void:
	var length := start.distance_to(end)
	if length <= 0.0001:
		return
	var middle := (start + end) * 0.5
	var placement := Transform3D(_basis_along(end - start), middle)
	add_mesh(material_name, _cylinder_mesh(radius, length, ROD_SIDES), placement)


func limb(material_name: String, start: Vector3, end: Vector3, radius: float) -> void:
	var length := start.distance_to(end)
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = length + radius * 2.0
	capsule.radial_segments = 12
	capsule.rings = 4
	var middle := (start + end) * 0.5
	add_mesh(material_name, capsule, Transform3D(_basis_along(end - start), middle))


func ball(material_name: String, center: Vector3, radius: float) -> void:
	squashed_ball(material_name, center, Vector3.ONE * radius, Vector3.ZERO)


func squashed_ball(material_name: String, center: Vector3, radii: Vector3, turn: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var shape_basis := Basis.from_euler(turn) * Basis.from_scale(radii)
	add_mesh(material_name, sphere, Transform3D(shape_basis, center))


func ring(
	material_name: String, center: Vector3, radius: float, thickness: float, turn: Vector3
) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thickness
	torus.outer_radius = radius + thickness
	torus.rings = 18
	torus.ring_segments = 6
	add_mesh(material_name, torus, Transform3D(Basis.from_euler(turn), center))


func lathe(
	material_name: String, base: Vector3, profile: PackedVector2Array, turn: Vector3
) -> void:
	var lathe_mesh := HouseLathe.build(profile, ROUND_SIDES)
	add_mesh(material_name, lathe_mesh, Transform3D(Basis.from_euler(turn), base))


func add_mesh(material_name: String, mesh: Mesh, placement: Transform3D) -> void:
	parts.append(HousePart.new(material_name, mesh, placement))


func collider(center: Vector3, size: Vector3, turn: Vector3 = Vector3.ZERO) -> void:
	colliders.append(HouseCollider.new(center, size, turn))


func material_names() -> PackedStringArray:
	var names := PackedStringArray()
	for part: HousePart in parts:
		if not names.has(part.material_name):
			names.append(part.material_name)
	return names


static func _box_mesh(size: Vector3) -> BoxMesh:
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	return box_mesh


static func _cylinder_mesh(radius: float, height: float, sides: int) -> CylinderMesh:
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.top_radius = radius
	cylinder_mesh.bottom_radius = radius
	cylinder_mesh.height = height
	cylinder_mesh.radial_segments = sides
	cylinder_mesh.rings = 1
	return cylinder_mesh


static func _basis_along(direction: Vector3) -> Basis:
	var up_axis := direction.normalized()
	var helper := Vector3.FORWARD
	if absf(up_axis.dot(helper)) > 0.9:
		helper = Vector3.RIGHT
	var side_axis := up_axis.cross(helper).normalized()
	var front_axis := side_axis.cross(up_axis)
	return Basis(side_axis, up_axis, front_axis)
