import bpy


class Shader:
    def __init__(self, name):
        self.material = bpy.data.materials.new(name)
        if self.material.node_tree is None:
            self.material.use_nodes = True
        self.tree = self.material.node_tree
        self.tree.nodes.clear()
        self.geometry = self.tree.nodes.new("ShaderNodeNewGeometry")
        split = self.node("ShaderNodeSeparateXYZ", {0: self.geometry.outputs["Position"]})
        self.x, self.y, self.z = split.outputs[0], split.outputs[1], split.outputs[2]
        normal = self.node("ShaderNodeSeparateXYZ", {0: self.geometry.outputs["Normal"]})
        self.up = normal.outputs[2]

    def node(self, kind, inputs):
        created = self.tree.nodes.new(kind)
        for key, value in inputs.items():
            self.plug(created.inputs[key], value)
        return created

    def plug(self, socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.tree.links.new(value, socket)
        else:
            socket.default_value = value

    def math(self, operation, first, second=0.0, third=0.0):
        created = self.tree.nodes.new("ShaderNodeMath")
        created.operation = operation
        for socket, value in zip(created.inputs, (first, second, third)):
            self.plug(socket, value)
        return created.outputs[0]

    def add(self, first, second):
        return self.math("ADD", first, second)

    def multiply(self, first, second):
        return self.math("MULTIPLY", first, second)

    def ramp(self, value, low, high, start=0.0, end=1.0):
        created = self.tree.nodes.new("ShaderNodeMapRange")
        created.interpolation_type = "SMOOTHSTEP"
        for socket, item in zip(created.inputs, (value, low, high, start, end)):
            self.plug(socket, item)
        return created.outputs[0]

    def noise(self, scale, detail=6.0, stretch=(1.0, 1.0, 1.0), roughness=0.6):
        mapping = self.node("ShaderNodeMapping", {0: self.geometry.outputs["Position"]})
        mapping.inputs["Scale"].default_value = stretch
        created = self.node("ShaderNodeTexNoise", {"Vector": mapping.outputs[0]})
        created.inputs["Scale"].default_value = scale
        created.inputs["Detail"].default_value = detail
        created.inputs["Roughness"].default_value = roughness
        return created.outputs[0]

    def cells(self, scale, stretch=(1.0, 1.0, 1.0)):
        mapping = self.node("ShaderNodeMapping", {0: self.geometry.outputs["Position"]})
        mapping.inputs["Scale"].default_value = stretch
        created = self.node("ShaderNodeTexVoronoi", {"Vector": mapping.outputs[0]})
        created.inputs["Scale"].default_value = scale
        return created.outputs[0]

    def color(self, value):
        created = self.tree.nodes.new("ShaderNodeRGB")
        created.outputs[0].default_value = (value[0], value[1], value[2], 1.0)
        return created.outputs[0]

    def mix(self, factor, first, second):
        created = self.tree.nodes.new("ShaderNodeMix")
        created.data_type = "RGBA"
        self.plug(created.inputs[0], factor)
        for socket, value in ((created.inputs[6], first), (created.inputs[7], second)):
            self.plug(socket, self.color(value) if isinstance(value, tuple) else value)
        return created.outputs[2]

    def occlusion(self, distance=0.12):
        created = self.tree.nodes.new("ShaderNodeAmbientOcclusion")
        created.samples = 16
        created.inputs["Distance"].default_value = distance
        return created.outputs[1]

    def edges(self, radius=0.006):
        bevel = self.tree.nodes.new("ShaderNodeBevel")
        bevel.samples = 8
        bevel.inputs["Radius"].default_value = radius
        dot = self.tree.nodes.new("ShaderNodeVectorMath")
        dot.operation = "DOT_PRODUCT"
        self.tree.links.new(bevel.outputs[0], dot.inputs[0])
        self.tree.links.new(self.geometry.outputs["Normal"], dot.inputs[1])
        return self.ramp(dot.outputs["Value"], 0.98, 0.8)

    def finish(self, color, roughness, metallic=0.0, height=None, bump=0.002):
        occlusion = self.occlusion()
        shaded = self.mix(self.ramp(occlusion, 0.0, 0.75, 0.62, 0.0), color, (0.02, 0.016, 0.012))
        surface = self.tree.nodes.new("ShaderNodeBsdfPrincipled")
        self.plug(surface.inputs["Base Color"], shaded)
        self.plug(surface.inputs["Roughness"], roughness)
        self.plug(surface.inputs["Metallic"], metallic)
        if height is not None:
            relief = self.node("ShaderNodeBump", {"Height": height, "Distance": bump})
            self.tree.links.new(relief.outputs[0], surface.inputs["Normal"])
        packed = self.tree.nodes.new("ShaderNodeCombineColor")
        self.plug(packed.inputs[0], self.ramp(occlusion, 0.0, 0.9))
        self.plug(packed.inputs[1], roughness)
        self.plug(packed.inputs[2], metallic)
        output = self.tree.nodes.new("ShaderNodeOutputMaterial")
        self.tree.links.new(surface.outputs[0], output.inputs[0])
        channels = {"albedo": shaded, "orm": packed.outputs[0]}
        for name, socket in channels.items():
            emission = self.node("ShaderNodeEmission", {0: socket})
            emission.name = "canal_" + name
        surface.name = "superficie"
        output.name = "saida"
        return self.material


def rust_color(shader):
    grain = shader.ramp(shader.noise(60.0, 8.0), 0.35, 0.65)
    return shader.mix(grain, (0.075, 0.026, 0.011), (0.25, 0.088, 0.028))


def paint(name, base, faded, rust_amount):
    shader = Shader(name)
    cloud = shader.ramp(shader.noise(1.6, 5.0), 0.35, 0.68)
    chalk = shader.multiply(shader.ramp(shader.up, 0.2, 0.95), 0.6)
    fade = shader.math("MINIMUM", shader.add(shader.multiply(cloud, 0.45), chalk), 1.0)
    color = shader.mix(fade, base, faded)
    streaks = shader.ramp(shader.noise(26.0, 4.0, (1.0, 1.0, 0.07)), 0.56, 0.78)
    color = shader.mix(shader.multiply(streaks, 0.32), color, (0.075, 0.055, 0.035))
    low = shader.ramp(shader.z, 0.62, 0.24)
    grime_noise = shader.ramp(shader.noise(7.0, 8.0), 0.25, 0.7)
    grime = shader.multiply(low, shader.add(0.35, shader.multiply(grime_noise, 0.55)))
    color = shader.mix(grime, color, (0.105, 0.076, 0.048))
    blotch = shader.noise(5.5, 10.0, roughness=0.68)
    bias = shader.add(blotch, shader.multiply(low, 0.13 * rust_amount))
    bias = shader.add(bias, shader.multiply(shader.edges(0.012), 0.13 * rust_amount))
    fine = shader.multiply(shader.noise(34.0, 6.0), 0.12)
    bias = shader.add(bias, fine)
    halo = shader.ramp(bias, 0.70, 0.775)
    rust = shader.ramp(bias, 0.76, 0.778)
    color = shader.mix(shader.multiply(halo, 0.55), color, (0.19, 0.10, 0.05))
    color = shader.mix(rust, color, rust_color(shader))
    dullness = shader.add(0.3, shader.multiply(shader.noise(9.0, 7.0), 0.26))
    dullness = shader.add(dullness, shader.multiply(grime, 0.3))
    roughness = shader.math("MAXIMUM", dullness, shader.multiply(rust, 0.92))
    crust = shader.multiply(rust, shader.add(0.5, shader.noise(90.0, 6.0)))
    ripple = shader.multiply(shader.noise(4.0, 2.0), 0.6)
    return shader.finish(color, roughness, 0.0, shader.add(crust, ripple), 0.0018)


def chrome():
    shader = Shader("Cromado")
    pits = shader.ramp(shader.noise(48.0, 10.0, roughness=0.72), 0.62, 0.67)
    film = shader.ramp(shader.noise(8.0, 6.0), 0.3, 0.75)
    color = shader.mix(film, (0.68, 0.67, 0.64), (0.52, 0.49, 0.44))
    color = shader.mix(pits, color, rust_color(shader))
    roughness = shader.add(shader.multiply(film, 0.2), 0.1)
    roughness = shader.math("MAXIMUM", roughness, shader.multiply(pits, 0.85))
    metallic = shader.math("SUBTRACT", 1.0, shader.multiply(pits, 0.9))
    return shader.finish(color, roughness, metallic)


def plain(name, color, dirt, roughness, metallic=0.0, relief=None, dirt_scale=6.0, amount=0.6):
    shader = Shader(name)
    stain = shader.multiply(shader.ramp(shader.noise(dirt_scale, 8.0), 0.35, 0.7), amount)
    mixed = shader.mix(stain, color, dirt)
    rough = shader.add(roughness, shader.multiply(shader.noise(14.0, 5.0), 0.16))
    height = None
    if relief == "leather":
        height = shader.add(shader.cells(330.0), shader.multiply(shader.noise(25.0), 1.2))
    if relief == "fabric":
        height = shader.noise(420.0, 3.0)
    if relief == "crust":
        height = shader.noise(40.0, 8.0)
    return shader.finish(mixed, rough, metallic, height, 0.0005)


def wood():
    shader = Shader("Madeira")
    grain = shader.noise(9.0, 9.0, (0.35, 1.0, 9.0), 0.7)
    color = shader.mix(shader.ramp(grain, 0.32, 0.68), (0.045, 0.018, 0.008), (0.20, 0.092, 0.036))
    wear = shader.ramp(shader.noise(12.0, 9.0), 0.6, 0.72)
    color = shader.mix(shader.multiply(wear, 0.5), color, (0.22, 0.16, 0.10))
    return shader.finish(color, shader.add(0.34, shader.multiply(wear, 0.3)), 0.0, grain, 0.0006)


def vinyl():
    shader = Shader("Vinil")
    aged = shader.ramp(shader.noise(3.0, 7.0), 0.35, 0.7)
    color = shader.mix(aged, (0.20, 0.075, 0.032), (0.30, 0.135, 0.062))
    stains = shader.ramp(shader.noise(10.0, 9.0), 0.56, 0.72)
    color = shader.mix(shader.multiply(stains, 0.55), color, (0.07, 0.036, 0.02))
    cracks = shader.ramp(shader.cells(55.0), 0.0, 0.12)
    height = shader.add(shader.multiply(cracks, 0.5), shader.cells(330.0))
    return shader.finish(color, shader.add(0.42, shader.multiply(aged, 0.18)), 0.0, height, 0.0008)


def make_procedural_materials():
    return {
        "paint": paint("Pintura", (0.030, 0.125, 0.125), (0.115, 0.235, 0.215), 1.0),
        "roof": paint("PinturaTeto", (0.50, 0.44, 0.31), (0.60, 0.55, 0.42), 0.55),
        "chrome": chrome(),
        "dark": plain("Preto", (0.018, 0.018, 0.019), (0.06, 0.05, 0.038), 0.5),
        "rubber": plain("Borracha", (0.02, 0.02, 0.02), (0.075, 0.062, 0.046), 0.68),
        "pad": plain("BorrachaPedal", (0.075, 0.07, 0.064), (0.15, 0.125, 0.095), 0.7),
        "plate": plain("Chapa", (0.52, 0.36, 0.06), (0.16, 0.10, 0.045), 0.5, relief="crust"),
        "rusty": plain("Ferrugem", (0.11, 0.045, 0.02), (0.04, 0.025, 0.018), 0.8, 0.0, "crust", 22.0),
        "mirror": plain("Espelho", (0.36, 0.38, 0.39), (0.22, 0.21, 0.19), 0.12, 1.0, amount=0.1),
        "under": plain("Fundo", (0.022, 0.02, 0.018), (0.07, 0.048, 0.03), 0.8, 0.0, "crust"),
        "engine": plain("Motor", (0.13, 0.12, 0.11), (0.045, 0.028, 0.016), 0.5, 0.6, "crust", 14.0),
        "tire": plain("Pneu", (0.022, 0.022, 0.022), (0.10, 0.078, 0.054), 0.78, 0.0, "crust", 9.0, 0.7),
        "whitewall": plain("FaixaBranca", (0.50, 0.46, 0.38), (0.17, 0.13, 0.09), 0.65, dirt_scale=16.0, amount=0.9),
        "rim": plain("Roda", (0.26, 0.26, 0.25), (0.10, 0.05, 0.026), 0.4, 0.4, "crust", 18.0, 0.8),
        "vinyl": vinyl(),
        "card": plain("ForroPorta", (0.30, 0.145, 0.07), (0.10, 0.055, 0.03), 0.5, 0.0, "leather", 4.0),
        "dash": plain("PlasticoPainel", (0.055, 0.045, 0.037), (0.115, 0.092, 0.068), 0.74, 0.0, "leather", 5.0, 0.55),
        "wood": wood(),
        "carpet": plain("Carpete", (0.13, 0.09, 0.058), (0.2, 0.15, 0.1), 0.9, 0.0, "fabric"),
        "fabric": plain("ForroTeto", (0.42, 0.36, 0.26), (0.24, 0.18, 0.11), 0.85, dirt_scale=2.4),
        "visor": plain("ParaSol", (0.36, 0.30, 0.21), (0.20, 0.15, 0.09), 0.7, dirt_scale=5.0),
        "grip": plain("AroVolante", (0.045, 0.037, 0.031), (0.10, 0.078, 0.057), 0.34, 0.0, "leather", 9.0),
        "ivory": plain("Marfim", (0.27, 0.195, 0.105), (0.13, 0.08, 0.04), 0.5, amount=0.7),
        "dial": plain("FaixaRadio", (0.42, 0.34, 0.17), (0.2, 0.14, 0.06), 0.35, amount=0.5),
    }
