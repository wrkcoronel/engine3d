class_name ChatMood
extends RefCounted

const SCARED := "medo"
const LEAVING := "saindo"
const BORED := "tedio"
const IDLE := "solto"
const SCARED_EXCITEMENT := 0.45
const LEAVING_BOREDOM := 0.5
const BORED_BOREDOM := 0.2
const LEAVING_CHANCE := 0.4


static func ambient_event(excitement: float, boredom: float, roll: float) -> String:
	if excitement > SCARED_EXCITEMENT:
		return SCARED
	if boredom > LEAVING_BOREDOM and roll < LEAVING_CHANCE:
		return LEAVING
	if boredom > BORED_BOREDOM:
		return BORED
	return IDLE
