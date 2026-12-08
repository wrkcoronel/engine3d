class_name BonfirePileMesh
extends RefCounted

const STRAW_SIDES := 3
const STRAW_STRANDS := 260
const CAPPED_RADIUS := 0.05
const COAL_BED_RADIUS := 1.0
const COAL_BED_HEIGHT := 0.36


static func wood(random_seed: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stick: BrushwoodStick in BrushwoodLayout.sticks(random_seed):
		_append_stick(surface, stick)
	return surface.commit()


static func straw(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for _strand_index: int in STRAW_STRANDS:
		_append_strand(surface, random)
	return surface.commit()


static func hay_bale() -> ArrayMesh:
	var bale := BoxMesh.new()
	bale.size = Vector3(1.0, 0.45, 0.5)
	var arrays := bale.get_mesh_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func coal_bed() -> SphereMesh:
	var mound := SphereMesh.new()
	mound.radius = COAL_BED_RADIUS
	mound.height = COAL_BED_HEIGHT
	mound.is_hemisphere = true
	mound.radial_segments = 24
	mound.rings = 6
	return mound


static func _append_stick(surface: SurfaceTool, stick: BrushwoodStick) -> void:
	var heat_color := Color(stick.heat, 0.0, 0.0)
	surface.set_color(heat_color)
	TaperedBranch.append(
		surface, stick.start, stick.end, stick.start_radius, stick.end_radius, stick.sides
	)
	if stick.start_radius < CAPPED_RADIUS:
		return
	var along := stick.direction()
	TaperedBranch.append_cap(surface, stick.start, -along, stick.start_radius, stick.sides)
	TaperedBranch.append_cap(surface, stick.end, along, stick.end_radius, stick.sides)


static func _append_strand(surface: SurfaceTool, random: RandomNumberGenerator) -> void:
	var around := random.randf_range(0.0, TAU)
	var distance := sqrt(random.randf()) * 1.5
	var root := Vector3(cos(around) * distance, 0.0, sin(around) * distance)
	var strand_yaw := random.randf_range(0.0, TAU)
	var rise := random.randf_range(0.05, 0.5)
	var direction := Vector3(cos(strand_yaw), rise, sin(strand_yaw)).normalized()
	var strand_length := random.randf_range(0.2, 0.5)
	var strand_end := root + direction * strand_length
	TaperedBranch.append(surface, root, strand_end, 0.006, 0.003, STRAW_SIDES)
