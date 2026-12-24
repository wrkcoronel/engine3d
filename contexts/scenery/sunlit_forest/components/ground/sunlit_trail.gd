class_name SunlitTrail
extends RefCounted

const BAKE_INTERVAL := 1.0
const FIELD_RANGE := 8.0
const HANDLE_SHARE := 0.22

var _curve := Curve2D.new()


func _init(points: PackedVector2Array) -> void:
	_curve.bake_interval = BAKE_INTERVAL
	for point_index: int in points.size():
		var previous_point := points[maxi(point_index - 1, 0)]
		var next_point := points[mini(point_index + 1, points.size() - 1)]
		var handle := (next_point - previous_point) * HANDLE_SHARE
		_curve.add_point(points[point_index], -handle, handle)


func distance_to(point: Vector2) -> float:
	var closest := _curve.get_closest_point(point)
	return point.distance_to(closest)


func distance_along_at(point: Vector2) -> float:
	return _curve.get_closest_offset(point)


func curve() -> Curve2D:
	return _curve


func length() -> float:
	return _curve.get_baked_length()


func point_at(distance_along: float) -> Vector2:
	return _curve.sample_baked(distance_along)


func direction_at(distance_along: float) -> Vector2:
	var behind := point_at(maxf(distance_along - 1.0, 0.0))
	var ahead := point_at(minf(distance_along + 1.0, length()))
	return behind.direction_to(ahead)


func distance_texture(area_size: Vector2, resolution: int) -> ImageTexture:
	var image := Image.create_empty(resolution, resolution, false, Image.FORMAT_R8)
	var corner := -area_size * 0.5
	for row: int in resolution:
		for column: int in resolution:
			var share := Vector2(column + 0.5, row + 0.5) / float(resolution)
			var point := corner + share * area_size
			var stored_distance := distance_to(point) / FIELD_RANGE
			image.set_pixel(column, row, Color(minf(stored_distance, 1.0), 0.0, 0.0))
	return ImageTexture.create_from_image(image)
