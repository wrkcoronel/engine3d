class_name CheapBeamTexture
extends RefCounted

const SIZE := 512
const LIGHT_COLOR := Color(0.62, 0.78, 1.0)
const CENTER_TINT := Color(1.0, 1.0, 1.0)
const RIM_TINT := Color(0.8, 0.9, 1.0)
const HOTSPOT_OFFSET := Vector2(0.07, -0.05)
const HOTSPOT_END := 0.68
const RIM_BRIGHTNESS := 0.45
const EDGE_START := 0.72
const EDGE_END := 0.95
const EDGE_WOBBLE := 0.05
const RING_COUNT := 5.0
const RING_STRENGTH := 0.16
const STAIN_STRENGTH := 0.4
const STAIN_SIZE := 2.2


static func create() -> ImageTexture:
	var stains := _stain_noise()
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for pixel_y: int in SIZE:
		for pixel_x: int in SIZE:
			var pixel_center := Vector2(pixel_x + 0.5, pixel_y + 0.5)
			var place := pixel_center / (SIZE * 0.5) - Vector2.ONE
			image.set_pixel(pixel_x, pixel_y, color_at(place, stains))
	return ImageTexture.create_from_image(image)


static func color_at(place: Vector2, stains: FastNoiseLite) -> Color:
	var stain := stains.get_noise_2dv(place * STAIN_SIZE)
	var edge_distance := place.length() + stain * EDGE_WOBBLE
	var inside_circle := 1.0 - smoothstep(EDGE_START, EDGE_END, edge_distance)
	var hotspot_distance := place.distance_to(HOTSPOT_OFFSET)
	var hotspot_share := 1.0 - smoothstep(0.0, HOTSPOT_END, hotspot_distance)
	var rings := 1.0 - RING_STRENGTH * (0.5 + 0.5 * cos(hotspot_distance * RING_COUNT * TAU))
	var dirt := 1.0 - STAIN_STRENGTH * maxf(stain, 0.0)
	var brightness := lerpf(RIM_BRIGHTNESS, 1.0, hotspot_share) * rings * dirt * inside_circle
	var tint := RIM_TINT.lerp(CENTER_TINT, hotspot_share)
	return Color(tint.r * brightness, tint.g * brightness, tint.b * brightness, 1.0)


static func _stain_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 19
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.9
	noise.fractal_octaves = 3
	return noise
