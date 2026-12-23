class_name PlantPlacement
extends RefCounted


static func transform_for(
	kind: PlantKind, point: Vector2, terrain: SunlitTerrain, random: RandomNumberGenerator
) -> Transform3D:
	var size := random.randf_range(kind.smallest_scale, kind.largest_scale)
	var facing := Basis(Vector3.UP, random.randf_range(0.0, TAU))
	var lean_axis := Vector3.RIGHT.rotated(Vector3.UP, random.randf_range(0.0, TAU))
	var lean_share := pow(random.randf(), 2.0)
	var lean := Basis(lean_axis, deg_to_rad(kind.most_lean_degrees) * lean_share)
	var turned := lean * facing
	if kind.follows_slope:
		var slope := Basis(Quaternion(Vector3.UP, terrain.normal_at(point)))
		turned = slope * turned
	var height := terrain.height_at(point) - kind.sink_depth * size
	return Transform3D(turned.scaled(Vector3.ONE * size), Vector3(point.x, height, point.y))
