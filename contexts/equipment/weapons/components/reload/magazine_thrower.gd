class_name MagazineThrower
extends RefCounted

const MOST_ON_THE_GROUND := 5
const SLOWEST_SPIN := 6.0
const FASTEST_SPIN := 10.0
const WOBBLE := 0.35
const BOUNCE := 0.12

var pile := DiscardPile.new(MOST_ON_THE_GROUND)

var _shooter: GunShooter


func bind(shooter: GunShooter, rig: PlayerRig) -> void:
	_shooter = shooter
	pile.rig = rig


func throw_copy(magazine: Node3D, velocity: Vector3) -> void:
	if _shooter == null:
		return
	var copy := FallingProp.copy_of(magazine, magazine.global_basis.get_scale())
	copy.body.bounciness = BOUNCE
	_shooter.tree_exiting.connect(copy.queue_free)
	var place := magazine.get_global_transform_interpolated()
	pile.drop(copy, _shooter.effects_parent(), place, velocity, flick_spin(velocity))


func on_the_ground() -> Array[FallingProp]:
	return pile.on_the_ground()


static func flick_spin(velocity: Vector3) -> Vector3:
	var along_the_ground := Vector3(velocity.x, 0.0, velocity.z)
	var axis := Vector3.RIGHT
	if along_the_ground.length() > 0.01:
		axis = Vector3.UP.cross(along_the_ground.normalized())
	var wobble := Vector3(randfn(0.0, WOBBLE), randfn(0.0, WOBBLE), randfn(0.0, WOBBLE))
	return (axis + wobble).normalized() * randf_range(SLOWEST_SPIN, FASTEST_SPIN)
