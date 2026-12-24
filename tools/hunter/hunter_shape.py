"""O corpo do Hunter em metros, de pe, olhando para -Z: costelas, tendoes, maos e pes."""

import math

import numpy as np

from distance_field import Sculpture, chain, cone, ellipsoid

PIVOTS = {
    "Torso": (None, (0.0, 0.0, 0.0)),
    "Cabeca": (None, (0.0, 3.15, -0.025)),
}
for side_name, side in (("Direito", 1.0), ("Esquerdo", -1.0)):
    leg_name = {"Direito": "Direita", "Esquerdo": "Esquerda"}[side_name]
    PIVOTS["Braco" + side_name] = (None, (0.38 * side, 2.63, 0.0))
    PIVOTS["Cotovelo" + side_name] = ("Braco" + side_name, (0.55 * side, 1.96, -0.02))
    PIVOTS["Pulso" + side_name] = ("Cotovelo" + side_name, (0.66 * side, 1.2, -0.07))
    PIVOTS["Perna" + leg_name] = (None, (0.21 * side, 1.65, 0.0))
    PIVOTS["Joelho" + side_name] = ("Perna" + leg_name, (0.25 * side, 1.01, -0.025))
    PIVOTS["Tornozelo" + side_name] = ("Joelho" + side_name, (0.29 * side, 0.15, 0.0))

NEIGHBORS = {"Bacia": ["Torso", "PernaDireita", "PernaEsquerda"], "Torso": ["Bacia"], "Cabeca": []}
for side_name, leg_name in (("Direito", "Direita"), ("Esquerdo", "Esquerda")):
    arm, elbow, wrist = "Braco" + side_name, "Cotovelo" + side_name, "Pulso" + side_name
    leg, knee, ankle = "Perna" + leg_name, "Joelho" + side_name, "Tornozelo" + side_name
    NEIGHBORS["Torso"].append(arm)
    NEIGHBORS[arm] = ["Torso", elbow]
    NEIGHBORS[elbow] = [arm, wrist]
    NEIGHBORS[wrist] = [elbow]
    NEIGHBORS[leg] = ["Bacia", knee]
    NEIGHBORS[knee] = [leg, ankle]
    NEIGHBORS[ankle] = [knee]

HAND_TURN = 40.0
FINGERS = [(0.05, 0.35, 0.022), (0.017, 0.4, 0.006), (-0.017, 0.38, -0.008), (-0.049, 0.31, -0.026)]
CHEST_CENTER = np.array([0.0, 2.37, 0.0])
CHEST_RADII = np.array([0.24, 0.37, 0.175])


def between(start, end, share, offset=(0.0, 0.0, 0.0)):
    return np.asarray(start) * (1.0 - share) + np.asarray(end) * share + np.asarray(offset)


def rib_point(level, turn, side):
    """turn 0 fica na coluna, 1 no esterno."""
    back_height = 2.66 - 0.063 * level
    height = back_height - (0.1 + 0.012 * level) * math.sin(turn * math.pi * 0.5) ** 1.4
    narrow = math.sqrt(max(1.0 - ((height - CHEST_CENTER[1]) / CHEST_RADII[1]) ** 2, 0.05))
    angle = turn * math.pi
    x = math.sin(angle) * CHEST_RADII[0] * narrow
    z = math.cos(angle) * CHEST_RADII[2] * narrow
    return (x * side, height, z)


def add_ribs(body):
    for level in range(9):
        last_turn = 1.0 if level < 6 else 0.72 - 0.09 * (level - 6)
        for side in (-1.0, 1.0):
            points = [rib_point(level, last_turn * step / 9, side) for step in range(10)]
            radii = [0.0145 - 0.003 * step / 9 for step in range(10)]
            body.bone += chain("Torso", points, radii, 0.006)
    sternum = [(0.0, 2.61, -0.135), (0.0, 2.4, -0.178), (0.0, 2.2, -0.165)]
    body.bone += chain("Torso", sternum, [0.02, 0.022, 0.012], 0.01)


