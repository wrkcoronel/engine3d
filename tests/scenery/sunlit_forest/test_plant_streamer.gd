extends TestCase

const MAP_LENGTH := 300
const GROUP_GAP := 10
const VIEW_DISTANCE := 30.0
const WALK_STEP := 2.0


func test_walking_loads_ahead_and_unloads_behind() -> void:
	var streamer := _streamer_with_a_row_of_groups()
	var viewer := Vector3.ZERO
	streamer.show_around(viewer)
	while viewer.x < MAP_LENGTH:
		viewer.x += WALK_STEP
		streamer.sweep_nearby(viewer)
	await tree.process_frame
	var expected_count := 0
	for index: int in _group_total():
		var distance := absf(viewer.x - float(index * GROUP_GAP))
		if distance < VIEW_DISTANCE:
			expected_count += 1
	assert_true(streamer.shown_count() >= expected_count, "tudo por perto carregado")
	var most_count := expected_count + 2
	assert_true(streamer.shown_count() <= most_count, "o que ficou para tras foi descarregado")


func _group_total() -> int:
	return floori(float(MAP_LENGTH) / float(GROUP_GAP)) + 1


func _streamer_with_a_row_of_groups() -> PlantStreamer:
	var streamer := PlantStreamer.new()
	spawn(streamer)
	streamer.set_process(false)
	var groups: Array[PlantGroup] = []
	for index: int in _group_total():
		var group := PlantGroup.new()
		group.mesh = BoxMesh.new()
		group.placements.append(Transform3D.IDENTITY)
		group.origin = Vector3(index * GROUP_GAP, 0.0, 0.0)
		group.view_end = VIEW_DISTANCE
		groups.append(group)
	streamer.add_groups(groups)
	return streamer
