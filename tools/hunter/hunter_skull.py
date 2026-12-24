"""O cranio de cervo do Hunter. As contas usam o eixo da nuca ate o focinho."""

import numpy as np

from distance_field import Sculpture, chain, cone, ellipsoid

HEAD = "Cabeca"
NAPE = np.array([0.0, 3.27, 0.1])
FORWARD = np.array([0.0, -0.62, -0.785])
FORWARD = FORWARD / np.linalg.norm(FORWARD)
UP = np.array([0.0, -FORWARD[2], FORWARD[1]])
TURN = np.stack([np.array([1.0, 0.0, 0.0]), UP, FORWARD])
EYE = (0.205, 0.073, 0.018)


def place(along, aside, above):
    return NAPE + FORWARD * along + UP * above + np.array([aside, 0.0, 0.0])


def lump(along, aside, above, length, width, height, blend=0.02):
    radii = (width, height, length)
    return ellipsoid(HEAD, place(along, aside, above), radii, blend, TURN)


def line(points, radii, blend=0.012):
    return chain(HEAD, [place(*point) for point in points], radii, blend)


def add_cranium(skull):
    skull.bone.append(lump(0.085, 0.0, 0.02, 0.115, 0.08, 0.075, 0.04))
    skull.bone.append(lump(0.2, 0.0, 0.035, 0.09, 0.083, 0.045, 0.04))
    skull.bone += line([(0.22, 0, 0.012), (0.34, 0, 0.004), (0.5, 0, -0.012)], [0.056, 0.042, 0.02], 0.035)
    for side in (-1.0, 1.0):
        nose = [(0.24, 0.022 * side, 0.044), (0.36, 0.016 * side, 0.034), (0.455, 0.009 * side, 0.02)]
        skull.bone += line(nose, [0.018, 0.015, 0.007], 0.012)
        jaw_edge = [(0.25, 0.043 * side, -0.03), (0.36, 0.034 * side, -0.03), (0.44, 0.024 * side, -0.02), (0.52, 0.017 * side, -0.03)]
        skull.bone += line(jaw_edge, [0.02, 0.018, 0.011, 0.012], 0.018)
        brow = [(0.15, 0.078 * side, 0.052), (0.19, 0.094 * side, 0.054), (0.235, 0.084 * side, 0.044)]
        skull.bone += line(brow, [0.012, 0.014, 0.011], 0.012)
        cheek = [(0.255, 0.07 * side, 0.012), (0.24, 0.09 * side, -0.022), (0.17, 0.1 * side, -0.026), (0.08, 0.088 * side, -0.02)]
        skull.bone += line(cheek, [0.012, 0.013, 0.01, 0.012], 0.01)
        skull.bone += line([(0.095, 0.045 * side, 0.045), (0.09, 0.053 * side, 0.064)], [0.034, 0.03], 0.016)
        skull.bone += line([(0.02, 0.06 * side, -0.03), (0.03, 0.055 * side, -0.075)], [0.016, 0.008], 0.014)
        for tooth in range(6):
            along = 0.265 + tooth * 0.021
            aside = (0.041 - tooth * 0.0014) * side
            skull.bone.append(cone(HEAD, place(along, aside, -0.035), place(along, aside, -0.062), 0.0105, 0.0065, 0.003))
        skull.carve_bone.append(lump(EYE[0], 0.098 * side, EYE[2] - 0.004, 0.036, 0.05, 0.034, 0.012))
        skull.carve_bone.append(lump(0.305, 0.054 * side, 0.014, 0.022, 0.014, 0.009, 0.008))
        skull.carve_bone.append(lump(0.1, 0.106 * side, 0.014, 0.05, 0.026, 0.034, 0.012))
    skull.carve_bone.append(lump(0.48, 0.0, 0.012, 0.055, 0.0135, 0.022, 0.01))
    skull.carve_bone.append(lump(0.36, 0.0, -0.052, 0.13, 0.022, 0.026, 0.012))


