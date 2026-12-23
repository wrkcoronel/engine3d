class_name Bodycam
extends CanvasLayer

const BODYCAM_LAYER := 5
const LENS_FOV := 88.0

var _hud: BodycamHud
var _camera: Camera3D
var _moment := StreamMoment.new()
var _elapsed := 0.0


func _ready() -> void:
	layer = BODYCAM_LAYER
	add_child(BodycamLens.create())
	_hud = BodycamHud.new()
	_hud.name = "Hud"
	add_child(_hud)


func bind_camera(camera: Camera3D) -> void:
	_camera = camera
	_camera.fov = LENS_FOV


func show_moment(moment: StreamMoment) -> void:
	_moment = moment


func _process(delta: float) -> void:
	_elapsed += delta
	_hud.show_moment(_moment, _elapsed)
