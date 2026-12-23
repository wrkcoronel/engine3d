"""Monta as arvores do jogo a partir dos .blend do Poly Haven (CC0).

blender -b --factory-startup --disable-autoexec -P build_trees.py -- <pasta_dos_originais> <pasta_de_saida> [pine|broadleaf|young]
"""

import os
import sys

import bpy
import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import foliage
from mesh_arrays import (
    build_object,
    component_of_triangles,
    decimate,
    export_glb,
    keep_triangles,
    read_soup,
)

ARGUMENTS = sys.argv[sys.argv.index("--") + 1 :]
SOURCE_FOLDER, OUTPUT_FOLDER = ARGUMENTS[0], ARGUMENTS[1]
WANTED_TREES = ARGUMENTS[2:] or ["pine", "broadleaf", "young"]


def open_source(asset):
    path = os.path.join(SOURCE_FOLDER, asset, f"{asset}_2k.blend")
    bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)


def build_leaves(mesh, material, max_triangles, cards, growth, shape):
    """shape: "original" guarda a folha recortada; "bent" e "flat" trocam por retangulos."""
    soup, corners = read_soup(mesh, material)
    soup, component = foliage.split_cards(soup, corners, max_triangles)
    soup, component, area_factor = foliage.thin_out(soup, component, cards, seed=3)
    if shape != "original":
        soup, component = foliage.flatten_to_quads(soup, component, shape == "bent")
    soup = foliage.enlarge(soup, component, 1.0 + (area_factor - 1.0) * growth)
    return foliage.shade_crown(soup, component)


def biggest_pieces(mesh, material, amount):
    """Fica com os galhos mais compridos, sem mexer na forma deles."""
    soup, corners = read_soup(mesh, material)
    component = component_of_triangles(corners)
    corner_component = np.repeat(component, 3)
    piece_count = component.max() + 1
    low = np.full((piece_count, 3), np.inf)
    high = np.full((piece_count, 3), -np.inf)
    np.minimum.at(low, corner_component, soup.positions)
    np.maximum.at(high, corner_component, soup.positions)
    lengths = np.linalg.norm(high - low, axis=1)
    chosen = np.zeros(piece_count, bool)
    chosen[np.argsort(lengths)[-amount:]] = True
    return keep_triangles(soup, chosen[component])


def build_pine(letter):
    open_source("pine_tree_01")
    mesh = bpy.data.objects[f"pine_tree_01_{letter}_LOD2"].data
    trunk, _ = read_soup(mesh, f"pine_tree_01_trunk_{letter}")
    dead, _ = read_soup(mesh, "pine_tree_01_dead_branches")
    twig, bark = "pine_tree_01_twig", "pine_tree_01_bark"
    limbs = biggest_pieces(mesh, bark, 190)
    near = [
        (f"pine_trunk_{letter}", decimate(trunk, 6500)),
        ("pine_bark", decimate(limbs, limbs.triangle_count // 2)),
        ("pine_dead", decimate(dead, 2400)),
        ("pine_twig", build_leaves(mesh, twig, 16, 3800, 0.8, "original")),
    ]
    mid = [
        (f"pine_trunk_{letter}", decimate(trunk, 700)),
        ("pine_bark", decimate(biggest_pieces(mesh, bark, 55), 1700)),
        ("pine_twig", build_leaves(mesh, twig, 16, 4300, 0.62, "flat")),
    ]
    far = [
        (f"pine_trunk_{letter}", decimate(trunk, 250)),
        ("pine_twig", build_leaves(mesh, twig, 16, 900, 0.85, "flat")),
    ]
    export_levels(f"pine_{letter}", near, mid, far)


def build_broadleaf():
    open_source("jacaranda_tree")
    mesh = bpy.data.objects["jacaranda_tree_LOD1"].data
    trunk, _ = read_soup(mesh, "jacaranda_tree_trunk")
    main_branch = biggest_pieces(mesh, "jacaranda_tree_branches", 1)
    leaf = "jacaranda_tree_leaves"
    near = [
        ("broadleaf_trunk", decimate(trunk, 8000)),
        ("broadleaf_branch", main_branch),
        ("broadleaf_leaf", build_leaves(mesh, leaf, 60, 12000, 0.22, "bent")),
    ]
    mid = [
        ("broadleaf_trunk", decimate(trunk, 1500)),
        ("broadleaf_branch", decimate(main_branch, 9000)),
        ("broadleaf_leaf", build_leaves(mesh, leaf, 60, 10000, 0.28, "flat")),
    ]
    far = [
        ("broadleaf_trunk", decimate(trunk, 500)),
        ("broadleaf_leaf", build_leaves(mesh, leaf, 60, 2400, 0.55, "flat")),
    ]
    export_levels("broadleaf", near, mid, far)


def build_young_tree():
    open_source("tree_small_02")
    mesh = bpy.data.objects["tree_small_02_LOD1"].data
    trunk, _ = read_soup(mesh, "tree_small_02_trunk")
    branches = biggest_pieces(mesh, "tree_small_02_branches", 60)
    leaf = "tree_small_02_leaves"
    near = [
        ("young_trunk", decimate(trunk, 3500)),
        ("young_branch", branches),
        ("young_leaf", build_leaves(mesh, leaf, 80, 6000, 0.7, "bent")),
    ]
    mid = [
        ("young_trunk", decimate(trunk, 800)),
        ("young_leaf", build_leaves(mesh, leaf, 80, 3600, 0.75, "flat")),
    ]
    far = [
        ("young_trunk", decimate(trunk, 250)),
        ("young_leaf", build_leaves(mesh, leaf, 80, 700, 0.65, "flat")),
    ]
    export_levels("young", near, mid, far)


def export_levels(name, near, mid, far):
    objects = [
        build_object(f"{name}_near", near),
        build_object(f"{name}_mid", mid),
        build_object(f"{name}_far", far),
    ]
    export_glb(objects, os.path.join(OUTPUT_FOLDER, f"{name}.glb"))


if "pine" in WANTED_TREES:
    for pine_letter in "abc":
        build_pine(pine_letter)
if "broadleaf" in WANTED_TREES:
    build_broadleaf()
if "young" in WANTED_TREES:
    build_young_tree()
