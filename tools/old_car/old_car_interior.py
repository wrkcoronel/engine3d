import math

import old_car_geometry as geo
import old_car_shape as shape
from old_car_body import roof_faces

STEERING_CENTER = (-0.36, 0.15, 0.815)
STEERING_TILT = math.radians(24.0)
STEERING_RADIUS = 0.19
CARD_INSET = 0.05
DASH_HALF_WIDTH = 0.76
DASH_TOP_HALF_WIDTH = 0.712
REAR_ARCH_FRONT_Y = -0.92
REAR_ARCH_TOP_Z = 0.7
DIALS = [(-0.43, 0.062), (-0.29, 0.062), (-0.195, 0.027), (-0.525, 0.027)]
CLUSTER_CENTER = (-0.36, 0.288, 0.868)
CLUSTER_DEPTH = 0.24
FRONT_SEAT_X = 0.36
GEAR_LEVER_PIVOT = (0.0, 0.2, 0.4)
HANDBRAKE_PIVOT = (0.0, -0.24, 0.5)
PEDAL_PIVOT_Y = 0.6
PEDAL_PIVOT_Z = 0.64
PEDALS = {
    "PedalEmbreagem": (-0.5, 0.055, 0.06),
    "PedalFreio": (-0.39, 0.055, 0.06),
    "PedalAcelerador": (-0.27, 0.045, 0.1),
}
FACE_TOP = (0.338, 0.838)
FACE_BOTTOM = (0.356, 0.705)


def build_cabin(materials):
    pieces = build_seats(materials)
    pieces += build_cards(materials)
    pieces += build_floor(materials)
    pieces += build_headliner(materials)
    return pieces


def build_seats(materials):
    vinyl = materials["vinyl"]
    pieces = []
    for x in (-FRONT_SEAT_X, FRONT_SEAT_X):
        base = (x, -0.32, 0.32)
        cushion = (x, -0.31, 0.44)
        back = (x, -0.66, 0.72)
        pieces += [
            geo.cushion("Assento", (0.56, 0.56, 0.2), cushion, vinyl, 6, 0.018, 0.1, (42, 10)),
            geo.cushion("Encosto", (0.56, 0.56, 0.17), back, vinyl, 6, 0.018, 1.36, (42, 10)),
            geo.box("BaseBanco", (0.48, 0.46, 0.14), base, materials["dark"], 0.01),
        ]
    rear_cushion, rear_back = (0.0, -1.02, 0.46), (0.0, -1.23, 0.72)
    pieces += [
        geo.cushion("AssentoTras", (1.2, 0.46, 0.18), rear_cushion, vinyl, 11, 0.014, 0.12, (44, 8)),
        geo.cushion("EncostoTras", (1.2, 0.52, 0.14), rear_back, vinyl, 11, 0.014, 1.28, (44, 8)),
    ]
    return pieces


def card_x(y, z):
    return shape.side_x(y, max(z, 0.4)) - CARD_INSET


def build_cards(materials):
    pieces = []
    for side in (-1.0, 1.0):
        lines = []
        for z in geo.linspace(0.26, 0.875, 12):
            line = [(side * card_x(y, z), y, z) for y in geo.linspace(-1.3, 0.78, 27)]
            lines.append(line)
        faces = [face for face in geo.grid_faces(lines) if not crosses_arch(face)]
        center = (side * 5.0, 0.0, 0.6)
        pieces.append(geo.panel("Forro", faces, materials["card"], center))
        flip_if_outward(pieces[-1], side)
        sill = []
        for y in geo.linspace(-1.3, 0.76, 27):
            belt = shape.belt_height(y)
            sill.append(
                [
                    (side * 0.775, y, belt - 0.062),
                    (side * 0.716, y, belt - 0.044),
                    (side * 0.700, y, belt - 0.022),
                    (side * 0.697, y, belt + 0.004),
                    (side * 0.702, y, belt + 0.018),
                    (side * 0.714, y, belt + 0.024),
                    (side * 0.737, y, belt + 0.024),
                ]
            )
        pieces.append(geo.panel("Peitoril", geo.grid_faces(sill), materials["dash"], (0.0, -0.2, 0.0)))
        pieces += build_card_details(side, materials)
    return pieces


