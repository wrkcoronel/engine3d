"""Esculpe o Hunter e exporta malha, esqueleto e pivos da animacao num glb.

blender -b --factory-startup --python-exit-code 1 -P tools/hunter/build_hunter.py -- <texturas_da_floresta> <saida>
"""

import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(HERE)

from distance_field import surface_mesh, union, without_crumbs
from hunter_details import Strips, add_fur, add_tube, add_vines
from hunter_shape import NEIGHBORS, PIVOTS, build_body
from hunter_skull import EYE, antler_lines, build_skull, place

FOREST_TEXTURES, OUTPUT_FOLDER = sys.argv[sys.argv.index("--") + 1 :]
BODY_STEP = 0.0058
SKULL_STEP = 0.0036
BODY_TRIANGLES = 46000
SKULL_TRIANGLES = 17000
BONE_PREFIX = "osso_"
SHARPNESS = 42.0
TEXTURES = {
    "pine_bark_color.jpg": "hunter_skin_color.jpg",
    "pine_bark_normal.jpg": "hunter_skin_normal.jpg",
    "ground_mossy_color.jpg": "hunter_moss_color.jpg",
}


def smoothstep(start, end, values):
    share = np.clip((values - start) / (end - start), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def to_blender(points):
    points = np.asarray(points, float).reshape(-1, 3)
    return np.stack([points[:, 0], -points[:, 2], points[:, 1]], axis=1)


def from_blender(points):
    return np.stack([points[:, 0], points[:, 2], -points[:, 1]], axis=1)


def sculpt(sculpture, low, high, step, triangles):
    vertices, faces = without_crumbs(*surface_mesh(*sculpture.grid(low, high, step), step))
    mesh = bpy.data.meshes.new("bruto")
    mesh.from_pydata(to_blender(vertices).tolist(), [], faces.tolist())
    thing = bpy.data.objects.new("bruto", mesh)
    bpy.context.scene.collection.objects.link(thing)
    modifier = thing.modifiers.new("reduz", "DECIMATE")
    modifier.ratio = min(triangles / (len(faces) * 2), 1.0)
    reduced = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    reduced.calc_loop_triangles()
    places = np.empty(len(reduced.vertices) * 3)
    normals = np.empty(len(reduced.vertices) * 3)
    corners = np.empty(len(reduced.loop_triangles) * 3, np.int32)
    reduced.vertices.foreach_get("co", places)
    reduced.vertices.foreach_get("normal", normals)
    reduced.loop_triangles.foreach_get("vertices", corners)
    bpy.data.objects.remove(thing)
    result = from_blender(places.reshape(-1, 3)), from_blender(normals.reshape(-1, 3))
    return (*result, corners.reshape(-1, 3))


def torn_open(body, vertices):
    """So perto dos rasgos o osso aparece; no resto ele so marca a pele."""
    near_tear = 1.0 - smoothstep(0.0, 0.035, union(body.carve_flesh, vertices.astype(np.float32)))
    worn = body.noise.at((vertices * 13.0).astype(np.float32))
    return np.maximum(near_tear, smoothstep(0.42, 0.6, worn) * 0.8)


def surface_colors(sculpture, vertices, normals, horn, exposed):
    """Vermelho: luz que chega; verde: musgo; azul: osso; alfa: chifre e garra."""
    light = np.ones(len(vertices))
    for reach, strength in ((0.012, 0.5), (0.035, 0.5), (0.09, 0.45)):
        open_space = sculpture.distance((vertices + normals * reach).astype(np.float32)) / reach
        light -= strength * (1.0 - np.clip(open_space, 0.0, 1.0)) * 0.72
    flesh, bone = sculpture.layers(vertices.astype(np.float32))
    bony = smoothstep(-0.004, 0.005, flesh - bone) * np.maximum(exposed, horn)
    patches = sculpture.noise.at((vertices * 7.0).astype(np.float32)) * 0.5 + 0.5
    upward = np.clip(normals[:, 1] * 0.8 + normals[:, 2] * 0.45, 0.0, 1.0)
    moss = smoothstep(0.42, 0.78, patches * 0.62 + upward * 0.5) * (1.0 - bony * 0.55)
    return np.stack([np.clip(light, 0.05, 1.0), moss, bony, horn * bony], axis=1)


def body_weights(body, vertices):
    parts = list(NEIGHBORS)
    distances = np.full((len(vertices), len(parts)), 9.0)
    for column, part in enumerate(parts):
        shapes = [shape for shape in body.flesh + body.bone if shape.part == part]
        if shapes:
            distances[:, column] = union(shapes, vertices.astype(np.float32))
    strongest = distances.argmin(axis=1)
    weights = np.exp(-(distances - distances.min(axis=1, keepdims=True)) * SHARPNESS)
    for column, part in enumerate(parts):
        allowed = [parts.index(name) for name in NEIGHBORS[part]] + [column]
        blocked = np.setdiff1d(np.arange(len(parts)), allowed)
        weights[np.ix_(strongest == column, blocked)] = 0.0
    hips, trunk, head = (parts.index(name) for name in ("Bacia", "Torso", "Cabeca"))
    core = weights[:, hips] + weights[:, trunk]
    rise = smoothstep(1.7, 2.02, vertices[:, 1])
    weights[:, hips], weights[:, trunk] = core * (1.0 - rise), core * rise
    lift = smoothstep(2.88, 3.16, vertices[:, 1])
    weights[:, head] = weights[:, trunk] * lift
    weights[:, trunk] *= 1.0 - lift
    weights /= weights.sum(axis=1, keepdims=True)
    return [
        {parts[column]: row[column] for column in np.argsort(row)[-4:] if row[column] > 0.01}
        for row in weights
    ]


def build_armature():
    data = bpy.data.armatures.new("Esqueleto")
    armature = bpy.data.objects.new("Esqueleto", data)
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    places = {name: pivot[1] for name, pivot in PIVOTS.items()}
    places["Bacia"] = (0.0, 0.0, 0.0)
    for name, position in places.items():
        bone = data.edit_bones.new(BONE_PREFIX + name)
        bone.head = to_blender(position)[0]
        bone.tail = bone.head + type(bone.head)((0.0, 0.0, 0.1))
    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


def build_pivots():
    pivots = {}
    for name, (parent, position) in PIVOTS.items():
        pivot = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(pivot)
        origin = np.asarray(position, float)
        if parent is not None:
            pivot.parent = pivots[parent]
            origin = origin - np.asarray(PIVOTS[parent][1])
        pivot.location = to_blender(origin)[0]
        pivots[name] = pivot
    return pivots


def build_skin(name, armature, material, positions, faces, uvs, second_uvs, colors, weights):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(positions).tolist(), [], [tuple(map(int, face)) for face in faces])
    mesh.materials.append(bpy.data.materials.new(material))
    corner_vertices = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", corner_vertices)
    for layer_name, values in (("UVMap", uvs), ("Altura", second_uvs)):
        layer = mesh.uv_layers.new(name=layer_name)
        layer.data.foreach_set("uv", np.asarray(values, np.float32)[corner_vertices].ravel())
    shade = mesh.color_attributes.new("Mascaras", "FLOAT_COLOR", "POINT")
    shade.data.foreach_set("color", np.asarray(colors, np.float32).ravel())
    mesh.color_attributes.active_color = shade
    mesh.shade_smooth()
    skin = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(skin)
    groups = {}
    for index, row in enumerate(weights):
        for part, weight in row.items():
            if part not in groups:
                groups[part] = skin.vertex_groups.new(name=BONE_PREFIX + part)
            groups[part].add([index], float(weight), "REPLACE")
    skin.parent = armature
    skin.modifiers.new("Esqueleto", "ARMATURE").object = armature
    print("MALHA", name, len(positions), "vertices", len(faces), "faces")