def add_trunk(body):
    body.flesh.append(ellipsoid("Torso", CHEST_CENTER, CHEST_RADII - 0.004, 0.03))
    spine = [(0, 1.62, 0.07), (0, 1.85, 0.075), (0, 2.1, 0.13), (0, 2.4, 0.175), (0, 2.62, 0.15)]
    body.flesh += chain("Torso", spine, [0.05, 0.05, 0.05, 0.045, 0.045], 0.05)
    for step in range(17):
        height = 1.68 + step * 0.062
        depth = np.interp(height, [p[1] for p in spine], [p[2] for p in spine])
        tip = (0.004 * (-1) ** step, height - 0.02, depth + 0.075)
        body.bone.append(cone("Torso", (0.0, height, depth + 0.03), tip, 0.016, 0.007, 0.01))
    waist = [(0, 2.12, -0.02), (0, 1.92, 0.012), (0, 1.74, 0.005)]
    body.flesh += chain("Torso", waist, [0.125, 0.082, 0.095], 0.06)
    for side in (-1.0, 1.0):
        belly = [(0.05 * side, 2.15, -0.12), (0.035 * side, 1.92, -0.06), (0.045 * side, 1.7, -0.06)]
        body.flesh += chain("Torso", belly, [0.02, 0.016, 0.02], 0.025)
        body.flesh.append(ellipsoid("Torso", (0.2 * side, 2.63, -0.045), (0.17, 0.055, 0.085), 0.05))
        body.flesh.append(ellipsoid("Torso", (0.17 * side, 2.68, 0.06), (0.19, 0.055, 0.07), 0.05))
        blade = ellipsoid("Torso", (0.17 * side, 2.5, 0.145), (0.085, 0.13, 0.022), 0.03)
        body.flesh.append(blade)
        ridge = [(0.07 * side, 2.55, 0.185), (0.36 * side, 2.67, 0.05)]
        body.bone += chain("Torso", ridge, [0.012, 0.018], 0.01)
        collar = [(0.02 * side, 2.63, -0.13), (0.17 * side, 2.69, -0.12), (0.36 * side, 2.68, -0.01)]
        body.bone += chain("Torso", collar, [0.017, 0.014, 0.018], 0.01)
        chest_strap = [(0.03 * side, 2.5, -0.165), (0.2 * side, 2.58, -0.125), (0.37 * side, 2.6, -0.02)]
        body.flesh += chain("Torso", chest_strap, [0.022, 0.034, 0.03], 0.03)
        body.flesh.append(cone("Torso", (0.03 * side, 2.88, 0.055), (0.34 * side, 2.67, 0.03), 0.04, 0.04, 0.06))
        flank = [(0.21 * side, 2.38, 0.07), (0.31 * side, 2.58, 0.03)]
        body.flesh += chain("Torso", flank, [0.02, 0.035], 0.04)


def add_pelvis(body):
    body.flesh.append(ellipsoid("Bacia", (0.0, 1.7, 0.005), (0.18, 0.13, 0.1), 0.06))
    for side in (-1.0, 1.0):
        flank = [(0.1 * side, 2.1, 0.02), (0.085 * side, 1.95, 0.02), (0.135 * side, 1.77, 0.015)]
        body.flesh += chain("Torso", flank, [0.03, 0.035, 0.05], 0.06)
        crest = [(0.045 * side, 1.74, 0.09), (0.12 * side, 1.79, 0.06), (0.162 * side, 1.765, -0.02), (0.13 * side, 1.68, -0.085)]
        body.bone += chain("Bacia", crest, [0.018, 0.02, 0.022, 0.014], 0.012)
        body.flesh.append(cone("Bacia", (0.09 * side, 1.7, 0.05), (0.2 * side, 1.62, 0.03), 0.06, 0.06, 0.05))


def add_neck(body):
    throat = [(0, 2.66, 0.05), (0, 2.86, 0.055), (0, 3.05, 0.03), (0, 3.2, 0.05)]
    body.flesh += chain("Torso", throat, [0.075, 0.055, 0.052, 0.058], 0.04)
    for side in (-1.0, 1.0):
        front = [(0.03 * side, 2.66, -0.11), (0.05 * side, 2.88, -0.02), (0.06 * side, 3.13, 0.04)]
        body.flesh += chain("Torso", front, [0.012, 0.014, 0.016], 0.018)
        back = [(0.05 * side, 2.7, 0.1), (0.045 * side, 2.95, 0.09), (0.035 * side, 3.2, 0.09)]
        body.flesh += chain("Torso", back, [0.02, 0.018, 0.02], 0.02)
    windpipe = [(0, 2.66, -0.1), (0, 2.88, -0.03), (0, 3.06, -0.01)]
    body.flesh += chain("Torso", windpipe, [0.02, 0.02, 0.02], 0.02)


