"""Prepara o poste de luz, os postes da rede eletrica e o asfalto do Poly Haven (tudo CC0).

blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/street/build_street.py -- <originais> <saida>
"""

import os
import shutil
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "..", "sunlit_forest"))

from mesh_arrays import build_object, decimate, export_glb, join, read_soup

SOURCE_FOLDER, OUTPUT_FOLDER = sys.argv[sys.argv.index("--") + 1 :]
LAMP = "street_lamp_01"
POLES = "modular_electricity_poles"
LAMP_TRIANGLES = 8000
SMALLEST_PIECE = 60
POLE_DETAIL = 0.3
POLE_PRESETS = {"pole_plain": "preset_02_", "pole_transformer": "preset_01_"}
TEXTURES = {
    "street_lamp_01/textures/street_lamp_01_%s_2k.jpg": "lamp",
    "modular_electricity_poles/textures/modular_electricity_poles_%s_1k.jpg": "pole_wood",
    "modular_electricity_poles/textures/modular_electricity_poles_pieces_%s_1k.jpg": "pole_pieces",
    "asphalt_04/asphalt_04_%s_2k.jpg": "asphalt",
}
MAPS = {"diff": "color", "nor_gl": "normal", "arm": "occlusion_roughness_metallic"}


def import_model(name, resolution):
    path = os.path.join(SOURCE_FOLDER, name, f"{name}_{resolution}.gltf")
    bpy.ops.import_scene.gltf(filepath=path)


def lamp_parts():
    mesh = bpy.data.objects[LAMP].data
    names = [slot.name for slot in mesh.materials]
    iron, _ = read_soup(mesh, names[0])
    glass, _ = read_soup(mesh, names[1])
    bulb, _ = read_soup(mesh, names[2])
    return [("lamp_iron", decimate(iron, LAMP_TRIANGLES)), ("lamp_glass", glass), ("lamp_bulb", bulb)]


def pole_parts(prefix):
    wood = []
    pieces = []
    pieces_found = [thing for thing in bpy.data.objects if thing.name.startswith(prefix)]
    middle = bpy.data.objects[prefix + "pole"].matrix_world.translation.copy()
    for thing in pieces_found:
        thing.data = thing.data.copy()
        thing.data.transform(thing.matrix_world)
        soup, _ = read_soup(thing.data)
        soup = soup.placed(offset=-middle)
        if thing.name == prefix + "pole":
            wood.append(soup)
        else:
            wanted = max(int(soup.triangle_count * POLE_DETAIL), SMALLEST_PIECE)
            pieces.append(decimate(soup, wanted))
    return [("pole_wood", join(wood)), ("pole_pieces", join(pieces))]


def copy_textures():
    folder = os.path.join(OUTPUT_FOLDER, "textures")
    os.makedirs(folder, exist_ok=True)
    for source, target in TEXTURES.items():
        for original, final in MAPS.items():
            path = os.path.join(SOURCE_FOLDER, source % original)
            shutil.copyfile(path, os.path.join(folder, f"{target}_{final}.jpg"))


bpy.ops.wm.read_factory_settings(use_empty=True)
import_model(LAMP, "2k")
import_model(POLES, "1k")
models = [build_object("lamp", lamp_parts())]
for model_name, preset in POLE_PRESETS.items():
    models.append(build_object(model_name, pole_parts(preset)))
export_glb(models, os.path.join(OUTPUT_FOLDER, "models", "street_props.glb"))
copy_textures()