def crosses_arch(face):
    middle_y = sum(point[1] for point in face) / 4.0
    middle_z = sum(point[2] for point in face) / 4.0
    return middle_y < REAR_ARCH_FRONT_Y and middle_z < REAR_ARCH_TOP_Z


def flip_if_outward(obj, side):
    total = sum(polygon.normal.x * polygon.area for polygon in obj.data.polygons)
    if total * side > 0.0:
        obj.data.flip_normals()


def build_card_details(side, materials):
    chrome = materials["chrome"]
    x = side * card_x(0.0, 0.66)
    pieces = [
        geo.box("ApoioBraco", (0.07, 0.36, 0.055), (x - side * 0.035, -0.2, 0.66), materials["dash"], 0.02, 3),
        geo.box("BolsaPorta", (0.03, 0.5, 0.16), (x - side * 0.01, 0.1, 0.4), materials["card"], 0.012, 3),
        geo.box("PuxadorPorta", (0.014, 0.09, 0.016), (x - side * 0.03, 0.2, 0.73), chrome, 0.005, 3),
    ]
    for z in (0.56, 0.79):
        path = [(side * (card_x(y, z) - 0.002), y, z) for y in geo.linspace(-0.54, 0.6, 9)]
        pieces.append(geo.sweep("FrisoForro", path, geo.circle_profile(0.005, 6), chrome))
    base = (side * card_x(0.33, 0.6), 0.33, 0.6)
    boss = [(0.024, 0.0), (0.022, 0.018), (0.0, 0.022)]
    pieces.append(geo.lathe("BaseManivela", boss, base, (-side, 0, 0), chrome, 18))
    arm = [(base[0] - side * 0.022, 0.33, 0.6), (base[0] - side * 0.03, 0.25, 0.64)]
    pieces.append(geo.sweep("Manivela", arm, geo.circle_profile(0.006), chrome))
    knob = [(0.011, 0.0), (0.013, 0.02), (0.009, 0.034), (0.0, 0.036)]
    pieces.append(geo.lathe("BolaManivela", knob, arm[1], (-side, 0, 0), materials["dark"], 14))
    return pieces


def build_floor(materials):
    carpet = materials["carpet"]
    rows = []
    for y in geo.linspace(-1.3, 0.88, 23):
        row = []
        half = 0.5 if y < REAR_ARCH_FRONT_Y else 0.8
        for x in geo.linspace(-half, half, 33):
            tunnel = 0.13 * math.exp(-((x / 0.13) ** 4))
            toe = 0.42 * max(0.0, (y - 0.56) / 0.32) ** 1.4
            row.append((x, y, 0.268 + max(tunnel, toe)))
        rows.append(row)
    pieces = [geo.panel("Tapete", geo.grid_faces(rows), carpet, (0.0, 0.0, -5.0))]
    shelf = []
    for y in geo.linspace(-1.5, -1.26, 5):
        row = [(x, y, 0.905 + 0.004 * math.cos(x * 9.0)) for x in geo.linspace(-0.78, 0.78, 17)]
        shelf.append(row)
    pieces.append(geo.panel("Tampao", geo.grid_faces(shelf), materials["card"], (0.0, -1.4, 0.0)))
    pieces.append(geo.box("DivisoriaTras", (1.5, 0.02, 0.62), (0.0, -1.34, 0.59), materials["dark"], 0.0))
    boot = [(0.07, 0.0), (0.055, 0.03), (0.03, 0.06), (0.012, 0.075)]
    pieces.append(geo.lathe("Coifa", boot, GEAR_LEVER_PIVOT, (0, 0, 1), materials["rubber"], 20))
    console = (0.0, -0.2, 0.42)
    pieces.append(geo.box("Console", (0.11, 0.42, 0.12), console, materials["card"], 0.02, 3))
    slot = (0.0, -0.17, 0.48)
    pieces.append(geo.box("FendaFreioDeMao", (0.034, 0.22, 0.008), slot, materials["dark"], 0.003))
    return pieces


