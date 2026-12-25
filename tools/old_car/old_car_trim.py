import math

import old_car_geometry as geo
import old_car_images as images
import old_car_shape as shape

HEADLIGHT_X = 0.605
HEADLIGHT_Z = 0.665
TAILLIGHT_XS = (0.40, 0.575)
TAILLIGHT_Z = 0.685
FRONT_FACE_Y = 2.035
REAR_FACE_Y = -2.372


def build_trim(materials):
    pieces = build_front(materials)
    pieces += build_rear(materials)
    pieces += build_bumpers(materials)
    pieces += build_side_trim(materials)
    pieces += build_window_trim(materials)
    pieces += build_underbody(materials)
    pieces += build_engine_bay(materials)
    return pieces


def bowed_front(x, z, offset=0.0):
    return shape.bow_ends((x, FRONT_FACE_Y + offset, z))


def build_front(materials):
    chrome = materials["chrome"]
    pieces = []
    rows = []
    for z in geo.linspace(0.47, 0.815, 5):
        rows.append([bowed_front(x, z, -0.065) for x in geo.linspace(-0.745, 0.745, 21)])
    pieces.append(geo.panel("FundoGrade", geo.grid_faces(rows), materials["dark"]))
    for z in geo.linspace(0.575, 0.755, 7):
        path = [bowed_front(x, z, 0.014) for x in geo.linspace(-0.48, 0.48, 13)]
        pieces.append(geo.sweep("Friso", path, bar_profile(0.014, 0.0075), chrome))
    for x in (-0.33, -0.165, 0.0, 0.165, 0.33):
        size = (0.007, 0.012, 0.205)
        pieces.append(geo.box("Montante", size, bowed_front(x, 0.665, 0.016), chrome, 0.002))
    pieces.append(rounded_frame("Moldura", 0.727, 0.552, 0.779, chrome))
    for side in (-1.0, 1.0):
        origin = bowed_front(side * HEADLIGHT_X, HEADLIGHT_Z, 0.0)
        bezel = [
            (0.118, -0.02), (0.118, 0.018), (0.112, 0.028), (0.102, 0.03), (0.096, 0.022),
            (0.093, 0.004), (0.085, -0.03), (0.0, -0.045),
        ]
        pieces.append(geo.lathe("Aro", bezel, origin, (0.0, 1.0, 0.0), chrome, 40))
        lamp = shape.bow_ends((side * 0.57, 2.115, 0.385))
        pieces.append(geo.box("BasePisca", (0.15, 0.03, 0.06), lamp, chrome, 0.012))
        lens = (lamp[0], lamp[1] + 0.012, lamp[2])
        pieces.append(geo.box("Pisca", (0.13, 0.02, 0.042), lens, materials["amber"], 0.008))
    return pieces


def bar_profile(depth, height):
    return [(-depth, 0.0), (-depth * 0.4, height), (depth, height * 0.4), (depth, -height * 0.4), (-depth * 0.4, -height)]


def rounded_frame(name, half_width, bottom, top, material):
    corner = 0.05
    path = []
    centers = [
        (half_width - corner, top - corner, 0.0),
        (-half_width + corner, top - corner, 90.0),
        (-half_width + corner, bottom + corner, 180.0),
        (half_width - corner, bottom + corner, 270.0),
    ]
    for center_x, center_z, start in centers:
        for step in range(6):
            angle = math.radians(start + 18.0 * step)
            x = center_x + corner * math.cos(angle)
            path.append(bowed_front(x, center_z + corner * math.sin(angle), 0.018))
    dense = []
    for index, point in enumerate(path):
        following = path[(index + 1) % len(path)]
        dense.append(point)
        if math.dist(point, following) > 0.2:
            for fraction in geo.linspace(0.0, 1.0, 9)[1:-1]:
                x = point[0] + (following[0] - point[0]) * fraction
                z = point[2] + (following[2] - point[2]) * fraction
                dense.append(bowed_front(x, z, 0.018))
    profile = geo.circle_profile(0.013, 8)
    return geo.sweep(name, dense, profile, material, closed=True, up=(0.0, 1.0, 0.0))


