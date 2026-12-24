"""Transforma os detalhes da pele em texturas: cor, normal e mascaras (luz que chega, aspereza)."""

import numpy as np

from hand_details import Skin

PADDING = 10


class Atlas:
    """Diz, para cada ponto da textura, em que lugar da mao ele cai."""

    def __init__(self, size, positions, normals, light, triangles, corner_uvs):
        self.size = size
        self.owner = np.full((size, size), -1, np.int32)
        shares = np.zeros((size, size, 3), np.float32)
        for index, corners in enumerate(corner_uvs * size - 0.5):
            self.fill(index, corners, shares)
        self.used = self.owner >= 0
        faces = triangles[self.owner[self.used]]
        share = shares[self.used][:, :, None]
        self.points = (positions[faces] * share).sum(axis=1)
        self.light = (light[faces] * share[:, :, 0]).sum(axis=1)
        smooth = (normals[faces] * share).sum(axis=1)
        self.normals = smooth / np.linalg.norm(smooth, axis=1, keepdims=True)
        self.find_axes(positions[triangles], corner_uvs)

    def fill(self, index, corners, shares):
        low = np.maximum(np.floor(corners.min(axis=0)).astype(int), 0)
        high = np.minimum(np.ceil(corners.max(axis=0)).astype(int) + 1, self.size)
        first = corners[1] - corners[0]
        second = corners[2] - corners[0]
        area = first[0] * second[1] - first[1] * second[0]
        if abs(area) < 1e-9:
            return
        columns, rows = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        offset = np.stack([columns, rows], axis=-1) - corners[0]
        toward_second = (offset[..., 0] * second[1] - offset[..., 1] * second[0]) / area
        toward_third = (first[0] * offset[..., 1] - first[1] * offset[..., 0]) / area
        toward_first = 1.0 - toward_second - toward_third
        inside = np.minimum(np.minimum(toward_first, toward_second), toward_third) >= -0.02
        rows, columns = rows[inside], columns[inside]
        self.owner[rows, columns] = index
        shares[rows, columns] = np.stack([toward_first, toward_second, toward_third], axis=-1)[inside]

    def find_axes(self, corners, uvs):
        edges = corners[:, 1:] - corners[:, :1]
        flat = uvs[:, 1:] - uvs[:, :1]
        area = flat[:, 0, 0] * flat[:, 1, 1] - flat[:, 0, 1] * flat[:, 1, 0]
        area = np.where(np.abs(area) < 1e-12, 1e-12, area)[:, None]
        across = (edges[:, 0] * flat[:, 1, 1:2] - edges[:, 1] * flat[:, 0, 1:2]) / area
        along = (edges[:, 1] * flat[:, 0, 0:1] - edges[:, 0] * flat[:, 1, 0:1]) / area
        owners = self.owner[self.used]
        self.across = across[owners]
        self.along = along[owners]

    def image(self, values, empty=0.0):
        values = np.asarray(values, np.float32)
        picture = np.full((self.size, self.size) + values.shape[1:], empty, np.float32)
        picture[self.used] = values
        return self.bleed(picture)

    def bleed(self, picture):
        """Estica a borda das ilhas para o filtro da textura nao puxar o fundo."""
        known = self.used.copy()
        for _ in range(PADDING):
            for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
                near = np.roll(known, step, axis)
                fresh = near & ~known
                picture[fresh] = np.roll(picture, step, axis)[fresh]
                known |= fresh
        return picture

    def tangent_normals(self, depth):
        picture = self.image(depth)
        slope_v, slope_u = np.gradient(picture)
        slope_u = slope_u[self.used] * self.size
        slope_v = slope_v[self.used] * self.size
        across_length = np.linalg.norm(self.across, axis=1)
        tangent = self.across / np.maximum(across_length, 1e-9)[:, None]
        skew = (self.along * tangent).sum(axis=1)
        upright = np.linalg.norm(self.along - tangent * skew[:, None], axis=1)
        first = slope_u / np.maximum(across_length, 1e-9)
        second = (slope_v - skew * first) / np.maximum(upright, 1e-9)
        normal = np.stack([-first, -second, np.ones(len(first))], axis=1)
        return normal / np.linalg.norm(normal, axis=1, keepdims=True)


def bake(size, positions, normals, light, triangles, corner_uvs):
    atlas = Atlas(size, positions, normals, light, triangles, corner_uvs)
    skin = Skin(atlas.points, atlas.normals)
    dirt = skin.dirt()
    roughness = 0.52 + skin.palmar * 0.08 - skin.tip * 0.04 + dirt * 0.38
    masks = np.stack([atlas.light, roughness, dirt], axis=1)
    print("TEXTURA", round(float(atlas.used.mean()), 3), "usada")
    return {
        "hand_color": atlas.image(np.clip(skin.color(), 0.0, 1.0)),
        "hand_normal": atlas.image(atlas.tangent_normals(skin.depth) * 0.5 + 0.5, 0.5),
        "hand_masks": atlas.image(np.clip(masks, 0.0, 1.0)),
    }
