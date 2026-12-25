import math

import bpy
import numpy

import old_car_geometry as geo
import old_car_interior as interior

CELL = 512
DIGIT_STROKES = {
    "0": [((0, 0), (1, 0)), ((1, 0), (1, 2)), ((1, 2), (0, 2)), ((0, 2), (0, 0))],
    "1": [((0.5, 0), (0.5, 2)), ((0.5, 2), (0.15, 1.6))],
    "2": [((0, 2), (1, 2)), ((1, 2), (1, 1)), ((1, 1), (0, 1)), ((0, 1), (0, 0)), ((0, 0), (1, 0))],
    "3": [((0, 2), (1, 2)), ((1, 2), (1, 0)), ((1, 0), (0, 0)), ((0, 1), (1, 1))],
    "5": [((1, 2), (0, 2)), ((0, 2), (0, 1)), ((0, 1), (1, 1)), ((1, 1), (1, 0)), ((1, 0), (0, 0))],
    "4": [((0, 2), (0, 1)), ((0, 1), (1, 1)), ((1, 2), (1, 0))],
    "6": [((1, 2), (0, 2)), ((0, 2), (0, 0)), ((0, 0), (1, 0)), ((1, 0), (1, 1)), ((1, 1), (0, 1))],
    "8": [((0, 0), (1, 0)), ((1, 0), (1, 2)), ((1, 2), (0, 2)), ((0, 2), (0, 0)), ((0, 1), (1, 1))],
    "C": [((1, 0), (0, 0)), ((0, 0), (0, 2)), ((0, 2), (1, 2))],
    "H": [((0, 0), (0, 2)), ((1, 0), (1, 2)), ((0, 1), (1, 1))],
    "E": [((1, 0), (0, 0)), ((0, 0), (0, 2)), ((0, 2), (1, 2)), ((0, 1), (0.8, 1))],
    "F": [((0, 0), (0, 2)), ((0, 2), (1, 2)), ((0, 1), (0.8, 1))],
}
SWEEP_START = math.radians(225.0)
SWEEP_END = math.radians(-45.0)


def smooth(low, high, values):
    fraction = numpy.clip((values - low) / (high - low), 0.0, 1.0)
    return fraction * fraction * (3.0 - 2.0 * fraction)


def cloud(height, width, cells, seed):
    random = numpy.random.default_rng(seed)
    total = numpy.zeros((height, width))
    weight = 1.0
    for octave in range(5):
        count = cells * 2**octave
        grid = random.random((count + 2, count + 2))
        rows = numpy.linspace(0, count, height)
        columns = numpy.linspace(0, count, width)
        row, column = rows.astype(int), columns.astype(int)
        down = (rows - row)[:, None]
        right = (columns - column)[None, :]
        down, right = smooth(0, 1, down), smooth(0, 1, right)
        upper = grid[row][:, column] * (1 - right) + grid[row][:, column + 1] * right
        lower = grid[row + 1][:, column] * (1 - right) + grid[row + 1][:, column + 1] * right
        total += weight * (upper * (1 - down) + lower * down)
        weight *= 0.5
    return total / 1.9375


def stroke(canvas, start, end, width, color):
    rows, columns = numpy.mgrid[0:CELL, 0:CELL]
    along = numpy.array(end) - numpy.array(start)
    length = max(float(along @ along), 0.0001)
    fraction = ((columns - start[0]) * along[0] + (rows - start[1]) * along[1]) / length
    fraction = numpy.clip(fraction, 0.0, 1.0)
    distance = numpy.hypot(
        columns - start[0] - fraction * along[0], rows - start[1] - fraction * along[1]
    )
    cover = numpy.clip(width - distance + 0.5, 0.0, 1.0)[..., None]
    canvas[:] = canvas * (1.0 - cover) + numpy.array(color) * cover


def write(canvas, text, center, size, color):
    advance = size * 0.85
    left = center[0] - advance * (len(text) - 1) / 2.0 - size * 0.25
    for index, letter in enumerate(text):
        origin = (left + index * advance, center[1] - size / 2.0)
        for start, end in DIGIT_STROKES[letter]:
            first = (origin[0] + start[0] * size / 2.0, origin[1] + start[1] * size / 2.0)
            last = (origin[0] + end[0] * size / 2.0, origin[1] + end[1] * size / 2.0)
            stroke(canvas, first, last, size * 0.075, color)


def polar(angle, radius):
    middle = CELL / 2.0
    return (middle + math.cos(angle) * radius, middle + math.sin(angle) * radius)


