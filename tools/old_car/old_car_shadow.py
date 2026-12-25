import bpy

import old_car_body as body
import old_car_geometry as geo
import old_car_shape as shape

SIDE_INSET = 0.03
WHEEL_WELL_X = 0.56
TOP_DROP = 0.045
ROOF_INSET = 0.008
PILLAR_INSET = 0.013
FLOOR_Z = 0.25
DASH_Z = 0.845
DASH_FRONT_Y = 0.4
COWL_Y = 0.98
SHELF_FRONT_Y = -1.3
BULKHEAD_Y = -1.36
SEAT_BACK_Y = -0.66
PILLARS = [
    (shape.FRONT_PILLAR, shape.DOOR_GLASS_FRONT),
    (shape.DOOR_GLASS_REAR, shape.QUARTER_GLASS_FRONT),
    (shape.QUARTER_GLASS_REAR, shape.REAR_PILLAR),
]


def build_shadow_hull():
    faces = body.roof_faces(ROOF_INSET)
    faces += side_faces() + deck_faces() + wall_faces() + pillar_faces()
    material = bpy.data.materials.new("Sombra")
    material.use_backface_culling = False
    return geo.panel("SombraCarro", faces, material)


def side_faces():
    faces = []
    for side in (-1.0, 1.0):
        rows = []
        for level in geo.linspace(0.0, 1.0, 9):
            row = []
            for y in geo.linspace(-2.3, 2.04, 45):
                z = 0.3 + (shape.belt_height(y) - 0.06 - 0.3) * level
                row.append((side * (shape.side_x(y, z) - SIDE_INSET), y, z))
            rows.append(row)
        for face in geo.grid_faces(rows):
            if is_wheel_opening(face):
                face = tuple((side * WHEEL_WELL_X, y, z) for _, y, z in face)
            faces.append(face)
    return faces


def is_wheel_opening(face):
    middle_y = sum(point[1] for point in face) / 4.0
    middle_z = sum(point[2] for point in face) / 4.0
    return shape.arch_distance(middle_y, middle_z) < 1.0


def deck_faces():
    faces = []
    for start, end in ((COWL_Y, 2.04), (-2.3, body.TRUNK_FRONT_Y)):
        rows = []
        for y in geo.linspace(start, end, 9):
            half = shape.top_edge_x(y) - SIDE_INSET
            line = [(x, y, shape.top_height(x, y) - TOP_DROP) for x in geo.linspace(-half, half, 9)]
            rows.append(line)
        faces += geo.grid_faces(rows)
    faces.append(flat_sheet(0.75, DASH_FRONT_Y, COWL_Y, DASH_Z))
    faces.append(flat_sheet(0.75, body.TRUNK_FRONT_Y, SHELF_FRONT_Y, 0.86))
    faces.append(flat_sheet(0.62, -2.3, 2.04, FLOOR_Z))
    return faces


def wall_faces():
    faces = [
        standing_sheet(0.0, 0.75, DASH_FRONT_Y, 0.6, DASH_Z),
        standing_sheet(0.0, 0.75, 0.9, FLOOR_Z, DASH_Z),
        standing_sheet(0.0, 0.7, BULKHEAD_Y, FLOOR_Z, 0.86),
        standing_sheet(0.0, 0.72, 2.03, 0.3, 0.76),
        standing_sheet(0.0, 0.72, -2.3, 0.36, 0.8),
    ]
    for x in (-0.36, 0.36):
        faces.append(standing_sheet(x, 0.2, SEAT_BACK_Y, 0.4, 0.92))
    return faces


def flat_sheet(half, start, end, z):
    return [(-half, start, z), (half, start, z), (half, end, z), (-half, end, z)]


def standing_sheet(x, half, y, bottom, top):
    return [(x - half, y, bottom), (x + half, y, bottom), (x + half, y, top), (x - half, y, top)]


def pillar_faces():
    faces = []
    for side in (-1.0, 1.0):
        for pillar in PILLARS:
            rows = []
            for edge in pillar:
                points = [shape.pillar_point(edge, level) for level in geo.linspace(0.0, 1.0, 7)]
                rows.append([(side * (x - PILLAR_INSET), y, z) for x, y, z in points])
            faces += geo.grid_faces(rows)
    return faces