def build_rear(materials):
    pieces = []
    for side in (-1.0, 1.0):
        for x in TAILLIGHT_XS:
            origin = shape.bow_ends((side * x, REAR_FACE_Y, TAILLIGHT_Z))
            bezel = [(0.079, -0.01), (0.079, 0.012), (0.072, 0.02), (0.064, 0.014), (0.0, 0.004)]
            pieces.append(
                geo.lathe("AroLanterna", bezel, origin, (0.0, -1.0, 0.0), materials["chrome"], 32)
            )
    plate = (0.0, -2.395, 0.665)
    pieces.append(geo.box("Placa", (0.36, 0.008, 0.13), plate, materials["plate"], 0.003))
    pieces.append(geo.box("BasePlaca", (0.4, 0.012, 0.16), (0.0, -2.386, 0.665), materials["dark"]))
    lock = (0.0, -2.4, 0.79)
    pieces.append(
        geo.lathe("Fechadura", [(0.016, 0.0), (0.016, 0.012), (0.0, 0.014)], lock, (0, -1, 0), materials["chrome"], 16)
    )
    path = [(0.46, -1.9, 0.27), (0.47, -2.3, 0.265), (0.475, -2.47, 0.25)]
    ring = geo.circle_profile(0.024, 12)
    pieces.append(geo.sweep("Escapamento", path, ring, materials["rusty"]))
    return pieces


def build_bumpers(materials):
    chrome = materials["chrome"]
    profile = [
        (-0.012, -0.052), (0.008, -0.05), (0.026, -0.036), (0.034, -0.014), (0.03, 0.0),
        (0.034, 0.014), (0.026, 0.036), (0.008, 0.05), (-0.012, 0.052),
    ]
    pieces = []
    for end, height, reach in ((1.0, 0.485, 2.155), (-1.0, 0.505, 2.44)):
        path = bumper_path(reach)
        points = [(x * end, y * end, height) for x, y in path]
        pieces.append(geo.sweep("ParaChoque", points, profile, chrome))
        for x in (-0.36, 0.36):
            y = (reach + 0.045 - 0.055 * (x / 0.8) ** 2) * end
            pieces.append(
                geo.box("Batente", (0.045, 0.05, 0.15), (x, y, height), materials["rubber"], 0.014, 3)
            )
    return pieces


def bumper_path(reach):
    path = [(-0.868, reach - 0.4), (-0.872, reach - 0.2)]
    for angle in (15.0, 35.0, 55.0, 75.0):
        radians = math.radians(angle)
        path.append((-0.772 - 0.1 * math.cos(radians), reach - 0.155 + 0.1 * math.sin(radians)))
    for x in geo.linspace(-0.74, 0.74, 15):
        path.append((x, reach - 0.055 * (x / 0.8) ** 2))
    mirrored = [(-x, y) for x, y in reversed(path[:6])]
    return path + mirrored


def build_side_trim(materials):
    chrome = materials["chrome"]
    pieces = []
    for side in (-1.0, 1.0):
        path = []
        for y in geo.linspace(-0.93, 0.93, 25):
            path.append((side * (shape.side_x(y, 0.5) + 0.004), y, 0.5))
        pieces.append(geo.sweep("FrisoLateral", path, bar_profile(0.007, 0.011), chrome))
        rocker = []
        for y in geo.linspace(-0.93, 0.93, 13):
            rocker.append((side * (shape.side_x(y, 0.262) + 0.003), y, 0.262))
        pieces.append(geo.sweep("FrisoCaixa", rocker, bar_profile(0.005, 0.014), chrome))
        handle_x = side * (shape.side_x(-0.42, 0.77) + 0.02)
        pieces.append(geo.box("Macaneta", (0.018, 0.13, 0.02), (handle_x, -0.42, 0.775), chrome, 0.007, 3))
        base_x = side * (shape.side_x(-0.42, 0.77) + 0.003)
        pieces.append(geo.box("BaseMacaneta", (0.01, 0.16, 0.034), (base_x, -0.42, 0.775), chrome, 0.004))
        pieces += build_mirror(side, materials)
    antenna = [(0.7, 0.98, 0.9), (0.705, 0.95, 1.3), (0.71, 0.92, 1.62)]
    pieces.append(geo.sweep("Antena", antenna, geo.circle_profile(0.0028, 6), chrome))
    return pieces


