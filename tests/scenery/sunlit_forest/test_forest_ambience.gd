extends TestCase

const FRAME := 1.0 / 60.0


func test_crickets_hush_when_he_is_near() -> void:
	var hush := 0.0
	for frame: int in 60:
		hush = ForestAmbience.hush_after(hush, 1.0, FRAME)
	assert_eq(hush, 1.0, "calam em um segundo")
	for frame: int in 60:
		hush = ForestAmbience.hush_after(hush, 0.0, FRAME)
	assert_true(hush > 0.5, "demoram para voltar a cantar")


func test_ambience_never_stops() -> void:
	var ambience := ForestAmbience.new()
	spawn(ambience)
	assert_eq(ambience.get_child_count(), 2, "grilos e vento")
	for child: Node in ambience.get_children():
		var player := child as AudioStreamPlayer
		assert_true((player.stream as AudioStreamOggVorbis).loop, "repete sem parar")
		assert_true(player.playing, "ja comeca tocando")
