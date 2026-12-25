extends TestCase

const CASING_45 := preload("res://contexts/equipment/weapons/models/ammo/cartridge_45.tscn")
const CASING_22 := preload("res://contexts/equipment/weapons/models/ammo/cartridge_22.tscn")
const HULL_12 := preload("res://contexts/equipment/weapons/models/ammo/cartridge_12.tscn")
const PROPS: Array[PackedScene] = [CASING_45, CASING_22, HULL_12]
const THROWS := 12
const EYE_HEIGHT := 1.6
const TOLERANCE := 0.002
const LONGEST_FALL := 5.0
const RUNNING := Vector3(0.0, 0.0, -5.0)


func test_every_casing_ends_lying_on_flat_ground() -> void:
	_spawn_ground(Vector3.ZERO)
	for scene: PackedScene in PROPS:
		var props := _throw_many(scene)
		await _assert_all_rest(props, Vector3.UP, scene.resource_path.get_file())


func test_every_casing_ends_lying_on_a_slope() -> void:
	var tilt := Vector3(0.2, 0.0, 0.15)
	_spawn_ground(tilt)
	var normal := Basis.from_euler(tilt) * Vector3.UP
	for scene: PackedScene in PROPS:
		var props := _throw_many(scene)
		await _assert_all_rest(props, normal, scene.resource_path.get_file() + " na ladeira")


func test_magazine_shaped_box_falls_flat_even_when_dropped_upright() -> void:
	_spawn_ground(Vector3.ZERO)
	var magazine := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.12, 0.035)
	magazine.mesh = mesh
	var props: Array[FallingProp] = []
	for index: int in THROWS:
		var spin := MagazineThrower.flick_spin(Vector3.LEFT) * float(index % 2)
		var place := Transform3D(Basis.IDENTITY, Vector3(index, 1.2, 0.0))
		props.append(_launch(magazine, place, Vector3(-0.8, 0.3, 0.0), spin))
	magazine.free()
	await _assert_all_rest(props, Vector3.UP, "pente")


func test_casing_does_not_cross_a_wall() -> void:
	_spawn_ground(Vector3.ZERO)
	var wall := _spawn_box(Vector3(0.1, 4.0, 40.0), Transform3D(Basis.IDENTITY, Vector3(0.6, 2, 0)))
	assert_true(wall != null, "tem parede")
	var casing := CASING_45.instantiate() as Node3D
	var props: Array[FallingProp] = []
	for index: int in THROWS:
		var place := Transform3D(Basis.IDENTITY, Vector3(0.0, EYE_HEIGHT, index))
		props.append(_launch(casing, place, Vector3(4.0, 1.0, 0.0), CasingEjector.tumble()))
	casing.free()
	await _wait_for_rest(props)
	for prop: FallingProp in props:
		assert_true(prop.global_position.x < 0.55, "ficou do lado de ca da parede")


func test_spent_casing_keeps_the_speed_of_the_player() -> void:
	var state := GunActionState.new()
	var effects := Node3D.new()
	var weapon := Node3D.new()
	var rig := PlayerRig.new()
	var body := CharacterBody3D.new()
	spawn(effects)
	spawn(weapon)
	spawn(rig)
	spawn(body)
	body.velocity = RUNNING
	rig.body = body
	state.casing_parent = effects
	state.casings.rig = rig
	CasingEjector.eject(CASING_45, state, weapon, Vector3.ZERO, Vector3(2.0, 1.7, 0.5))
	var casing := effects.get_child(0) as FallingProp
	assert_true(casing.body.velocity.z < -3.0, "vai junto com quem corre")
	assert_true(casing.body.velocity.x > 0.5, "e sai para o lado")


func test_casings_on_the_ground_are_capped_and_all_different() -> void:
	var state := GunActionState.new()
	var effects := Node3D.new()
	var weapon := Node3D.new()
	spawn(effects)
	spawn(weapon)
	state.casing_parent = effects
	for shot: int in GunActionState.MOST_CASINGS + 10:
		CasingEjector.eject(CASING_22, state, weapon, Vector3.ZERO, Vector3(2.2, 1.4, 0.4))
	await tree.process_frame
	var casings := state.casings.on_the_ground()
	assert_eq(casings.size(), GunActionState.MOST_CASINGS, "so ficam os ultimos")
	assert_eq(effects.get_child_count(), GunActionState.MOST_CASINGS, "os outros somem")
	assert_true(casings[0].body.spin != casings[1].body.spin, "cada um gira de um jeito")


func _throw_many(scene: PackedScene) -> Array[FallingProp]:
	var casing := scene.instantiate() as Node3D
	var props: Array[FallingProp] = []
	for index: int in THROWS:
		var place := Transform3D(Basis.IDENTITY, Vector3(index - 6, EYE_HEIGHT, 0.0))
		var speed := CasingEjector.varied_speed(Vector3(2.0, 1.7, 0.5))
		props.append(_launch(casing, place, speed, CasingEjector.tumble()))
	casing.free()
	return props


func _launch(original: Node3D, place: Transform3D, velocity: Vector3, spin: Vector3) -> FallingProp:
	var prop := FallingProp.copy_of(original, Vector3.ONE)
	spawn(prop)
	prop.launch(place, velocity, spin)
	return prop


func _assert_all_rest(props: Array[FallingProp], normal: Vector3, label: String) -> void:
	var lowest := await _wait_for_rest(props, normal)
	assert_true(lowest > -TOLERANCE, "%s: entrou %.4f m no chao" % [label, lowest])
	for prop: FallingProp in props:
		assert_true(prop.is_resting, label + " para")
		var half := prop.body.half_size
		var height := prop.global_position.dot(normal)
		var thinnest := half[half.min_axis_index()]
		assert_near(height, thinnest, TOLERANCE, label + " deitado no chao")
		var long_axis := prop.global_basis[half.max_axis_index()]
		assert_true(absf(long_axis.dot(normal)) < 0.05, label + " nao fica em pe")


func _wait_for_rest(props: Array[FallingProp], normal := Vector3.UP) -> float:
	var lowest := INF
	var seconds := 0.0
	while seconds < LONGEST_FALL:
		await tree.physics_frame
		seconds += 1.0 / Engine.physics_ticks_per_second
		var all_rest := true
		for prop: FallingProp in props:
			var body := prop.body
			lowest = minf(lowest, body.center.dot(normal) - body.height_along(normal))
			all_rest = all_rest and prop.is_resting
		if all_rest:
			break
	return lowest


func _spawn_ground(tilt: Vector3) -> void:
	var basis := Basis.from_euler(tilt)
	_spawn_box(Vector3(60.0, 1.0, 60.0), Transform3D(basis, basis * Vector3(0.0, -0.5, 0.0)))


func _spawn_box(size: Vector3, place: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	spawn(body)
	body.global_transform = place
	return body
