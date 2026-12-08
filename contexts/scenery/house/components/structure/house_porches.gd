class_name HousePorches
extends RefCounted

const DECK_TOP := 0.62
const BOARD_WIDTH := 0.14
const BOARD_GAP := 0.008
const BOARD_THICKNESS := 0.03
const STEP_RISE := 0.155
const STEP_RUN := 0.28
const RAIL_HEIGHT := 0.9


static func build(parts: HouseParts) -> void:
	_add_front_stoop(parts)
	_add_back_deck(parts)


static func front_landing() -> Rect2:
	return Rect2(-3.2, HouseLayout.HALF_WIDTH + 0.02, 1.9, 1.1)


static func back_deck() -> Rect2:
	return Rect2(-5.3, -3.7, 2.6, 3.7 - HouseLayout.HALF_WIDTH - 0.02)


static func _add_front_stoop(parts: HouseParts) -> void:
	var landing := front_landing()
	_add_platform(parts, landing)
	var steps_x := Vector2(-2.85, -1.75)
	_add_steps(parts, steps_x, landing.end.y, 1.0)
	var post_top := DECK_TOP + RAIL_HEIGHT
	var outer_z := landing.end.y - 0.04
	_add_post(parts, Vector3(landing.position.x + 0.04, 0.0, outer_z), post_top)
	_add_post(parts, Vector3(landing.end.x - 0.04, 0.0, outer_z), post_top)
	var west_rail_start := Vector3(landing.position.x + 0.04, post_top, outer_z)
	var west_rail_end := Vector3(landing.position.x + 0.04, post_top, landing.position.y + 0.05)
	parts.rod("wood_deck", west_rail_start, west_rail_end, 0.03)
	_add_balusters(parts, west_rail_end, west_rail_start)
	var broken_rail_start := Vector3(landing.end.x - 0.04, post_top, outer_z)
	var broken_rail_end := Vector3(landing.end.x - 0.02, DECK_TOP + 0.25, landing.position.y + 0.2)
	parts.rod("wood_deck", broken_rail_start, broken_rail_end, 0.03)


static func _add_back_deck(parts: HouseParts) -> void:
	var deck := back_deck()
	_add_platform(parts, deck)
	var steps_x := Vector2(-4.6, -3.6)
	_add_steps(parts, steps_x, deck.position.y, -1.0)
	var post_top := DECK_TOP + RAIL_HEIGHT
	var west_post := Vector3(deck.position.x + 0.04, 0.0, deck.position.y + 0.04)
	var east_post := Vector3(deck.end.x - 0.04, 0.0, deck.position.y + 0.04)
	_add_post(parts, west_post, post_top)
	_add_post(parts, east_post, post_top)
	var west_top := west_post + Vector3.UP * post_top
	var west_wall_end := Vector3(west_post.x, post_top, deck.end.y - 0.05)
	parts.rod("wood_deck", west_top, west_wall_end, 0.03)
	_add_balusters(parts, west_wall_end, west_top)
	var front_rail_end := Vector3(steps_x.x - 0.05, post_top, west_post.z)
	parts.rod("wood_deck", west_top, front_rail_end, 0.03)
	_add_balusters(parts, west_top, front_rail_end)


static func _add_platform(parts: HouseParts, area: Rect2) -> void:
	var board_count := int(area.size.y / (BOARD_WIDTH + BOARD_GAP))
	var board_top := DECK_TOP
	var board_y := board_top - BOARD_THICKNESS * 0.5
	for board_index: int in range(board_count):
		var board_z := area.position.y + (float(board_index) + 0.5) * (BOARD_WIDTH + BOARD_GAP)
		var sag := 0.0
		if board_index % 3 == 1:
			sag = -0.006
		var center := Vector3(area.get_center().x, board_y + sag, board_z)
		parts.box("wood_deck", center, Vector3(area.size.x, BOARD_THICKNESS, BOARD_WIDTH))
	var frame_bottom := board_top - BOARD_THICKNESS - 0.14
	var frame_top := board_top - BOARD_THICKNESS
	var low := Vector3(area.position.x, frame_bottom, area.position.y)
	var high := Vector3(area.end.x, frame_top, area.end.y)
	parts.span("wood_deck", low, high)
	var block_low := Vector3(area.position.x, 0.0, area.position.y)
	var block_high := Vector3(area.end.x, board_top, area.end.y)
	parts.collider((block_low + block_high) * 0.5, block_high - block_low)
	var leg_size := Vector3(0.09, frame_bottom, 0.09)
	for corner_x: float in [area.position.x + 0.06, area.end.x - 0.06]:
		for corner_z: float in [area.position.y + 0.06, area.end.y - 0.06]:
			var leg_center := Vector3(corner_x, frame_bottom * 0.5, corner_z)
			parts.box("wood_deck", leg_center, leg_size)


static func _add_steps(
	parts: HouseParts, x_span: Vector2, start_z: float, direction: float
) -> void:
	var width := x_span.y - x_span.x
	var middle_x := (x_span.x + x_span.y) * 0.5
	for step_index: int in range(3):
		var step_top := DECK_TOP - STEP_RISE * float(step_index + 1)
		var near_z := start_z + direction * STEP_RUN * float(step_index)
		var far_z := near_z + direction * STEP_RUN
		var tread_z := (near_z + far_z) * 0.5
		var tread_center := Vector3(middle_x, step_top - 0.015, tread_z)
		parts.box("wood_deck", tread_center, Vector3(width, 0.03, STEP_RUN - 0.01))
		var block_center := Vector3(middle_x, step_top * 0.5, tread_z)
		parts.collider(block_center, Vector3(width, step_top, STEP_RUN))
	var stringer_far_z := start_z + direction * STEP_RUN * 3.0
	for side_x: float in [x_span.x + 0.02, x_span.y - 0.02]:
		var high_end := Vector3(side_x, DECK_TOP - 0.05, start_z)
		var low_end := Vector3(side_x, 0.05, stringer_far_z)
		parts.rod("wood_deck", high_end, low_end, 0.04)


static func _add_post(parts: HouseParts, foot: Vector3, height: float) -> void:
	var center := foot + Vector3.UP * height * 0.5
	parts.solid_box("wood_deck", center, Vector3(0.08, height, 0.08))


static func _add_balusters(parts: HouseParts, rail_start: Vector3, rail_end: Vector3) -> void:
	var baluster_count := int(rail_start.distance_to(rail_end) / 0.14)
	for baluster_index: int in range(1, baluster_count):
		var share := float(baluster_index) / float(baluster_count)
		var top := rail_start.lerp(rail_end, share)
		var bottom := Vector3(top.x, DECK_TOP, top.z)
		if baluster_index == 3:
			var fallen_top := bottom + Vector3(0.35, 0.05, 0.1)
			parts.rod("wood_deck", bottom + Vector3(0.0, 0.03, 0.0), fallen_top, 0.018)
			continue
		parts.rod("wood_deck", bottom, top, 0.018)
