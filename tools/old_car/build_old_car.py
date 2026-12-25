import math
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy
from mathutils import Matrix


import old_car_bake as bake
import old_car_body as body
import old_car_door as door
import old_car_geometry as geo
import old_car_images as images
import old_car_interior as interior
import old_car_materials as procedural
import old_car_shadow as shadow
import old_car_shape as shape
import old_car_trim as trim

WHEELS = {
    "WheelFL": (-1.0, 1.0),
    "WheelFR": (1.0, 1.0),
    "WheelBL": (-1.0, -1.0),
    "WheelBR": (1.0, -1.0),
}
HOOD_HINGE = (0.0, body.HOOD_REAR_Y, 0.9)
WHEEL_BAKE_PLACE = (-6.0, 0.0, 2.0)


def build_car(texture_folder, atlas_size, samples):
    materials = procedural.make_procedural_materials()
    materials.update(images.make_final_materials(texture_folder))
    body_pieces, hood = body.build_body(materials)
    door_pieces, body_pieces = door.take_door_pieces(body_pieces)
    shell = geo.join("Carroceria", body_pieces + door.build_doorway(materials))
    geo.set_origin(hood, HOOD_HINGE)
    trim_pieces = trim.build_trim(materials)
    indicators = [piece for piece in trim_pieces if piece.name.startswith("Pisca")]
    geo.join("Piscas", indicators)
    finish_pieces = [piece for piece in trim_pieces if piece not in indicators]
    door_trim, finish_pieces = door.take_door_pieces(finish_pieces)
    finish = geo.join("Acabamento", finish_pieces)
    wheel = geo.join("WheelFL", trim.build_wheel(materials))
    wheel.location = WHEEL_BAKE_PLACE
    trim.build_lenses(materials)
    windshield, side_glass = trim.build_glass(materials)
    images.map_by_position(windshield)
    images.map_by_position(side_glass)
    door.separate_window(side_glass)
    door_lining, cabin_pieces = door.take_door_pieces(interior.build_cabin(materials))
    cabin = geo.join("Interior", cabin_pieces)
    door_pieces += door_trim + door_lining + door.build_door_edges(materials)
    driver_door = geo.join("PortaMotorista", door_pieces)
    geo.set_origin(driver_door, door.HINGE)
    dash = geo.join("Painel", interior.build_dash(materials))
    steering = geo.join("Volante", interior.build_steering_wheel(materials))
    steering.location = interior.STEERING_CENTER
    steering.rotation_euler = (math.pi / 2.0 - interior.STEERING_TILT, 0.0, 0.0)
    controls = build_controls(materials)
    images.build_dials(materials["dials"])
    images.build_needles(materials["needle"])
    bpy.context.view_layer.update()
    bake.prepare_render(samples)
    bake.bake_atlas("lataria", [shell, hood], atlas_size, texture_folder)
    bake.bake_atlas("acabamento", [finish, wheel], atlas_size, texture_folder)
    bake.bake_atlas("interior", [cabin], atlas_size, texture_folder)
    bake.bake_atlas("porta", [driver_door], atlas_size // 2, texture_folder)
    bake.bake_atlas("painel", [dash, steering, *controls], atlas_size, texture_folder)
    place_wheels(wheel)
    shadow.build_shadow_hull()


def build_controls(materials):
    lever = geo.join("AlavancaCambio", interior.build_gear_lever(materials))
    lever.location = interior.GEAR_LEVER_PIVOT
    handbrake = geo.join("FreioDeMao", interior.build_handbrake(materials))
    handbrake.location = interior.HANDBRAKE_PIVOT
    controls = [lever, handbrake]
    for name, (x, width, height) in interior.PEDALS.items():
        pedal = geo.join(name, interior.build_pedal(width, height, materials))
        pedal.location = (x, interior.PEDAL_PIVOT_Y, interior.PEDAL_PIVOT_Z)
        controls.append(pedal)
    return controls


def place_wheels(first_wheel):
    right_mesh = first_wheel.data.copy()
    right_mesh.name = "RodaDireita"
    right_mesh.transform(Matrix.Rotation(math.pi, 4, "Z"))
    for name, (side, end) in WHEELS.items():
        wheel = first_wheel
        if name != first_wheel.name:
            wheel = bpy.data.objects.new(name, first_wheel.data if side < 0.0 else right_mesh)
            bpy.context.scene.collection.objects.link(wheel)
        axle_y = shape.FRONT_AXLE_Y if end > 0.0 else shape.REAR_AXLE_Y
        wheel.location = (side * shape.TRACK_HALF, axle_y, shape.WHEEL_RADIUS)


def triangle_count():
    total = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            total += sum(len(polygon.vertices) - 2 for polygon in obj.data.polygons)
    return total


def export(model_path):
    model_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(model_path),
        export_format="GLB",
        export_image_format="AUTO",
        export_apply=True,
        export_cameras=False,
        export_lights=False,
    )


def main():
    arguments = sys.argv[sys.argv.index("--") + 1 :]
    project_folder = Path(arguments[0])
    atlas_size = int(arguments[1]) if len(arguments) > 1 else 2048
    samples = int(arguments[2]) if len(arguments) > 2 else 24
    geo.clear_scene()
    with tempfile.TemporaryDirectory() as folder:
        build_car(Path(folder), atlas_size, samples)
        print("triangulos:", triangle_count())
        vehicle_folder = project_folder / "contexts" / "transport" / "vehicles" / "old_car"
        export(vehicle_folder / "models" / "old_car.glb")


main()
