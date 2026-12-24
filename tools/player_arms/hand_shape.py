"""A mao direita em metros: pulso na origem, dedos para -Z, palma para -Y, polegar para -X."""

import os
import sys

import numpy as np

sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "hunter"))

from distance_field import FAR, Sculpture, chain, cone, ellipsoid, soft_minimum, union

FINGER_NAMES = ("Indicador", "Medio", "Anelar", "Minimo")
THUMB_NAME = "Polegar"
UP = np.array([0.0, 1.0, 0.0])


def unit(vector):
    vector = np.asarray(vector, float)
    return vector / np.linalg.norm(vector)


def turned(vector, axis, degrees):
    angle = np.radians(degrees)
    axis = unit(axis)
    vector = np.asarray(vector, float)
    straight = vector * np.cos(angle) + np.cross(axis, vector) * np.sin(angle)
    return straight + axis * (axis @ vector) * (1.0 - np.cos(angle))


class Finger:
    """Juntas de um dedo e, por falange, os eixos: para a ponta, para o dorso e para o lado."""

    def __init__(self, name, base, direction, dorsal, bends, lengths, radii):
        self.name = name
        self.lengths = lengths
        self.radii = radii
        self.joints = [np.asarray(base, float)]
        self.along = []
        self.dorsal = []
        direction = unit(direction)
        side = unit(np.cross(direction, dorsal))
        for bend, length in zip(bends, lengths):
            direction = unit(turned(direction, side, -bend))
            self.along.append(direction)
            self.dorsal.append(np.cross(side, direction))
            self.joints.append(self.joints[-1] + direction * length)
        self.side = side

    def spot(self, bone, share, lift=0.0, sideways=0.0):
        center = self.joints[bone] + self.along[bone] * self.lengths[bone] * share
        return center + self.dorsal[bone] * lift + self.side * sideways

    def turn(self, bone):
        return np.stack([self.side, self.dorsal[bone], self.along[bone]])


def four_fingers():
    rows = (
        ((-0.0300, -0.0010, -0.0920), 5.0, 7.0, (0.041, 0.0245, 0.0205), (0.0099, 0.0091, 0.0081, 0.0069)),
        ((-0.0085, 0.0010, -0.0960), 1.0, 0.0, (0.0445, 0.0285, 0.0210), (0.0100, 0.0093, 0.0082, 0.0070)),
        ((0.0125, 0.0000, -0.0905), -4.0, -6.0, (0.0415, 0.0265, 0.0210), (0.0095, 0.0087, 0.0077, 0.0066)),
        ((0.0318, -0.0035, -0.0810), -10.0, -13.0, (0.0330, 0.0195, 0.0190), (0.0085, 0.0076, 0.0068, 0.0058)),
    )
    fingers = []
    for name, (base, spread, roll, lengths, radii) in zip(FINGER_NAMES, rows):
        direction = turned((0.0, 0.0, -1.0), UP, spread)
        dorsal = turned(UP, direction, -roll)
        fingers.append(Finger(name, base, direction, dorsal, (9.0, 17.0, 9.0), lengths, radii))
    return fingers


def build_thumb():
    base = (-0.0185, -0.0085, -0.0150)
    direction = unit((-0.60, -0.30, -0.74))
    dorsal = unit((-0.70, 0.66, 0.0))
    lengths = (0.0450, 0.0345, 0.0285)
    return Finger(THUMB_NAME, base, direction, dorsal, (0.0, 10.0, 8.0), lengths, (0.0125, 0.0108, 0.0098, 0.0080))


FINGERS = four_fingers()
THUMB = build_thumb()


def finger_shapes(finger):
    name = finger.name
    first, second, third, tip = finger.radii
    shapes = chain(name, finger.joints[:3], [first, second, third], 0.006)
    shapes.append(cone(name, finger.joints[2], finger.spot(2, 0.62), third, tip * 1.04, 0.006))
    knuckle = ellipsoid(name, finger.spot(1, 0.0, 0.0012), (second * 0.99, second * 0.97, second * 1.15), 0.006, finger.turn(0))
    shapes.append(knuckle)
    shapes.append(ellipsoid(name, finger.spot(2, 0.0, 0.0004), (third * 0.99, third * 0.95, third * 1.1), 0.006, finger.turn(1)))
    shapes.append(ellipsoid(name, finger.spot(0, 0.55, -0.0028), (first * 0.97, first * 0.84, finger.lengths[0] * 0.40), 0.006, finger.turn(0)))
    shapes.append(ellipsoid(name, finger.spot(1, 0.5, -0.0022), (second * 0.97, second * 0.84, finger.lengths[1] * 0.44), 0.006, finger.turn(1)))
    pulp = (tip * 1.17, tip * 1.02, finger.lengths[2] * 0.56)
    shapes.append(ellipsoid(name, finger.spot(2, 0.60, -0.0010), pulp, 0.004, finger.turn(2)))
    return shapes


def thumb_shapes():
    first, second, third, tip = THUMB.radii
    name = THUMB.name
    shapes = [cone(name, THUMB.spot(0, 0.25), THUMB.joints[1], first, second * 1.02, 0.006)]
    shapes.append(cone(name, THUMB.joints[1], THUMB.joints[2], second, third * 0.98, 0.005))
    shapes.append(cone(name, THUMB.joints[2], THUMB.spot(2, 0.55), third, tip, 0.005))
    shapes.append(ellipsoid(name, THUMB.spot(1, 0.0, 0.0016), (0.0112, 0.0108, 0.0125), 0.005, THUMB.turn(0)))
    shapes.append(ellipsoid(name, THUMB.spot(2, 0.0, 0.0008), (0.0106, 0.0094, 0.0100), 0.004, THUMB.turn(1)))
    shapes.append(ellipsoid(name, THUMB.spot(1, 0.52, -0.0028), (0.0102, 0.0088, 0.0135), 0.006, THUMB.turn(1)))
    shapes.append(ellipsoid(name, THUMB.spot(2, 0.56, -0.0010), (0.0102, 0.0084, 0.0155), 0.004, THUMB.turn(2)))
    return shapes


