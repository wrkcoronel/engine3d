class_name FireTextures
extends RefCounted

static var _cached_blob: GradientTexture2D


static func soft_blob() -> GradientTexture2D:
	if _cached_blob != null:
		return _cached_blob
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.45), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 64
	texture.height = 64
	_cached_blob = texture
	return _cached_blob
