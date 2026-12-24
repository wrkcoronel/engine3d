class_name EntitySkin
extends RefCounted

const SKIN_SHADER := preload("res://contexts/characters/entity/materials/entity_skin.gdshader")
const SKIN_COLORS := {
	"Obsidiana • 08080D": Color(0.055, 0.05, 0.055),
}
const EYE_COLOR := Color(1.0, 0.0, 0.0)
const EYE_ENERGY := 0.5
const SMOOTHING := 0.85
const POSITION_STEP := 0.001
const REST_FORMAT := (
	(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
)

static var _materials := {}


static func dress(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D"):
		var part := node as MeshInstance3D
		part.mesh = _prepared_mesh(part.mesh)


static func _prepared_mesh(source: Mesh) -> ArrayMesh:
	var prepared := ArrayMesh.new()
	for surface: int in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		arrays[Mesh.ARRAY_CUSTOM0] = _as_floats(vertices)
		arrays[Mesh.ARRAY_CUSTOM1] = _as_floats(normals)
		arrays[Mesh.ARRAY_NORMAL] = smoothed_normals(vertices, normals)
		arrays[Mesh.ARRAY_TANGENT] = null
		prepared.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, REST_FORMAT)
		var material_name := source.surface_get_material(surface).resource_name
		prepared.surface_set_material(surface, _material_for(material_name))
	return prepared


static func smoothed_normals(
	vertices: PackedVector3Array, normals: PackedVector3Array
) -> PackedVector3Array:
	var totals := {}
	for index: int in vertices.size():
		var place := vertices[index].snappedf(POSITION_STEP)
		var total := totals.get(place, Vector3.ZERO) as Vector3
		totals[place] = total + normals[index]
	var smoothed := PackedVector3Array()
	for index: int in vertices.size():
		var place := vertices[index].snappedf(POSITION_STEP)
		var average := (totals[place] as Vector3).normalized()
		smoothed.append(normals[index].lerp(average, SMOOTHING).normalized())
	return smoothed


static func _as_floats(vectors: PackedVector3Array) -> PackedFloat32Array:
	return vectors.to_byte_array().to_float32_array()


static func _material_for(material_name: String) -> Material:
	if not _materials.has(material_name):
		_materials[material_name] = _new_material(material_name)
	return _materials[material_name] as Material


static func _new_material(material_name: String) -> Material:
	if not SKIN_COLORS.has(material_name):
		return eye_material()
	var material := ShaderMaterial.new()
	material.shader = SKIN_SHADER
	material.set_shader_parameter("base_color", SKIN_COLORS[material_name])
	material.set_shader_parameter("surface_noise", _wrinkled_noise())
	return material


static func eye_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.emission_enabled = true
	material.emission = EYE_COLOR
	material.emission_energy_multiplier = EYE_ENERGY
	return material


static func _wrinkled_noise() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var texture := NoiseTexture2D.new()
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	return texture
