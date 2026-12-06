class_name TwigBushMesh
extends RefCounted

const STEM_SIDES := 3


static func build(random_seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem_count := random.randi_range(9, 16)
	for _stem_index: int in stem_count:
		_append_stem(surface, random)
	return surface.commit()


static func _append_stem(surface: SurfaceTool, random: RandomNumberGenerator) -> void:
	var root := Vector3(random.randf_range(-0.25, 0.25), 0.0, random.randf_range(-0.25, 0.25))
	var yaw := random.randf_range(0.0, TAU)
	var tilt := random.randf_range(0.05, 0.45)
	var direction := Vector3(cos(yaw) * tilt, 1.0, sin(yaw) * tilt).normalized()
	var stem_length := random.randf_range(0.6, 1.9)
	var tip := root + direction * stem_length
	TaperedBranch.append(surface, root, tip, 0.014, 0.004, STEM_SIDES)
	var side_twig_start := root.lerp(tip, random.randf_range(0.4, 0.8))
	var side_yaw := yaw + random.randf_range(1.0, 2.5)
	var side_direction := Vector3(cos(side_yaw), 0.8, sin(side_yaw)).normalized()
	var side_twig_end := side_twig_start + side_direction * random.randf_range(0.2, 0.6)
	TaperedBranch.append(surface, side_twig_start, side_twig_end, 0.008, 0.003, STEM_SIDES)
