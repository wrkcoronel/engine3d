class_name LiveAudience
extends RefCounted

const START_VIEWERS := 37.0
const MIN_VIEWERS := 3.0
const EXCITEMENT_HALF_LIFE := 12.0
const GROWTH_PER_SECOND := 0.05
const LOSS_PER_SECOND := 0.025
const PATIENCE_SECONDS := 15.0
const FULL_BOREDOM_SECONDS := 60.0
const BUMP_FRACTION := 0.15
const BUMP_FLAT := 12.0
const WALKING_BOREDOM_SPEED := 1.0
const STILL_BOREDOM_SPEED := 2.0
const BASE_CHAT_RATE := 0.15
const CROWD_CHAT_RATE := 0.03
const EXCITED_CHAT_RATE := 1.2

var viewers := START_VIEWERS
var excitement := 0.0
var seconds_without_news := 0.0


func react(hype: float) -> void:
	excitement = clampf(excitement + hype, 0.0, 1.0)
	viewers += viewers * hype * BUMP_FRACTION + hype * BUMP_FLAT
	var relief := hype * FULL_BOREDOM_SECONDS
	seconds_without_news = maxf(0.0, seconds_without_news - relief)


func advance(seconds: float, standing_still: bool, noise: float) -> void:
	excitement *= pow(0.5, seconds / EXCITEMENT_HALF_LIFE)
	var boredom_speed := WALKING_BOREDOM_SPEED
	if standing_still:
		boredom_speed = STILL_BOREDOM_SPEED
	seconds_without_news += seconds * boredom_speed
	var growth := excitement * GROWTH_PER_SECOND
	var loss := boredom() * LOSS_PER_SECOND
	var change_per_second := growth - loss + noise
	viewers = maxf(MIN_VIEWERS, viewers * (1.0 + change_per_second * seconds))


func boredom() -> float:
	var past_patience := seconds_without_news - PATIENCE_SECONDS
	var boredom_span := FULL_BOREDOM_SECONDS - PATIENCE_SECONDS
	return clampf(past_patience / boredom_span, 0.0, 1.0)


func shown_viewers() -> int:
	return roundi(viewers)


func messages_per_second() -> float:
	var crowd_chatter := sqrt(viewers) * CROWD_CHAT_RATE
	var excited_chatter := excitement * EXCITED_CHAT_RATE
	return BASE_CHAT_RATE + crowd_chatter + excited_chatter
