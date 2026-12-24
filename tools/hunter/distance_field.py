"""Escultura por campo de distancia: volumes que se fundem, carne em volta do osso e a malha final."""

import numpy as np

FAR = 0.2
MARGIN = 0.07
BLOCK = 24


class Shape:
    def __init__(self, kind, part, blend, low, high, **values):
        self.kind = kind
        self.part = part
        self.blend = blend
        self.low = np.asarray(low, np.float32) - MARGIN
        self.high = np.asarray(high, np.float32) + MARGIN
        self.values = values

    def touches(self, low, high):
        return bool(np.all(self.low <= high) and np.all(self.high >= low))

    def distance(self, points):
        values = self.values
        if self.kind == "cone":
            axis = values["end"] - values["start"]
            along = np.clip((points - values["start"]) @ axis / (axis @ axis), 0.0, 1.0)
            nearest = values["start"] + along[:, None] * axis
            radius = values["thin"] + (values["thick"] - values["thin"]) * (1.0 - along)
            return np.linalg.norm(points - nearest, axis=1) - radius
        local = (points - values["center"]) @ values["turn"].T
        scaled = np.linalg.norm(local / values["radii"], axis=1)
        steep = np.linalg.norm(local / values["radii"] ** 2, axis=1)
        return scaled * (scaled - 1.0) / np.maximum(steep, 1e-6)


def cone(part, start, end, thick, thin, blend=0.03):
    start = np.asarray(start, np.float32)
    end = np.asarray(end, np.float32)
    widest = max(thick, thin)
    low = np.minimum(start, end) - widest
    high = np.maximum(start, end) + widest
    return Shape("cone", part, blend, low, high, start=start, end=end, thick=thick, thin=thin)


def ellipsoid(part, center, radii, blend=0.03, turn=None):
    center = np.asarray(center, np.float32)
    radii = np.asarray(radii, np.float32)
    turn = np.eye(3, dtype=np.float32) if turn is None else np.asarray(turn, np.float32)
    reach = radii.max()
    return Shape(
        "ellipsoid", part, blend, center - reach, center + reach, center=center, radii=radii, turn=turn
    )


def chain(part, points, radii, blend=0.03):
    shapes = []
    for index in range(len(points) - 1):
        ends = (points[index], points[index + 1])
        shapes.append(cone(part, *ends, radii[index], radii[index + 1], blend))
    return shapes


def soft_minimum(first, second, blend):
    share = np.clip(0.5 + 0.5 * (second - first) / blend, 0.0, 1.0)
    return second + (first - second) * share - blend * share * (1.0 - share)


def union(shapes, points):
    total = np.full(len(points), FAR, np.float32)
    for shape in shapes:
        total = soft_minimum(total, shape.distance(points), shape.blend)
    return total


class LatticeNoise:
    SIZE = 48

    def __init__(self, seed):
        self.lattice = np.random.default_rng(seed).random((self.SIZE,) * 3).astype(np.float32)

    def at(self, points):
        cell = np.floor(points).astype(np.int64)
        inside = points - cell
        inside = inside * inside * (3.0 - 2.0 * inside)
        total = np.zeros(len(points), np.float32)
        for corner in range(8):
            offset = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
            index = (cell + offset) % self.SIZE
            weight = np.prod(np.where(offset == 1, inside, 1.0 - inside), axis=1)
            total += self.lattice[index[:, 0], index[:, 1], index[:, 2]] * weight
        return total * 2.0 - 1.0


