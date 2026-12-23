class_name LedBeamTexture
extends RefCounted

const SIZE := 256
const EDGE_START := 0.86
const EDGE_END := 0.97
const HOTSPOT_END := 0.6
const RIM_BRIGHTNESS := 0.42
const HOTSPOT_COLOR := Color(1.0, 0.99, 0.95)
const RIM_COLOR := Color(0.8, 0.92, 1.0)


static func create() -> ImageTexture:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2.ONE * SIZE * 0.5
	for pixel_y: int in SIZE:
		for pixel_x: int in SIZE:
			var pixel_center := Vector2(pixel_x + 0.5, pixel_y + 0.5)
			var distance_ratio := pixel_center.distance_to(center) / center.x
			image.set_pixel(pixel_x, pixel_y, color_at(distance_ratio))
	return ImageTexture.create_from_image(image)


static func color_at(distance_ratio: float) -> Color:
	var hotspot_share := 1.0 - smoothstep(0.0, HOTSPOT_END, distance_ratio)
	var inside_circle := 1.0 - smoothstep(EDGE_START, EDGE_END, distance_ratio)
	var brightness := lerpf(RIM_BRIGHTNESS, 1.0, hotspot_share) * inside_circle
	var tint := RIM_COLOR.lerp(HOTSPOT_COLOR, hotspot_share)
	return Color(tint.r * brightness, tint.g * brightness, tint.b * brightness, 1.0)
