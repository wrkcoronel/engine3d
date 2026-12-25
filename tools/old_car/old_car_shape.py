import math

from old_car_geometry import smoothstep

FRONT_AXLE_Y = 1.32
REAR_AXLE_Y = -1.32
WHEEL_RADIUS = 0.315
WHEEL_WIDTH = 0.18
TRACK_HALF = 0.715
ARCH_HALF_LENGTH = 0.375
ARCH_HEIGHT = 0.33
NOSE_Y = 2.10
TAIL_Y = -2.38

CREASE_HEIGHT = 0.69
DOOR_BOTTOM = 0.33
SHOULDER_RADIUS = 0.07
SHOULDER_DROP = 0.05
LID_HALF_WIDTH = 0.62

BELT = [
    (-2.42, 0.862),
    (-2.0, 0.905),
    (-1.5, 0.93),
    (-1.1, 0.928),
    (-0.5, 0.9),
    (0.3, 0.897),
    (0.9, 0.902),
    (1.4, 0.89),
    (1.8, 0.862),
    (2.14, 0.815),
]
HALF_WIDTH = [
    (-2.42, 0.785),
    (-2.1, 0.83),
    (-1.7, 0.86),
    (-1.3, 0.872),
    (-0.6, 0.862),
    (0.4, 0.86),
    (1.3, 0.866),
    (1.75, 0.852),
    (2.0, 0.825),
    (2.14, 0.795),
]
BOTTOM = [
    (-2.42, 0.36),
    (-1.75, 0.28),
    (-1.0, 0.235),
    (1.0, 0.235),
    (1.75, 0.27),
    (2.14, 0.31),
]

SILL_X = 0.742
ROOF_X = 0.592
ROOF_EDGE_Z = 1.300
ROOF_CROWN = 0.078
FRONT_PILLAR = (0.78, 0.30)
DOOR_GLASS_FRONT = (0.705, 0.235)
DOOR_GLASS_REAR = (-0.52, -0.505)
QUARTER_GLASS_FRONT = (-0.58, -0.56)
QUARTER_GLASS_REAR = (-1.0, -0.74)
REAR_PILLAR = (-1.32, -0.88)
WINDSHIELD_BASE_BOW = 0.085
WINDSHIELD_TOP_BOW = 0.07
REAR_GLASS_BASE_BOW = 0.06
REAR_GLASS_TOP_BOW = 0.05


def curve_value(knots, position):
    if position <= knots[0][0]:
        return knots[0][1]
    if position >= knots[-1][0]:
        return knots[-1][1]
    for index in range(len(knots) - 1):
        start, end = knots[index], knots[index + 1]
        if start[0] <= position <= end[0]:
            return hermite(knots, index, position)
    return knots[-1][1]


def hermite(knots, index, position):
    start, end = knots[index], knots[index + 1]
    length = end[0] - start[0]
    fraction = (position - start[0]) / length
    start_slope = knot_slope(knots, index)
    end_slope = knot_slope(knots, index + 1)
    square = fraction * fraction
    cube = square * fraction
    value = (2.0 * cube - 3.0 * square + 1.0) * start[1]
    value += (cube - 2.0 * square + fraction) * length * start_slope
    value += (3.0 * square - 2.0 * cube) * end[1]
    value += (cube - square) * length * end_slope
    return value


def knot_slope(knots, index):
    before = knots[max(index - 1, 0)]
    after = knots[min(index + 1, len(knots) - 1)]
    return (after[1] - before[1]) / (after[0] - before[0])


def belt_height(y):
    return curve_value(BELT, y)


def bottom_height(y):
    return curve_value(BOTTOM, y)


def arch_distance(y, z):
    nearest = 99.0
    for axle in (FRONT_AXLE_Y, REAR_AXLE_Y):
        along = abs(y - axle) / ARCH_HALF_LENGTH
        above = max(0.0, z - WHEEL_RADIUS) / ARCH_HEIGHT
        nearest = min(nearest, (along**2.3 + above**2.3) ** (1.0 / 2.3))
    return nearest


