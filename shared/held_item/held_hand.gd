class_name HeldHand
extends RefCounted

const FINGER_COUNT := 5
const OPEN_BEND := 0.4

var palm := Transform3D.IDENTITY
var finger_bends := PackedVector3Array()
var finger_spread := 0.0
var thumb_across := 0.0
var elbow_in_view := Vector3.DOWN
var weight := 0.0


func _init() -> void:
	finger_bends.resize(FINGER_COUNT)


func moved_by(frame: Transform3D) -> HeldHand:
	var moved := copy()
	moved.palm = frame * palm
	return moved


func copy() -> HeldHand:
	var twin := HeldHand.new()
	twin.palm = palm
	twin.finger_bends = finger_bends.duplicate()
	twin.finger_spread = finger_spread
	twin.thumb_across = thumb_across
	twin.elbow_in_view = elbow_in_view
	twin.weight = weight
	return twin


func opened(share: float) -> HeldHand:
	var open := copy()
	for finger: int in FINGER_COUNT:
		open.finger_bends[finger] = finger_bends[finger] * lerpf(1.0, OPEN_BEND, share)
	return open


func blended_with(other: HeldHand, share: float) -> HeldHand:
	var blend := HeldHand.new()
	blend.palm = palm.orthonormalized().interpolate_with(other.palm.orthonormalized(), share)
	for finger: int in FINGER_COUNT:
		blend.finger_bends[finger] = finger_bends[finger].lerp(other.finger_bends[finger], share)
	blend.finger_spread = lerpf(finger_spread, other.finger_spread, share)
	blend.thumb_across = lerpf(thumb_across, other.thumb_across, share)
	blend.elbow_in_view = elbow_in_view.lerp(other.elbow_in_view, share)
	blend.weight = lerpf(weight, other.weight, share)
	return blend
