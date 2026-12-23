"""Prepara as texturas: folha com transparencia no PNG, casca e chao em JPG.

blender -b --factory-startup --disable-autoexec -P build_textures.py -- <pasta_dos_originais> <pasta_de_saida>
"""

import glob
import os
import sys

import bpy
import numpy as np

ARGUMENTS = sys.argv[sys.argv.index("--") + 1 :]
SOURCE_FOLDER, OUTPUT_FOLDER = ARGUMENTS[0], ARGUMENTS[1]
JPG_QUALITY = 88

LEAVES = {
    "pine_twig": ("pine_tree_01", "pine_tree_01_twig", 2048),
    "broadleaf_leaf": ("jacaranda_tree", "jacaranda_tree_leaves", 2048),
    "young_leaf": ("tree_small_02", "tree_small_02_leaves", 1024),
    "bush": ("shrub_02", "shrub_02", 1024),
    "leafy": ("shrub_01", "shrub_01", 2048),
    "nettle": ("nettle_plant", "nettle_plant", 1024),
    "fern": ("fern_02", "fern_02", 2048),
    "grass": ("grass_medium_01", "grass_medium_01", 2048),
    "blade": ("grass_medium_02", "grass_medium_02", 1024),
}
SOLIDS = {
    "pine_trunk_a": ("pine_tree_01", "pine_tree_01_trunk_a", 2048),
    "pine_trunk_b": ("pine_tree_01", "pine_tree_01_trunk_b", 2048),
    "pine_trunk_c": ("pine_tree_01", "pine_tree_01_trunk_c", 2048),
    "pine_bark": ("pine_tree_01", "pine_tree_01_bark", 1024),
    "broadleaf_trunk": ("jacaranda_tree", "jacaranda_tree_trunk", 2048),
    "broadleaf_branch": ("jacaranda_tree", "jacaranda_tree_branches", 1024),
    "young_trunk": ("tree_small_02", "tree_small_02", 1024),
    "young_branch": ("tree_small_02", "tree_small_02_branch", 512),
    "log": ("dead_tree_trunk_02", "dead_tree_trunk_02", 1024),
    "stump": ("tree_stump_01", "tree_stump_01", 1024),
    "roots": ("root_cluster_01", "root_cluster_01", 1024),
    "stick": ("dry_branches_medium_01", "dry_branches_medium_01", 512),
    "rock": ("rock_moss_set_01", "rock_moss_set_01", 1024),
}
GROUNDS = {
    "ground_plants": "brown_mud_leaves_01",
    "ground_mossy": "forrest_ground_01",
    "ground_leaves": "forest_leaves_03",
}


def read_pixels(path, size):
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    if image.size[0] != size:
        image.scale(size, size)
    pixels = np.empty(size * size * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(size, size, 4)


def write_pixels(pixels, name):
    height, width = pixels.shape[:2]
    image = bpy.data.images.new(name, width, height, alpha=True)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.clip(pixels, 0.0, 1.0).astype(np.float32).ravel())
    image.file_format = "PNG" if name.endswith(".png") else "JPEG"
    image.save(filepath=os.path.join(OUTPUT_FOLDER, name), quality=JPG_QUALITY)
    bpy.data.images.remove(image)


def find_map(asset, prefix, kind):
    pattern = os.path.join(SOURCE_FOLDER, asset, "textures", f"{prefix}_{kind}_2k.*")
    return glob.glob(pattern)[0]


def spread_leaf_color(color, alpha):
    """Pinta a parte transparente com a cor media da folha para nao sobrar borda preta."""
    solid = alpha > 0.5
    average = color[solid][:, :3].mean(axis=0)
    painted = color.copy()
    painted[alpha < 0.1, :3] = average
    return painted


def build_leaf(name, source):
    asset, prefix, size = source
    color = read_pixels(find_map(asset, prefix, "diff"), size)
    alpha = read_pixels(find_map(asset, prefix, "alpha"), size)[:, :, 0]
    color = spread_leaf_color(color, alpha)
    color[:, :, 3] = alpha
    write_pixels(color, f"{name}_color.png")
    normal = read_pixels(find_map(asset, prefix, "nor_gl"), min(size, 1024))
    write_pixels(normal, f"{name}_normal.jpg")


def build_solid(name, source):
    asset, prefix, size = source
    write_pixels(read_pixels(find_map(asset, prefix, "diff"), size), f"{name}_color.jpg")
    write_pixels(read_pixels(find_map(asset, prefix, "nor_gl"), size), f"{name}_normal.jpg")


def build_ground(name, folder):
    source = os.path.join(SOURCE_FOLDER, folder)
    color = read_pixels(os.path.join(source, "Diffuse.jpg"), 2048)
    write_pixels(color, f"{name}_color.jpg")
    write_pixels(read_pixels(os.path.join(source, "nor_gl.jpg"), 2048), f"{name}_normal.jpg")
    packed = read_pixels(os.path.join(source, "arm.jpg"), 1024)
    packed[:, :, 2] = read_pixels(os.path.join(source, "Displacement.jpg"), 1024)[:, :, 0]
    write_pixels(packed, f"{name}_occlusion_roughness_height.jpg")


for leaf_name, leaf_source in LEAVES.items():
    build_leaf(leaf_name, leaf_source)
for solid_name, solid_source in SOLIDS.items():
    build_solid(solid_name, solid_source)
for ground_name, ground_folder in GROUNDS.items():
    build_ground(ground_name, ground_folder)
