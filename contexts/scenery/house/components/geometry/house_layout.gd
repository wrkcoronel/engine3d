class_name HouseLayout
extends RefCounted

const HALF_LENGTH := 7.3
const HALF_WIDTH := 2.2
const WALL_THICKNESS := 0.12
const SKIN_THICKNESS := 0.012
const FLOOR_TOP := 0.66
const FLOOR_BOTTOM := 0.5
const ROOM_HEIGHT := 2.24
const CEILING_THICKNESS := 0.04
const DOOR_HEIGHT := 2.0
const PARTITION_THICKNESS := 0.1
const LIVING_EAST_X := -2.9
const KITCHEN_EAST_X := 2.55
const BATH_WEST_X := 2.65
const BATH_EAST_X := 4.5
const BEDROOM_WEST_X := 4.6
const BATH_FRONT_Z := 0.88
const HALL_BACK_Z := 0.98
const YARD := Rect2(-10.5, -5.5, 21.0, 16.1)
const PLAYER_RADIUS := 0.4
const PLAYER_HEIGHT := 1.8
const PLAYER_STEP_HEIGHT := 0.45


static func inner_min_x() -> float:
	return -HALF_LENGTH + WALL_THICKNESS


static func inner_max_x() -> float:
	return HALF_LENGTH - WALL_THICKNESS


static func inner_min_z() -> float:
	return -HALF_WIDTH + WALL_THICKNESS


static func inner_max_z() -> float:
	return HALF_WIDTH - WALL_THICKNESS


static func ceiling_y() -> float:
	return FLOOR_TOP + ROOM_HEIGHT


static func interior_box() -> AABB:
	var low_corner := Vector3(inner_min_x(), FLOOR_TOP, inner_min_z())
	var high_corner := Vector3(inner_max_x(), ceiling_y(), inner_max_z())
	return AABB(low_corner, high_corner - low_corner)


static func wall_span(wall: HouseOpening.Wall) -> Vector2:
	if wall == HouseOpening.Wall.FRONT or wall == HouseOpening.Wall.BACK:
		return Vector2(-HALF_LENGTH, HALF_LENGTH)
	return Vector2(inner_min_z(), inner_max_z())


static func openings() -> Array[HouseOpening]:
	var front := HouseOpening.Wall.FRONT
	var back := HouseOpening.Wall.BACK
	var list: Array[HouseOpening] = []
	list.append(HouseOpening.new(front, "front_door", -2.3, 1.0, 0.0, DOOR_HEIGHT))
	list.append(HouseOpening.new(front, "living_front", -5.35, 1.8, 0.95, 1.05))
	list.append(HouseOpening.new(front, "dining", 0.55, 1.0, 1.05, 0.95))
	list.append(HouseOpening.new(front, "bedroom_front", 6.1, 1.0, 0.95, 1.0))
	list.append(HouseOpening.new(back, "back_slider", -4.0, 1.9, 0.0, DOOR_HEIGHT))
	list.append(HouseOpening.new(back, "kitchen", -0.05, 1.0, 1.2, 0.85))
	list.append(HouseOpening.new(back, "bath", 3.55, 0.7, 1.55, 0.45))
	list.append(HouseOpening.new(back, "bedroom_back", 5.95, 1.0, 1.0, 0.95))
	list.append(HouseOpening.new(HouseOpening.Wall.WEST, "living_west", -0.7, 1.0, 1.0, 0.95))
	list.append(HouseOpening.new(HouseOpening.Wall.EAST, "bedroom_east", -0.2, 0.9, 1.25, 0.7))
	return list


static func openings_on(wall: HouseOpening.Wall) -> Array[HouseOpening]:
	var on_wall: Array[HouseOpening] = []
	for candidate: HouseOpening in openings():
		if candidate.wall == wall:
			on_wall.append(candidate)
	return on_wall


static func opening(label: String) -> HouseOpening:
	for candidate: HouseOpening in openings():
		if candidate.label == label:
			return candidate
	return null


static func skin_breaks(wall: HouseOpening.Wall) -> PackedFloat32Array:
	if wall == HouseOpening.Wall.FRONT:
		return PackedFloat32Array([BATH_EAST_X + 0.05])
	if wall == HouseOpening.Wall.BACK:
		return PackedFloat32Array([BATH_WEST_X - 0.05, BATH_EAST_X + 0.05])
	return PackedFloat32Array()


static func skin_material(wall: HouseOpening.Wall, along: float) -> String:
	if wall == HouseOpening.Wall.EAST:
		return "bedroom_wall"
	if wall == HouseOpening.Wall.WEST:
		return "wallpaper"
	if along > BATH_EAST_X:
		return "bedroom_wall"
	if wall == HouseOpening.Wall.BACK and along > BATH_WEST_X - 0.05:
		return "bath_wall"
	return "wallpaper"


static func rooms() -> Dictionary:
	var depth := inner_max_z() - inner_min_z()
	var living_width := LIVING_EAST_X - inner_min_x()
	var kitchen_width := KITCHEN_EAST_X - LIVING_EAST_X
	var bath_width := BATH_EAST_X - BATH_WEST_X
	var bath_depth := BATH_FRONT_Z - inner_min_z()
	var hall_depth := inner_max_z() - HALL_BACK_Z
	var bedroom_width := inner_max_x() - BEDROOM_WEST_X
	return {
		"living": Rect2(inner_min_x(), inner_min_z(), living_width, depth),
		"kitchen": Rect2(LIVING_EAST_X, inner_min_z(), kitchen_width, depth),
		"bath": Rect2(BATH_WEST_X, inner_min_z(), bath_width, bath_depth),
		"hall": Rect2(BATH_WEST_X, HALL_BACK_Z, bath_width, hall_depth),
		"bedroom": Rect2(BEDROOM_WEST_X, inner_min_z(), bedroom_width, depth),
	}


static func walk_routes() -> Array[PackedVector2Array]:
	var front_door_to_back_door := PackedVector2Array(
		[
			Vector2(-2.3, 3.0),
			Vector2(-2.3, 0.6),
			Vector2(-3.6, 0.6),
			Vector2(-4.0, -0.7),
			Vector2(-4.45, -1.7),
			Vector2(-4.45, -2.9),
		]
	)
	var kitchen_to_bathroom := PackedVector2Array(
		[
			Vector2(-2.3, 0.15),
			Vector2(-0.5, 0.15),
			Vector2(1.1, -0.7),
			Vector2(2.1, 0.5),
			Vector2(2.1, 1.53),
			Vector2(3.45, 1.53),
			Vector2(3.45, 0.3),
		]
	)
	var hall_to_bedroom := PackedVector2Array(
		[
			Vector2(3.45, 1.53),
			Vector2(5.0, 1.53),
			Vector2(5.0, 1.1),
			Vector2(6.1, 0.6),
		]
	)
	var beside_the_bed := PackedVector2Array([Vector2(5.0, 1.1), Vector2(5.0, -1.2)])
	var routes: Array[PackedVector2Array] = [
		front_door_to_back_door, kitchen_to_bathroom, hall_to_bedroom, beside_the_bed
	]
	return routes
