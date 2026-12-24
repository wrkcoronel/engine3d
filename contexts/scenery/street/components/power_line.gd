class_name PowerLine
extends RefCounted

const POLE_SIZE := 1.25
const POLE_RADIUS := 0.1
const POLE_HEIGHT := 7.5
const TRANSFORMER_EVERY := 3
const WIRE_ENDS: Array[Vector2] = [
	Vector2(-0.46, 5.83),
	Vector2(0.0, 5.83),
	Vector2(0.46, 5.83),
	Vector2(-0.2, 4.73),
	Vector2(0.2, 4.73)
]
const WIRE_RADIUS := 0.013
const WIRE_SIDES := 4
const WIRE_SEGMENTS := 12
const SAG_SHARE := 0.028
const WIRE_VIEW := 55.0
const POLE_VIEW := 80.0


static func build(placements: Array[Transform3D]) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "PowerLine"
	for index: int in placements.size():
		body.add_child(_pole(index, placements[index]))
		body.add_child(_pole_collision(placements[index]))
	for index: int in placements.size() - 1:
		body.add_child(_span(placements[index], placements[index + 1]))
	return body


static func hanging_point(from: Vector3, to: Vector3, share: float) -> Vector3:
	var sag := from.distance_to(to) * SAG_SHARE
	var point := from.lerp(to, share)
	point.y -= sag * 4.0 * share * (1.0 - share)
	return point


static func _pole(index: int, placement: Transform3D) -> MeshInstance3D:
	var mesh_name := "pole_plain"
	if index % TRANSFORMER_EVERY == 1:
		mesh_name = "pole_transformer"
	var pole := MeshInstance3D.new()
	pole.mesh = StreetProps.mesh_named(mesh_name)
	pole.transform = placement.scaled_local(Vector3.ONE * POLE_SIZE)
	pole.visibility_range_end = POLE_VIEW
	return pole


static func _pole_collision(placement: Transform3D) -> CollisionShape3D:
	var post := CylinderShape3D.new()
	post.radius = POLE_RADIUS
	post.height = POLE_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = post
	collision.transform = placement.translated_local(Vector3.UP * POLE_HEIGHT * 0.5)
	return collision


static func _span(from: Transform3D, to: Transform3D) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wire_end: Vector2 in WIRE_ENDS:
		var attachment := Vector3(wire_end.x, wire_end.y, 0.0) * POLE_SIZE
		_add_wire(surface, from * attachment - from.origin, to * attachment - from.origin)
	var span := MeshInstance3D.new()
	span.mesh = surface.commit()
	span.position = from.origin
	span.material_override = _rubber()
	span.visibility_range_end = WIRE_VIEW
	span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return span


static func _add_wire(surface: SurfaceTool, from: Vector3, to: Vector3) -> void:
	var sideways := from.direction_to(to).cross(Vector3.UP).normalized()
	for segment: int in WIRE_SEGMENTS:
		var start := hanging_point(from, to, float(segment) / WIRE_SEGMENTS)
		var end := hanging_point(from, to, float(segment + 1) / WIRE_SEGMENTS)
		for side: int in WIRE_SIDES:
			var here := _around(sideways, side)
			var beside := _around(sideways, side + 1)
			_add_wire_face(surface, [start, end], [here, beside])


static func _around(sideways: Vector3, side: int) -> Vector3:
	var angle := TAU * side / WIRE_SIDES
	return sideways * cos(angle) + Vector3.UP * sin(angle)


static func _add_wire_face(
	surface: SurfaceTool, ends: Array[Vector3], normals: Array[Vector3]
) -> void:
	for corner: Vector2i in [
		Vector2i(0, 0),
		Vector2i(0, 1),
		Vector2i(1, 0),
		Vector2i(1, 0),
		Vector2i(0, 1),
		Vector2i(1, 1)
	]:
		var normal := normals[corner.y]
		surface.set_normal(normal)
		surface.add_vertex(ends[corner.x] + normal * WIRE_RADIUS)


static func _rubber() -> StandardMaterial3D:
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.02, 0.02, 0.022)
	rubber.roughness = 0.6
	rubber.cull_mode = BaseMaterial3D.CULL_DISABLED
	return rubber
