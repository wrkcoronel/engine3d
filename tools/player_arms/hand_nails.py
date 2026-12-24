"""As unhas: placas curvas assentadas no dorso da ponta de cada dedo."""

import numpy as np

from hand_details import NAIL_START, NAIL_WIDTH
from hand_shape import FINGERS, THUMB

COLUMNS = 13
ROWS = 13
END = 1.09


def surface_lift(hand, finger, along, sideways):
    """Desce de fora ate a pele, na direcao do dorso, e devolve a altura achada."""
    lift = np.full(len(along), 0.02, np.float32)
    base = finger.joints[2] + np.outer(along, finger.along[2]) + np.outer(sideways, finger.side)
    for _ in range(40):
        points = base + np.outer(lift, finger.dorsal[2])
        lift = lift - hand.distance(points.astype(np.float32)) * 0.8
    return lift


def build_nail(hand, finger):
    across, down = np.meshgrid(np.linspace(-1.0, 1.0, COLUMNS), np.linspace(0.0, 1.0, ROWS))
    across, down = across.ravel(), down.ravel()
    length = finger.lengths[2]
    start = NAIL_START + 0.10 * across**2
    end = END - 0.13 * across**2
    along = (start + (end - start) * down) * length
    half_width = finger.radii[3] * NAIL_WIDTH
    sideways = across * half_width * (0.94 + 0.06 * np.sin(down * np.pi))
    resting = np.minimum(along, 0.86 * length)
    lift = surface_lift(hand, finger, resting, sideways)
    lift = lift - (along - resting) * 0.22
    sunk = np.maximum(np.abs(across) ** 6, (1.0 - down) ** 8)
    lift = lift + 0.00045 * (1.0 - sunk) - 0.00050 * sunk
    positions = finger.joints[2] + np.outer(along, finger.along[2])
    positions = positions + np.outer(sideways, finger.side) + np.outer(lift, finger.dorsal[2])
    faces = []
    for row in range(ROWS - 1):
        for column in range(COLUMNS - 1):
            corner = row * COLUMNS + column
            faces.append((corner, corner + COLUMNS, corner + COLUMNS + 1, corner + 1))
    faces = np.array(faces)
    outward = np.cross(positions[faces[0, 1]] - positions[faces[0, 0]], positions[faces[0, 3]] - positions[faces[0, 0]])
    if outward @ finger.dorsal[2] < 0.0:
        faces = faces[:, ::-1]
    return positions, faces, np.stack([across * 0.5 + 0.5, down], axis=1)


def build_nails(hand):
    """positions, faces, uvs e o nome do osso de cada vertice."""
    positions, faces, uvs, bones = [], [], [], []
    for finger in FINGERS + [THUMB]:
        start = len(positions) * COLUMNS * ROWS
        places, quads, flat = build_nail(hand, finger)
        positions.append(places)
        faces.append(quads + start)
        uvs.append(flat)
        bones += [finger.name + "3"] * len(places)
    return np.concatenate(positions), np.concatenate(faces), np.concatenate(uvs), bones
