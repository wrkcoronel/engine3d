"""Esculpe os bracos do jogador e exporta malha, esqueleto e texturas.

blender -b --factory-startup --python-exit-code 1 -P tools/player_arms/build_player_arms.py -- <saida>
"""

import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "hunter")]

import hand_shape
import sleeve_shape
from arm_weights import hand_weights, limb_weights, smoothed
from distance_field import surface_mesh, without_crumbs
from fabric_texture import fabric
from hand_bake import bake
from hand_nails import build_nails

OUTPUT_FOLDER = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
HAND_STEP = 0.0009
SLEEVE_STEP = 0.0021
HAND_TRIANGLES = 15000
SLEEVE_TRIANGLES = 7000
TEXTURE_SIZE = 2048
FABRIC_SIZE = 512
APART = 0.2
SIDES = (("_D", 1.0), ("_E", -1.0))
MIRROR = np.array([-1.0, 1.0, 1.0])


def to_blender(points):
    points = np.asarray(points, float).reshape(-1, 3)
    return np.stack([points[:, 0], -points[:, 2], points[:, 1]], axis=1)


def from_blender(points):
    return np.stack([points[:, 0], points[:, 2], -points[:, 1]], axis=1)


def on_side(points, side):
    points = np.asarray(points, float)
    mirrored = points if side > 0.0 else points * MIRROR
    return mirrored + np.array([APART * side, 0.0, 0.0])


def read(collection, attribute, width, kind=np.float64):
    values = np.empty(len(collection) * width, kind)
    collection.foreach_get(attribute, values)
    return values.reshape(-1, width)


def sculpt(sculpture, low, high, step, triangles):
    vertices, faces = without_crumbs(*surface_mesh(*sculpture.grid(low, high, step), step), 0.05)
    mesh = bpy.data.meshes.new("bruto")
    mesh.from_pydata(to_blender(vertices).tolist(), [], faces.tolist())
    thing = bpy.data.objects.new("bruto", mesh)
    bpy.context.scene.collection.objects.link(thing)
    thing.modifiers.new("alisa", "SMOOTH").iterations = 2
    reducer = thing.modifiers.new("reduz", "DECIMATE")
    reducer.ratio = min(triangles / (len(faces) * 2), 1.0)
    reduced = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    reduced.calc_loop_triangles()
    positions = from_blender(read(reduced.vertices, "co", 3))
    normals = from_blender(read(reduced.vertices, "normal", 3))
    corners = read(reduced.loop_triangles, "vertices", 3, np.int32)
    bpy.data.objects.remove(thing)
    return positions, normals, corners


def light_reach(sculpture, vertices, normals, reaches):
    light = np.ones(len(vertices))
    for reach, strength in reaches:
        open_space = sculpture.distance((vertices + normals * reach).astype(np.float32)) / reach
        light -= strength * (1.0 - np.clip(open_space, 0.0, 1.0))
    return np.clip(light, 0.08, 1.0)


def unwrap(positions, triangles):
    mesh = bpy.data.meshes.new("abre")
    mesh.from_pydata(to_blender(positions).tolist(), [], triangles.tolist())
    thing = bpy.data.objects.new("abre", mesh)
    bpy.context.scene.collection.objects.link(thing)
    bpy.context.view_layer.objects.active = thing
    thing.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(62.0), island_margin=0.004, correct_aspect=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    uvs = read(mesh.uv_layers.active.data, "uv", 2)
    bpy.data.objects.remove(thing)
    return uvs.reshape(-1, 3, 2)


def bone_table():
    """nome: (pai, inicio, fim, dorso) do braco direito."""
    wrist, elbow = np.zeros(3), np.array([0.0, 0.0, sleeve_shape.ELBOW])
    shoulder = np.array([0.0, 0.0, sleeve_shape.SHOULDER])
    halfway = elbow * 0.5
    up = hand_shape.UP
    bones = {
        "Braco": (None, shoulder, elbow, up),
        "Antebraco": ("Braco", elbow, halfway, up),
        "Torcao": ("Antebraco", halfway, wrist, up),
        "Mao": ("Torcao", wrist, np.array([0.0, 0.0, -0.09]), up),
    }
    for finger in hand_shape.FINGERS + [hand_shape.THUMB]:
        parent = "Mao"
        for bone in range(3):
            name = finger.name + str(bone + 1)
            bones[name] = (parent, finger.joints[bone], finger.joints[bone + 1], finger.dorsal[bone])
            parent = name
    return bones


def build_armature():
    data = bpy.data.armatures.new("Esqueleto")
    armature = bpy.data.objects.new("Esqueleto", data)
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for suffix, side in SIDES:
        for name, (parent, start, end, dorsal) in bone_table().items():
            bone = data.edit_bones.new(name + suffix)
            bone.head = to_blender(on_side(start, side))[0]
            bone.tail = to_blender(on_side(end, side))[0]
            upward = dorsal if side > 0.0 else dorsal * MIRROR
            bone.align_roll(Vector(to_blender(upward)[0]))
            if parent is not None:
                bone.parent = data.edit_bones[parent + suffix]
    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