def build_eyes(pivots):
    material = bpy.data.materials.new("Olhos")
    for name, side in (("OlhoDireito", 1.0), ("OlhoEsquerdo", -1.0)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.0135)
        eye = bpy.context.object
        eye.name = name
        eye.data.name = name
        eye.data.materials.append(material)
        eye.parent = pivots["Cabeca"]
        position = place(EYE[0], EYE[1] * side, EYE[2]) - np.array(PIVOTS["Cabeca"][1])
        eye.location = to_blender(position)[0]


def rest_uvs(positions):
    positions = np.asarray(positions)
    return positions[:, :2], np.stack([positions[:, 2], np.zeros(len(positions))], axis=1)


def add_hide(armature, body, skull):
    vertices, normals, faces = sculpt(body, (-0.85, 0.0, -0.46), (0.85, 3.25, 0.32), BODY_STEP, BODY_TRIANGLES)
    claws = np.maximum(vertices[:, 1] < 0.3, np.abs(vertices[:, 0]) > 0.5) * (vertices[:, 1] < 1.25)
    colors = surface_colors(body, vertices, normals, claws.astype(float), torn_open(body, vertices))
    weights = body_weights(body, vertices)
    head, head_normals, head_faces = sculpt(skull, (-0.16, 2.72, -0.42), (0.16, 3.5, 0.22), SKULL_STEP, SKULL_TRIANGLES)
    head_colors = surface_colors(skull, head, head_normals, np.zeros(len(head)), np.ones(len(head)))
    growth = Strips()
    on_head = {"Cabeca": 1.0}
    for points, radii in antler_lines():
        add_tube(growth, points, radii, 9, (0.95, 0.1, 1.0, 1.0), [on_head] * len(points), skull.noise)
    add_vines(growth, body, vertices, weights)
    start_head = len(vertices)
    start_growth = start_head + len(head)
    positions = np.concatenate([vertices, head, np.array(growth.positions)])
    whole_faces = [tuple(face) for face in faces]
    whole_faces += [tuple(face + start_head) for face in head_faces]
    whole_faces += [tuple(corner + start_growth for corner in face) for face in growth.faces]
    masks = np.concatenate([colors, head_colors, np.array(growth.colors)])
    whole_weights = weights + [on_head] * len(head) + growth.weights
    build_skin("Corpo", armature, "Couro", positions, whole_faces, *rest_uvs(positions), masks, whole_weights)
    return vertices, normals, weights


