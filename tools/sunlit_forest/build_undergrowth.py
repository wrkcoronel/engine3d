"""Monta moitas, samambaias, capim, pedras e madeira morta a partir do Poly Haven (CC0).

blender -b --factory-startup --disable-autoexec -P build_undergrowth.py -- <pasta_dos_originais> <pasta_de_saida>
"""

import os
import sys

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from mesh_arrays import build_object, decimate, export_glb, join, read_soup

ARGUMENTS = sys.argv[sys.argv.index("--") + 1 :]
SOURCE_FOLDER, OUTPUT_FOLDER = ARGUMENTS[0], ARGUMENTS[1]
UPWARD_NORMAL_SHARE = 0.65

collected = {}


def open_source(asset):
    path = os.path.join(SOURCE_FOLDER, asset, f"{asset}_2k.blend")
    bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)


def soup_of(object_name):
    soup, _ = read_soup(bpy.data.objects[object_name].data)
    return soup


def shade_plant(soup):
    """Escurece perto do chao e vira as normais para cima, como o capim recebe luz."""
    top = np.percentile(soup.positions[:, 2], 98)
    height = np.clip(soup.positions[:, 2:3] / max(top, 0.01), 0.0, 1.0)
    soup.colors[:, 0:1] = 0.25 + 0.75 * height
    up = np.array([[0.0, 0.0, 1.0]], np.float32)
    soup.normals = soup.normals * (1.0 - UPWARD_NORMAL_SHARE) + up * UPWARD_NORMAL_SHARE
    return soup


def patch(object_names, amount, radius, scale_range, seed):
    """Junta varias plantas pequenas numa moita so."""
    random = np.random.default_rng(seed)
    sources = [soup_of(name) for name in object_names]
    placed = []
    for index in range(amount):
        angle = random.uniform(0.0, 2.0 * np.pi)
        distance = radius * np.sqrt(random.uniform(0.0, 1.0))
        offset = (np.cos(angle) * distance, np.sin(angle) * distance, 0.0)
        scale = random.uniform(*scale_range) * (1.0 - 0.3 * distance / radius)
        turn = random.uniform(0.0, 2.0 * np.pi)
        piece = sources[index % len(sources)].placed(offset, scale, turn)
        piece.colors[:, 1] = random.uniform(0.0, 1.0)
        placed.append(shade_plant(piece))
    return join(placed)


def remember(name, material, soup):
    collected[name] = (material, soup)


def collect_bushes():
    open_source("shrub_02")
    for letter in "abcd":
        for level, source_level in (("near", "LOD1"), ("mid", "LOD2")):
            soup = soup_of(f"shrub_02_{letter}_{source_level}")
            remember(f"bush_{letter}_{level}", "bush", shade_plant(soup))
    open_source("shrub_01")
    near = [f"shrub_01_{letter}_LOD2" for letter in "abcd"]
    far = [f"shrub_01_{letter}_LOD3" for letter in "abcd"]
    remember("leafy_a_near", "leafy", patch(near, 6, 0.45, (1.7, 2.6), 1))
    remember("leafy_a_mid", "leafy", patch(far, 3, 0.4, (1.9, 2.7), 1))
    remember("leafy_b_near", "leafy", patch(near, 4, 0.35, (1.3, 2.0), 2))
    remember("leafy_b_mid", "leafy", patch(far, 2, 0.3, (1.4, 2.1), 2))
    open_source("nettle_plant")
    near = ["nettle_plant_tall_a_LOD2", "nettle_plant_tall_b_LOD2", "nettle_plant_medium_a_LOD2"]
    far = [name.replace("LOD2", "LOD3") for name in near]
    remember("nettle_near", "nettle", patch(near, 6, 0.4, (2.0, 3.2), 3))
    remember("nettle_mid", "nettle", patch(far, 3, 0.35, (2.2, 3.4), 3))


def collect_ferns():
    open_source("fern_02")
    for letter in "bc":
        remember(f"fern_{letter}_near", "fern", shade_plant(soup_of(f"fern_02_{letter}")))
    for letter in "ad":
        soup = soup_of(f"fern_02_{letter}").placed(scale=1.6)
        remember(f"fern_{letter}_mid", "fern", shade_plant(soup))


def collect_grass():
    open_source("grass_medium_01")
    near = [f"grass_medium_01_tall_{letter}_LOD1" for letter in "abc"]
    near += ["grass_medium_01_mid_a_LOD2", "grass_medium_01_mid_b_LOD2"]
    far = [f"grass_medium_01_tall_{letter}_LOD2" for letter in "abc"]
    remember("grass_a_near", "grass", patch(near, 12, 0.6, (1.3, 2.1), 4))
    remember("grass_b_near", "grass", patch(near, 9, 0.5, (0.8, 1.5), 5))
    remember("grass_a_mid", "grass", patch(far, 8, 0.6, (1.5, 2.3), 4))
    open_source("grass_medium_02")
    names = ["grass_medium_02_e", "grass_medium_02_c", "grass_medium_02_a"]
    remember("blade_near", "blade", patch(names, 5, 0.4, (1.1, 1.8), 6))
    remember("blade_mid", "blade", patch(names[2:], 2, 0.4, (2.0, 3.0), 6))


def collect_solids():
    solids = (
        ("dead_tree_trunk_02", "dead_tree_trunk_02_LOD3", "log", 6000),
        ("tree_stump_01", "tree_stump_01", "stump", 4000),
        ("root_cluster_01", "root_cluster_01", "roots", 7000),
        ("dry_branches_medium_01", "dry_branches_medium_01_a", "stick_a", 700),
        ("dry_branches_medium_01", "dry_branches_medium_01_b", "stick_b", 500),
        ("rock_moss_set_01", "rock_moss_set_01_rock01", "rock_a", 2500),
        ("rock_moss_set_01", "rock_moss_set_01_rock04", "rock_b", 2500),
    )
    for asset, object_name, name, triangles in solids:
        open_source(asset)
        material = name.split("_")[0]
        remember(name, material, decimate(soup_of(object_name), triangles))


collect_bushes()
collect_ferns()
collect_grass()
collect_solids()
bpy.ops.wm.read_factory_settings(use_empty=True)
finished = [build_object(name, [part]) for name, part in collected.items()]
export_glb(finished, os.path.join(OUTPUT_FOLDER, "undergrowth.glb"))
