"""Leitura e montagem de malhas em arrays do numpy, usadas pelos scripts da floresta."""

import bpy
import numpy as np


class TriangleSoup:
    """Triangulos soltos: posicao, uv, normal e cor de cada canto."""

    def __init__(self, positions, uvs, normals, colors=None):
        self.positions = np.asarray(positions, np.float32).reshape(-1, 3)
        self.uvs = np.asarray(uvs, np.float32).reshape(-1, 2)
        self.normals = np.asarray(normals, np.float32).reshape(-1, 3)
        if colors is None:
            colors = np.ones((len(self.positions), 4), np.float32)
        self.colors = np.asarray(colors, np.float32).reshape(-1, 4)

    @property
    def triangle_count(self):
        return len(self.positions) // 3

    def placed(self, offset=(0, 0, 0), scale=1.0, turn=0.0):
        cos, sin = np.cos(turn), np.sin(turn)
        rotation = np.array([[cos, -sin, 0], [sin, cos, 0], [0, 0, 1]], np.float32)
        positions = self.positions @ rotation.T * scale + np.asarray(offset, np.float32)
        return TriangleSoup(positions, self.uvs, self.normals @ rotation.T, self.colors)


def join(soups):
    return TriangleSoup(
        np.concatenate([soup.positions for soup in soups]),
        np.concatenate([soup.uvs for soup in soups]),
        np.concatenate([soup.normals for soup in soups]),
        np.concatenate([soup.colors for soup in soups]),
    )


def _read(collection, name, size, kind):
    values = np.empty(len(collection) * size, kind)
    collection.foreach_get(name, values)
    return values.reshape(-1, size) if size > 1 else values


def read_soup(mesh, material_name=None):
    """Devolve os triangulos da malha e o indice de vertice de cada canto."""
    mesh.calc_loop_triangles()
    triangles = mesh.loop_triangles
    loops = _read(triangles, "loops", 3, np.int32)
    vertices = _read(triangles, "vertices", 3, np.int32)
    if material_name is not None:
        names = [slot.name if slot else "" for slot in mesh.materials]
        materials = _read(triangles, "material_index", 1, np.int32)
        chosen = materials == names.index(material_name)
        loops, vertices = loops[chosen], vertices[chosen]
    positions = _read(mesh.vertices, "co", 3, np.float32)
    uvs = _read(mesh.uv_layers[0].data, "uv", 2, np.float32)
    normals = _read(mesh.corner_normals, "vector", 3, np.float32)
    corner_loops = loops.ravel()
    corner_vertices = vertices.ravel()
    soup = TriangleSoup(positions[corner_vertices], uvs[corner_loops], normals[corner_loops])
    return soup, corner_vertices


def component_of_triangles(corner_vertices):
    """Numera os pedacos soltos: triangulos que dividem vertice ficam com o mesmo numero."""
    _, local = np.unique(corner_vertices, return_inverse=True)
    triangles = local.reshape(-1, 3)
    labels = np.arange(local.max() + 1)
    while True:
        lowest = labels[triangles].min(axis=1)
        updated = labels.copy()
        for corner in range(3):
            np.minimum.at(updated, triangles[:, corner], lowest)
        updated = updated[updated]
        if np.array_equal(updated, labels):
            break
        labels = updated
    _, component = np.unique(labels[triangles[:, 0]], return_inverse=True)
    return component


def keep_triangles(soup, mask):
    corners = np.repeat(mask, 3)
    return TriangleSoup(
        soup.positions[corners], soup.uvs[corners], soup.normals[corners], soup.colors[corners]
    )


def decimate(soup, wanted_triangles):
    """Reduz casca e madeira (superficie fechada) ate perto do total pedido."""
    if soup.triangle_count <= wanted_triangles:
        return soup
    keys = np.round(soup.positions, 5)
    _, first, indices = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    mesh = bpy.data.meshes.new("decimate")
    faces = indices.reshape(-1, 3)
    valid = (
        (faces[:, 0] != faces[:, 1]) & (faces[:, 1] != faces[:, 2]) & (faces[:, 0] != faces[:, 2])
    )
    mesh.from_pydata(soup.positions[first].tolist(), [], faces[valid].tolist())
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", soup.uvs[np.repeat(valid, 3)].ravel())
    mesh.shade_smooth()
    thing = bpy.data.objects.new("decimate", mesh)
    bpy.context.scene.collection.objects.link(thing)
    modifier = thing.modifiers.new("reduce", "DECIMATE")
    modifier.ratio = wanted_triangles / soup.triangle_count
    evaluated = thing.evaluated_get(bpy.context.evaluated_depsgraph_get())
    reduced = evaluated.to_mesh()
    result, _ = read_soup(reduced)
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(thing)
    bpy.data.meshes.remove(mesh)
    return result


def build_object(name, parts):
    """Monta um objeto com um material por parte: parts = [(nome_do_material, soup)]."""
    whole = join([soup for _, soup in parts])
    corner_count = len(whole.positions)
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(corner_count)
    mesh.vertices.foreach_set("co", whole.positions.ravel())
    mesh.loops.add(corner_count)
    mesh.loops.foreach_set("vertex_index", np.arange(corner_count, dtype=np.int32))
    mesh.polygons.add(corner_count // 3)
    mesh.polygons.foreach_set("loop_start", np.arange(0, corner_count, 3, dtype=np.int32))
    material_indices = []
    for index, (material_name, soup) in enumerate(parts):
        material = bpy.data.materials.get(material_name) or bpy.data.materials.new(material_name)
        mesh.materials.append(material)
        material_indices.append(np.full(soup.triangle_count, index, np.int32))
    mesh.polygons.foreach_set("material_index", np.concatenate(material_indices))
    mesh.update(calc_edges=True)
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", whole.uvs.ravel())
    color = mesh.color_attributes.new("Shade", "FLOAT_COLOR", "POINT")
    color.data.foreach_set("color", whole.colors.ravel())
    mesh.color_attributes.active_color = color
    lengths = np.linalg.norm(whole.normals, axis=1, keepdims=True)
    normals = whole.normals / np.maximum(lengths, 1e-6)
    mesh.shade_smooth()
    mesh.normals_split_custom_set_from_vertices(normals.tolist())
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    print("MALHA", name, [(part, soup.triangle_count) for part, soup in parts])
    return thing


def export_glb(objects, path):
    bpy.ops.object.select_all(action="DESELECT")
    for thing in objects:
        thing.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_vertex_color="ACTIVE",
        export_animations=False,
    )