def arch_height(y):
    for axle in (FRONT_AXLE_Y, REAR_AXLE_Y):
        along = abs(y - axle) / ARCH_HALF_LENGTH
        if along < 1.0:
            return WHEEL_RADIUS + ARCH_HEIGHT * (1.0 - along**2.3) ** (1.0 / 2.3)
    return None


def side_x(y, z):
    half_width = curve_value(HALF_WIDTH, y)
    belt = belt_height(y)
    if z >= CREASE_HEIGHT:
        fraction = (z - CREASE_HEIGHT) / (belt - CREASE_HEIGHT)
        x = half_width - 0.045 * fraction**1.4
    else:
        fraction = (CREASE_HEIGHT - z) / (CREASE_HEIGHT - 0.235)
        x = half_width - 0.008 * smoothstep(0.0, 0.06, fraction) - 0.07 * fraction**2.6
    flare = (arch_distance(y, z) - 1.0) / 0.13
    x += 0.016 * math.exp(-flare * flare)
    return x


def shoulder_start(y):
    return belt_height(y) - SHOULDER_DROP


def top_edge_x(y):
    return side_x(y, shoulder_start(y)) - SHOULDER_RADIUS


def top_height(x, y):
    edge = top_edge_x(y)
    fraction = min(1.0, abs(x) / edge)
    crown = 0.034 * (1.0 - fraction * fraction)
    dome = 0.012 * (1.0 - smoothstep(0.24, 0.30, abs(x))) * smoothstep(0.9, 1.1, y)
    dome *= 1.0 - smoothstep(1.85, 2.08, y)
    return belt_height(y) + crown + dome


def bow_ends(point):
    x, y, z = point
    front = smoothstep(1.55, 2.1, y)
    rear = smoothstep(1.7, 2.38, -y)
    sideways = (x / 0.8) ** 2
    y -= front * 0.065 * sideways
    y += rear * 0.05 * sideways
    low = max(0.0, 0.5 - z)
    y -= front * 0.9 * low * low
    y += rear * 1.2 * low * low
    return (x, y, z)


def pillar_point(pillar, height_fraction):
    base_y, top_y = pillar
    base_z = belt_height(base_y) - 0.004
    y = base_y + (top_y - base_y) * height_fraction
    x = SILL_X + (ROOF_X - SILL_X) * height_fraction
    x += 0.012 * math.sin(math.pi * height_fraction)
    z = base_z + (roof_edge_height(top_y) - base_z) * height_fraction
    return (x, y, z)


def roof_edge_height(y):
    return ROOF_EDGE_Z + 0.018 * (1.0 - ((y + 0.28) / 0.6) ** 2)


def roof_point(across, y):
    span = min(1.0, abs(across))
    height = (1.0 - span**2.5) ** (1.0 / 1.7)
    front = smoothstep(-0.28, FRONT_PILLAR[1], y)
    rear = smoothstep(-0.28, REAR_PILLAR[1], y)
    bowed_y = y + front * WINDSHIELD_TOP_BOW * (1.0 - across * across)
    bowed_y -= rear * REAR_GLASS_TOP_BOW * (1.0 - across * across)
    droop = 0.012 * front**3 + 0.012 * rear**3
    z = roof_edge_height(y) + (ROOF_CROWN - droop) * height
    return (across * ROOF_X, bowed_y, z)


def windshield_point(across, up):
    top = roof_point(across, FRONT_PILLAR[1])
    base_y = FRONT_PILLAR[0] + WINDSHIELD_BASE_BOW * (1.0 - across * across)
    base_x = across * SILL_X
    return blend_glass((base_x, base_y, top_height(base_x, base_y) - 0.012), top, up, 0.012)


def rear_glass_point(across, up):
    top = roof_point(across, REAR_PILLAR[1])
    base_y = REAR_PILLAR[0] - REAR_GLASS_BASE_BOW * (1.0 - across * across)
    base_x = across * SILL_X
    return blend_glass((base_x, base_y, top_height(base_x, base_y) - 0.012), top, up, -0.012)


def blend_glass(base, top, up, bulge):
    x = base[0] + (top[0] - base[0]) * up
    y = base[1] + (top[1] - base[1]) * up + bulge * math.sin(math.pi * up)
    z = base[2] + (top[2] - 0.008 - base[2]) * up
    return (x, y, z)
