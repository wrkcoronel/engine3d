import math

import old_car_geometry as geo
import old_car_shape as shape

DOOR_FRONT_Y = 0.62
DOOR_REAR_Y = -0.55
HOOD_REAR_Y = 0.92
HOOD_FRONT_Y = 2.075
TRUNK_FRONT_Y = -1.42
TRUNK_REAR_Y = -2.33
CABIN_FRONT_Y = 0.74
CABIN_REAR_Y = -1.28
LOWER_ROWS = 9
UPPER_ROWS = 6
SHOULDER_ROWS = 6
TOP_ROWS = 9
SIDE_ROW_COUNT = LOWER_ROWS + UPPER_ROWS + SHOULDER_ROWS
LID_ROW = SIDE_ROW_COUNT + 1


def column_positions():
    breaks = [shape.TAIL_Y, TRUNK_REAR_Y]
    rear = [
        shape.REAR_AXLE_Y - shape.ARCH_HALF_LENGTH,
        shape.REAR_AXLE_Y + shape.ARCH_HALF_LENGTH,
    ]
    front = [
        shape.FRONT_AXLE_Y - shape.ARCH_HALF_LENGTH,
        shape.FRONT_AXLE_Y + shape.ARCH_HALF_LENGTH,
    ]
    columns = [(y, False) for y in [breaks[0]] + geo.linspace(breaks[1], rear[0], 9)]
    columns += arch_columns(rear, [TRUNK_FRONT_Y, CABIN_REAR_Y])
    columns += [(y, False) for y in geo.linspace(rear[1], DOOR_REAR_Y, 6)]
    columns += [(y, False) for y in geo.linspace(DOOR_REAR_Y, DOOR_FRONT_Y, 13)[1:]]
    columns += [(CABIN_FRONT_Y, False), (0.83, False), (HOOD_REAR_Y, False), (front[0], False)]
    columns += arch_columns(front, [])
    columns += [(y, False) for y in geo.linspace(front[1], HOOD_FRONT_Y, 9)] + [(shape.NOSE_Y, False)]
    return columns


def arch_columns(edges, extra):
    middle = (edges[0] + edges[1]) / 2.0
    half = (edges[1] - edges[0]) / 2.0
    positions = [middle - half * math.cos(math.pi * index / 22.0) for index in range(23)]
    for value in extra:
        nearest = min(range(1, 22), key=lambda index: abs(positions[index] - value))
        positions[nearest] = value
    return [(y, True) for y in positions]


def section(y, in_arch):
    bottom = shape.bottom_height(y)
    if in_arch:
        inside_y = y
        arch = shape.arch_height(inside_y)
        bottom = arch if arch is not None else shape.WHEEL_RADIUS
    split = 0.665
    if bottom < shape.DOOR_BOTTOM:
        heights = [bottom] + geo.linspace(shape.DOOR_BOTTOM, split, LOWER_ROWS)[:-1]
    else:
        heights = geo.linspace(bottom, split, LOWER_ROWS + 1)[:-1]
    shoulder = shape.shoulder_start(y)
    heights += [split, shape.CREASE_HEIGHT - 0.004, shape.CREASE_HEIGHT + 0.004]
    heights += geo.linspace(shape.CREASE_HEIGHT + 0.004, shoulder, UPPER_ROWS - 1)[1:]
    points = [(shape.side_x(y, z), y, z) for z in heights]
    edge_x = shape.top_edge_x(y)
    for index in range(1, SHOULDER_ROWS):
        angle = math.pi / 2.0 * index / SHOULDER_ROWS
        x = edge_x + shape.SHOULDER_RADIUS * math.cos(angle)
        z = shoulder + shape.SHOULDER_DROP * math.sin(angle)
        points.append((x, y, z))
    points.append((edge_x, y, shape.top_height(edge_x, y)))
    lid = shape.LID_HALF_WIDTH
    points.append((lid, y, shape.top_height(lid, y)))
    for x in geo.linspace(lid, 0.0, TOP_ROWS)[1:]:
        points.append((x, y, shape.top_height(x, y)))
    return points


def is_hood(y, row):
    return row >= LID_ROW and HOOD_REAR_Y - 0.001 < y < HOOD_FRONT_Y + 0.001


def is_trunk(y, row):
    return row >= LID_ROW and TRUNK_REAR_Y - 0.001 < y < TRUNK_FRONT_Y + 0.001


def is_cabin(y, row):
    return row >= LID_ROW - 1 and CABIN_REAR_Y - 0.001 < y < CABIN_FRONT_Y + 0.001


def is_door(y, row):
    return 1 <= row < LID_ROW - 1 and DOOR_REAR_Y < y < DOOR_FRONT_Y