def build_headliner(materials):
    fabric = materials["fabric"]
    pieces = [geo.panel("ForroTeto", roof_faces(0.036), fabric, (0.0, -0.3, 5.0))]
    for side in (-1.0, 1.0):
        pieces.append(build_pillar_trim(side, materials["visor"]))
    for x in (-0.33, 0.33):
        place = (x, 0.17, 1.316)
        tilt = (-0.06, 0.24 * x, 0)
        pieces.append(geo.box("ParaSol", (0.34, 0.14, 0.015), place, materials["visor"], 0.007, 3, tilt))
    stem = [(0.0, 0.315, 1.335), (0.0, 0.29, 1.3), (0.0, 0.275, 1.275)]
    pieces.append(geo.sweep("HasteEspelho", stem, geo.circle_profile(0.006), materials["chrome"]))
    turn = (-0.12, 0.0, -0.32)
    pieces.append(geo.box("Espelho", (0.23, 0.022, 0.058), (0.0, 0.262, 1.262), materials["dark"], 0.01, 3, turn))
    pieces.append(geo.box("VidroEspelho", (0.215, 0.003, 0.046), (-0.004, 0.2495, 1.2615), materials["mirror"], 0.001, 1, turn))
    return pieces


def build_gear_lever(materials):
    stick = [(0.0, 0.0, 0.02), (0.0, -0.004, 0.14), (0.0, -0.018, 0.26), (0.0, -0.03, 0.345)]
    ball = [(0.0, 0.03), (0.014, 0.026), (0.024, 0.012), (0.025, 0.0), (0.017, -0.018), (0.008, -0.024)]
    return [
        geo.sweep("Haste", stick, geo.circle_profile(0.007), materials["chrome"]),
        geo.lathe("Bola", ball, (0.0, -0.032, 0.36), (0, -0.12, 1), materials["ivory"], 22),
        geo.lathe("Colar", [(0.012, 0.0), (0.012, 0.012), (0.007, 0.014)], (0, 0, 0.06), (0, 0, 1), materials["chrome"], 16),
    ]


def build_handbrake(materials):
    arm = [(0.0, 0.0, 0.0), (0.0, 0.12, 0.016), (0.0, 0.2, 0.026)]
    grip = [(0.012, 0.0), (0.016, 0.008), (0.0165, 0.06), (0.0155, 0.115), (0.011, 0.125)]
    button = [(0.007, 0.0), (0.007, 0.014), (0.0, 0.016)]
    direction = (0.0, 1.0, 0.13)
    flat = [(-0.007, -0.012), (0.007, -0.012), (0.007, 0.012), (-0.007, 0.012)]
    return [
        geo.sweep("Haste", arm, flat, materials["chrome"]),
        geo.lathe("Punho", grip, (0.0, 0.18, 0.023), direction, materials["grip"], 20),
        geo.lathe("Botao", button, (0.0, 0.304, 0.039), direction, materials["chrome"], 14),
    ]


def build_pedal(width, height, materials):
    arm = [(0.0, 0.0, 0.0), (0.0, -0.02, -0.1), (0.0, -0.055, -0.18)]
    turn = (0.45, 0, 0)
    return [
        geo.sweep("Haste", arm, geo.circle_profile(0.008), materials["dark"]),
        geo.box("Sapata", (width, 0.014, height), (0.0, -0.062, -0.195), materials["pad"], 0.004, 2, turn),
        geo.box("Friso", (width + 0.018, 0.008, height + 0.018), (0.0, -0.056, -0.197), materials["chrome"], 0.002, 1, turn),
    ]


def build_pillar_trim(side, material):
    middle = tuple((shape.FRONT_PILLAR[i] + shape.DOOR_GLASS_FRONT[i]) / 2.0 for i in (0, 1))
    path = []
    for level in geo.linspace(0.0, 1.0, 12):
        x, y, z = shape.pillar_point(middle, level)
        path.append((side * (x - 0.026), y - 0.008, z - 0.006))
    profile = [
        (-0.036, -0.012), (-0.036, 0.008), (-0.028, 0.016), (0.028, 0.016), (0.036, 0.008),
        (0.036, -0.012),
    ]
    up = (-side, -0.35, 0.0)
    return geo.sweep("ForroColuna", path, profile, material, False, up)


def dash_profile():
    return [
        (0.96, 0.875), (0.74, 0.885), (0.6, 0.896), (0.46, 0.904), (0.37, 0.904), (0.325, 0.897),
        (0.303, 0.884), (0.296, 0.868), (0.302, 0.852), (0.318, 0.842), FACE_TOP, FACE_BOTTOM,
        (0.34, 0.694), (0.328, 0.678), (0.332, 0.655), (0.36, 0.635), (0.46, 0.61), (0.62, 0.6),
    ]


