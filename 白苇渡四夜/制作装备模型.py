"""Build editable fantasy equipment and transparent orthographic previews for Baiweidu."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent
MODELS = ROOT / "装备模型"
RENDERS = Path(sys.argv[sys.argv.index("--") + 1])


def color(name, hex_value, metallic=0, glow=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = list(bytes.fromhex(hex_value))
    rgb = [((v/255 + .055) / 1.055) ** 2.4 if v > 10 else v/255/12.92 for v in rgb]
    mat.diffuse_color = (*rgb, 1)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = .54 if metallic else .81
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Emission Color"].default_value = mat.diffuse_color
    shader.inputs["Emission Strength"].default_value = glow
    return mat


def assign(obj, name, mat):
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def block(name, at, size, mat, bevel=.035):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    obj = assign(bpy.context.object, name, mat)
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Hand-worn edges", "BEVEL")
        mod.width, mod.segments = bevel, 2
        obj.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    return obj


def rod(name, a, b, radius, mat, end=None, sides=8):
    start, finish = Vector(a), Vector(b)
    delta = finish-start
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=end if end is not None else radius,
                                   depth=delta.length, location=(start+finish)/2)
    obj = assign(bpy.context.object, name, mat)
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return obj


def line(name, points, radius, mat):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth, curve.bevel_resolution = radius, 2
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for vertex, point in zip(spline.points, points):
        vertex.co = (*point, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    return assign(obj, name, mat)


def wrap(name, center, radius, turns, pitch, mat):
    x,y,z = center
    points = [(x+radius*math.cos(i*math.tau/12), y+radius*math.sin(i*math.tau/12), z+i*pitch/12)
              for i in range(12*turns+1)]
    line(name, points, .025, mat)


def grapnel(p):
    rod("Salt-darkened handle", (0,0,-1.1), (0,0,.72), .078, p["wood"], .095)
    rod("Iron socket", (0,0,.51), (0,0,.81), .113, p["iron"])
    line("Bent boat hook", [(0,0,.65),(.04,0,.89),(.22,0,1.01),(.43,0,.96),(.54,0,.79),(.52,0,.62)],
         .083, p["iron"])
    wrap("Hemp grip", (0,0,-1.02), .086, 7, .054, p["cloth"])
    rod("Brass cap", (0,0,-1.13), (0,0,-1.04), .105, p["brass"])


def hammer(p):
    rod("Hardwood shaft", (0,0,-1.14), (0,0,.84), .084, p["wood"], .114)
    block("Blue coastal granite head", (0,0,.71), (1.34,.57,.59), p["stone"], .12)
    for side in (-1,1):
        block("Forged striking cheek", (side*.49,0,.71), (.20,.584,.57), p["iron"], .034)
        block("Copper tendon plate", (side*.24,-.275,.71), (.10,.055,.48), p["brass"], .02)
        for z in (.54,.89):
            rod("Dome-headed rivet", (side*.24,-.31,z), (side*.24,-.355,z), .042, p["brass"])
    wrap("Woven handle", (0,0,-1.04), .096, 8, .059, p["cloth"])


def bow(p):
    limb = [(0,0,0),(-.04,0,.29),(.015,0,.56),(.13,0,.82),(.32,0,1.06),(.30,0,1.25)]
    for sign in (-1,1):
        points = [(x,y,z*sign) for x,y,z in limb]
        for index,(a,b) in enumerate(zip(points,points[1:])):
            rod("Hornwood limb", a,b,.067-index*.008,p["wood"],.067-(index+1)*.008)
        line("Buff sinew backing", [(x,y-.06,z) for x,y,z in points[:-1]], .017, p["brass"])
        rod("Horn tip",points[-2],points[-1],.042,p["iron"],.027)
    rod("Worn linen grip", (0,0,-.22), (0,0,.22), .075, p["cloth"])
    wrap("Grip lashing", (0,0,-.22), .075, 7, .063, p["red"])
    line("String", [(.30,0,-1.25),(.41,0,0),(.30,0,1.25)], .019, p["string"])


def arrow(p):
    rod("Bamboo shaft", (0,0,-1.16), (0,0,.88), .040, p["wood"], .034)
    tip=rod("Forged tip", (0,0,.74), (0,0,1.20), .141, p["iron"], .008, sides=4)
    tip.rotation_euler.rotate_axis("Z", math.pi/4)
    for side in (-1,1):
        feather=block("Dyed feather", (side*.115,0,-.90), (.20,.042,.49), p["red"], .019)
        feather.rotation_euler.y=side*.31
    rod("Nock", (0,0,-1.25), (0,0,-1.07), .053, p["brass"])


def torch(p):
    rod("Storm torch handle", (0,0,-1.10), (0,0,.51), .092, p["wood"], .078)
    rod("Ceramic head", (0,0,.33), (0,0,.84), .159, p["iron"], .264)
    rod("Copper collar", (0,0,.59), (0,0,.72), .246, p["brass"], .262)
    wrap("Salt-and-herb linen", (0,0,.29), .166, 4, .065, p["cloth"])
    for x,y,z in ((0,0,1.25),(.13,.04,1.04),(-.115,-.03,1.13)):
        rod("Amber flame", (x,y,.76), (x+.044,y,z), .122,p["glow"],.005, sides=6)


def setup_scene():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 240
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    bpy.ops.object.camera_add(location=(2.8,-8,2.0))
    camera = bpy.context.object
    camera.rotation_euler = (-camera.location).to_track_quat("-Z","Y").to_euler()
    camera.data.type, camera.data.ortho_scale = "ORTHO", 3.15
    scene.camera = camera
    for name, position, power in (("Lantern key",(-3,-4,5),720),("Sea bounce",(4,-2,2),360),("Rim",(2,4,4),520)):
        bpy.ops.object.light_add(type="AREA", location=position)
        light = bpy.context.object
        light.name, light.data.energy, light.data.shape, light.data.size = name,power,"DISK",4
        light.rotation_euler = (-light.location).to_track_quat("-Z","Y").to_euler()
    return scene


MODELS.mkdir(exist_ok=True)
RENDERS.mkdir(exist_ok=True)
for key, create in (("old",grapnel),("hammer",hammer),("bow",bow),("arrow",arrow),("torch",torch)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {
        "wood":color("Weathered timber","9C613A"),
        "stone":color("Blue-green granite","629598"),
        "iron":color("Salt-pitted iron","56717B",.22),
        "brass":color("Old copper","C6874A",.24),
        "cloth":color("Hemp tape","C8A37F"),
        "red":color("Red cotton","9F4B38"),
        "string":color("Pale sinew","EBD6A1"),
        "glow":color("Torch ember","FFB04D",glow=.60),
    }
    create(mats)
    scene = setup_scene()
    scene.render.filepath = str(RENDERS / f"{key}.png")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / f"{key}.blend"))
    bpy.ops.render.render(write_still=True)
