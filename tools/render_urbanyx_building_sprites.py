import bpy
import json
import math
import os
import sys
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(args[0] if args else os.getcwd())
godot_root = os.path.join(root, "vendor", "loopolis", "godot")
asset_root = os.path.join(godot_root, "assets", "low_poly_city_kit")
manifest_path = os.path.join(asset_root, "urbanyx_asset_manifest.json")
output_dir = os.path.join(asset_root, "sprites")
os.makedirs(output_dir, exist_ok=True)

with open(manifest_path, "r", encoding="utf-8") as f:
    manifest = json.load(f)
models = manifest.get("building_models", {})
rendered = 0
failed = []

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)

def look_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

for type_id, relative_path in models.items():
    source = os.path.join(asset_root, "models", relative_path)
    destination = os.path.join(output_dir, type_id + ".png")
    if not os.path.isfile(source):
        failed.append(type_id + ": missing " + relative_path)
        continue
    try:
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=source)
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        if not meshes:
            raise RuntimeError("GLB contains no mesh objects")

        points = []
        for obj in meshes:
            points.extend([obj.matrix_world @ Vector(corner) for corner in obj.bound_box])
        minimum = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
        maximum = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
        center = (minimum + maximum) * 0.5
        extent = maximum - minimum
        max_extent = max(extent.x, extent.y, extent.z, 0.5)

        scene = bpy.context.scene
        # Workbench is deterministic in headless CI and renders GLB material colors
        # without depending on a GPU-backed EEVEE context.
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.light = "STUDIO"
        scene.display.shading.color_type = "MATERIAL"
        scene.display.shading.show_shadows = True
        scene.display.shading.show_cavity = True
        scene.display.shading.cavity_type = "WORLD"
        scene.display.shading.background_type = "WORLD"
        scene.render.resolution_x = 512
        scene.render.resolution_y = 512
        scene.render.resolution_percentage = 100
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA"
        scene.render.film_transparent = True
        scene.render.resolution_percentage = 100
        scene.view_settings.view_transform = "Standard"
        scene.view_settings.look = "Medium High Contrast"
        scene.view_settings.exposure = 0
        scene.view_settings.gamma = 1

        world = bpy.data.worlds.new("URBANYX transparent studio")
        scene.world = world
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.65, 0.70, 0.78, 1)
        world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.45

        camera_data = bpy.data.cameras.new("URBANYX orthographic camera")
        camera = bpy.data.objects.new("URBANYX orthographic camera", camera_data)
        scene.collection.objects.link(camera)
        camera.location = center + Vector((1.8, -2.6, 2.4)).normalized() * max_extent * 3.5
        look_at(camera, center)
        camera.data.type = "ORTHO"
        camera.data.ortho_scale = max_extent * 1.85
        camera.data.lens = 50
        scene.camera = camera

        light_data = bpy.data.lights.new("Large soft key", "AREA")
        light = bpy.data.objects.new("Large soft key", light_data)
        scene.collection.objects.link(light)
        light.location = center + Vector((-3, -4, 7)) * max_extent
        light.data.energy = 1800
        light.data.shape = "DISK"
        light.data.size = max_extent * 4
        look_at(light, center)

        fill_data = bpy.data.lights.new("Soft fill", "AREA")
        fill = bpy.data.objects.new("Soft fill", fill_data)
        scene.collection.objects.link(fill)
        fill.location = center + Vector((4, 2, 3)) * max_extent
        fill.data.energy = 650
        fill.data.size = max_extent * 3
        look_at(fill, center)

        scene.render.filepath = destination
        bpy.ops.render.render(write_still=True)
        if not os.path.isfile(destination) or os.path.getsize(destination) < 1000:
            raise RuntimeError("render output missing or unexpectedly small")
        rendered += 1
        print("URBANYX_SPRITE_OK", type_id, os.path.getsize(destination), flush=True)
    except Exception as exc:
        failed.append(type_id + ": " + str(exc))
        print("URBANYX_SPRITE_FAILED", type_id, repr(exc), flush=True)

print("URBANYX_SPRITES_RENDERED", rendered, flush=True)
print("URBANYX_SPRITES_FAILED", len(failed), flush=True)
for item in failed:
    print("URBANYX_SPRITE_ERROR", item)
if rendered < 1:
    raise SystemExit("No building sprites were rendered")


