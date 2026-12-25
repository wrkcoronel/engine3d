class_name CasingEjector
extends RefCounted

const SPENT_PARTS: Array[String] = ["Projetil", "Fechamento"]
const SECONDS_ON_THE_GROUND := 60.0
const SLOWEST := 0.8
const FASTEST := 1.25
const SPREAD := 0.16
const SLOWEST_TUMBLE := 14.0
const FASTEST_TUMBLE := 30.0
const LONGEST_ROLL_SPEED := 6.0


static func eject(
	casing_scene: PackedScene, state: GunActionState, weapon: Node3D, point: Vector3, speed: Vector3
) -> void:
	var casing := casing_scene.instantiate() as Node3D
	_hide_spent_parts(casing)
	var place := weapon.get_global_transform_interpolated()
	var prop := FallingProp.copy_of(casing, place.basis.get_scale())
	casing.free()
	prop.seconds_on_the_ground = SECONDS_ON_THE_GROUND
	var start := place * Transform3D(Basis.IDENTITY, point)
	var turn := place.basis.orthonormalized()
	var velocity := turn * varied_speed(speed)
	state.casings.drop(prop, state.casing_parent, start, velocity, turn * tumble())


static func varied_speed(speed: Vector3) -> Vector3:
	var spread := Vector3(randfn(0.0, SPREAD), randfn(0.0, SPREAD), randfn(0.0, SPREAD))
	var direction := (speed.normalized() + spread).normalized()
	return direction * speed.length() * randf_range(SLOWEST, FASTEST)


static func tumble() -> Vector3:
	var across := Vector3.UP.rotated(Vector3.BACK, randf_range(-0.7, 0.7))
	var roll := Vector3.BACK * randf_range(-LONGEST_ROLL_SPEED, LONGEST_ROLL_SPEED)
	return across * -randf_range(SLOWEST_TUMBLE, FASTEST_TUMBLE) + roll


static func _hide_spent_parts(casing: Node3D) -> void:
	for part_name: String in SPENT_PARTS:
		var part := casing.get_node_or_null(part_name) as Node3D
		if part != null:
			part.visible = false