def build_dash(materials):
    dash = materials["dash"]
    pieces = []
    profile = dash_profile()
    padded = [profile[:11], profile[11:]]
    across = geo.linspace(-DASH_HALF_WIDTH, DASH_HALF_WIDTH, 25)
    for points in padded:
        rows = []
        for y, z in points:
            width = DASH_TOP_HALF_WIDTH / DASH_HALF_WIDTH if z > 0.85 else 1.0
            rows.append([(x * width, y, z + hood_rise(x, y, z)) for x in across])
        pieces.append(geo.panel("Painel", geo.grid_faces(rows), dash, (0.0, 0.6, 0.75)))
    face_rows = []
    for level in geo.linspace(0.0, 1.0, 4):
        y, z = face_place(level)
        face_rows.append([(x, y, z + hood_rise(x, y, z)) for x in across])
    pieces.append(geo.panel("FacePainel", geo.grid_faces(face_rows), materials["wood"], (0.0, 0.6, 0.75)))
    pieces += build_dash_details(materials)
    return pieces


def hood_rise(x, y, z):
    near = math.exp(-(((x + 0.36) / 0.235) ** 6))
    height = geo.smoothstep(0.80, 0.87, z)
    depth = 1.0 - geo.smoothstep(0.4, 0.66, y)
    return 0.02 * near * height * depth


def face_place(level):
    y = FACE_BOTTOM[0] + (FACE_TOP[0] - FACE_BOTTOM[0]) * level
    z = FACE_BOTTOM[1] + (FACE_TOP[1] - FACE_BOTTOM[1]) * level
    return y, z


def on_face(x, level, forward=0.0):
    y, z = face_place(level)
    return (x, y - forward, z - forward * 0.13)


def on_cluster(x, forward):
    return (x, CLUSTER_CENTER[1] - forward, CLUSTER_CENTER[2] - forward * 0.13)


def build_cluster(materials):
    x, front_y, z = CLUSTER_CENTER
    turn = (0.13, 0, 0)
    shell = (x, front_y + CLUSTER_DEPTH / 2.0 + 0.004, z - 0.014)
    brow = (x, front_y + 0.045, z + 0.083)
    return [
        geo.box("CaixaRelogios", (0.43, CLUSTER_DEPTH, 0.15), shell, materials["dash"], 0.028, 5, turn),
        geo.box("FundoRelogios", (0.395, 0.008, 0.128), (x, front_y + 0.002, z), materials["dark"], 0.003, 2, turn),
        geo.box("AbaRelogios", (0.434, 0.16, 0.018), brow, materials["dash"], 0.008, 4, (0.05, 0, 0)),
    ]


