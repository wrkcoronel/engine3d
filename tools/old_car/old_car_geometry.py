import math

import bmesh
import bpy
from mathutils import Matrix, Vector

SHARP_ANGLE = math.radians(38.0)


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)


def link_mesh(name, mesh, material, smooth=True):
    data = bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(material)
    if smooth:
        for polygon in data.polygons:
            polygon.use_smooth = True
        data.set_sharp_from_angle(angle=SHARP_ANGLE)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_from_faces(faces):
    mesh = bmesh.new()
    for face in faces:
        mesh.faces.new([mesh.verts.new(point) for point in face])
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=0.00005)
    bmesh.ops.dissolve_degenerate(mesh, edges=mesh.edges, dist=0.00005)
    return mesh


def grid_faces(rows):
    faces = []
    for row, next_row in zip(rows, rows[1:]):
        for index in range(len(row) - 1):
            faces.append((row[index], row[index + 1], next_row[index + 1], next_row[index]))
    return faces


def mirror_faces(faces):
    mirrored = []
    for face in faces:
        mirrored.append(tuple((-point[0], point[1], point[2]) for point in reversed(face)))
    return mirrored


def face_outward(mesh, center):
    mesh.normal_update()
    score = 0.0
    for face in mesh.faces:
        away = face.calc_center_median() - Vector(center)
        score += face.normal.dot(away) * face.calc_area()
    if score < 0.0:
        bmesh.ops.reverse_faces(mesh, faces=mesh.faces)
    mesh.normal_update()


def add_return_lip(mesh, depth, shrink=0.0):
    mesh.normal_update()
    boundary = [edge for edge in mesh.edges if edge.is_boundary]
    normals = {}
    for edge in boundary:
        for vert in edge.verts:
            normals[vert] = vert.normal.copy()
    if shrink > 0.0:
        shrink_boundary(boundary, shrink)
    created = bmesh.ops.extrude_edge_only(mesh, edges=boundary)["geom"]
    new_verts = [item for item in created if isinstance(item, bmesh.types.BMVert)]
    old_positions = {tuple(round(value, 6) for value in vert.co): normals[vert] for vert in normals}
    for vert in new_verts:
        normal = old_positions[tuple(round(value, 6) for value in vert.co)]
        vert.co -= normal * depth
    mesh.normal_update()


def shrink_boundary(boundary, amount):
    moves = {}
    for edge in boundary:
        face = edge.link_faces[0]
        middle = (edge.verts[0].co + edge.verts[1].co) / 2.0
        along = (edge.verts[1].co - edge.verts[0].co).normalized()
        inward = face.calc_center_median() - middle
        inward -= along * inward.dot(along)
        if inward.length < 0.000001:
            continue
        inward.normalize()
        for vert in edge.verts:
            moves.setdefault(vert, []).append(inward)
    for vert, directions in moves.items():
        total = Vector((0.0, 0.0, 0.0))
        for direction in directions:
            total += direction
        if len(directions) == 2 and directions[0].dot(directions[1]) > 0.5:
            total /= 2.0
        vert.co += total * amount


def panel(name, faces, material, center=(0.0, 0.0, 0.6), lip=0.0, shrink=0.0):
    mesh = mesh_from_faces(faces)
    face_outward(mesh, center)
    if lip > 0.0:
        add_return_lip(mesh, lip, shrink)
    return link_mesh(name, mesh, material)


def box(name, size, location, material, bevel=0.006, segments=2, rotation=(0.0, 0.0, 0.0)):
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1.0)
    bmesh.ops.scale(mesh, vec=size, verts=mesh.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(
            mesh, geom=mesh.edges[:], offset=bevel, segments=segments, affect="EDGES", profile=0.5
        )
    turn = Matrix.Rotation(rotation[2], 4, "Z") @ Matrix.Rotation(rotation[1], 4, "Y")
    turn = turn @ Matrix.Rotation(rotation[0], 4, "X")
    mesh.transform(Matrix.Translation(location) @ turn)
    return link_mesh(name, mesh, material)


def axis_matrix(origin, direction):
    turn = Vector((0.0, 0.0, 1.0)).rotation_difference(Vector(direction).normalized())
    return Matrix.Translation(origin) @ turn.to_matrix().to_4x4()


def lathe(name, profile, origin, direction, material, segments=32):
    rows = []
    for radius, height in profile:
        row = []
        for index in range(segments + 1):
            angle = math.tau * (index % segments) / segments
            row.append((radius * math.cos(angle), radius * math.sin(angle), height))
        rows.append(row)
    mesh = bmesh.new()
    for row, next_row in zip(rows, rows[1:]):
        for index in range(segments):
            corners = [row[index], row[index + 1], next_row[index + 1], next_row[index]]
            unique = []
            for corner in corners:
                if corner not in unique:
                    unique.append(corner)
            if len(unique) > 2:
                mesh.faces.new([mesh.verts.new(corner) for corner in unique])
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=0.00005)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    mesh.transform(axis_matrix(origin, direction))
    return link_mesh(name, mesh, material)


