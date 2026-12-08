class_name HouseProfiles
extends RefCounted


static func solid(radius: float, height: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius, 0.0),
			Vector2(radius, height),
			Vector2(0.0, height),
		]
	)


static func can(radius: float, height: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius * 0.9, 0.0),
			Vector2(radius, height * 0.06),
			Vector2(radius, height * 0.9),
			Vector2(radius * 0.84, height),
			Vector2(0.0, height),
		]
	)


static func open_cup(
	bottom_radius: float, top_radius: float, height: float, wall: float
) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(bottom_radius, 0.0),
			Vector2(top_radius, height),
			Vector2(top_radius - wall, height),
			Vector2(bottom_radius - wall, wall),
			Vector2(0.0, wall),
		]
	)


static func plate(radius: float) -> PackedVector2Array:
	var rim_height := radius * 0.12
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius * 0.5, 0.0),
			Vector2(radius * 0.58, rim_height * 0.4),
			Vector2(radius, rim_height),
			Vector2(radius * 0.96, rim_height + 0.004),
			Vector2(radius * 0.6, rim_height * 0.6),
			Vector2(0.0, rim_height * 0.55),
		]
	)


static func bowl(radius: float, height: float) -> PackedVector2Array:
	var wall := 0.006
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius * 0.45, 0.0),
			Vector2(radius * 0.8, height * 0.35),
			Vector2(radius, height),
			Vector2(radius - wall, height),
			Vector2(radius * 0.78 - wall, height * 0.38),
			Vector2(radius * 0.42, wall),
			Vector2(0.0, wall),
		]
	)


static func bottle(radius: float, height: float, neck_radius: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius, 0.0),
			Vector2(radius, height * 0.62),
			Vector2(neck_radius, height * 0.82),
			Vector2(neck_radius, height),
			Vector2(0.0, height),
		]
	)


static func dome(radius: float, height: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(radius * 0.6, height * 0.25),
			Vector2(radius * 0.9, height * 0.65),
			Vector2(radius, height),
		]
	)


static func shade(bottom_radius: float, top_radius: float, height: float) -> PackedVector2Array:
	var wall := 0.004
	return PackedVector2Array(
		[
			Vector2(bottom_radius, 0.0),
			Vector2(top_radius, height),
			Vector2(top_radius - wall, height),
			Vector2(bottom_radius - wall, 0.0),
			Vector2(bottom_radius, 0.0),
		]
	)


static func lid(radius: float, height: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(radius, 0.0),
			Vector2(radius * 0.75, height * 0.65),
			Vector2(radius * 0.2, height),
			Vector2(0.0, height),
		]
	)