def add_jaw(skull):
    for side in (-1.0, 1.0):
        branch = [(0.075, 0.074 * side, -0.035), (0.08, 0.07 * side, -0.125), (0.13, 0.06 * side, -0.16), (0.28, 0.034 * side, -0.135), (0.43, 0.013 * side, -0.115), (0.475, 0.012 * side, -0.105)]
        skull.bone += line(branch, [0.011, 0.019, 0.02, 0.015, 0.01, 0.009], 0.012)
        for tooth in range(5):
            along = 0.24 + tooth * 0.021
            aside = (0.041 - tooth * 0.0035) * side
            above = -0.128 + tooth * 0.0042
            skull.bone.append(cone(HEAD, place(along, aside, above), place(along + 0.003, aside, above + 0.03), 0.0095, 0.0055, 0.003))
        for tooth in range(2):
            aside = (0.0055 + tooth * 0.011) * side
            skull.bone.append(cone(HEAD, place(0.47, aside, -0.105), place(0.503, aside * 1.25, -0.078), 0.0058, 0.0036, 0.001))


def add_dried_skin(skull):
    skull.flesh.append(lump(0.03, 0.0, -0.035, 0.05, 0.056, 0.06, 0.04))
    for side in (-1.0, 1.0):
        strip = [(0.05, 0.085 * side, 0.0), (0.09, 0.082 * side, -0.07), (0.15, 0.064 * side, -0.14)]
        skull.flesh += line(strip, [0.012, 0.01, 0.008], 0.014)
        sinew = [(0.12, 0.076 * side, -0.05), (0.21, 0.054 * side, -0.128)]
        skull.flesh += line(sinew, [0.006, 0.005], 0.008)


def build_skull():
    skull = Sculpture(seed=9)
    skull.fiber_depth = 0.002
    skull.lump_depth = 0.003
    add_cranium(skull)
    add_jaw(skull)
    add_dried_skin(skull)
    return skull


def antler_lines():
    """Cada linha: (pontos, raio na base, raio na ponta). O chifre esquerdo esta quebrado."""
    lines = []
    for side in (1.0, -1.0):
        root = place(0.087, 0.055 * side, 0.072)
        beam = [(0, 0, 0), (0.055, 0.1, 0.0), (0.18, 0.21, 0.06), (0.33, 0.33, 0.06), (0.41, 0.48, -0.03), (0.38, 0.64, -0.13)]
        tines = [
            (0.13, (0.03, 0.07, -0.11), (0.05, 0.17, -0.19), 0.016),
            (0.36, (0.02, 0.09, -0.09), (0.0, 0.22, -0.15), 0.015),
            (0.58, (0.11, 0.06, -0.02), (0.18, 0.2, -0.02), 0.014),
            (0.76, (0.07, 0.1, 0.05), (0.09, 0.23, 0.05), 0.012),
            (0.88, (-0.05, 0.09, 0.0), (-0.07, 0.19, 0.03), 0.009),
        ]
        points = smooth_line([root + np.array([x * side, y, z]) for x, y, z in beam], 34)
        kept = len(points)
        if side < 0.0:
            kept = 23
            tines = [tines[0], tines[2]]
            tines[1] = (0.52, (0.1, 0.04, -0.03), (0.13, 0.09, -0.05), 0.014)
        thickness = np.linspace(0.031, 0.009, len(points))[:kept]
        thickness[1:4] *= (1.35, 1.25, 1.08)
        if side > 0.0:
            thickness[-1] = 0.001
        else:
            thickness[-1] *= 0.25
        lines.append((points[:kept], thickness))
        for share, bend, end, radius in tines:
            base = points[int(share * (len(points) - 1))]
            mirror = np.array([side, 1.0, 1.0])
            tine = smooth_line([base, base + np.array(bend) * mirror, base + np.array(end) * mirror], 12)
            lines.append((tine, np.linspace(radius, 0.0008, 12)))
    return lines


def smooth_line(points, count):
    points = np.asarray(points, float)
    padded = np.concatenate([[2 * points[0] - points[1]], points, [2 * points[-1] - points[-2]]])
    result = []
    for place_along in np.linspace(0.0, len(points) - 1.0001, count):
        index = int(place_along)
        share = place_along - index
        before, start, end, after = padded[index : index + 4]
        result.append(
            0.5
            * (
                2 * start
                + (end - before) * share
                + (2 * before - 5 * start + 4 * end - after) * share**2
                + (3 * start - before - 3 * end + after) * share**3
            )
        )
    return np.array(result)
