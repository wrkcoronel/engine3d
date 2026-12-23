import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy

sys.path.append(str(Path(__file__).resolve().parent))

from export_weapon_meshes import export_local_mesh, mesh_objects_by_file

REFINED_MARK = "godot_refined"
OLD_WEAPONS_FOLDER = "contexts/weapons/"
WEAPONS_FOLDER = "contexts/equipment/weapons/"
CARVED_PARTS = {"coronha", "coronha_madeira", "guarda_mao"}
SMOOTHED_PARTS = {"guarda_mato", "luneta"}
UNTOUCHED_PARTS = {
    "xadrez_direita",
    "xadrez_esquerda",
    "serrilhas",
    "lentes",
    "janela_pente",
    "furo_pente",
    "furo_percussor",
    "fendas_parafusos",
    "interior_cano",
    "interior_ferrolho",
    "linha_ferrolho",
    "veios_madeira",
}
SCOPE_PART = "luneta"
SCOPE_AXIS_HEIGHT = 0.065
SCOPE_NECK_ALONG = 0.225
SCOPE_BELL_ALONG = 0.278
SCOPE_BELL_INSIDE = 0.018
SCOPE_BELL_OUTSIDE = 0.022
SCOPE_SEGMENTS = 40
SAME_PLACE = 0.0004
SCOPE_NECK_INSIDE = 0.01
SCOPE_NECK_OUTSIDE = 0.0127
MERGE_DISTANCE = 0.00001
FLAT_ANGLE = math.radians(1.0)
SHARP_ANGLE = math.radians(38.0)
LARGEST_BEVEL = 0.0016
BEVEL_SHARE_OF_THICKNESS = 0.12
THINNEST_BEVELED_PART = 0.0025
WEAR_STARTS_AT = math.radians(26.0)
WEAR_IS_FULL_AT = math.radians(42.0)
CARVING_VOXEL = 0.0016
CARVING_ROUNDS = 90
CARVING_KEEPS_ENDS = 0.012
CARVED_TRIANGLES = 7000


def merge_repeated_points(mesh_data):
    shape = bmesh.new()
    shape.from_mesh(mesh_data)
    bmesh.ops.remove_doubles(shape, verts=shape.verts, dist=MERGE_DISTANCE)
    shape.to_mesh(mesh_data)
    shape.free()


def clean_mesh(mesh_data):
    shape = bmesh.new()
    shape.from_mesh(mesh_data)
    bmesh.ops.remove_doubles(shape, verts=shape.verts, dist=MERGE_DISTANCE)
    bmesh.ops.dissolve_limit(
        shape, angle_limit=FLAT_ANGLE, verts=shape.verts, edges=shape.edges
    )
    shape.to_mesh(mesh_data)
    shape.free()


def thickness_of(mesh_data):
    points = vertex_positions(mesh_data)
    return float((points.max(axis=0) - points.min(axis=0)).min())


def vertex_positions(mesh_data):
    values = numpy.empty(len(mesh_data.vertices) * 3)
    mesh_data.vertices.foreach_get("co", values)
    return values.reshape(-1, 3)


def temporary_object_with(mesh_data):
    temporary_object = bpy.data.objects.new("refino", mesh_data)
    bpy.context.scene.collection.objects.link(temporary_object)
    return temporary_object


def mesh_after_modifiers(temporary_object):
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = temporary_object.evaluated_get(depsgraph)
    return bpy.data.meshes.new_from_object(evaluated, depsgraph=depsgraph)


def smooth_except_sharp_edges(mesh_data):
    mesh_data.shade_smooth()
    mesh_data.set_sharp_from_angle(angle=SHARP_ANGLE)


def smoothed(mesh_data):
    merge_repeated_points(mesh_data)
    smooth_except_sharp_edges(mesh_data)
    return mesh_data


def beveled(mesh_data):
    thickness = thickness_of(mesh_data)
    clean_mesh(mesh_data)
    smooth_except_sharp_edges(mesh_data)
    if thickness < THINNEST_BEVELED_PART:
        return mesh_data
    temporary_object = temporary_object_with(mesh_data)
    bevel = temporary_object.modifiers.new("cantos", "BEVEL")
    bevel.limit_method = "ANGLE"
    bevel.angle_limit = SHARP_ANGLE
    bevel.width = min(LARGEST_BEVEL, thickness * BEVEL_SHARE_OF_THICKNESS)
    bevel.segments = 2
    bevel.use_clamp_overlap = True
    bevel.harden_normals = True
    result = mesh_after_modifiers(temporary_object)
    bpy.data.objects.remove(temporary_object)
    paint_edge_wear(result)
    return result


def paint_edge_wear(mesh_data):
    shape = bmesh.new()
    shape.from_mesh(mesh_data)
    brightness = []
    for vertex in shape.verts:
        angles = [edge.calc_face_angle_signed(0.0) for edge in vertex.link_edges]
        sharpest = max(angles, default=0.0)
        wear = (sharpest - WEAR_STARTS_AT) / (WEAR_IS_FULL_AT - WEAR_STARTS_AT)
        brightness.append(1.0 - min(max(wear, 0.0), 1.0))
    shape.free()
    colors = mesh_data.color_attributes.new("desgaste", "FLOAT_COLOR", "POINT")
    values = numpy.repeat(numpy.array(brightness), 4)
    values[3::4] = 1.0
    colors.data.foreach_set("color", values)
    mesh_data.color_attributes.active_color = colors


