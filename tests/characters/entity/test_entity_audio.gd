extends TestCase

const ENTITY := preload("res://contexts/characters/entity/entity.tscn")


func test_every_sound_is_a_recording() -> void:
	var entity := ENTITY.instantiate()
	spawn(entity)
	(entity.get_node("Audio") as EntityAudio).start_chase()
	var streams := _streams_below(entity)
	assert_true(streams.size() >= 2, "o rosnado e o susto continuam")
	for stream: AudioStream in streams:
		assert_true(stream != null, "todo som tem gravacao")
		assert_true(stream is not AudioStreamGenerator, "sem zumbido feito pelo codigo")


func test_scare_plays_the_original_recording() -> void:
	var entity := ENTITY.instantiate()
	spawn(entity)
	(entity.get_node("Audio") as EntityAudio).start_chase()
	var names: Array[String] = []
	for stream: AudioStream in _streams_below(entity):
		names.append(stream.resource_path.get_file())
	assert_true(names.has("hunter_susto.wav"), "o susto da aparicao e o mesmo")


func test_scare_plays_when_he_charges_and_not_when_he_grabs() -> void:
	var entity := ENTITY.instantiate()
	spawn(entity)
	var audio := entity.get_node("Audio") as EntityAudio
	var voice: AudioStreamPlayer3D = audio.get("_voice")
	var scare: AudioStreamPlayer = audio.get("_scare")
	audio.stop_growling()
	assert_true(not scare.playing, "pegar o jogador nao toca o susto")
	audio.start_chase()
	assert_true(scare.playing, "partir para cima toca o susto")
	audio.stop_growling()
	assert_true(not voice.playing, "ele nao rosna enquanto segura o jogador")


func _streams_below(node: Node) -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	for child: Node in node.find_children("*", "", true, false):
		if child is AudioStreamPlayer:
			streams.append((child as AudioStreamPlayer).stream)
		elif child is AudioStreamPlayer3D:
			streams.append((child as AudioStreamPlayer3D).stream)
	return streams
