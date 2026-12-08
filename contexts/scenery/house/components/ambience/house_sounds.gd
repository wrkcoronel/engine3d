class_name HouseSounds
extends RefCounted

const MIX_RATE := 11025
const TICK_SECONDS := 0.02


static func hum() -> AudioStreamWAV:
	var sample_count := MIX_RATE
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var noise := RandomNumberGenerator.new()
	noise.seed = 5
	for index: int in range(sample_count):
		var time := float(index) / float(MIX_RATE)
		var low := sin(TAU * 60.0 * time) * 0.32
		var middle := sin(TAU * 120.0 * time) * 0.18
		var high := sin(TAU * 180.0 * time) * 0.06
		var hiss := noise.randf_range(-1.0, 1.0) * 0.03
		samples[index] = low + middle + high + hiss
	return looping_stream(samples)


static func ticking() -> AudioStreamWAV:
	var sample_count := MIX_RATE * 2
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var noise := RandomNumberGenerator.new()
	noise.seed = 9
	for index: int in range(sample_count):
		var time := float(index) / float(MIX_RATE)
		var value := 0.0
		if time < TICK_SECONDS:
			value = _click(time, 3200.0, noise)
		elif time >= 1.0 and time < 1.0 + TICK_SECONDS:
			value = _click(time - 1.0, 2400.0, noise) * 0.8
		samples[index] = value
	return looping_stream(samples)


static func static_noise() -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * 1.5)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var noise := RandomNumberGenerator.new()
	noise.seed = 13
	var smoothed := 0.0
	for index: int in range(sample_count):
		smoothed = lerpf(smoothed, noise.randf_range(-1.0, 1.0), 0.45)
		samples[index] = smoothed * 0.5
	return looping_stream(samples)


static func looping_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for index: int in range(samples.size()):
		var clipped := clampf(samples[index], -1.0, 1.0)
		data.encode_s16(index * 2, int(clipped * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	return stream


static func player(
	sound_name: String, stream: AudioStream, spot: Vector3, volume: float, reach: float
) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	sound.name = sound_name
	sound.stream = stream
	sound.position = spot
	sound.volume_db = volume
	sound.max_distance = reach
	sound.unit_size = 1.5
	sound.autoplay = DisplayServer.get_name() != "headless"
	return sound


static func _click(time: float, pitch: float, noise: RandomNumberGenerator) -> float:
	var fade := 1.0 - time / TICK_SECONDS
	var ring := sin(TAU * pitch * time) * 0.6
	var snap := noise.randf_range(-1.0, 1.0) * 0.4
	return (ring + snap) * fade * fade
