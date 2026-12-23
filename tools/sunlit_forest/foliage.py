"""Reducao de copa: guarda parte das folhas, aumenta as que ficam e escurece o miolo."""

import numpy as np

from mesh_arrays import TriangleSoup, component_of_triangles, keep_triangles

OUTWARD_NORMAL_SHARE = 0.6
DARKEST_CORE = 0.3


def split_cards(soup, corner_vertices, max_triangles):
    """Descarta pinha e galho pesado, que nao aparecem de longe."""
    component = component_of_triangles(corner_vertices)
    sizes = np.bincount(component)
    light = sizes[component] <= max_triangles
    kept = keep_triangles(soup, light)
    _, renumbered = np.unique(component[light], return_inverse=True)
    return kept, renumbered


def thin_out(soup, component, wanted_cards, seed):
    """Sorteia as folhas que ficam. A area total da copa continua parecida."""
    card_count = component.max() + 1
    if wanted_cards >= card_count:
        return soup, component, 1.0
    random = np.random.default_rng(seed)
    chosen = np.zeros(card_count, bool)
    chosen[random.choice(card_count, wanted_cards, replace=False)] = True
    mask = chosen[component]
    _, renumbered = np.unique(component[mask], return_inverse=True)
    return keep_triangles(soup, mask), renumbered, np.sqrt(card_count / wanted_cards)


def _means(values, group, group_count):
    totals = np.zeros((group_count, values.shape[1]), np.float64)
    np.add.at(totals, group, values)
    amounts = np.bincount(group, minlength=group_count)[:, None]
    return totals / amounts


def enlarge(soup, component, factor):
    corner_component = np.repeat(component, 3)
    centers = _means(soup.positions, corner_component, component.max() + 1)
    middle = centers[corner_component]
    soup.positions = (middle + (soup.positions - middle) * factor).astype(np.float32)
    return soup


def flatten_to_quads(soup, component, bent):
    """Troca cada folha recortada por um retangulo (dobrado ao meio, se bent) com a mesma textura."""
    corner_component = np.repeat(component, 3)
    order = np.argsort(corner_component, kind="stable")
    limits = np.searchsorted(corner_component[order], np.arange(component.max() + 2))
    positions, uvs, normals = [], [], []
    pattern = [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4] if bent else [0, 2, 5, 0, 5, 3]
    for index in range(component.max() + 1):
        corners = order[limits[index] : limits[index + 1]]
        uv = soup.uvs[corners]
        low, high = uv.min(axis=0), uv.max(axis=0)
        size = np.maximum(high - low, 1e-6)
        if min(size) < 1e-4:
            continue
        local = (uv - low) / size
        long_axis = 0 if size[0] >= size[1] else 1
        along = local[:, long_axis]
        terms = np.column_stack([np.ones(len(local)), local[:, 0], local[:, 1], along * along])
        fit, _, rank, _ = np.linalg.lstsq(terms, soup.positions[corners], rcond=None)
        if rank < 3:
            continue
        if long_axis == 0:
            grid = np.array([[0, 0], [0.5, 0], [1, 0], [0, 1], [0.5, 1], [1, 1]], float)
        else:
            grid = np.array([[0, 0], [0, 0.5], [0, 1], [1, 0], [1, 0.5], [1, 1]], float)
        steps = grid[:, long_axis]
        grid_terms = np.column_stack([np.ones(6), grid[:, 0], grid[:, 1], steps * steps])
        points = grid_terms @ fit
        normal = soup.normals[corners].mean(axis=0)
        positions.append(points[pattern])
        uvs.append((low + grid * size)[pattern])
        normals.append(np.tile(normal, (len(pattern), 1)))
    flat = TriangleSoup(np.concatenate(positions), np.concatenate(uvs), np.concatenate(normals))
    return flat, np.repeat(np.arange(len(positions)), len(pattern) // 3)


def shade_crown(soup, component):
    """Vira as normais para fora da copa e grava a sombra do miolo na cor do vertice."""
    corner_component = np.repeat(component, 3)
    centers = _means(soup.positions, corner_component, component.max() + 1)
    low, high = np.percentile(centers, 2, axis=0), np.percentile(centers, 98, axis=0)
    crown_center = (low + high) * 0.5
    crown_size = np.maximum((high - low) * 0.5, 0.05)
    outward = (soup.positions - crown_center) / crown_size
    distance = np.linalg.norm(outward, axis=1, keepdims=True)
    outward = outward / np.maximum(distance, 1e-4)
    blended = soup.normals * (1.0 - OUTWARD_NORMAL_SHARE) + outward * OUTWARD_NORMAL_SHARE
    soup.normals = blended.astype(np.float32)
    openness = np.clip((distance - 0.3) / 0.7, 0.0, 1.0)
    height = np.clip(outward[:, 2:3] * 0.5 + 0.5, 0.0, 1.0)
    shade = DARKEST_CORE + (1.0 - DARKEST_CORE) * openness * (0.55 + 0.45 * height)
    soup.colors[:, 0:1] = shade
    generator = np.random.default_rng(5)
    soup.colors[:, 1] = generator.random(component.max() + 1)[corner_component]
    return soup
