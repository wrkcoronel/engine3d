class_name WeaponHands
extends HandPoseSource

const EASY_REACH := 0.56
const HARD_REACH := 0.68
const SHOULDER_FORWARD := Vector3(0.03, 0.0, -0.14)
const LEFT_FOLDED_REACH := Vector2(0.3, 0.5)
const LEFT_SHOULDER_BACK := Vector3(-0.04, 0.1, 0.2)
const RIGHT_FOLDED_REACH := Vector2(0.46, 0.6)
const RIGHT_SHOULDER_BACK := Vector3(0.05, 0.14, 0.16)

var _anchor: HeldItemAnchor


func update(context: HandPoseContext) -> void:
	if not is_instance_valid(_anchor):
		_anchor = HeldItemAnchor.find(context.tree)
	for side: int in ArmSide.BOTH:
		hands[side] = _pose(side, context)


func _pose(side: int, context: HandPoseContext) -> HandPose:
	if _anchor == null:
		var nothing := HandPose.new()
		nothing.weight = 0.0
		return nothing
	var pose := from_held(_anchor.hands[side], context.view)
	pose.shoulder_shift = shoulder_shift(side, pose.palm, context.view)
	return pose


static func from_held(held: HeldHand, view: Transform3D) -> HandPose:
	var fingers := FingerPose.new()
	fingers.bends = held.finger_bends.duplicate()
	fingers.spread = held.finger_spread
	fingers.thumb_across = held.thumb_across
	var elbow := view.basis * held.elbow_in_view
	var pose := HandPose.create(held.palm.origin, held.palm.basis, elbow, fingers)
	pose.weight = held.weight
	return pose


static func shoulder_shift(side: int, palm: Transform3D, view: Transform3D) -> Vector3:
	var shoulder := view * ArmReach.shoulder_in_view(side)
	var distance := shoulder.distance_to(ArmReach.wrist_of(palm))
	var lean := smoothstep(EASY_REACH, HARD_REACH, distance)
	var forward := ArmSide.mirrored(SHOULDER_FORWARD, 1 - side) * lean
	if side == ArmSide.LEFT:
		return forward + LEFT_SHOULDER_BACK * _folded_share(distance, LEFT_FOLDED_REACH)
	return forward + RIGHT_SHOULDER_BACK * _folded_share(distance, RIGHT_FOLDED_REACH)


static func _folded_share(distance: float, reach: Vector2) -> float:
	return 1.0 - smoothstep(reach.x, reach.y, distance)