# Render native Brazilian vegetation assets separately from building sprites.
# The 2D city renderer layers these transparent sprites over forest tiles.
def render_auxiliary_group(group_name, output_name_map=None, top_down=False):
    output_name_map = output_name_map or {}
    entries = manifest.get(group_name, {})
    target_dir = os.path.join(output_dir, group_name.replace("_models", ""))
    os.makedirs(target_dir, exist_ok=True)
    success = 0
    for asset_id, relative_path in entries.items():
        output_id = output_name_map.get(asset_id, asset_id)
        source = os.path.join(asset_root, "models", relative_path)
        destination = os.path.join(target_dir, output_id + ".png")
        if not os.path.isfile(source):
            print("URBANYX_AUX_FAILED", group_name, asset_id, "missing", relative_path, flush=True)
            continue
        try:
            clear_scene()
            bpy.ops.import_scene.gltf(filepath=source)
            meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
            if not meshes:
                raise RuntimeError("GLB contains no mesh objects")
            points = []
            for obj in meshes:
                points.extend([obj.matrix_world @ Vector(corner) for corner in obj.bound_box])
            minimum = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
            maximum = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
            center = (minimum + maximum) * 0.5
            extent = maximum - minimum
            max_extent = max(extent.x, extent.y, extent.z, 0.5)

            scene = bpy.context.scene
            scene.render.engine = "BLENDER_WORKBENCH"
            scene.display.shading.light = "STUDIO"
            scene.display.shading.color_type = "MATERIAL"
            scene.display.shading.show_shadows = True
            scene.display.shading.show_cavity = True
            scene.display.shading.cavity_type = "WORLD"
            scene.display.shading.background_type = "WORLD"
            scene.render.resolution_x = 512
            scene.render.resolution_y = 512
            scene.render.resolution_percentage = 100
            scene.render.image_settings.file_format = "PNG"
            scene.render.image_settings.color_mode = "RGBA"
            scene.render.film_transparent = True
            scene.view_settings.view_transform = "Standard"
            scene.view_settings.look = "Medium High Contrast"
            scene.view_settings.exposure = 0
            scene.view_settings.gamma = 1

            world = bpy.data.worlds.new("URBANYX auxiliary transparent studio")
            scene.world = world
            world.use_nodes = True
            world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.65, 0.70, 0.78, 1)
            world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.45

            camera_data = bpy.data.cameras.new("URBANYX auxiliary orthographic camera")
            camera = bpy.data.objects.new("URBANYX auxiliary orthographic camera", camera_data)
            scene.collection.objects.link(camera)
            if top_down:
                # The gameplay map is an orthogonal 2D grid. Look straight down
                # the GLB's Y-up axis so road connectors and terrain edges stay aligned.
                camera.location = center + Vector((0, -1, 0)) * max_extent * 3.5
                camera.rotation_euler = (math.radians(90), 0, 0)
                camera.data.ortho_scale = max_extent * 1.85
            else:
                camera.location = center + Vector((1.8, -2.6, 2.4)).normalized() * max_extent * 3.5
                look_at(camera, center)
                camera.data.ortho_scale = max_extent * 1.85
            camera.data.type = "ORTHO"
            scene.camera = camera

            light_data = bpy.data.lights.new("Auxiliary soft key", "AREA")
            light = bpy.data.objects.new("Auxiliary soft key", light_data)
            scene.collection.objects.link(light)
            light.location = center + Vector((-3, -4, 7)) * max_extent
            light.data.energy = 1800
            light.data.shape = "DISK"
            light.data.size = max_extent * 4
            look_at(light, center)

            fill_data = bpy.data.lights.new("Auxiliary soft fill", "AREA")
            fill = bpy.data.objects.new("Auxiliary soft fill", fill_data)
            scene.collection.objects.link(fill)
            fill.location = center + Vector((4, 2, 3)) * max_extent
            fill.data.energy = 650
            fill.data.size = max_extent * 3
            look_at(fill, center)

            scene.render.filepath = destination
            bpy.ops.render.render(write_still=True)
            if not os.path.isfile(destination) or os.path.getsize(destination) < 1000:
                raise RuntimeError("render output missing or unexpectedly small")
            success += 1
            print("URBANYX_AUX_OK", group_name, asset_id, os.path.getsize(destination), flush=True)
        except Exception as exc:
            print("URBANYX_AUX_FAILED", group_name, asset_id, repr(exc), flush=True)
    print("URBANYX_AUX_RENDERED", group_name, success, flush=True)
    return success

vegetation_rendered = render_auxiliary_group(
    "vegetation_models",
    {"ipê_amarelo": "ipe_amarelo"}
)
if vegetation_rendered != len(manifest.get("vegetation_models", {})):
    raise SystemExit("Not all mapped vegetation assets could be rendered")

# Prepare road, terrain and vehicle sprite atlases for visual review.
# These are staged as assets only; runtime binding follows after footprint validation.
for group_name in ("road_models", "terrain_models", "vehicle_models"):
    expected = len(manifest.get(group_name, {}))
    actual = render_auxiliary_group(group_name, top_down=True)
    if actual != expected:
        raise SystemExit(f"Incomplete {group_name}: rendered {actual}/{expected}")

# Re-render the complete asset set after the renderer integration commit.
