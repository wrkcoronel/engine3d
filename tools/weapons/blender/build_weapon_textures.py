import sys
from pathlib import Path

import bpy
import numpy

SIZE = 1024
SEED = 1911
GROWTH_RINGS = 9
SCRATCH_COUNT = 420
OUTPUT = "contexts/equipment/weapons/models/materials/textures"


def wave_numbers():
    along = numpy.fft.fftfreq(SIZE) * SIZE
    across = numpy.fft.fftfreq(SIZE) * SIZE
    return numpy.meshgrid(along, across)


def tileable_noise(random, size_along, size_across, roughness=1.0):
    along, across = wave_numbers()
    distance = numpy.sqrt((along / size_along) ** 2 + (across / size_across) ** 2)
    weight = 1.0 / (1.0 + distance**2) ** roughness
    weight[0, 0] = 0.0
    white = numpy.fft.fft2(random.standard_normal((SIZE, SIZE)))
    noise = numpy.real(numpy.fft.ifft2(white * weight))
    return noise / noise.std()


def zero_to_one(values, low, high):
    return numpy.clip((values - low) / (high - low), 0.0, 1.0)


def normals_from(height, strength):
    slope_along = (numpy.roll(height, -1, 1) - numpy.roll(height, 1, 1)) * strength
    slope_across = (numpy.roll(height, -1, 0) - numpy.roll(height, 1, 0)) * strength
    length = numpy.sqrt(slope_along**2 + slope_across**2 + 1.0)
    return numpy.dstack(
        [0.5 - 0.5 * slope_along / length, 0.5 - 0.5 * slope_across / length, 0.5 + 0.5 / length]
    )


def wood_maps(random):
    across = numpy.linspace(0.0, 1.0, SIZE, endpoint=False)[:, None]
    bend = tileable_noise(random, 1.2, 2.0, 1.6) * 0.42
    phase = across * GROWTH_RINGS + bend + tileable_noise(random, 3.0, 18.0, 1.4) * 0.05
    ring = phase - numpy.floor(phase)
    late_wood = ring**3 * zero_to_one(1.0 - ring, 0.0, 0.1)
    fiber = tileable_noise(random, 5.0, 160.0, 1.1)
    streak = tileable_noise(random, 1.5, 14.0, 1.4)
    pore_noise = tileable_noise(random, 22.0, 330.0, 1.6)
    pores = zero_to_one(pore_noise, 1.5, 2.3) * (0.5 + 0.5 * (1.0 - ring))
    tone = 0.62 - 0.34 * late_wood + 0.055 * fiber + 0.08 * streak - 0.3 * pores
    shine = 0.5 + 0.1 * fiber + 0.22 * late_wood + 0.35 * pores
    height = -pores * 1.0 + 0.1 * fiber - 0.15 * late_wood
    detail = numpy.dstack([tone, shine, pores])
    return numpy.clip(detail, 0.0, 1.0), normals_from(height, 0.55)


def scratch_map(random):
    scratches = numpy.zeros((SIZE, SIZE))
    for _ in range(SCRATCH_COUNT):
        length = random.uniform(15, 40 + 260 * random.random() ** 3)
        angle = random.normal(0.0, 0.5) + (numpy.pi / 2 if random.random() < 0.2 else 0.0)
        steps = numpy.arange(0.0, length, 0.5)
        curve = random.normal(0.0, 0.0012) * steps**2
        start = random.uniform(0, SIZE, 2)
        column = start[0] + steps * numpy.cos(angle) - curve * numpy.sin(angle)
        row = start[1] + steps * numpy.sin(angle) + curve * numpy.cos(angle)
        fade = numpy.sin(numpy.pi * steps / length) * random.uniform(0.2, 1.0)
        cells = (row.astype(int) % SIZE, column.astype(int) % SIZE)
        scratches[cells] = numpy.maximum(scratches[cells], fade)
    return scratches


def metal_maps(random):
    cloud = tileable_noise(random, 5.0, 5.0, 1.5)
    smudge = tileable_noise(random, 14.0, 9.0, 1.4)
    grain = tileable_noise(random, 200.0, 260.0, 1.0)
    scratches = scratch_map(random)
    tone = 0.5 + 0.03 * cloud + 0.03 * smudge + 0.03 * grain
    shine = 0.5 + 0.075 * smudge + 0.03 * cloud + 0.04 * grain
    detail = numpy.dstack([tone, shine, scratches])
    height = 0.018 * grain - 0.3 * scratches
    return numpy.clip(detail, 0.0, 1.0), normals_from(height, 0.5)


def save_picture(pixels, target_file):
    picture = bpy.data.images.new(target_file.stem, SIZE, SIZE, alpha=False)
    picture.colorspace_settings.name = "Non-Color"
    full = numpy.ones((SIZE, SIZE, 4), dtype=numpy.float32)
    full[:, :, :3] = pixels[::-1]
    picture.pixels.foreach_set(full.ravel())
    picture.filepath_raw = str(target_file)
    picture.file_format = "PNG"
    picture.save()


def main():
    project_folder = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    output_folder = project_folder / OUTPUT
    output_folder.mkdir(parents=True, exist_ok=True)
    random = numpy.random.default_rng(SEED)
    for name, maps in (("wood", wood_maps(random)), ("metal", metal_maps(random))):
        save_picture(maps[0], output_folder / (name + "_detail.png"))
        save_picture(maps[1], output_folder / (name + "_normal.png"))


main()
