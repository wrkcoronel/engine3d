class_name HandChoice
extends RefCounted

var contact := ""
var seconds := 0.0
var detour := Vector3.ZERO
var turn_through := ""


static func create(
	grip_name: String, travel_seconds: float, away_from_gun := Vector3.ZERO
) -> HandChoice:
	var choice := HandChoice.new()
	choice.contact = grip_name
	choice.seconds = travel_seconds
	choice.detour = away_from_gun
	return choice
