class_name WaterSplash
extends Node3D

const LIFETIME_SECONDS := 1.8
const SAMPLE_RATE := 22050
const SPLASH_SOUND_DURATION := 0.48
const STEP_SOUND_DURATION := 0.26
const SHALLOW_SKIP_MAX_Y := 0.30
const SKIP_DISTANCE := 1.45

static var _splash_sound: AudioStreamWAV
static var _step_sound: AudioStreamWAV


static func spawn(
	parent: Node,
	world_position: Vector3,
	strength: float = 1.0,
	impact_direction: Vector3 = Vector3.DOWN
) -> WaterSplash:
	var splash := WaterSplash.new()
	parent.add_child(splash)
	splash.global_position = world_position
	splash._build(clampf(strength, 0.4, 2.0), impact_direction.normalized())
	return splash


static func play_step_at(parent: Node, world_position: Vector3, intensity: float = 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = build_step_sound()
	player.volume_db = lerpf(-16.0, -7.0, clampf(intensity, 0.0, 1.0))
	player.pitch_scale = randf_range(0.85, 1.2)
	player.max_distance = 18.0
	parent.add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play()


static func is_shallow_skip(impact_direction: Vector3) -> bool:
	var normalized := impact_direction.normalized()
	return normalized.y < -0.01 and absf(normalized.y) < SHALLOW_SKIP_MAX_Y


static func skip_point(world_position: Vector3, impact_direction: Vector3) -> Vector3:
	var flat := Vector3(impact_direction.x, 0.0, impact_direction.z)
	if flat.length_squared() < 0.001:
		return world_position
	return world_position + flat.normalized() * SKIP_DISTANCE


static func build_splash_sound() -> AudioStreamWAV:
	if _splash_sound != null:
		return _splash_sound
	var sample_count := int(float(SAMPLE_RATE) * SPLASH_SOUND_DURATION)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	var low := 0.0
	var high_prev := 0.0
	for sample_index: int in range(sample_count):
		var time := float(sample_index) / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.18)
		var crack := (white - high_prev) * exp(-time * 55.0) * 0.9
		high_prev = white
		var spray_env := exp(-time * 8.5) * (1.0 - exp(-time * 220.0))
		var plop_freq := lerpf(460.0, 140.0, clampf(time * 9.0, 0.0, 1.0))
		var plop := sin(TAU * plop_freq * time) * exp(-time * 22.0) * 0.52
		var patter := low * exp(-pow((time - 0.22) * 8.0, 2.0)) * 0.45
		var mixed := clampf((low * 1.4 * spray_env + crack + plop + patter) * 0.72, -1.0, 1.0)
		data.encode_s16(sample_index * 2, int(mixed * 32767.0))
	_splash_sound = _wrap_wav(data)
	return _splash_sound


static func build_step_sound() -> AudioStreamWAV:
	if _step_sound != null:
		return _step_sound
	var sample_count := int(float(SAMPLE_RATE) * STEP_SOUND_DURATION)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9183
	var low := 0.0
	for sample_index: int in range(sample_count):
		var time := float(sample_index) / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.14)
		var slosh_env := exp(-time * 13.0) * (1.0 - exp(-time * 90.0))
		var bubble := sin(TAU * lerpf(240.0, 110.0, time * 4.0) * time) * exp(-time * 18.0) * 0.3
		var mixed := clampf((low * 1.25 * slosh_env + bubble) * 0.65, -1.0, 1.0)
		data.encode_s16(sample_index * 2, int(mixed * 32767.0))
	_step_sound = _wrap_wav(data)
	return _step_sound


static func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _build(strength: float, impact_direction: Vector3) -> void:
	var spray_dir := Vector3.UP
	if is_shallow_skip(impact_direction):
		var flat := Vector3(impact_direction.x, 0.0, impact_direction.z).normalized()
		spray_dir = (Vector3.UP * 0.65 + flat * 0.75).normalized()
	_add_column_plume(strength, spray_dir)
	_add_crown_spray(strength)
	_add_surface_foam_ring(strength)
	_add_underwater_bubbles(strength)
	_play_sound(strength)
	get_tree().create_timer(LIFETIME_SECONDS).timeout.connect(queue_free)