def carved(mesh_data):
    clean_mesh(mesh_data)
    temporary_object = temporary_object_with(mesh_data)
    remesh = temporary_object.modifiers.new("bloco", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = CARVING_VOXEL
    dense = mesh_after_modifiers(temporary_object)
    sand_down(dense)
    temporary_object.modifiers.clear()
    temporary_object.data = dense
    decimate = temporary_object.modifiers.new("reduz", "DECIMATE")
    decimate.ratio = min(1.0, CARVED_TRIANGLES / (2.0 * len(dense.polygons)))
    result = mesh_after_modifiers(temporary_object)
    bpy.data.objects.remove(temporary_object)
    result.shade_smooth()
    result.set_sharp_from_angle(angle=math.radians(55.0))
    return result


def sand_down(mesh_data):
    points = vertex_positions(mesh_data)
    edges = numpy.empty(len(mesh_data.edges) * 2, dtype=numpy.int64)
    mesh_data.edges.foreach_get("vertices", edges)
    edges = edges.reshape(-1, 2)
    neighbors = numpy.bincount(edges.ravel(), minlength=len(points))[:, None]
    along = points[:, 1]
    distance_to_end = numpy.minimum(along - along.min(), along.max() - along)
    freedom = numpy.clip(distance_to_end / CARVING_KEEPS_ENDS, 0.0, 1.0)[:, None]
    for _ in range(CARVING_ROUNDS):
        for strength in (0.6, -0.5):
            total = numpy.zeros_like(points)
            numpy.add.at(total, edges[:, 0], points[edges[:, 1]])
            numpy.add.at(total, edges[:, 1], points[edges[:, 0]])
            points += (total / neighbors - points) * strength * freedom
    mesh_data.vertices.foreach_set("co", points.ravel())
    mesh_data.update()


def update_moved_paths():
    for blender_object in bpy.data.objects:
        for key, value in list(blender_object.items()):
            if isinstance(value, str) and OLD_WEAPONS_FOLDER in value:
                blender_object[key] = value.replace(OLD_WEAPONS_FOLDER, WEAPONS_FOLDER)


def round_scope_neck(mesh_data):
    for vertex in mesh_data.vertices:
        if abs(vertex.co.y - SCOPE_NECK_ALONG) > SAME_PLACE:
            continue
        height = vertex.co.z - SCOPE_AXIS_HEIGHT
        radius = math.hypot(vertex.co.x, height)
        round_radius = SCOPE_NECK_INSIDE
        if radius > (SCOPE_NECK_INSIDE + SCOPE_NECK_OUTSIDE) / 2.0:
            round_radius = SCOPE_NECK_OUTSIDE
        vertex.co.x *= round_radius / radius
        vertex.co.z = SCOPE_AXIS_HEIGHT + height * round_radius / radius


def rebuild_scope_bell(mesh_data):
    shape = bmesh.new()
    shape.from_mesh(mesh_data)
    old_cone = [face for face in shape.faces if joins_neck_to_bell(face)]
    bmesh.ops.delete(shape, geom=old_cone, context="FACES")
    add_cone_wall(shape, SCOPE_NECK_OUTSIDE, SCOPE_BELL_OUTSIDE, 1.0)
    add_cone_wall(shape, SCOPE_NECK_INSIDE, SCOPE_BELL_INSIDE, -1.0)
    shape.to_mesh(mesh_data)
    shape.free()


def joins_neck_to_bell(face):
    places = [vertex.co.y for vertex in face.verts]
    starts_at_neck = abs(min(places) - SCOPE_NECK_ALONG) < SAME_PLACE
    ends_at_bell = abs(max(places) - SCOPE_BELL_ALONG) < SAME_PLACE
    return starts_at_neck and ends_at_bell


def add_cone_wall(shape, neck_radius, bell_radius, facing):
    neck = add_scope_ring(shape, neck_radius, SCOPE_NECK_ALONG)
    bell = add_scope_ring(shape, bell_radius, SCOPE_BELL_ALONG)
    for index in range(SCOPE_SEGMENTS):
        following = (index + 1) % SCOPE_SEGMENTS
        face = shape.faces.new((neck[index], neck[following], bell[following], bell[index]))
        face.normal_update()
        center = face.calc_center_median()
        outward = face.normal.x * center.x + face.normal.z * (center.z - SCOPE_AXIS_HEIGHT)
        if outward * facing < 0.0:
            face.normal_flip()


def add_scope_ring(shape, radius, along):
    ring = []
    for index in range(SCOPE_SEGMENTS):
        angle = 2.0 * math.pi * index / SCOPE_SEGMENTS
        height = SCOPE_AXIS_HEIGHT + radius * math.sin(angle)
        ring.append(shape.verts.new((radius * math.cos(angle), along, height)))
    return ring


def refine(blender_object):
    original = blender_object.data
    part_name = Path(blender_object["godot_mesh"]).stem
    if part_name in UNTOUCHED_PARTS or original.get(REFINED_MARK):
        return False
    if part_name == SCOPE_PART:
        round_scope_neck(original)
        rebuild_scope_bell(original)
    if part_name in CARVED_PARTS:
        result = carved(original.copy())
    elif part_name in SMOOTHED_PARTS:
        result = smoothed(original.copy())
    else:
        result = beveled(original.copy())
    result[REFINED_MARK] = True
    result.name = original.name
    original.user_remap(result)
    return True


def main():
    project_folder = Path(sys.argv[sys.argv.index("--") + 1])
    update_moved_paths()
    for mesh_res, blender_object in mesh_objects_by_file().items():
        if not refine(blender_object):
            continue
        export_local_mesh(blender_object, project_folder / mesh_res.replace("res://", ""))
        print("malha refinada:", mesh_res, len(blender_object.data.polygons), "faces")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_mainfile()


main()