def build_mirror(side, materials):
    chrome = materials["chrome"]
    head = (side * 0.915, 0.44, 0.995)
    shell = [(0.0, 0.05), (0.03, 0.046), (0.054, 0.028), (0.062, 0.0), (0.056, -0.004)]
    arm = [(side * 0.79, 0.47, 0.9), (side * 0.85, 0.47, 0.935), (side * 0.905, 0.455, 0.985)]
    glass = [(0.056, -0.002), (0.0, -0.002)]
    return [
        geo.lathe("Retrovisor", shell, head, (0.0, 1.0, 0.0), chrome, 28),
        geo.lathe("EspelhoRetrovisor", glass, head, (0.0, 1.0, 0.0), materials["mirror"], 28),
        geo.sweep("HasteRetrovisor", arm, geo.circle_profile(0.008), chrome),
    ]


def build_window_trim(materials):
    chrome = materials["chrome"]
    rubber = materials["rubber"]
    pieces = []
    for side in (-1.0, 1.0):
        rail = []
        for y in geo.linspace(shape.REAR_PILLAR[1] + 0.02, shape.FRONT_PILLAR[1] - 0.01, 21):
            x, _, z = shape.pillar_point((y, y), 1.0)
            rail.append((side * (x + 0.006), y, z + 0.003))
        front = [shape.pillar_point(shape.FRONT_PILLAR, v) for v in geo.linspace(0.97, 0.0, 8)]
        rail += [(side * (p[0] + 0.004), p[1] - 0.012, p[2]) for p in front]
        pieces.append(geo.sweep("Calha", rail, geo.circle_profile(0.0085), chrome))
        for start, end in (
            (shape.DOOR_GLASS_FRONT, shape.DOOR_GLASS_REAR),
            (shape.QUARTER_GLASS_FRONT, shape.QUARTER_GLASS_REAR),
        ):
            loop = window_loop(start, end, side)
            pieces.append(
                geo.sweep("FrisoJanela", loop, geo.circle_profile(0.0075, 6), chrome, True, (1, 0, 0))
            )
        vent = (0.46, 0.17)
        post = [shape.pillar_point(vent, v) for v in geo.linspace(0.03, 0.95, 7)]
        post = [(side * p[0], p[1], p[2]) for p in post]
        pieces.append(geo.sweep("QuebraVento", post, geo.circle_profile(0.007, 6), chrome))
    for glass_point in (shape.windshield_point, shape.rear_glass_point):
        loop = glass_loop(glass_point)
        pieces.append(geo.sweep("Borracha", loop, geo.circle_profile(0.013), rubber, True, (0, 1, 0)))
        pieces.append(geo.sweep("FrisoVidro", push_out(loop), geo.circle_profile(0.006, 6), chrome, True, (0, 1, 0)))
    pieces += build_wipers(materials)
    return pieces


def push_out(loop):
    middle_y = sum(point[1] for point in loop) / len(loop)
    direction = 1.0 if middle_y > 0.0 else -1.0
    return [(p[0], p[1] + 0.007 * direction, p[2] + 0.010) for p in loop]


def window_loop(start, end, side):
    points = []
    low, high = 0.035, 0.945
    count = 14
    for step in geo.linspace(0.0, 1.0, count):
        points.append(window_point(start, end, step, low))
    for step in geo.linspace(low, high, 8)[1:]:
        points.append(window_point(start, end, 1.0, step))
    for step in geo.linspace(1.0, 0.0, count)[1:]:
        points.append(window_point(start, end, step, high))
    for step in geo.linspace(high, low, 8)[1:-1]:
        points.append(window_point(start, end, 0.0, step))
    return [(side * (x + 0.002), y, z) for x, y, z in points]


def window_point(start, end, along, level):
    pillar = tuple(start[i] + (end[i] - start[i]) * along for i in (0, 1))
    return shape.pillar_point(pillar, level)


def glass_loop(glass_point):
    edge = 0.975
    points = [glass_point(across, 0.015) for across in geo.linspace(-edge, edge, 21)]
    points += [glass_point(edge, up) for up in geo.linspace(0.015, 0.97, 9)[1:]]
    points += [glass_point(across, 0.985) for across in geo.linspace(edge, -edge, 21)[1:]]
    points += [glass_point(-edge, up) for up in geo.linspace(0.97, 0.015, 9)[1:-1]]
    return points


