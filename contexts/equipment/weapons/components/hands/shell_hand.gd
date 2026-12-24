class_name ShellHand
extends RefCounted

const LETS_GO_AT := 0.8
const PALM_TILT := 0.3


static func held(grips: WeaponGrips, camera: Camera3D, progress: float) -> HeldHand:
	var grip := grips.grip(WeaponGrips.SHELL)
	var body := grip.get_parent().get_parent() as Node3D
	var with_shell := _at(grip, body, camera, minf(progress, LETS_GO_AT))
	if progress <= LETS_GO_AT:
		return with_shell
	var next_shell := _at(grip, body, camera, 0.0)
	return with_shell.blended_with(next_shell, smoothstep(LETS_GO_AT, 1.0, progress))


static func _at(grip: HandGrip, body: Node3D, camera: Camera3D, progress: float) -> HeldHand:
	var shell := ShellReload.shell_place(camera, body, progress)
	var steady_shell := Transform3D(Basis(Vector3.RIGHT, PALM_TILT), shell.origin)
	return grip.held_at(body.get_global_transform_interpolated() * steady_shell * grip.transform)
