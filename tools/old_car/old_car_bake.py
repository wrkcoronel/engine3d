import math

import bpy

import old_car_images as images

CHANNELS = {
    "albedo": ("EMIT", "sRGB"),
    "orm": ("EMIT", "Non-Color"),
    "normal": ("NORMAL", "Non-Color"),
}


def prepare_render(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.bake.margin = 5
    scene.render.bake.use_selected_to_active = False
    scene.cycles.device = "CPU"


def select(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def unwrap(objects):
    for obj in objects:
        if not obj.data.uv_layers:
            obj.data.uv_layers.new(name="UVMap")
    select(objects)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62.0), island_margin=0.0015)
    bpy.ops.object.mode_set(mode="OBJECT")


def materials_of(objects):
    found = []
    for obj in objects:
        for slot in obj.material_slots:
            if slot.material not in found:
                found.append(slot.material)
    return found


def connect_channel(material, channel):
    tree = material.node_tree
    output = tree.nodes["saida"]
    source = tree.nodes["superficie" if channel == "normal" else "canal_" + channel]
    tree.links.new(source.outputs[0], output.inputs[0])


def bake_atlas(name, objects, size, folder):
    unwrap(objects)
    baked = {}
    for channel, (kind, color_space) in CHANNELS.items():
        image = bpy.data.images.new(name + "_" + channel, size, size)
        image.colorspace_settings.name = color_space
        for material in materials_of(objects):
            connect_channel(material, channel)
            target = material.node_tree.nodes.new("ShaderNodeTexImage")
            target.image = image
            material.node_tree.nodes.active = target
        select(objects)
        bpy.ops.object.bake(type=kind, use_clear=True)
        path = folder / (name + "_" + channel + ".jpg")
        image.filepath_raw = str(path)
        image.file_format = "JPEG"
        image.save(quality=90)
        loaded = bpy.data.images.load(str(path))
        loaded.colorspace_settings.name = color_space
        baked[channel] = loaded
    material = baked_material(name, baked)
    for obj in objects:
        obj.data.materials.clear()
        obj.data.materials.append(material)
        for polygon in obj.data.polygons:
            polygon.material_index = 0


def baked_material(name, baked):
    material = images.textured(name, baked["albedo"], 0.5)
    tree = material.node_tree
    surface = next(node for node in tree.nodes if node.type == "BSDF_PRINCIPLED")
    packed = tree.nodes.new("ShaderNodeTexImage")
    packed.image = baked["orm"]
    split = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(packed.outputs[0], split.inputs[0])
    tree.links.new(split.outputs[1], surface.inputs["Roughness"])
    tree.links.new(split.outputs[2], surface.inputs["Metallic"])
    relief = tree.nodes.new("ShaderNodeTexImage")
    relief.image = baked["normal"]
    normal_map = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(relief.outputs[0], normal_map.inputs["Color"])
    tree.links.new(normal_map.outputs[0], surface.inputs["Normal"])
    return material