def dial_cell(labels, ticks, red_from, seed):
    canvas = numpy.ones((CELL, CELL, 3)) * numpy.array((0.03, 0.03, 0.028))
    ivory, red = (0.80, 0.72, 0.50), (0.75, 0.10, 0.04)
    for index in range(ticks + 1):
        fraction = index / ticks
        angle = SWEEP_START + (SWEEP_END - SWEEP_START) * fraction
        major = index % 2 == 0
        inner = 200.0 if major else 216.0
        color = red if fraction >= red_from else ivory
        stroke(canvas, polar(angle, inner), polar(angle, 238.0), 3.6 if major else 2.0, color)
    for index, label in enumerate(labels):
        fraction = index / (len(labels) - 1)
        angle = SWEEP_START + (SWEEP_END - SWEEP_START) * fraction
        write(canvas, label, polar(angle, 156.0), 34.0, ivory)
    dust = cloud(CELL, CELL, 5, seed)[..., None]
    return canvas * (0.75 + 0.3 * dust) + 0.022 * dust


def save_image(name, pixels, folder, file_format, color_space="sRGB"):
    height, width = pixels.shape[:2]
    if pixels.shape[2] == 3:
        pixels = numpy.dstack([pixels, numpy.ones((height, width))])
    image = bpy.data.images.new(name, width, height, alpha=True)
    image.colorspace_settings.name = color_space
    image.pixels.foreach_set(pixels.astype(numpy.float32).ravel())
    extension = "png" if file_format == "PNG" else "jpg"
    path = folder / (name + "." + extension)
    image.filepath_raw = str(path)
    image.file_format = file_format
    image.save(quality=92)
    loaded = bpy.data.images.load(str(path))
    loaded.name = name
    loaded.colorspace_settings.name = color_space
    return loaded


def textured(name, image, roughness, transparent=False, emission=0.0):
    material = bpy.data.materials.new(name)
    if material.node_tree is None:
        material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    surface = tree.nodes.new("ShaderNodeBsdfPrincipled")
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    texture = tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    surface.inputs["Roughness"].default_value = roughness
    tree.links.new(texture.outputs[0], surface.inputs["Base Color"])
    tree.links.new(surface.outputs[0], output.inputs[0])
    if transparent:
        tree.links.new(texture.outputs[1], surface.inputs["Alpha"])
        material.surface_render_method = "BLENDED"
    if emission > 0.0:
        tree.links.new(texture.outputs[0], surface.inputs["Emission Color"])
        surface.inputs["Emission Strength"].default_value = emission
    return material