def sort_faces():
    columns = column_positions()
    sections = [section(y, in_arch) for y, in_arch in columns]
    parts = {"body": [], "hood": [], "trunk": [], "door": []}
    for index in range(len(columns) - 1):
        if abs(columns[index][0] - columns[index + 1][0]) < 0.0005:
            continue
        middle = (columns[index][0] + columns[index + 1][0]) / 2.0
        line, next_line = sections[index], sections[index + 1]
        for row in range(len(line) - 1):
            face = (line[row], line[row + 1], next_line[row + 1], next_line[row])
            face = tuple(shape.bow_ends(point) for point in face)
            if is_cabin(middle, row):
                continue
            if is_hood(middle, row):
                parts["hood"].append(face)
            elif is_trunk(middle, row):
                parts["trunk"].append(face)
            elif is_door(middle, row):
                parts["door"].append(face)
            else:
                parts["body"].append(face)
    parts["body"] += end_lip(section(shape.NOSE_Y, False), shape.NOSE_Y, 1.0)
    parts["body"] += end_lip(section(shape.TAIL_Y, False), shape.TAIL_Y, -1.0)
    return parts


def end_lip(line, y, direction):
    normals = []
    for index in range(len(line)):
        before = line[max(index - 1, 0)]
        after = line[min(index + 1, len(line) - 1)]
        along_x, along_z = after[0] - before[0], after[2] - before[2]
        length = math.hypot(along_x, along_z)
        normals.append((along_z / length, -along_x / length))
    rows = [line]
    radius = 0.022
    steps = [(radius * (1.0 - math.cos(a)), radius * math.sin(a)) for a in (0.4, 0.8, 1.2, 1.57)]
    steps += [(0.028, radius), (0.034, radius - 0.006), (0.036, -0.07)]
    for inset, forward in steps:
        row = []
        for point, normal in zip(line, normals):
            x = max(0.0, point[0] - normal[0] * inset)
            row.append((x, y + direction * forward, point[2] - normal[1] * inset))
        rows.append(row)
    faces = geo.grid_faces(rows)
    return [tuple(shape.bow_ends(point) for point in face) for face in faces]


def build_body(materials):
    parts = sort_faces()
    paint = materials["paint"]
    body = [
        geo.panel("Lataria", parts["body"] + geo.mirror_faces(parts["body"]), paint, lip=0.016),
        geo.panel(
            "TampaTraseira",
            parts["trunk"] + geo.mirror_faces(parts["trunk"]),
            paint,
            lip=0.02,
            shrink=0.0042,
        ),
    ]
    for faces in (parts["door"], geo.mirror_faces(parts["door"])):
        body.append(geo.panel("Porta", faces, paint, lip=0.014, shrink=0.0042))
    hood_faces = parts["hood"] + geo.mirror_faces(parts["hood"])
    hood = geo.panel("Capo", hood_faces, paint, lip=0.022, shrink=0.0042)
    body += build_greenhouse(materials)
    body += build_valances(materials)
    return body, hood


def build_greenhouse(materials):
    pieces = []
    pillars = [
        (shape.FRONT_PILLAR, shape.DOOR_GLASS_FRONT, False, 3),
        (shape.DOOR_GLASS_FRONT, shape.DOOR_GLASS_REAR, True, 12),
        (shape.DOOR_GLASS_REAR, shape.QUARTER_GLASS_FRONT, False, 3),
        (shape.QUARTER_GLASS_FRONT, shape.QUARTER_GLASS_REAR, True, 6),
        (shape.QUARTER_GLASS_REAR, shape.REAR_PILLAR, False, 6),
    ]
    faces = []
    levels = [0.0, 0.035] + geo.linspace(0.035, 0.945, 9)[1:] + [1.0]
    for start, end, is_window, count in pillars:
        lines = []
        for fraction in geo.linspace(0.0, 1.0, count):
            between = tuple(start[i] + (end[i] - start[i]) * fraction for i in (0, 1))
            lines.append([shape.pillar_point(between, level) for level in levels])
        for line, next_line in zip(lines, lines[1:]):
            for row in range(len(levels) - 1):
                if is_window and 1 <= row < len(levels) - 2:
                    continue
                faces.append((line[row], line[row + 1], next_line[row + 1], next_line[row]))
    for side_faces in (faces, geo.mirror_faces(faces)):
        pieces.append(geo.panel("Coluna", side_faces, materials["roof"], (0.0, -0.2, 1.1), 0.034))
    pieces.append(geo.panel("Teto", roof_faces(0.0), materials["roof"], lip=0.03))
    return pieces


def roof_faces(offset):
    lines = []
    across_values = [math.sin(math.pi / 2.0 * value) for value in geo.linspace(-1.0, 1.0, 33)]
    for y in geo.linspace(shape.REAR_PILLAR[1], shape.FRONT_PILLAR[1], 17):
        line = []
        for across in across_values:
            x, bowed_y, z = shape.roof_point(across, y)
            line.append((x * (1.0 - offset), bowed_y, z - offset))
        lines.append(line)
    return geo.grid_faces(lines)


def build_valances(materials):
    pieces = []
    for y, bottom, top, direction in (
        (shape.NOSE_Y, 0.315, 0.5, 1.0),
        (shape.TAIL_Y, 0.36, 0.845, -1.0),
    ):
        lines = []
        for z in geo.linspace(bottom, top, 9):
            half = shape.side_x(y, z) - 0.03
            inset = 0.012 if direction > 0.0 else -0.008
            row = [(x, y + direction * inset, z) for x in geo.linspace(-half, half, 25)]
            lines.append([shape.bow_ends(point) for point in row])
        pieces.append(geo.panel("Saia", geo.grid_faces(lines), materials["paint"]))
    return pieces