def add_arm(body, side_name, side):
    arm, elbow, wrist = "Braco" + side_name, "Cotovelo" + side_name, "Pulso" + side_name
    shoulder = np.array([0.38 * side, 2.63, 0.0])
    joint = np.array([0.55 * side, 1.96, -0.02])
    hand = np.array([0.66 * side, 1.2, -0.07])
    body.flesh.append(ellipsoid(arm, shoulder + (0.012 * side, -0.02, 0.0), (0.062, 0.082, 0.066), 0.05))
    body.flesh.append(cone(arm, shoulder, joint, 0.043, 0.031, 0.04))
    body.flesh += chain(arm, [shoulder + (0, -0.05, -0.03), between(shoulder, joint, 0.45, (0, 0, -0.035)), between(shoulder, joint, 0.95, (0, 0, -0.02))], [0.022, 0.03, 0.01], 0.025)
    body.flesh += chain(arm, [shoulder + (0, -0.05, 0.04), between(shoulder, joint, 0.4, (0, 0, 0.036)), joint + (0, 0.04, 0.035)], [0.022, 0.027, 0.01], 0.025)
    body.flesh.append(ellipsoid(elbow, joint, (0.041, 0.047, 0.041), 0.03))
    body.bone.append(cone(elbow, joint + (0, 0.02, 0.03), joint + (0, 0.035, 0.066), 0.02, 0.009, 0.012))
    for offset in (-0.016, 0.018):
        bone_line = [joint + (offset, -0.03, 0), between(joint, hand, 0.5, (offset * 1.25, 0, 0.004)), hand + (offset, 0.02, 0)]
        body.flesh += chain(elbow, bone_line, [0.027, 0.02, 0.02], 0.018)
    body.flesh += chain(elbow, [joint + (0.012 * side, 0.0, -0.025), between(joint, hand, 0.28, (0.022 * side, 0, -0.022)), between(joint, hand, 0.8, (0, 0, -0.018))], [0.02, 0.032, 0.007], 0.022)
    body.flesh += chain(elbow, [joint + (0, -0.03, 0.02), between(joint, hand, 0.3, (0, 0, 0.03)), between(joint, hand, 0.85, (0, 0, 0.016))], [0.018, 0.025, 0.006], 0.02)
    body.flesh.append(ellipsoid(wrist, hand + (0, -0.005, 0), (0.035, 0.032, 0.026), 0.02))
    add_hand(body, wrist, hand, side)


def add_hand(body, wrist, hand, side):
    """A palma olha para tras e para dentro; o polegar fica na frente e os dedos fecham para a palma."""
    turn = math.radians(HAND_TURN)
    to_thumb = np.array([-side * math.cos(turn), 0.0, -math.sin(turn)])
    to_palm = np.array([-side * math.sin(turn), 0.0, math.cos(turn)])
    down = np.array([0.0, -1.0, 0.0])

    def spot(thumbward, below, palmward):
        return hand + to_thumb * thumbward + down * below + to_palm * palmward

    body.flesh.append(cone(wrist, spot(0.012, 0.02, 0.002), spot(0.012, 0.085, 0.002), 0.024, 0.026, 0.025))
    for offset, length, spread in FINGERS:
        base = spot(offset, 0.115, 0.0)
        middle = spot(offset + spread * 0.5, 0.115 + length * 0.36, -0.004)
        tip = spot(offset + spread * 0.8, 0.115 + length * 0.64, 0.024)
        claw_middle = spot(offset + spread * 0.9, 0.115 + length * 0.8, 0.044)
        claw_end = spot(offset + spread * 0.9, 0.115 + length * 0.93, 0.085)
        body.flesh.append(cone(wrist, spot(offset * 0.45, 0.01, 0.0), base, 0.018, 0.0165, 0.018))
        body.flesh += chain(wrist, [base, middle, tip], [0.0165, 0.0125, 0.0105], 0.008)
        body.flesh.append(ellipsoid(wrist, base + to_palm * -0.004, (0.0195, 0.0195, 0.0195), 0.012))
        body.flesh.append(ellipsoid(wrist, middle + to_palm * -0.003, (0.0155, 0.0155, 0.0155), 0.01))
        body.bone += chain(wrist, [tip + (0, 0.012, 0), claw_middle, claw_end], [0.0115, 0.0095, 0.0045], 0.004)
    thumb = [spot(0.03, 0.025, 0.008), spot(0.082, 0.1, 0.024), spot(0.094, 0.17, 0.046)]
    body.flesh += chain(wrist, thumb, [0.021, 0.0155, 0.0115], 0.014)
    body.bone += chain(wrist, [thumb[2], spot(0.092, 0.215, 0.066), spot(0.084, 0.25, 0.1)], [0.0115, 0.009, 0.0045], 0.004)


