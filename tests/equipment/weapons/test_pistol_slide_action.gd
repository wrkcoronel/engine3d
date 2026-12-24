extends TestCase

const GUN := preload("res://contexts/equipment/weapons/gun.tscn")
const PISTOL_MODEL := "Pistola"


func test_slide_stays_open_only_when_the_gun_is_empty() -> void:
	assert_near(_slide_place(1, 0.0), 0.0, 0.0001, "com bala a corredica fecha")
	var open_travel := PistolSlideAction.SLIDE_TRAVEL
	assert_near(_slide_place(0, 0.0), open_travel, 0.0001, "vazia a corredica trava atras")


func test_slide_closes_when_the_hand_releases_it() -> void:
	var open_travel := PistolSlideAction.SLIDE_TRAVEL
	assert_near(_slide_place(0, 0.4), open_travel, 0.0001, "antes da mao soltar segue aberta")
	assert_near(_slide_place(0, 1.0), 0.0, 0.0001, "no fim da recarga esta fechada")


func _slide_place(loaded_rounds: int, rack_share: float) -> float:
	var gun := GUN.instantiate()
	var model := gun.get_node(PISTOL_MODEL) as Node3D
	var action := PistolSlideAction.new()
	var state := GunActionState.new()
	state.loaded_rounds = loaded_rounds
	state.rack_share = rack_share
	action.prepare(model)
	action.update(model, state)
	var slide := model.get_node(PistolSlideAction.SLIDE_PATH) as Node3D
	var travel := slide.position.z
	gun.free()
	return travel
