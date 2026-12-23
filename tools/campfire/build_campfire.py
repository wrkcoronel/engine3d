"""Prepara a fogueira: pedras e lenha do Poly Haven e fogo da Unity Labs Paris (tudo CC0).

blender -b --factory-startup --disable-autoexec -P build_campfire.py -- <originais> <pasta_do_fogo> <saida>
"""

import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "..", "sunlit_forest"))

from mesh_arrays import build_object, decimate, export_glb, read_soup

ARGUMENTS = sys.argv[sys.argv.index("--") + 1 :]
SOURCE_FOLDER, FIRE_FOLDER, OUTPUT_FOLDER = ARGUMENTS
FIRE_SHEETS = {
    "flame_sheet.png": "SmallFlame01/SmallFlame01_16x4.tga",
    "tall_flame_sheet.png": "Flame03/Flame03_16x4.tga",
    "smoke_sheet.png": "WispySmoke01/WispySmoke01_8x8.tga",
}
SURFACES = {"fire_pit": "stone_fire_pit", "firewood": "dead_tree_trunk"}


def soup_from(asset, object_name):
    path = os.path.join(SOURCE_FOLDER, asset, f"{asset}_2k.blend")
    bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)
    soup, _ = read_soup(bpy.data.objects[object_name].data)
    return soup


def centered(soup):
    middle = (soup.positions.min(axis=0) + soup.positions.max(axis=0)) * 0.5
    soup.positions = soup.positions - middle
    return soup


def save_image(path, name, size=None):
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "CHANNEL_PACKED"
    if size is not None:
        image.scale(size, size)
    pixels = np.empty(image.size[0] * image.size[1] * 4, np.float32)
    image.pixels.foreach_get(pixels)
    if "flame" in name:
        pixels[3::4] = 1.0
    copy = bpy.data.images.new(name, image.size[0], image.size[1], alpha=True)
    copy.colorspace_settings.name = "Non-Color"
    copy.alpha_mode = "CHANNEL_PACKED"
    copy.pixels.foreach_set(np.clip(pixels, 0.0, 1.0))
    copy.file_format = "PNG" if name.endswith(".png") else "JPEG"
    copy.save(filepath=os.path.join(OUTPUT_FOLDER, "textures", name), quality=90)


pit = soup_from("stone_fire_pit", "stone_fire_pit")
trunk = centered(decimate(soup_from("dead_tree_trunk", "dead_tree_trunk"), 5000))
thin_trunk = decimate(trunk, 1600)
coal = decimate(soup_from("rock_moss_set_01", "rock_moss_set_01_rock04"), 90)
coal = centered(coal)
coal.positions = coal.positions / np.abs(coal.positions).max()
bpy.ops.wm.read_factory_settings(use_empty=True)
finished = [
    build_object("fire_pit", [("fire_pit", pit)]),
    build_object("bench_log", [("firewood", trunk)]),
    build_object("firewood", [("firewood", thin_trunk)]),
    build_object("coal", [("coal", coal)]),
]
export_glb(finished, os.path.join(OUTPUT_FOLDER, "models", "campfire.glb"))
for sheet_name, sheet_path in FIRE_SHEETS.items():
    save_image(os.path.join(FIRE_FOLDER, sheet_path), sheet_name)
for surface, asset in SURFACES.items():
    folder = os.path.join(SOURCE_FOLDER, asset, "textures")
    save_image(os.path.join(folder, f"{asset}_diff_2k.jpg"), f"{surface}_color.jpg", 1024)
    save_image(os.path.join(folder, f"{asset}_nor_gl_2k.exr"), f"{surface}_normal.jpg", 1024)
burned = os.path.join(SOURCE_FOLDER, "burned_ground_01")
save_image(os.path.join(burned, "diff.jpg"), "burned_ground_color.jpg", 1024)