class Sculpture:
    """flesh e bone sao volumes; carve_flesh e carve_bone abrem buracos neles."""

    def __init__(self, seed):
        self.flesh = []
        self.bone = []
        self.carve_flesh = []
        self.carve_bone = []
        self.noise = LatticeNoise(seed)
        self.fiber_depth = 0.004
        self.lump_depth = 0.006
        self.hide_blend = 0.008

    def groups(self):
        return (self.flesh, self.bone, self.carve_flesh, self.carve_bone)

    def layers(self, points, chosen=None):
        flesh, bone, carve_flesh, carve_bone = chosen or self.groups()
        flesh_distance = union(flesh, points)
        lumps = self.noise.at(points * 11.0) * self.lump_depth
        fibers = self.noise.at(points * np.array([95.0, 9.0, 95.0], np.float32)) * self.fiber_depth
        flesh_distance = flesh_distance + lumps + fibers
        if carve_flesh:
            flesh_distance = -soft_minimum(-flesh_distance, union(carve_flesh, points), 0.02)
        bone_distance = union(bone, points) + self.noise.at(points * 28.0) * 0.0018
        if carve_bone:
            bone_distance = -soft_minimum(-bone_distance, union(carve_bone, points), 0.01)
        return flesh_distance, bone_distance

    def distance(self, points, chosen=None):
        flesh, bone = self.layers(points, chosen)
        return soft_minimum(flesh, bone, self.hide_blend)

    def grid(self, low, high, step):
        low = np.asarray(low, np.float32)
        counts = np.ceil((np.asarray(high) - low) / step).astype(int) + 1
        field = np.full(counts, FAR, np.float32)
        for first in np.ndindex(*(counts // BLOCK + 1)):
            start = np.array(first) * BLOCK
            stop = np.minimum(start + BLOCK, counts)
            if np.any(stop <= start):
                continue
            block_low = low + start * step
            block_high = low + (stop - 1) * step
            chosen = [
                [shape for shape in group if shape.touches(block_low, block_high)]
                for group in self.groups()
            ]
            if not chosen[0] and not chosen[1]:
                continue
            axes = [block_low[axis] + np.arange(stop[axis] - start[axis]) * step for axis in range(3)]
            places = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1).astype(np.float32)
            values = self.distance(places.reshape(-1, 3), chosen)
            window = tuple(slice(start[axis], stop[axis]) for axis in range(3))
            field[window] = values.reshape(places.shape[:3])
        return low, field


def without_crumbs(vertices, faces, smallest_share=0.002):
    """Joga fora as lascas que a escultura deixou soltas no ar."""
    labels = np.arange(len(vertices))
    while True:
        lowest = labels[faces].min(axis=1)
        updated = labels.copy()
        for corner in range(faces.shape[1]):
            np.minimum.at(updated, faces[:, corner], lowest)
        updated = updated[updated]
        if np.array_equal(updated, labels):
            break
        labels = updated
    sizes = np.bincount(labels, minlength=len(vertices))
    kept = sizes[labels] >= smallest_share * len(vertices)
    numbers = np.cumsum(kept) - 1
    return vertices[kept], numbers[faces[kept[faces[:, 0]]]]


def surface_mesh(low, field, step):
    """Surface nets: um vertice por celula cortada pela superficie e um quadrado por aresta cortada."""
    inside = field < 0.0
    cells = tuple(size - 1 for size in field.shape)
    crossings = np.zeros(cells, np.uint8)
    sums = np.zeros(cells + (3,), np.float32)
    corners = [np.array([c & 1, c >> 1 & 1, c >> 2 & 1]) for c in range(8)]

    def at_corner(values, corner):
        window = tuple(slice(corner[axis], corner[axis] + cells[axis]) for axis in range(3))
        return values[window]

    for first in corners:
        for axis in range(3):
            if first[axis] == 1:
                continue
            second = first.copy()
            second[axis] = 1
            cut = at_corner(inside, first) != at_corner(inside, second)
            start = at_corner(field, first)[cut]
            end = at_corner(field, second)[cut]
            place = np.tile(first.astype(np.float32), (len(start), 1))
            place[:, axis] = start / (start - end)
            sums[cut] += place
            crossings[cut] += 1
    active = crossings > 0
    numbers = np.full(cells, -1, np.int64)
    numbers[active] = np.arange(active.sum())
    vertices = np.argwhere(active) + sums[active] / crossings[active][:, None]
    faces = []
    for axis in range(3):
        side, other = (axis + 1) % 3, (axis + 2) % 3
        here = [slice(1, size - 1) for size in field.shape]
        ahead = list(here)
        here[axis] = slice(0, field.shape[axis] - 1)
        ahead[axis] = slice(1, field.shape[axis])
        leaving = inside[tuple(here)] & ~inside[tuple(ahead)]
        entering = ~inside[tuple(here)] & inside[tuple(ahead)]
        for cut, order in ((leaving, (0, 1, 2, 3)), (entering, (3, 2, 1, 0))):
            places = np.argwhere(cut)
            places[:, side] += 1
            places[:, other] += 1
            ring = []
            for back_side, back_other in ((1, 1), (0, 1), (0, 0), (1, 0)):
                cell = places.copy()
                cell[:, side] -= back_side
                cell[:, other] -= back_other
                ring.append(numbers[cell[:, 0], cell[:, 1], cell[:, 2]])
            faces.append(np.stack([ring[index] for index in order], axis=1))
    return np.asarray(low) + vertices * step, np.concatenate(faces)
