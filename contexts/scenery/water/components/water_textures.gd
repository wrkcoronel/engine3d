class_name WaterTextures
extends RefCounted

const DROPLET_SIZE := 64
const FOAM_SIZE := 128
const BUBBLE_SIZE := 32

static var _droplet_texture: ImageTexture
static var _foam_texture: ImageTexture
static var _bubble_texture: ImageTexture


static func splash_droplet_texture() -> ImageTexture:
	if _droplet_texture != null:
		return _droplet_texture
	var image := Image.create(DROPLET_SIZE, DROPLET_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(DROPLET_SIZE) * 0.5
	for y: int in range(DROPLET_SIZE):
		for x: int in range(DROPLET_SIZE):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var dist := sqrt(dx * dx + dy * dy)
			var angle := atan2(dy, dx)
			var wisp := sin(angle * 5.0 + dist * 6.0) * 0.12 + cos(angle * 3.0) * 0.08
			var alpha := clampf(1.0 - smoothstep_value(0.25, 0.95 + wisp, dist), 0.0, 1.0)
			alpha = alpha * alpha
			image.set_pixel(x, y, Color(0.92, 0.98, 1.0, alpha))
	_droplet_texture = ImageTexture.create_from_image(image)
	return _droplet_texture


static func foam_ring_texture() -> ImageTexture:
	if _foam_texture != null:
		return _foam_texture
	var image := Image.create(FOAM_SIZE, FOAM_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(FOAM_SIZE) * 0.5
	for y: int in range(FOAM_SIZE):
		for x: int in range(FOAM_SIZE):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var dist := sqrt(dx * dx + dy * dy)
			var angle := atan2(dy, dx)
			var noise := sin(angle * 11.0 + dist * 14.0) * 0.5 + cos(angle * 7.0 - dist * 9.0) * 0.5
			var ring := exp(-pow((dist - 0.68) * 5.2, 2.0))
			var center_froth := exp(-pow(dist * 3.2, 2.0)) * 0.45
			var breakup := clampf(0.65 + noise * 0.35, 0.0, 1.0)
			var alpha := clampf((ring + center_froth) * breakup, 0.0, 1.0)
			image.set_pixel(x, y, Color(0.92, 0.98, 1.0, alpha))
	_foam_texture = ImageTexture.create_from_image(image)
	return _foam_texture


static func bubble_texture() -> ImageTexture:
	if _bubble_texture != null:
		return _bubble_texture
	var image := Image.create(BUBBLE_SIZE, BUBBLE_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(BUBBLE_SIZE) * 0.5
	for y: int in range(BUBBLE_SIZE):
		for x: int in range(BUBBLE_SIZE):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var dist := sqrt(dx * dx + dy * dy)
			var rim := exp(-pow((dist - 0.72) * 5.5, 2.0))
			var glint := exp(-pow(sqrt(pow(dx + 0.3, 2.0) + pow(dy + 0.3, 2.0)) * 4.5, 2.0))
			var fill := (1.0 - smoothstep_value(0.6, 0.95, dist)) * 0.25
			var alpha := clampf(rim * 0.75 + glint * 0.85 + fill, 0.0, 1.0)
			image.set_pixel(x, y, Color(0.86, 0.97, 1.0, alpha))
	_bubble_texture = ImageTexture.create_from_image(image)
	return _bubble_texture


static func smoothstep_value(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