def solid(name, color, roughness, emission=None):
    material = bpy.data.materials.new(name)
    if material.node_tree is None:
        material.use_nodes = True
    surface = next(node for node in material.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
    surface.inputs["Base Color"].default_value = color
    surface.inputs["Roughness"].default_value = roughness
    if emission is not None:
        surface.inputs["Emission Color"].default_value = emission
        surface.inputs["Emission Strength"].default_value = 1.0
    return material


def windshield_pixels():
    height, width = 512, 1024
    rows, columns = numpy.mgrid[0:height, 0:width]
    x = (columns / width - 0.5) * 1.5
    z = rows / height * 0.62
    dirt = cloud(height, width, 6, 3)
    specks = smooth(0.62, 0.8, cloud(height, width, 60, 4))
    swept = numpy.zeros((height, width))
    for pivot in (-0.50, 0.08):
        distance = numpy.hypot(x - pivot, z + 0.03)
        inside = smooth(0.13, 0.15, distance) * (1.0 - smooth(0.50, 0.515, distance))
        swept = numpy.maximum(swept, inside)
    border = smooth(0.09, 0.0, z) + smooth(0.62, 0.75, numpy.abs(x)) + smooth(0.52, 0.62, z)
    dusty = 0.05 + 0.16 * dirt * dirt + 0.10 * numpy.clip(border, 0.0, 1.0) + 0.10 * specks
    clean = 0.022 + 0.02 * dirt + 0.03 * specks
    alpha = dusty * (1.0 - swept) + clean * swept
    color = numpy.ones((height, width, 3)) * numpy.array((0.40, 0.36, 0.28))
    return numpy.dstack([color, alpha])


def side_glass_pixels():
    size = 512
    rows = numpy.mgrid[0:size, 0:size][0] / size
    dirt = cloud(size, size, 6, 9)
    alpha = 0.10 + 0.16 * dirt * dirt + 0.10 * smooth(0.25, 0.0, rows)
    color = numpy.ones((size, size, 3)) * numpy.array((0.30, 0.28, 0.22))
    return numpy.dstack([color, alpha])


def disc_radius():
    rows, columns = numpy.mgrid[0:CELL, 0:CELL]
    return columns, numpy.hypot(columns - CELL / 2.0, rows - CELL / 2.0) / (CELL / 2.0)


def headlight_pixels():
    columns, radius = disc_radius()
    flutes = 0.5 + 0.5 * numpy.sin(columns / CELL * math.tau * 15.0)
    flutes *= 1.0 - smooth(0.80, 0.86, radius)
    bowl = 0.30 + 0.34 * smooth(0.95, 0.15, radius) - 0.2 * smooth(0.22, 0.10, radius)
    light = (bowl + 0.16 * flutes) * (1.0 - 0.55 * smooth(0.84, 0.97, radius))
    light *= 0.82 + 0.3 * cloud(CELL, CELL, 4, 12)
    return light[..., None] * numpy.array((1.0, 0.94, 0.78))


def taillight_pixels():
    _, radius = disc_radius()
    rings = 0.5 + 0.5 * numpy.cos(radius * math.tau * 9.0)
    light = 0.42 + 0.3 * rings + 0.25 * smooth(0.3, 0.1, radius)
    light *= 0.8 + 0.3 * cloud(CELL, CELL, 4, 14)
    return light[..., None] * numpy.array((0.72, 0.045, 0.03))


def map_disc(obj, center_x, center_z, radius):
    data = obj.data
    layer = data.uv_layers.new(name="UVMap")
    for loop in data.loops:
        vertex = data.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = (
            0.5 + (vertex.x - center_x) / radius / 2.0,
            0.5 + (vertex.z - center_z) / radius / 2.0,
        )


def make_final_materials(folder):
    speed = ["0", "20", "40", "60", "80", "100", "120", "140", "160"]
    cells = [
        dial_cell(speed, 16, 2.0, 2),
        dial_cell(["0", "1", "2", "3", "4", "5", "6"], 12, 0.78, 3),
        dial_cell(["C", "H"], 8, 0.8, 4),
        dial_cell(["E", "F"], 8, 2.0, 1),
    ]
    dials = save_image("mostradores", numpy.hstack(cells), folder, "JPEG")
    windshield = save_image("parabrisa", windshield_pixels(), folder, "PNG")
    side_glass = save_image("vidros", side_glass_pixels(), folder, "PNG")
    return {
        "dials": textured("Mostradores", dials, 0.35, emission=1.0),
        "windshield": textured("ParaBrisa", windshield, 0.08, True),
        "glass": textured("Vidros", side_glass, 0.08, True),
        "headlight": textured("Farol", save_image("farol", headlight_pixels(), folder, "JPEG"), 0.1),
        "taillight": textured("Lanterna", save_image("lanterna", taillight_pixels(), folder, "JPEG"), 0.16),
        "amber": solid("Pisca", (0.62, 0.22, 0.02, 1.0), 0.2),
        "needle": solid("Ponteiro", (0.75, 0.16, 0.05, 1.0), 0.5),
    }


def map_by_position(obj):
    data = obj.data
    layer = data.uv_layers.new(name="UVMap")
    xs = [vertex.co.x if obj.name == "ParaBrisa" else vertex.co.y for vertex in data.vertices]
    zs = [vertex.co.z for vertex in data.vertices]
    for loop in data.loops:
        vertex = data.vertices[loop.vertex_index].co
        across = vertex.x if obj.name == "ParaBrisa" else vertex.y + vertex.x * 0.4
        u = (across - min(xs)) / (max(xs) - min(xs))
        v = (vertex.z - min(zs)) / (max(zs) - min(zs))
        layer.data[loop.index].uv = (u, v)


def build_dials(material):
    faces, uvs = [], []
    count = 32
    cell_count = len(interior.dial_places())
    for cell, (center, radius) in enumerate(interior.dial_places()):
        ring, ring_uv = [], []
        for index in range(count):
            angle = math.tau * index / count
            across, up = math.cos(angle), math.sin(angle)
            tilt = 0.13 * up * radius
            ring.append((center[0] + across * radius, center[1] - tilt, center[2] + up * radius))
            ring_uv.append(((cell + 0.5 + across * 0.485) / cell_count, 0.5 + up * 0.485))
        faces.append(ring)
        uvs.append(ring_uv)
    data = bpy.data.meshes.new("Mostradores")
    points = [point for ring in faces for point in ring]
    data.from_pydata(points, [], [list(range(i * count, (i + 1) * count)) for i in range(cell_count)])
    layer = data.uv_layers.new(name="UVMap")
    flat = [uv for ring in uvs for uv in ring]
    for loop in data.loops:
        layer.data[loop.index].uv = flat[loop.vertex_index]
    data.materials.append(material)
    obj = bpy.data.objects.new("Mostradores", data)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def build_needles(material):
    needles = []
    names = (
        "PonteiroVelocidade",
        "PonteiroRotacao",
        "PonteiroTemperatura",
        "PonteiroCombustivel",
    )
    for name, (center, radius) in zip(names, interior.dial_places()):
        lifted = (center[0], center[1] - 0.003, center[2])
        size = (0.0028, 0.0012, radius * 0.92)
        needle = geo.box(name, size, (0.0, 0.0, radius * 0.34), material, 0.0)
        needle.location = lifted
        needle.rotation_euler = (-0.13, 0.0, 0.0)
        needles.append(needle)
    return needles
