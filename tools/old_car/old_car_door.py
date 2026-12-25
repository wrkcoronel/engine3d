import bmesh
import bpy

import old_car_body as body
import old_car_geometry as geo
import old_car_interior as interior
import old_car_shape as shape

DRIVER_SIDE = -1.0
HINGE = (-0.8, 0.7, 0.62)
CUT_GAP = 0.004
WHOLE_PIECES = (
    "Porta",
    "Macaneta",
    "BaseMacaneta",
    "Retrovisor",
    "EspelhoRetrovisor",
    "HasteRetrovisor",
    "QuebraVento",
    "ApoioBraco",
    "BolsaPorta",
    "PuxadorPorta",
    "FrisoForro",
    "BaseManivela",
    "Manivela",
    "BolaManivela",
)
CUT_PIECES = ("FrisoLateral", "Forro", "Peitoril")
WINDOW_FRAME = "FrisoJanela"
PILLAR = "Coluna"


def base_name(obj):
    return obj.name.split(".")[0]


def middle_of(obj):
    points = [vertex.co for vertex in obj.data.vertices]
    count = len(points)
    return sum(point.x for point in points) / count, sum(point.y for point in points) / count


def is_on_driver_side(obj):
    return middle_of(obj)[0] * DRIVER_SIDE > 0.1


def is_in_doorway(point):
    along = body.DOOR_REAR_Y < point.y < body.DOOR_FRONT_Y
    return along and point.z > shape.DOOR_BOTTOM


def is_door_window_strip(point):
    level = (point.z - shape.belt_height(point.y)) / (shape.ROOF_EDGE_Z - 0.9)
    along = shape.DOOR_GLASS_REAR[0] < point.y < shape.DOOR_GLASS_FRONT[0]
    return along and level < 0.05


def take_door_pieces(pieces):
    door, rest = [], []
    for piece in pieces:
        name = base_name(piece)
        if not is_on_driver_side(piece):
            rest.append(piece)
        elif name in WHOLE_PIECES:
            door.append(piece)
        elif name == WINDOW_FRAME and middle_of(piece)[1] > body.DOOR_REAR_Y:
            door.append(piece)
        elif name in CUT_PIECES:
            door.append(separate(piece, is_in_doorway, True))
            rest.append(piece)
        elif name == PILLAR:
            door.append(separate(piece, is_door_window_strip, False))
            rest.append(piece)
        else:
            rest.append(piece)
    return door, rest


def separate(obj, belongs_to_door, needs_cut):
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    if needs_cut:
        cut_at_door_edges(mesh)
    taken = [face for face in mesh.faces if belongs_to_door(face.calc_center_median())]
    door_mesh = mesh.copy()
    taken_indices = {face.index for face in taken}
    door_mesh.faces.ensure_lookup_table()
    left_behind = [face for face in door_mesh.faces if face.index not in taken_indices]
    bmesh.ops.delete(door_mesh, geom=left_behind, context="FACES")
    bmesh.ops.delete(mesh, geom=taken, context="FACES")
    part = bpy.data.objects.new(obj.name + "Porta", obj.data.copy())
    bpy.context.scene.collection.objects.link(part)
    door_mesh.to_mesh(part.data)
    mesh.to_mesh(obj.data)
    door_mesh.free()
    mesh.free()
    return part


def cut_at_door_edges(mesh):
    planes = [
        ((0.0, body.DOOR_REAR_Y, 0.0), (0.0, 1.0, 0.0)),
        ((0.0, body.DOOR_FRONT_Y, 0.0), (0.0, 1.0, 0.0)),
        ((0.0, 0.0, shape.DOOR_BOTTOM), (0.0, 0.0, 1.0)),
    ]
    for place, normal in planes:
        everything = mesh.verts[:] + mesh.edges[:] + mesh.faces[:]
        bmesh.ops.bisect_plane(mesh, geom=everything, plane_co=place, plane_no=normal)
    mesh.faces.index_update()


def build_door_edges(materials):
    return edge_strips("BordaPorta", CUT_GAP, materials["paint"])


def build_doorway(materials):
    return edge_strips("BatentePorta", -CUT_GAP, materials["paint"])


def edge_strips(name, inset, material):
    rear, front = body.DOOR_REAR_Y + inset, body.DOOR_FRONT_Y - inset
    bottom = shape.DOOR_BOTTOM + inset
    pieces = []
    for y in (rear, front):
        top = shape.belt_height(y) - 0.045
        path = [(y, z) for z in geo.linspace(bottom, top, 9)]
        pieces.append(edge_strip(name, path, material))
    path = [(y, bottom) for y in geo.linspace(rear, front, 13)]
    pieces.append(edge_strip(name, path, material))
    return pieces


def edge_strip(name, path, material):
    rows = []
    for y, z in path:
        outer = shape.side_x(y, z) - 0.006
        inner = interior.card_x(y, z)
        rows.append([(DRIVER_SIDE * x, y, z) for x in geo.linspace(outer, inner, 3)])
    return geo.panel(name, geo.grid_faces(rows), material)


def separate_window(side_glass):
    window = separate(side_glass, is_door_glass, False)
    window.name = "VidroPorta"
    window.data.name = "VidroPorta"
    geo.set_origin(window, HINGE)
    return window


def is_door_glass(point):
    along = shape.DOOR_GLASS_REAR[0] - 0.02 < point.y < shape.DOOR_GLASS_FRONT[0]
    return along and point.x * DRIVER_SIDE > 0.5
