class_name BurnedGroundTexture
extends RefCounted

const COLOR_PATH := "res://contexts/scenery/campfire/textures/burned_ground_color.jpg"
const RESOLUTION := 256


static func build() -> ImageTexture:
	var source := (load(COLOR_PATH) as Texture2D).get_image()
	if source.is_compressed():
		source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	source.resize(RESOLUTION, RESOLUTION)
	var edge_noise := FastNoiseLite.new()
	edge_noise.frequency = 0.02
	for row: int in RESOLUTION:
		for column: int in RESOLUTION:
			var color := source.get_pixel(column, row)
			color.a = _coverage(column, row, edge_noise)
			source.set_pixel(column, row, color)
	source.generate_mipmaps()
	return ImageTexture.create_from_image(source)


static func _coverage(column: int, row: int, edge_noise: FastNoiseLite) -> float:
	var from_center := Vector2(column, row) / float(RESOLUTION) - Vector2.ONE * 0.5
	var ragged := edge_noise.get_noise_2d(column, row) * 0.12
	return 1.0 - smoothstep(0.24, 0.44, from_center.length() + ragged)