def add_leg(body, side_name, side):
    leg = "Perna" + {"Direito": "Direita", "Esquerdo": "Esquerda"}[side_name]
    knee, ankle = "Joelho" + side_name, "Tornozelo" + side_name
    hip = np.array([0.21 * side, 1.65, 0.0])
    joint = np.array([0.25 * side, 1.01, -0.025])
    heel = np.array([0.29 * side, 0.15, 0.0])
    body.flesh.append(ellipsoid(leg, hip + (0.012 * side, -0.02, 0.01), (0.075, 0.1, 0.08), 0.06))
    body.flesh.append(cone(leg, hip, joint, 0.058, 0.036, 0.04))
    for x, z, width in ((0.022, -0.035, 0.034), (-0.022, -0.028, 0.028), (0.0, 0.04, 0.033)):
        strand = [hip + (x * side, -0.06, z), between(hip, joint, 0.45, (x * side, 0, z)), between(hip, joint, 0.97, (x * side * 0.6, 0, z * 0.7))]
        body.flesh += chain(leg, strand, [width * 0.8, width, 0.011], 0.024)
    body.flesh.append(ellipsoid(knee, joint, (0.047, 0.055, 0.047), 0.03))
    body.bone.append(ellipsoid(knee, joint + (0, 0.005, -0.043), (0.026, 0.034, 0.014), 0.01))
    body.flesh.append(cone(knee, joint, heel, 0.036, 0.025, 0.03))
    body.bone += chain(knee, [joint + (0, -0.06, -0.034), between(joint, heel, 0.5, (0, 0, -0.027)), heel + (0, 0.06, -0.022)], [0.013, 0.011, 0.01], 0.008)
    calf = [joint + (0, -0.03, 0.035), between(joint, heel, 0.27, (0.006 * side, 0, 0.05)), between(joint, heel, 0.62, (0, 0, 0.034)), heel + (0, -0.06, 0.075)]
    body.flesh += chain(knee, calf, [0.02, 0.036, 0.011, 0.011], 0.025)
    body.flesh.append(ellipsoid(ankle, heel, (0.041, 0.036, 0.036), 0.025))
    body.flesh.append(cone(ankle, heel, heel + (0, -0.1, 0.055), 0.036, 0.036, 0.03))
    add_foot(body, ankle, heel, side)


def add_foot(body, ankle, heel, side):
    toes = [(-0.068, 0.36, -0.2), (-0.022, 0.41, -0.06), (0.028, 0.395, 0.08), (0.075, 0.33, 0.24)]
    for offset, length, spread in toes:
        x = offset * side
        reach = np.array([spread * side * 0.55, 0.0, -1.0])
        instep = heel + (x * 0.4, -0.055, -0.03)
        ball = heel + (x, -0.108, -0.2)
        middle = ball + reach * (length - 0.2) * 0.42 + (0, 0.014, 0)
        tip = ball + reach * (length - 0.2) * 0.75 + (0, -0.006, 0)
        claw_end = ball + reach * (length - 0.2) * 1.25 + (0, -0.032, 0)
        body.flesh += chain(ankle, [instep, ball], [0.03, 0.026], 0.024)
        body.flesh += chain(ankle, [ball, middle, tip], [0.026, 0.02, 0.016], 0.01)
        body.flesh.append(ellipsoid(ankle, middle, (0.021, 0.02, 0.021), 0.01))
        body.bone += chain(ankle, [tip + (0, 0.004, 0.01), between(tip, claw_end, 0.5, (0, 0.012, 0)), claw_end], [0.015, 0.011, 0.003], 0.004)
    body.flesh.append(cone(ankle, heel + (0, -0.105, 0.06), heel + (0, -0.105, -0.17), 0.03, 0.032, 0.03))


def torn_side(body):
    """Um rasgo no flanco esquerdo mostra as costelas e o escuro la dentro."""
    body.carve_flesh.append(ellipsoid("Torso", (-0.17, 2.3, -0.12), (0.12, 0.15, 0.12), 0.02))
    body.carve_flesh.append(ellipsoid("Torso", (0.12, 2.12, -0.12), (0.06, 0.07, 0.07), 0.02))


def build_body():
    body = Sculpture(seed=5)
    body.hide_blend = 0.02
    body.fiber_depth = 0.0055
    add_ribs(body)
    add_trunk(body)
    add_pelvis(body)
    add_neck(body)
    for side_name, side in (("Direito", 1.0), ("Esquerdo", -1.0)):
        add_arm(body, side_name, side)
        add_leg(body, side_name, side)
    torn_side(body)
    return body
