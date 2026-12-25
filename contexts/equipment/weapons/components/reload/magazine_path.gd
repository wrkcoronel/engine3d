class_name MagazinePath
extends RefCounted

const PULL_LENGTH := 0.11
const WELL_MOUTH_LENGTH := 0.12
const POCKET_SIDE := -0.17
const POCKET_DEPTH := 0.3
const POCKET_BELOW_VIEW := 0.24
const POCKET_TILT := -0.35
const SLIP_DISTANCE := 0.01
const LIP_OFFSET := 0.006
const BACK_OFF := 0.035
const SLIP_TILT := 0.22


static func place(
	view: Transform3D,
	field_of_view: float,
	well: Transform3D,
	handling: MagazineHandling,
	progress: float
) -> Transform3D:
	if progress < handling.thrown_at:
		return _pulled(well, handling, progress)
	var pocket := in_pocket(view, field_of_view, well)
	if progress < handling.leaves_pocket_at:
		var thrown_from := _along_well(well, handling, PULL_LENGTH)
		var going_down := smoothstep(handling.thrown_at, handling.reaches_pocket_at, progress)
		return thrown_from.interpolate_with(pocket, going_down)
	var well_mouth := _along_well(well, handling, WELL_MOUTH_LENGTH)
	var rising := smoothstep(handling.leaves_pocket_at, handling.reaches_well_at, progress)
	var risen := pocket.interpolate_with(well_mouth, rising)
	return risen.interpolate_with(well, entering_share(handling, progress))


static func entering_share(handling: MagazineHandling, progress: float) -> float:
	return smoothstep(handling.reaches_well_at, MagazineHandling.SEATED_AT, progress)


static func missing_the_well(
	at_mouth: Transform3D, handling: MagazineHandling, miss_share: float, side: float
) -> Transform3D:
	var reach := ReloadFumble.reach(miss_share)
	var slip := ReloadFumble.slip(miss_share)
	var toward_lip := WELL_MOUTH_LENGTH - handling.lip_from_seat
	var sideways := side * (LIP_OFFSET * reach + SLIP_DISTANCE * slip)
	var offset := Vector3.RIGHT * sideways - handling.well_axis * toward_lip * reach
	offset += handling.well_axis * BACK_OFF * ReloadFumble.back_off(miss_share)
	var tilt := Basis(Vector3.BACK, -side * SLIP_TILT * slip)
	return at_mouth.translated_local(offset) * Transform3D(tilt, Vector3.ZERO)


static func in_pocket(view: Transform3D, field_of_view: float, well: Transform3D) -> Transform3D:
	var pocket := view * pocket_in_view(field_of_view)
	var tilt := Basis(view.basis.x.normalized(), POCKET_TILT)
	return Transform3D(tilt * well.basis, pocket)


static func pocket_in_view(field_of_view: float) -> Vector3:
	var half_height := POCKET_DEPTH * tan(deg_to_rad(field_of_view * 0.5))
	return Vector3(POCKET_SIDE, -half_height - POCKET_BELOW_VIEW, -POCKET_DEPTH)


static func _pulled(well: Transform3D, handling: MagazineHandling, progress: float) -> Transform3D:
	var pull_time := inverse_lerp(handling.pull_starts_at, handling.thrown_at, progress)
	var pull := clampf(pull_time, 0.0, 1.0)
	return _along_well(well, handling, PULL_LENGTH * pull * pull)


static func _along_well(
	well: Transform3D, handling: MagazineHandling, distance: float
) -> Transform3D:
	return well.translated_local(handling.well_axis * distance)
