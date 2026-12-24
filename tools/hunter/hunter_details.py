"""O que cresce no Hunter: chifres, raizes enroladas e tufos de pelo com musgo."""

import math

import numpy as np

from hunter_shape import PIVOTS


TRUNK_PATH = 4
TRUNK_REACH = 0.3
LIMB_REACH = 0.1
BALD_BELOW = 0.05


class Strips:
    """Malha solta com posicao, uv, cor e pesos por vertice."""

    def __init__(self):
        self.positions = []
        self.uvs = []
        self.colors = []
        self.weights = []
        self.faces = []

    def add_rows(self, rows, uvs, colors, weights):
        width = len(rows[0])
        first = len(self.positions)
        for row, row_uvs, color, weight in zip(rows, uvs, colors, weights):
            self.positions.extend(row)
            self.uvs.extend(row_uvs)
            self.colors.extend([color] * width)
            self.weights.extend([weight] * width)
        for row in range(len(rows) - 1):
            for column in range(width - 1):
                here = first + row * width + column
                self.faces.append((here, here + 1, here + width + 1, here + width))


def add_tube(strips, points, radii, sides, color, weights, noise):
    points = np.asarray(points)
    rows, uvs = [], []
    direction = np.gradient(points, axis=0)
    direction /= np.linalg.norm(direction, axis=1, keepdims=True)
    aside = np.cross(direction[0], [0.31, 0.2, 0.93])
    travelled = 0.0
    for index, point in enumerate(points):
        if index:
            travelled += np.linalg.norm(point - points[index - 1])
        aside = aside - direction[index] * (aside @ direction[index])
        aside /= np.linalg.norm(aside)
        across = np.cross(direction[index], aside)
        row, row_uvs = [], []
        for step in range(sides + 1):
            angle = math.tau * (step % sides) / sides
            outward = aside * math.cos(angle) + across * math.sin(angle)
            rough = 1.0 + 0.28 * noise.at((point + outward * 0.03)[None] * 34.0)[0]
            row.append(point + outward * radii[index] * rough)
            row_uvs.append((step / sides, travelled))
        rows.append(row)
        uvs.append(row_uvs)
    strips.add_rows(rows, uvs, [color] * len(rows), weights)


def nearest(vertices, place):
    return int(np.argmin(((vertices - place) ** 2).sum(axis=1)))


def add_vines(strips, body, vertices, weights):
    """Raizes que sobem em espiral, encostadas na pele."""
    elbow, wrist = (np.array(PIVOTS[name][1]) for name in ("CotoveloDireito", "PulsoDireito"))
    hip, knee = (np.array(PIVOTS[name][1]) for name in ("PernaEsquerda", "JoelhoEsquerdo"))
    left_knee, ankle = (np.array(PIVOTS[name][1]) for name in ("JoelhoEsquerdo", "TornozeloEsquerdo"))
    paths = [
        (elbow + (0, 0.1, 0), wrist + (0, 0.05, 0), 3.0, 0.3, 0.008),
        (elbow + (0, -0.05, 0), wrist + (0, 0.12, 0), -2.2, 2.0, 0.006),
        (hip + (0, -0.05, 0), knee, 1.8, 1.0, 0.01),
        (left_knee, ankle + (0, 0.1, 0), 2.4, 2.5, 0.007),
        (np.array([0, 1.75, 0.01]), np.array([0, 2.62, 0.02]), 1.35, 0.6, 0.011),
        (np.array([0, 2.66, 0.05]), np.array([0, 3.08, 0.03]), 1.6, 3.0, 0.007),
    ]
    for index, (start, end, turns, phase, radius) in enumerate(paths):
        reach = TRUNK_REACH if index == TRUNK_PATH else LIMB_REACH
        points = []
        for share in np.linspace(0.0, 1.0, 70):
            angle = phase + math.tau * turns * share
            outward = np.array([math.cos(angle), 0.0, math.sin(angle)])
            center = start * (1.0 - share) + end * share
            points.append(on_skin(body, center, outward, reach) + outward * radius * 0.5)
        thickness = radius * (1.0 - 0.75 * np.linspace(0.0, 1.0, 70))
        vine_weights = [weights[nearest(vertices, point)] for point in points]
        add_tube(strips, points, thickness, 6, (0.8, 0.25, 0.0, 0.6), vine_weights, body.noise)


def on_skin(body, center, outward, farthest):
    line = center + np.linspace(0.0, farthest, 120)[:, None] * outward
    inside = np.flatnonzero(body.distance(line.astype(np.float32)) < 0.0)
    return line[inside[-1]] if len(inside) else line[0]


def add_fur(strips, vertices, normals, weights, chance, random):
    chance = np.where(chance > BALD_BELOW, chance, 0.0)
    chosen = random.choice(len(vertices), size=2300, replace=False, p=chance / chance.sum())
    for index in chosen:
        root, normal = vertices[index], normals[index]
        length = random.uniform(0.07, 0.24) * (0.65 + 0.35 * min(chance[index], 1.0))
        width = random.uniform(0.012, 0.026)
        aside = np.cross(normal, [0.0, 1.0, 0.0]) + random.normal(0.0, 0.25, 3)
        aside /= np.linalg.norm(aside)
        shade = random.uniform(0.45, 1.0)
        mossy = float(random.random() < 0.35)
        strand = random.uniform(0.0, 40.0)
        rows, uvs, colors = [], [], []
        point = root - normal * 0.006
        heading = normal * 0.75 + np.array([0.0, -0.6, 0.0]) + random.normal(0.0, 0.18, 3)
        for step in range(6):
            share = step / 5
            half = aside * width * 0.5 * (1.0 - 0.35 * share)
            rows.append([point - half, point + half])
            uvs.append([(strand, share), (strand + 1.0, share)])
            colors.append((shade, mossy, 0.0, 1.0))
            heading = heading * 0.62 + np.array([0.0, -0.5, 0.0]) + random.normal(0.0, 0.05, 3)
            point = point + heading / np.linalg.norm(heading) * length / 5
        strips.add_rows(rows, uvs, colors, [weights[index]] * 6)