def build_dash_details(materials):
    chrome, dark = materials["chrome"], materials["dark"]
    out = (0.0, -1.0, -0.13)
    pieces = build_cluster(materials)
    for x, radius in DIALS:
        ring = [(radius + 0.006, 0.0), (radius + 0.006, 0.012), (radius + 0.001, 0.016), (radius - 0.002, 0.008)]
        pieces.append(geo.lathe("AroRelogio", ring, on_cluster(x, 0.0), out, chrome, 36))
    for level in (0.02, 0.98):
        path = [on_face(x, level, 0.003) for x in geo.linspace(-0.725, 0.725, 9)]
        pieces.append(geo.sweep("FrisoPainel", path, geo.circle_profile(0.004, 6), chrome))
    pieces.append(geo.box("Radio", (0.2, 0.02, 0.062), on_face(0.075, 0.64, 0.004), dark, 0.005, 2, (-0.13, 0, 0)))
    pieces.append(geo.box("FaixaRadio", (0.12, 0.004, 0.022), on_face(0.075, 0.7, 0.015), materials["dial"], 0.001, 1, (-0.13, 0, 0)))
    knob = [(0.013, 0.0), (0.012, 0.016), (0.009, 0.019), (0.0, 0.02)]
    for x in (-0.007, 0.157):
        pieces.append(geo.lathe("BotaoRadio", knob, on_face(x, 0.62, 0.012), out, chrome, 18))
    for index in range(5):
        x = 0.035 + 0.02 * index
        pieces.append(geo.box("TeclaRadio", (0.015, 0.012, 0.01), on_face(x, 0.42, 0.016), chrome, 0.002))
    for x in (0.0, 0.05, 0.1, 0.15):
        pieces.append(geo.lathe("Botao", knob, on_face(x, 0.15, 0.0), out, dark, 16))
    for x in (0.235, -0.655):
        pieces.append(geo.box("Difusor", (0.1, 0.014, 0.07), on_face(x, 0.55, 0.002), dark, 0.005, 2, (-0.13, 0, 0)))
        for index in range(5):
            slat = on_face(x, 0.34 + 0.105 * index, 0.012)
            pieces.append(geo.box("Aleta", (0.09, 0.012, 0.0035), slat, chrome, 0.001, 1, (0.4, 0, 0)))
    pieces.append(geo.box("PortaLuvas", (0.36, 0.012, 0.105), on_face(0.49, 0.5, 0.0), materials["dash"], 0.005, 3, (-0.13, 0, 0)))
    pieces.append(geo.lathe("TrincoPortaLuvas", knob, on_face(0.48, 0.8, 0.005), out, chrome, 18))
    for x in (-0.36, 0.36):
        slot = geo.box("Desembacador", (0.34, 0.022, 0.006), (x, 0.66, 0.893), dark, 0.002, 1, (0.08, 0, 0))
        pieces.append(slot)
    column = [(0.034, 0.0), (0.036, 0.24), (0.04, 0.34), (0.04, 0.42)]
    pieces.append(geo.lathe("ColunaDirecao", column, column_point(0.45), column_axis(-1.0), dark, 24))
    stalk_start = column_point(0.075)
    stalk = [stalk_start, (stalk_start[0] - 0.1, stalk_start[1], stalk_start[2] - 0.02), (stalk_start[0] - 0.165, stalk_start[1] - 0.01, stalk_start[2] - 0.03)]
    pieces.append(geo.sweep("Alavanca", stalk, geo.circle_profile(0.005), chrome))
    return pieces


def column_axis(sign=1.0):
    return (0.0, sign * math.cos(STEERING_TILT), -sign * math.sin(STEERING_TILT))


def column_point(distance):
    axis = column_axis()
    return tuple(STEERING_CENTER[i] + axis[i] * distance for i in range(3))


def build_steering_wheel(materials):
    chrome, grip = materials["chrome"], materials["grip"]
    axis = (0.0, 0.0, 1.0)
    count = 56
    rim = []
    for index in range(count):
        angle = math.tau * index / count
        rim.append((STEERING_RADIUS * math.cos(angle), STEERING_RADIUS * math.sin(angle), 0.0))
    pieces = [geo.sweep("Aro", rim, geo.circle_profile(0.0125, 10), grip, True, axis)]
    for direction in (-1.0, 1.0):
        spoke = [
            (direction * 0.03, -0.012, -0.03),
            (direction * 0.1, -0.02, -0.022),
            (direction * 0.183, -0.03, -0.002),
        ]
        profile = [(-0.02, -0.004), (-0.016, 0.004), (0.016, 0.004), (0.02, -0.004)]
        pieces.append(geo.sweep("Raio", spoke, profile, materials["dark"], False, axis))
        inlay = [(x, y, z + 0.005) for x, y, z in spoke]
        pieces.append(geo.sweep("FrisoRaio", inlay, [(-0.007, 0), (-0.005, 0.002), (0.005, 0.002), (0.007, 0)], chrome, False, axis))
    horn = []
    for index in range(29):
        angle = math.radians(196.0 + 148.0 * index / 28.0)
        horn.append((0.125 * math.cos(angle), 0.125 * math.sin(angle), -0.012))
    pieces.append(geo.sweep("AroBuzina", horn, geo.circle_profile(0.0045), chrome, False, axis))
    hub = [(0.038, -0.06), (0.042, -0.03), (0.04, -0.008), (0.032, 0.002), (0.0, 0.006)]
    pieces.append(geo.lathe("Cubo", hub, (0, 0, 0), axis, materials["dark"], 32))
    button = [(0.026, 0.002), (0.026, 0.007), (0.02, 0.010), (0.0, 0.011)]
    pieces.append(geo.lathe("Buzina", button, (0, 0, 0), axis, chrome, 28))
    return pieces


def dial_places():
    places = []
    for x, radius in DIALS:
        places.append((on_cluster(x, 0.0045), radius - 0.001))
    return places