def build_wipers(materials):
    pieces = []
    for pivot, tip in ((-0.50, 0.05), (0.08, 0.60)):
        start = shape.windshield_point(pivot / shape.SILL_X, 0.03)
        end = shape.windshield_point(tip / shape.SILL_X, 0.13)
        lift = 0.022
        path = [(start[0], start[1] + lift, start[2]), (end[0], end[1] + lift, end[2] + 0.01)]
        pieces.append(geo.sweep("Limpador", path, geo.circle_profile(0.005, 6), materials["dark"]))
        blade = []
        for fraction in geo.linspace(-0.55, 0.75, 9):
            across = (tip - 0.18 + 0.24 * fraction) / shape.SILL_X
            point = shape.windshield_point(across, 0.10 + 0.055 * fraction)
            blade.append((point[0], point[1] + 0.012, point[2] + 0.006))
        pieces.append(geo.sweep("Palheta", blade, geo.circle_profile(0.006, 6), materials["rubber"]))
    return pieces


def build_underbody(materials):
    dark = materials["under"]
    pieces = [geo.box("Assoalho", (1.42, 1.85, 0.03), (0.0, 0.0, 0.245), dark, 0.0)]
    pieces.append(geo.box("Cofre", (0.8, 1.0, 0.03), (0.0, 1.45, 0.36), dark, 0.0))
    pieces.append(geo.box("FundoMala", (0.95, 1.3, 0.03), (0.0, -1.6, 0.4), dark, 0.0))
    for axle in (shape.FRONT_AXLE_Y, shape.REAR_AXLE_Y):
        pieces.append(
            geo.sweep(
                "Eixo",
                [(-0.62, axle, 0.31), (0.62, axle, 0.31)],
                geo.circle_profile(0.035),
                dark,
            )
        )
        for side in (-1.0, 1.0):
            pieces.append(wheel_housing(side, axle, dark))
    return pieces


def wheel_housing(side, axle, material):
    rows = []
    for x in geo.linspace(0.5, 0.835, 4):
        row = []
        for index in range(17):
            angle = math.pi * index / 16.0
            y = axle + 0.385 * math.cos(angle)
            z = 0.315 + 0.36 * math.sin(angle)
            row.append((side * x, y, z))
        row = [(side * x, axle + 0.385, 0.24)] + row + [(side * x, axle - 0.385, 0.24)]
        rows.append(row)
    faces = geo.grid_faces(rows)
    center = (side * 0.5, axle, 0.315)
    inner = rows[0]
    for index in range(len(inner) - 1):
        faces.append((center, inner[index], inner[index + 1]))
    return geo.panel("CaixaDeRoda", faces, material)


def build_engine_bay(materials):
    under, metal = materials["under"], materials["engine"]
    pieces = [
        geo.box("ParedeFogo", (1.36, 0.02, 0.6), (0.0, 0.9, 0.58), under, 0.0),
        geo.box("Bloco", (0.36, 0.62, 0.3), (0.0, 1.4, 0.5), metal, 0.03),
        geo.box("TampaValvulas", (0.2, 0.56, 0.08), (0.0, 1.4, 0.69), metal, 0.025),
        geo.box("Radiador", (0.62, 0.05, 0.4), (0.0, 1.93, 0.58), under, 0.01),
        geo.box("Bateria", (0.18, 0.26, 0.18), (-0.45, 1.75, 0.68), materials["rubber"], 0.01),
    ]
    air_filter = [(0.0, 0.055), (0.13, 0.055), (0.14, 0.045), (0.14, 0.0), (0.0, 0.0)]
    pieces.append(geo.lathe("FiltroAr", air_filter, (0.12, 1.36, 0.755), (0, 0, 1), metal, 28))
    hose = [(0.1, 1.68, 0.68), (0.16, 1.78, 0.75), (0.2, 1.9, 0.74)]
    pieces.append(geo.sweep("Mangueira", hose, geo.circle_profile(0.022), materials["rubber"]))
    for side in (-1.0, 1.0):
        pieces.append(geo.box("LateralCofre", (0.02, 1.02, 0.3), (side * 0.655, 1.44, 0.66), under, 0.0))
    return pieces


