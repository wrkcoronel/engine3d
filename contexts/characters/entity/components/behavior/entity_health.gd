class_name EntityHealth
extends RefCounted

const VULTO_HEALTH := 200.0
const HUNTER_HEALTH := 280.0

var remaining := VULTO_HEALTH


static func full_for(is_hunter: bool) -> float:
	if is_hunter:
		return HUNTER_HEALTH
	return VULTO_HEALTH


func restore(is_hunter: bool) -> void:
	remaining = full_for(is_hunter)


func lose(damage: float) -> void:
	remaining = maxf(remaining - damage, 0.0)


func is_gone() -> bool:
	return remaining <= 0.0
