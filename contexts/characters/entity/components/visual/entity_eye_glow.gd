class_name EntityEyeGlow
extends RefCounted

const GLOW_SHADER := preload("res://contexts/characters/entity/materials/entity_eye_glow.gdshader")
const HEAD_BONE := "Cabeça"
const VULTO_EYES_SURFACE := 1
const HUNTER_EYES: Array[String] = ["OlhoEsquerdo", "OlhoDireito"]


static func add_to_hunter(model: Node3D) -> void:
	for eye_name: String in HUNTER_EYES:
		var eye := model.find_child(eye_name) as MeshInstance3D
		eye.add_child(_glow_at(eye.get_aabb().get_center()))


static func add_to_vulto(skeleton: Skeleton3D) -> void:
	var body := skeleton.get_node("Vulto") as MeshInstance3D
	var head := BoneAttachment3D.new()
	skeleton.add_child(head)
	head.bone_name = HEAD_BONE
	var head_rest := skeleton.get_bone_global_rest(skeleton.find_bone(HEAD_BONE))
	for center: Vector3 in eye_centers(body.mesh, VULTO_EYES_SURFACE):
		head.add_child(_glow_at(head_rest.affine_inverse() * center))


static func eye_centers(mesh: Mesh, surface: int) -> Array[Vector3]:
	var vertices := mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for vertex: Vector3 in vertices:
		bounds = bounds.expand(vertex)
	var middle := bounds.get_center().x
	var left := AABB()
	var right := AABB()
	for vertex: Vector3 in vertices:
		if vertex.x < middle:
			left = _grown(left, vertex)
		else:
			right = _grown(right, vertex)
	return [left.get_center(), right.get_center()]


static func _grown(bounds: AABB, vertex: Vector3) -> AABB:
	if bounds == AABB():
		return AABB(vertex, Vector3.ZERO)
	return bounds.expand(vertex)


static func _glow_at(center: Vector3) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = GLOW_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	var glow := MeshInstance3D.new()
	glow.mesh = quad
	glow.position = center
	glow.extra_cull_margin = 1.0
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow
