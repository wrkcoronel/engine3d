"""O que a malha nao mostra: vincos, linhas da palma, veias, poros, cor da pele e terra."""

import numpy as np

from distance_field import LatticeNoise
from hand_shape import FINGERS, THUMB

NOISE = LatticeNoise(31)
TILTED = np.array([[0.7071, -0.5, 0.5], [0.7071, 0.5, -0.5], [0.0, 0.7071, 0.7071]])
NAIL_START = 0.40
NAIL_WIDTH = 0.93
HEART = [(0.041, -0.064), (0.022, -0.070), (0.002, -0.077), (-0.012, -0.087), (-0.019, -0.096)]
HEAD = [(-0.038, -0.077), (-0.020, -0.067), (0.002, -0.057), (0.027, -0.044)]
LIFE = [(-0.038, -0.079), (-0.019, -0.068), (-0.006, -0.048), (-0.003, -0.028), (-0.008, -0.008)]
FATE = [(0.002, -0.020), (0.000, -0.045), (-0.004, -0.076)]
VEINS = [
    [(-0.020, 0.030), (-0.014, 0.000), (-0.016, -0.030), (-0.021, -0.060), (-0.020, -0.088)],
    [(-0.016, -0.030), (-0.002, -0.052), (0.002, -0.084)],
    [(0.018, 0.030), (0.016, -0.004), (0.020, -0.034), (0.013, -0.058), (0.022, -0.082)],
    [(0.020, -0.034), (0.002, -0.040), (-0.002, -0.052)],
]


def smoothstep(start, end, values):
    share = np.clip((values - start) / (end - start), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def noise(points, scale, shift=0.0):
    """Duas camadas giradas entre si: sem o giro o ruido desenha quadradinhos na palma."""
    first = NOISE.at((points @ TILTED * scale + shift).astype(np.float32))
    second = NOISE.at((points @ TILTED.T * scale * 1.7 + shift + 20.0).astype(np.float32))
    return first * 0.72 + second * 0.42


def groove(distance, width):
    return np.exp(-((distance / width) ** 2))


def line_distance(points, line):
    """Distancia no plano da palma, com um tremor de mao desenhada."""
    flat = np.stack([points[:, 0], points[:, 2]], axis=1)
    flat = flat + np.stack([noise(points, 120.0), noise(points, 120.0, 9.0)], axis=1) * 0.0011
    nearest = np.full(len(points), 1.0, np.float32)
    for start, end in zip(line[:-1], line[1:]):
        start, end = np.array(start), np.array(end)
        axis = end - start
        share = np.clip((flat - start) @ axis / (axis @ axis), 0.0, 1.0)
        nearest = np.minimum(nearest, np.linalg.norm(flat - start - share[:, None] * axis, axis=1))
    return nearest


def finger_distances(points):
    columns = []
    for finger in FINGERS + [THUMB]:
        first = 0 if finger is not THUMB else 1
        nearest = np.full(len(points), 1.0, np.float32)
        for bone in range(first, 3):
            start, end = finger.joints[bone], finger.joints[bone + 1]
            axis = end - start
            share = np.clip((points - start) @ axis / (axis @ axis), 0.0, 1.0)
            distance = np.linalg.norm(points - start - share[:, None] * axis, axis=1)
            nearest = np.minimum(nearest, distance - finger.radii[bone])
        columns.append(nearest)
    return np.stack(columns, axis=1)


def around_joint(finger, joint, points):
    along = finger.along[joint - 1] + finger.along[joint]
    dorsal = finger.dorsal[joint - 1] + finger.dorsal[joint]
    along = along / np.linalg.norm(along)
    dorsal = dorsal / np.linalg.norm(dorsal)
    local = points - finger.joints[joint]
    return local @ along, local @ finger.side, dorsal


class Skin:
    """depth: vincos em metros; crease, vein, red e dirt: de 0 a 1."""

    def __init__(self, points, normals):
        self.points = points
        self.normals = normals
        self.depth = np.zeros(len(points), np.float32)
        self.crease = np.zeros(len(points), np.float32)
        self.red = np.zeros(len(points), np.float32)
        self.vein = np.zeros(len(points), np.float32)
        self.nail_rim = np.zeros(len(points), np.float32)
        self.tip = np.zeros(len(points), np.float32)
        distances = finger_distances(points)
        self.owner = distances.argmin(axis=1)
        self.on_finger = 1.0 - smoothstep(0.0010, 0.0050, distances.min(axis=1))
        self.palmar = smoothstep(0.05, 0.55, -normals[:, 1])
        for index, finger in enumerate(FINGERS + [THUMB]):
            self.mark_finger(index, finger)
        self.mark_palm()
        self.mark_veins()
        self.mark_pores()

    def cut(self, amount, depth):
        self.depth -= amount * depth
        self.crease = np.maximum(self.crease, np.clip(amount * depth / 0.0004, 0.0, 1.0))

    def mark_finger(self, index, finger):
        rows = np.flatnonzero((self.owner == index) & (self.on_finger > 0.0))
        points, normals = self.points[rows], self.normals[rows]
        cuts = np.zeros(len(rows), np.float32)
        red = np.zeros(len(rows), np.float32)
        wobble = noise(points, 330.0) * 0.00055 + noise(points, 140.0) * 0.0005
        for joint, size in ((1, 1.0), (2, 0.62)):
            along, sideways, dorsal = around_joint(finger, joint, points)
            facing = normals @ dorsal
            back = smoothstep(0.45, 0.92, facing)
            front = smoothstep(0.0, 0.5, -facing)
            broken = 0.55 + 0.75 * noise(points, 210.0, 2.0 + index)
            for offset in (-4.2, -2.3, -0.6, 1.0, 3.1):
                offset = offset * 0.001 * size
                bowed = along - offset + np.sign(offset) * sideways**2 * 22.0 + wobble
                strength = np.exp(-((offset / (0.0036 * size)) ** 2))
                cuts += groove(bowed, 0.00050) * back * strength * np.clip(broken, 0.15, 1.0) * 0.00026 * size
            for offset, depth in ((-0.0009, 0.00034), (0.0011, 0.00020)):
                bowed = along - offset * size + wobble * 0.6
                cuts += groove(bowed, 0.00055) * front * depth * (0.6 + 0.4 * size)
            red += back * groove(along, 0.0070 * size) * 0.42
        if finger is not THUMB:
            along = (points - finger.joints[0]) @ finger.along[0]
            front = smoothstep(0.0, 0.5, -(normals @ finger.dorsal[0]))
            for offset, depth in ((0.0190, 0.00034), (0.0212, 0.00016)):
                cuts += groove(along - offset + wobble, 0.00060) * front * depth
        end = (points - finger.joints[2]) @ finger.along[2] / finger.lengths[2]
        tip = smoothstep(0.35, 1.05, end)
        share = self.on_finger[rows]
        self.cut_rows(rows, cuts * share)
        self.red[rows] += (red + tip * 0.6) * share
        self.tip[rows] = tip * share
        self.mark_nail_rim(rows, finger, points, normals)

    def cut_rows(self, rows, amount):
        self.depth[rows] -= amount
        self.crease[rows] = np.maximum(self.crease[rows], np.clip(amount / 0.0004, 0.0, 1.0))

    def mark_nail_rim(self, rows, finger, points, normals):
        local = points - finger.joints[2]
        along = local @ finger.along[2] / finger.lengths[2]
        across = local @ finger.side / (finger.radii[3] * NAIL_WIDTH)
        facing = smoothstep(0.15, 0.6, normals @ finger.dorsal[2]) * (1.0 - smoothstep(0.95, 1.12, np.abs(across)))
        start = NAIL_START + 0.10 * across**2
        inside = np.maximum(np.maximum(start - along, along - 1.05) * finger.lengths[2], (np.abs(across) - 1.0) * finger.radii[3])
        self.nail_rim[rows] = groove(inside, 0.0006) * facing
        swelling = groove(inside - 0.0012, 0.0010) * facing
        self.depth[rows] += swelling * 0.00030

    def mark_palm(self):
        flat = self.palmar * (1.0 - self.on_finger)
        for line, depth in ((HEART, 0.00034), (HEAD, 0.00031), (LIFE, 0.00038), (FATE, 0.00012)):
            broken = np.clip(0.75 + 0.6 * noise(self.points, 70.0, 4.0), 0.3, 1.0)
            self.cut(groove(line_distance(self.points, line), 0.00095) * flat * broken, depth)
        height = self.points[:, 2] + noise(self.points, 90.0) * 0.0012 + self.points[:, 0] ** 2 * 3.0
        for offset, depth in ((0.0030, 0.00026), (0.0085, 0.00015)):
            self.cut(groove(height - offset, 0.00065) * self.palmar, depth)
        fine = 1.0 - np.abs(noise(self.points, 260.0)) * 5.0
        self.depth -= np.clip(fine, 0.0, 1.0) * self.palmar * 0.00005
        pads = noise(self.points, 60.0) * 0.5 + 0.5
        self.red += flat * smoothstep(0.35, 0.8, pads) * 0.6

    def mark_veins(self):
        back = smoothstep(0.25, 0.75, self.normals[:, 1]) * (1.0 - self.on_finger)
        for line in VEINS:
            near = groove(line_distance(self.points, line), 0.0026) * back
            self.vein = np.maximum(self.vein, near)
        self.depth += self.vein * 0.00048

    def mark_pores(self):
        points = self.points
        rough = 1.0 - np.abs(noise(points, 620.0)) * 3.2
        fine = 1.0 - np.abs(noise(points, 1250.0, 5.0)) * 3.0
        back = 1.0 - self.palmar * 0.55
        self.depth -= np.clip(rough, 0.0, 1.0) * 0.000060 * back
        self.depth -= np.clip(fine, 0.0, 1.0) * 0.000035
        self.depth += noise(points, 170.0) * 0.00011

    def dirt(self):
        points = self.points
        broad = noise(points, 34.0, 3.0) * 0.55 + noise(points, 95.0) * 0.3 + noise(points, 330.0) * 0.25
        patches = smoothstep(0.02, 0.62, broad + self.palmar * 0.16 + self.tip * 0.22 - 0.05)
        grains = smoothstep(0.40, 0.75, noise(points, 700.0, 7.0)) * smoothstep(0.05, 0.5, broad)
        packed = np.clip(self.crease * 0.34 + self.nail_rim * 0.22, 0.0, 1.0)
        return np.clip(patches * 0.62 + grains * 0.30 + packed, 0.0, 0.92)

    def color(self):
        points = self.points
        back_tone = np.array([0.655, 0.462, 0.352])
        palm_tone = np.array([0.735, 0.540, 0.440])
        base = back_tone + (palm_tone - back_tone) * self.palmar[:, None]
        mottled = noise(points, 48.0) * 0.045 + noise(points, 150.0) * 0.030 + noise(points, 620.0) * 0.022
        base = base * (1.0 + mottled[:, None])
        red = np.clip(self.red, 0.0, 1.0)[:, None]
        base = base * (1.0 + red * (np.array([1.06, 0.80, 0.78]) - 1.0))
        base = base * (1.0 + self.vein[:, None] * (np.array([0.93, 0.965, 0.985]) - 1.0))
        spots = smoothstep(0.55, 0.72, noise(points, 260.0, 4.0)) * (1.0 - self.palmar)
        base = base * (1.0 - spots[:, None] * np.array([0.05, 0.08, 0.10]))
        base = base * (1.0 - self.crease[:, None] * np.array([0.20, 0.32, 0.36]))
        soil = np.array([0.215, 0.150, 0.100])
        return base + (soil - base) * self.dirt()[:, None]
