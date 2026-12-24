class_name HunterMotionValues
extends RefCounted

const IDLE := {
	"breath": .035,
	"breath_rate": 1.0,
	"hip_bob": .012,
	"hip_rate": 1.0,
	"arm_sway": .05,
	"head_sway": .03,
	"head_rate": .7,
	"shift": .03,
	"shift_rate": .45,
	"shift_roll": .04,
	"hunch": .10,
}

const TWITCH := {
	"chance": .5,
	"tilt": .55,
	"yaw": .3,
	"pitch": .25,
	"hold_min": .25,
	"hold_max": .9,
	"speed": 30.0,
}

const STUTTER := {
	"step": 1.0 / 11.0,
	"attack_step": 1.0 / 22.0,
}

const SLOW := {"cycle": 1.6, "support": .64, "step_width": .29}

const WEIGHT := {
	"lowest": .12,
	"highest": .65,
	"chest_delay": .16,
}

const TURN := {"free": 2.5, "contact": 9.0}

const FALL := {"walk": 1.4, "run": 2.6}

const WALK := {
	"cycle": 3.2,
	"support": .57,
	"lean": -.03,
	"hunch": .12,
	"pelvis_twist": .08,
	"pelvis_roll": .035,
	"chest_twist": .05,
	"chest_roll": .06,
	"chest_lag": .5,
	"chest_dip": .05,
	"sway": .09,
	"hip_drop": -.19,
	"bob": .06,
	"arm_center": .05,
	"arm_swing": .17,
	"arm_lag": 1.0,
	"elbow_bend": .14,
	"elbow_swing": .12,
	"forearm_lag": 1.7,
	"right_arm_share": .7,
	"contact_pitch": .10,
	"push_pitch": .60,
	"heel_off": .5,
	"pitch_release": .7,
	"sink": .03,
	"step_width": .22,
	"landing": .385,
	"landing_brake": .85,
	"foot_lift": .06,
	"lift_peak": 1.2,
}

const RUN := {
	"cycle": 4.8,
	"support": .34,
	"lean": -.15,
	"hunch": 0.0,
	"pelvis_twist": .10,
	"pelvis_roll": 0.0,
	"chest_twist": .13,
	"chest_roll": .035,
	"chest_lag": 0.0,
	"chest_dip": 0.0,
	"sway": .02,
	"hip_drop": -.09,
	"bob": -.045,
	"arm_center": -.08,
	"arm_swing": .60,
	"arm_lag": .35,
	"elbow_bend": .76,
	"elbow_swing": .22,
	"forearm_lag": .9,
	"right_arm_share": 1.0,
	"contact_pitch": .10,
	"push_pitch": .70,
	"heel_off": .35,
	"pitch_release": .95,
	"sink": 0.0,
	"step_width": .14,
	"landing": .38,
	"landing_brake": 1.0,
	"foot_lift": .50,
	"lift_peak": .7,
}

const ATTACK := {
	"cocked_lead": .18,
	"strike_time": .20,
	"recover_time": .60,
	"arm": [0.0, -.5, 1.1, .1],
	"elbow": [.6, 1.5, .5, .25],
	"spread": [.3, 1.9, -.5, .1],
	"off_arm": [0.0, .35, -.55, 0.0],
	"off_elbow": [.4, .6, .9, .2],
	"yaw": [0.0, -.6, .6, 0.0],
	"pitch": [0.0, .12, -.28, 0.0],
	"roll": [0.0, .10, -.14, 0.0],
	"drop": [0.0, -.03, -.14, 0.0],
}

const OVERHEAD := {
	"arm": [0.0, 2.65, .65, .1],
	"elbow": [.5, 1.15, .15, .25],
	"spread": [.1, .25, -.08, .1],
	"off_arm": [0.0, .35, -.25, 0.0],
	"off_elbow": [.4, .8, .55, .2],
	"yaw": [0.0, -.18, .18, 0.0],
	"pitch": [0.0, .16, -.38, 0.0],
	"roll": [0.0, -.06, .06, 0.0],
	"drop": [0.0, -.06, -.19, 0.0],
}

const BODY := {
	"arm_rest_spread": -.14,
	"arm_cross": .03,
	"elbow_rest": .16,
	"flinch_pitch": .20,
	"flinch_drop": .05,
	"acceleration_lean": .012,
	"ankle_height": .135,
	"heel_length": .16,
	"ball_length": .32,
	"head_yaw": 1.15,
	"head_up": .45,
	"head_down": .95,
	"hunch": .14,
	"head_tilt": .22,
}
const CHEST_PIVOT := Vector3(0, 1.7, 0)

const QUAD := {
	"pitch": 1.3,
	"hip_drop": .30,
	"cycle": 4.2,
	"support": .32,
	"hind_lag": .08,
	"front_lead": .5,
	"front_lag": .08,
	"wrist_height": .20,
	"hand_lift": .50,
	"reach": .45,
	"paw_pitch": PI * .5,
	"spine_flex": .10,
	"blend_rate": 5.0,
}
const REALIGN_RATE := 3.0
const REPLANT_MAX_SPEED := 1.5
const MAX_STANCE_REACH := 1.12
const HIP_MAX_DROP := 0.28
const RUN_STARTS_ABOVE_WALK := 1.3
const LIFTED_FOOT_SLACK := 0.4
const LEG_MARGIN := 0.04
const STANDING_SLACK := 0.06
