class_name HouseMeshMerger
extends RefCounted


static func merge_by_material(parts: Array[HousePart]) -> Dictionary:
	var surfaces: Dictionary = {}
	for part: HousePart in parts:
		var surface := _surface_for(surfaces, part.material_name)
		surface.append_from(part.mesh, 0, part.placement)
	var meshes: Dictionary = {}
	for material_name: String in surfaces.keys():
		var surface := surfaces[material_name] as SurfaceTool
		meshes[material_name] = surface.commit()
	return meshes


static func collision_shapes(colliders: Array[HouseCollider]) -> Array[CollisionShape3D]:
	var shapes: Array[CollisionShape3D] = []
	for box_collider: HouseCollider in colliders:
		var shape := BoxShape3D.new()
		shape.size = box_collider.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.transform = box_collider.placement()
		shapes.append(collision)
	return shapes


static func _surface_for(surfaces: Dictionary, material_name: String) -> SurfaceTool:
	if surfaces.has(material_name):
		return surfaces[material_name] as SurfaceTool
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surfaces[material_name] = surface
	return surface