def build_wheel(materials):
    half = shape.WHEEL_WIDTH / 2.0
    radius = shape.WHEEL_RADIUS
    origin, direction = (0.0, 0.0, 0.0), (-1.0, 0.0, 0.0)
    tire = [
        (0.185, -half + 0.02), (0.2, -half + 0.004), (0.25, -half - 0.004), (0.29, -half + 0.008),
        (radius - 0.006, -half + 0.024), (radius, -half + 0.04),
    ]
    for center in (-0.03, 0.0, 0.03):
        tire += [(radius, center - 0.006), (radius - 0.007, center - 0.004)]
        tire += [(radius - 0.007, center + 0.004), (radius, center + 0.006)]
    tire += [(radius, half - 0.04), (radius - 0.006, half - 0.024), (0.29, half - 0.008)]
    tire += [(0.272, half + 0.002), (0.27, half + 0.0035)]
    band = [(0.27, half + 0.0035), (0.248, half + 0.0045)]
    wall = [(0.248, half + 0.0045), (0.246, half + 0.003), (0.2, half - 0.004), (0.185, half - 0.02)]
    rim = [
        (0.186, half - 0.022), (0.19, half - 0.004), (0.184, half + 0.001), (0.176, half - 0.008),
        (0.17, half - 0.035), (0.155, half - 0.05), (0.14, half - 0.045), (0.125, half - 0.03),
        (0.1, half - 0.024), (0.0, half - 0.024),
    ]
    back = [(0.185, -half + 0.02), (0.17, -half + 0.05), (0.1, 0.0), (0.0, 0.0)]
    cap = [
        (0.112, half - 0.026), (0.114, half - 0.012), (0.106, half - 0.002), (0.09, half + 0.002),
        (0.075, half + 0.0), (0.062, half + 0.012), (0.035, half + 0.022), (0.0, half + 0.025),
    ]
    pieces = [
        geo.lathe("Pneu", tire, origin, direction, materials["tire"], 40),
        geo.lathe("FaixaBranca", band, origin, direction, materials["whitewall"], 40),
        geo.lathe("LateralPneu", wall, origin, direction, materials["tire"], 40),
        geo.lathe("Aro", rim, origin, direction, materials["rim"], 32),
        geo.lathe("AroInterno", back, origin, direction, materials["under"], 24),
        geo.lathe("Calota", cap, origin, direction, materials["chrome"], 32),
    ]
    for index in range(10):
        angle = math.tau * index / 10.0
        place = (-(half - 0.0405), 0.148 * math.cos(angle), 0.148 * math.sin(angle))
        slot = geo.box("Fenda", (0.012, 0.016, 0.034), place, materials["dark"], 0.004, 2, (angle, 0, 0))
        pieces.append(slot)
    return pieces


def build_lenses(materials):
    lenses = {}
    for side, side_name in ((-1.0, "Esquerda"), (1.0, "Direita")):
        origin = bowed_front(side * HEADLIGHT_X, HEADLIGHT_Z, 0.0)
        dome = [(0.0, 0.03), (0.03, 0.0285), (0.06, 0.023), (0.08, 0.014), (0.094, 0.002)]
        lens = geo.lathe("FarolLente" + side_name, dome, origin, (0, 1, 0), materials["headlight"], 36)
        images.map_disc(lens, origin[0], origin[2], 0.094)
        lenses[lens.name] = lens
        parts = []
        for x in TAILLIGHT_XS:
            place = shape.bow_ends((side * x, REAR_FACE_Y, TAILLIGHT_Z))
            disc = [(0.0, 0.03), (0.02, 0.029), (0.024, 0.026), (0.045, 0.024), (0.066, 0.012)]
            lens = geo.lathe("Lente", disc, place, (0, -1, 0), materials["taillight"], 28)
            images.map_disc(lens, place[0], place[2], 0.066)
            parts.append(lens)
        lamp = geo.join("Lanterna" + side_name, parts)
        lenses[lamp.name] = lamp
    return lenses


def build_glass(materials):
    windshield = geo.panel("ParaBrisa", glass_faces(shape.windshield_point), materials["windshield"])
    others = [geo.panel("VidroTraseiro", glass_faces(shape.rear_glass_point), materials["glass"])]
    for side in (-1.0, 1.0):
        for start, end in (
            (shape.DOOR_GLASS_FRONT, shape.DOOR_GLASS_REAR),
            (shape.QUARTER_GLASS_FRONT, shape.QUARTER_GLASS_REAR),
        ):
            rows = []
            for level in geo.linspace(0.0, 0.96, 7):
                line = [window_point(start, end, step, level) for step in geo.linspace(0, 1, 7)]
                rows.append([(side * (x - 0.012), y, z) for x, y, z in line])
            others.append(geo.panel("VidroLateral", geo.grid_faces(rows), materials["glass"]))
    return windshield, geo.join("Vidros", others)


def glass_faces(glass_point):
    rows = []
    for up in geo.linspace(0.0, 1.0, 11):
        rows.append([glass_point(across, up) for across in geo.linspace(-0.985, 0.985, 25)])
    return geo.grid_faces(rows)