def both_sides(positions, faces, rows):
    """Espelha a peca e inverte a volta das faces do lado esquerdo."""
    places = np.concatenate([on_side(positions, side) for _, side in SIDES])
    whole = [tuple(map(int, face)) for face in faces]
    whole += [tuple(int(corner) + len(positions) for corner in face[::-1]) for face in faces]
    weights = []
    for suffix, _ in SIDES:
        weights += [{name + suffix: share for name, share in row.items()} for row in rows]
    return places, whole, weights


def build_skin(name, armature, positions, faces, weights, uv_layers, shade=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(positions).tolist(), [], faces)
    mesh.materials.append(bpy.data.materials.new(name))
    for layer_name, values in uv_layers:
        layer = mesh.uv_layers.new(name=layer_name)
        layer.data.foreach_set("uv", np.asarray(values, np.float32).ravel())
    if shade is not None:
        colors = np.stack([shade, shade, shade, np.ones(len(shade))], axis=1)
        layer = mesh.color_attributes.new("Luz", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", colors.astype(np.float32).ravel())
        mesh.color_attributes.active_color = layer
    mesh.shade_smooth()
    skin = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(skin)
    groups = {}
    for index, row in enumerate(weights):
        for bone, weight in row.items():
            if bone not in groups:
                groups[bone] = skin.vertex_groups.new(name=bone)
            groups[bone].add([index], weight, "REPLACE")
    skin.parent = armature
    skin.modifiers.new("Esqueleto", "ARMATURE").object = armature
    print("MALHA", name, len(positions), "vertices", sum(len(face) - 2 for face in faces), "triangulos")


def per_corner(values, faces):
    return np.concatenate([values[list(face)] for face in faces])


def add_hands(armature):
    hand = hand_shape.Hand()
    positions, normals, triangles = sculpt(hand, hand_shape.LOW, hand_shape.HIGH, HAND_STEP, HAND_TRIANGLES)
    uvs = unwrap(positions, triangles)
    light = light_reach(hand, positions, normals, ((0.004, 0.45), (0.012, 0.35), (0.030, 0.25)))
    save_textures(bake(TEXTURE_SIZE, positions, normals, light, triangles, uvs))
    rows = smoothed(hand_weights(positions), triangles)
    corner_uvs = np.concatenate([uvs, uvs[:, ::-1]]).reshape(-1, 2)
    build_skin("Pele", armature, *both_sides(positions, triangles, rows), [("UVMap", corner_uvs)])
    nails, quads, nail_uvs, bones = build_nails(hand)
    places, faces, weights = both_sides(nails, quads, [{bone: 1.0} for bone in bones])
    nail_corners = per_corner(np.concatenate([nail_uvs, nail_uvs]), faces)
    build_skin("Unhas", armature, places, faces, weights, [("UVMap", nail_corners)])


def add_sleeves(armature):
    sleeve = sleeve_shape.Sleeve()
    positions, normals, triangles = sculpt(sleeve, sleeve_shape.LOW, sleeve_shape.HIGH, SLEEVE_STEP, SLEEVE_TRIANGLES)
    light = light_reach(sleeve, positions, normals, ((0.004, 0.4), (0.012, 0.4), (0.03, 0.3)))
    weights = limb_weights(positions)
    weights["Torcao"] = weights["Torcao"] + weights.pop("Mao")
    places, faces, rows = both_sides(positions, triangles, smoothed(weights, triangles))
    rest = np.concatenate([positions, positions])
    first = per_corner(rest[:, :2], faces)
    second = per_corner(np.stack([rest[:, 2], np.zeros(len(rest))], axis=1), faces)
    layers = [("UVMap", first), ("Altura", second)]
    build_skin("Manga", armature, places, faces, rows, layers, np.concatenate([light, light]))


def save_textures(pictures):
    folder = os.path.join(OUTPUT_FOLDER, "textures")
    os.makedirs(folder, exist_ok=True)
    for name, picture in pictures.items():
        size = picture.shape[0]
        image = bpy.data.images.new(name, size, size)
        opaque = np.ones((size, size, 4), np.float32)
        opaque[..., :3] = picture
        image.pixels.foreach_set(opaque.ravel())
        if name == "hand_masks":
            image.scale(size // 2, size // 2)
        image.file_format = "JPEG"
        image.save(filepath=os.path.join(folder, name + ".jpg"), quality=94)


bpy.ops.wm.read_factory_settings(use_empty=True)
skeleton = build_armature()
add_hands(skeleton)
add_sleeves(skeleton)
save_textures({"sleeve_fabric": fabric(FABRIC_SIZE)})
for thing in list(bpy.data.objects):
    thing.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(OUTPUT_FOLDER, "player_arms.glb"),
    export_format="GLB",
    export_yup=True,
    export_animations=False,
    export_vertex_color="ACTIVE",
    export_image_format="NONE",
)