def palm_shapes():
    name = "Mao"
    shapes = []
    wrist_spots = ((-0.0125, 0.0, -0.012), (-0.004, 0.0015, -0.012), (0.004, 0.001, -0.012), (0.012, -0.001, -0.010))
    for finger, start in zip(FINGERS, wrist_spots):
        knuckle = finger.joints[0]
        shapes.append(cone(name, start, knuckle + np.array([0.0, -0.003, 0.004]), 0.0150, 0.0098, 0.014))
        shapes.append(ellipsoid(name, knuckle + np.array([0.0, -0.0095, -0.004]), (0.0108, 0.0074, 0.0140), 0.008))
    for first, second in zip(FINGERS[:-1], FINGERS[1:]):
        near = (first.spot(0, 0.26, -0.0035) + second.spot(0, 0.26, -0.0035)) * 0.5
        far = (first.joints[0] + second.joints[0]) * 0.5 + np.array([0.0, -0.003, 0.0])
        shapes.append(cone(name, far, near, 0.0090, 0.0058, 0.008))
    middle = (THUMB.joints[0] + THUMB.joints[1]) * 0.5
    thenar = ellipsoid(name, middle + np.array([0.0075, -0.0060, 0.0025]), (0.0165, 0.0150, 0.0310), 0.012, THUMB.turn(0))
    shapes.append(thenar)
    shapes.append(ellipsoid(name, (0.0235, -0.0100, -0.0400), (0.0135, 0.0135, 0.0370), 0.012))
    web_start = THUMB.spot(1, 0.05, -0.0015)
    index_side = FINGERS[0].joints[0] + np.array([0.002, -0.005, 0.014])
    shapes.append(cone(name, web_start, index_side, 0.0062, 0.0080, 0.014))
    shapes.append(cone(name, THUMB.spot(0, 0.62), index_side + np.array([0.0, 0.0, 0.012]), 0.0085, 0.0095, 0.012))
    return shapes


def wrist_shapes():
    name = "Mao"
    shapes = []
    for side, thick in ((-1.0, 0.0195), (1.0, 0.0185)):
        points = [(0.0105 * side, -0.001, -0.014), (0.0100 * side, 0.0, 0.020), (0.0150 * side, 0.0, 0.095)]
        shapes += chain(name, points, [0.0165, thick, 0.0225], 0.012)
    shapes.append(ellipsoid(name, (0.0190, 0.0090, 0.0200), (0.0088, 0.0082, 0.0105), 0.010))
    for offset in (-0.0055, 0.0035):
        points = [(offset, -0.0165, -0.004), (offset, -0.0185, 0.022), (offset, -0.0195, 0.060)]
        shapes += chain(name, points, [0.0022, 0.0026, 0.0026], 0.006)
    return shapes


def ridge_shapes():
    """Nos dos dedos e os tendoes que descem deles ate o pulso."""
    name = "Mao"
    shapes = []
    for index, finger in enumerate(FINGERS):
        knuckle = finger.joints[0]
        top = knuckle + finger.dorsal[0] * 0.0046
        shapes.append(ellipsoid(name, top, (0.0076, 0.0060, 0.0090), 0.007, finger.turn(0)))
        crown = knuckle + finger.dorsal[0] * 0.0085 + np.array([0.0, 0.0, 0.010])
        half = np.array([-0.0135 + index * 0.0088, 0.0142 - index * 0.0007, -0.0480])
        end = np.array([-0.0070 + index * 0.0046, 0.0125, -0.0100])
        shapes += chain(name, [crown, half, end], [0.0021, 0.0019, 0.0012], 0.0080)
    cord = [THUMB.spot(1, 0.1, 0.0098), THUMB.spot(0, 0.5, 0.0118), (-0.0245, 0.0060, -0.0080)]
    shapes += chain(name, cord, [0.0018, 0.0022, 0.0018], 0.006)
    return shapes


class Hand(Sculpture):
    """Cada dedo se funde com a palma, mas nunca com o dedo vizinho."""

    def __init__(self):
        super().__init__(seed=11)
        self.flesh = palm_shapes() + wrist_shapes() + ridge_shapes() + thumb_shapes()
        for finger in FINGERS:
            self.flesh += finger_shapes(finger)

    def layers(self, points, chosen=None):
        shapes = chosen[0] if chosen else self.flesh
        palm = union([shape for shape in shapes if shape.part == "Mao"], points)
        fingers = np.full(len(points), FAR, np.float32)
        for finger in FINGERS:
            own = [shape for shape in shapes if shape.part == finger.name]
            if own:
                fingers = np.minimum(fingers, union(own, points))
        whole = soft_minimum(palm, fingers, 0.007)
        thumb = [shape for shape in shapes if shape.part == THUMB_NAME]
        if thumb:
            whole = soft_minimum(whole, union(thumb, points), 0.009)
        return whole, np.full(len(points), FAR, np.float32)

    def distance(self, points, chosen=None):
        return self.layers(points, chosen)[0]


LOW = (-0.105, -0.075, -0.205)
HIGH = (0.065, 0.040, 0.064)