def circle_profile(radius, count=8):
    points = []
    for index in range(count):
        angle = math.tau * index / count
        points.append((radius * math.cos(angle), radius * math.sin(angle)))
    return points


def sweep(name, path, profile, material, closed=False, up=(0.0, 0.0, 1.0)):
    points = [Vector(point) for point in path]
    count = len(points)
    rows = []
    for index, point in enumerate(points):
        if closed:
            tangent = points[(index + 1) % count] - points[index - 1]
        else:
            tangent = points[min(index + 1, count - 1)] - points[max(index - 1, 0)]
        tangent.normalize()
        side = tangent.cross(Vector(up))
        if side.length < 0.01:
            side = tangent.cross(Vector((0.0, 1.0, 0.0)))
        side.normalize()
        top = side.cross(tangent).normalized()
        rows.append([mesh_point(point, side, top, offset) for offset in profile])
    mesh = bmesh.new()
    vert_rows = [[mesh.verts.new(point) for point in row] for row in rows]
    pair_count = count if closed else count - 1
    size = len(profile)
    for index in range(pair_count):
        row = vert_rows[index]
        next_row = vert_rows[(index + 1) % count]
        for corner in range(size):
            following = (corner + 1) % size
            mesh.faces.new((row[corner], row[following], next_row[following], next_row[corner]))
    if not closed:
        mesh.faces.new(list(reversed(vert_rows[0])))
        mesh.faces.new(vert_rows[-1])
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    return link_mesh(name, mesh, material)


def mesh_point(point, side, top, offset):
    return point + side * offset[0] + top * offset[1]


def cushion(name, size, location, material, pleats=0, puff=0.02, rotation=0.0, resolution=(36, 10)):
    width, depth, height = size
    columns, rows = resolution
    faces = []
    for side in (1.0, -1.0):
        lines = []
        for row in range(rows + 1):
            line = []
            for column in range(columns + 1):
                across = -1.0 + 2.0 * column / columns
                along = -1.0 + 2.0 * row / rows
                line.append(cushion_point(across, along, side, size, pleats, puff))
            lines.append(line)
        faces.extend(grid_faces(lines) if side > 0.0 else mirror_faces(grid_faces(lines)))
    mesh = mesh_from_faces(faces)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    mesh.transform(Matrix.Translation(location) @ Matrix.Rotation(rotation, 4, "X"))
    return link_mesh(name, mesh, material)


def cushion_point(across, along, side, size, pleats, puff):
    width, depth, height = size
    across = math.copysign(1.0 - (1.0 - abs(across)) ** 1.5, across)
    along = math.copysign(1.0 - (1.0 - abs(along)) ** 1.5, along)
    edge = max(0.0, 1.0 - abs(across) ** 10) ** 0.4 * max(0.0, 1.0 - abs(along) ** 6) ** 0.4
    thickness = height / 2.0 * edge
    if side > 0.0 and pleats > 0:
        wave = abs(math.sin(math.pi * pleats * (across + 1.0) / 2.0)) ** 0.5
        inside = max(0.0, 1.0 - abs(along / 0.86) ** 12) * max(0.0, 1.0 - abs(across) ** 12)
        thickness += (wave - 0.7) * puff * inside
    return (across * width / 2.0, along * depth / 2.0, side * thickness)


def join(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = name
    joined.data.name = name
    return joined


def set_origin(obj, origin):
    offset = Vector(origin)
    obj.data.transform(Matrix.Translation(-offset))
    obj.location = offset


def smoothstep(low, high, value):
    fraction = max(0.0, min(1.0, (value - low) / (high - low)))
    return fraction * fraction * (3.0 - 2.0 * fraction)


def linspace(start, end, count):
    return [start + (end - start) * index / (count - 1) for index in range(count)]