func _add_column_plume(strength: float, spray_direction: Vector3) -> void:
	var plume := CPUParticles3D.new()
	plume.one_shot = true
	plume.explosiveness = 0.88
	plume.amount = int(roundf(20.0 * strength))
	plume.lifetime = 0.82
	plume.direction = spray_direction
	plume.spread = 14.0
	plume.initial_velocity_min = 4.2 * strength
	plume.initial_velocity_max = 7.6 * strength
	plume.gravity = Vector3(0.0, -14.5, 0.0)
	plume.scale_amount_min = 0.14
	plume.scale_amount_max = 0.34
	plume.color_ramp = _fade_gradient(0.9)
	plume.mesh = _billboard_quad(WaterTextures.splash_droplet_texture())
	plume.emitting = true
	add_child(plume)


func _add_crown_spray(strength: float) -> void:
	var crown := CPUParticles3D.new()
	crown.one_shot = true
	crown.explosiveness = 0.94
	crown.amount = int(roundf(22.0 * strength))
	crown.lifetime = 0.65
	crown.direction = Vector3.UP
	crown.spread = 46.0
	crown.initial_velocity_min = 1.6 * strength
	crown.initial_velocity_max = 3.8 * strength
	crown.gravity = Vector3(0.0, -9.8, 0.0)
	crown.scale_amount_min = 0.08
	crown.scale_amount_max = 0.22
	crown.color_ramp = _fade_gradient(0.75)
	crown.mesh = _billboard_quad(WaterTextures.splash_droplet_texture())
	crown.emitting = true
	add_child(crown)


func _add_surface_foam_ring(strength: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.albedo_texture = WaterTextures.foam_ring_texture()
	material.albedo_color = Color(0.94, 0.99, 1.0, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = quad
	ring.rotation = Vector3(-PI * 0.5, randf() * TAU, 0.0)
	ring.position = Vector3(0.0, 0.015, 0.0)
	ring.scale = Vector3.ONE * (0.18 * strength)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var target_scale := Vector3.ONE * (1.25 * strength)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", target_scale, 1.55).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(material, "albedo_color:a", 0.0, 1.55).set_trans(Tween.TRANS_SINE)


func _add_underwater_bubbles(strength: float) -> void:
	var bubbles := CPUParticles3D.new()
	bubbles.one_shot = true
	bubbles.explosiveness = 0.5
	bubbles.amount = int(roundf(10.0 * strength))
	bubbles.lifetime = 1.0
	bubbles.position = Vector3(0.0, -0.35, 0.0)
	bubbles.direction = Vector3.UP
	bubbles.spread = 28.0
	bubbles.initial_velocity_min = 0.25
	bubbles.initial_velocity_max = 0.6
	bubbles.gravity = Vector3(0.0, 0.4, 0.0)
	bubbles.scale_amount_min = 0.03
	bubbles.scale_amount_max = 0.07
	bubbles.color_ramp = _fade_gradient(0.7)
	bubbles.mesh = _billboard_quad(WaterTextures.bubble_texture())
	bubbles.emitting = true
	add_child(bubbles)


func _play_sound(strength: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = build_splash_sound()
	player.volume_db = lerpf(-10.0, -1.5, clampf(strength * 0.65, 0.0, 1.0))
	player.pitch_scale = randf_range(0.84, 1.18)
	player.max_distance = 35.0
	add_child(player)
	player.play()


func _billboard_quad(texture: Texture2D) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.25
	quad.material = material
	return quad


func _fade_gradient(peak_alpha: float) -> Gradient:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, Color(0.94, 0.99, 1.0, peak_alpha))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color(0.94, 0.99, 1.0, 0.0))
	return gradient