def add_shag(armature, vertices, normals, weights):
    x, y, z = np.abs(vertices[:, 0]), vertices[:, 1], vertices[:, 2]
    mane = smoothstep(2.35, 2.75, y) * smoothstep(0.0, 0.1, z)
    shoulders = smoothstep(2.5, 2.66, y) * smoothstep(0.22, 0.36, x)
    forearms = smoothstep(1.3, 1.45, y) * (1.0 - smoothstep(1.85, 2.0, y)) * (x > 0.45) * 0.4
    hips = np.exp(-(((y - 1.72) / 0.09) ** 2)) * 0.55
    shins = np.exp(-(((y - 0.5) / 0.2) ** 2)) * smoothstep(-0.02, 0.03, z) * 0.35
    chance = mane + shoulders + forearms + hips + shins + 1e-6
    fur = Strips()
    add_fur(fur, vertices, normals, weights, chance, np.random.default_rng(3))
    second = np.zeros((len(fur.positions), 2))
    build_skin("Pelagem", armature, "Pelo", fur.positions, fur.faces, fur.uvs, second, fur.colors, fur.weights)


def copy_textures():
    folder = os.path.join(os.path.abspath(OUTPUT_FOLDER), "textures")
    os.makedirs(folder, exist_ok=True)
    for source, target in TEXTURES.items():
        image = bpy.data.images.load(os.path.abspath(os.path.join(FOREST_TEXTURES, source)))
        image.scale(1024, 1024)
        image.file_format = "JPEG"
        image.save(filepath=os.path.join(folder, target), quality=92)


bpy.ops.wm.read_factory_settings(use_empty=True)
skeleton = build_armature()
hide = add_hide(skeleton, build_body(), build_skull())
add_shag(skeleton, *hide)
build_eyes(build_pivots())
copy_textures()
for thing in list(bpy.data.objects):
    thing.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(os.path.abspath(OUTPUT_FOLDER), "hunter.glb"),
    export_format="GLB",
    export_yup=True,
    export_animations=False,
    export_vertex_color="ACTIVE",
    export_image_format="NONE",
)
