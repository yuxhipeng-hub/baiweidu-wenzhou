"""Blender source for the iron bowl and its animated flame passes."""
from math import cos, pi, sin
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector


ROOT=Path(__file__).resolve().parent


def material(name,color,roughness=.8,emission=0):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    mat.node_tree.nodes.clear()
    shader=mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    output=mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
    output.location.x=320
    mat.node_tree.links.new(shader.outputs["BSDF"],output.inputs["Surface"])
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Roughness"].default_value=roughness
    shader.inputs["Emission Color"].default_value=(*color,1)
    shader.inputs["Emission Strength"].default_value=emission
    return mat


def mesh(name,vertices,faces,mat):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def ring_mesh(name,profile,mat,segments=24,closed=False):
    vertices=[(u+r*cos(i*2*pi/segments),v+r*sin(i*2*pi/segments),z)
              for u,v,r,z in profile for i in range(segments)]
    count=len(profile)
    faces=[]
    for j in range(count if closed else count-1):
        k=(j+1)%count
        faces.extend((j*segments+i,j*segments+(i+1)%segments,
                      k*segments+(i+1)%segments,k*segments+i) for i in range(segments))
    if not closed:
        faces.extend((tuple(reversed(range(segments))),tuple(range((count-1)*segments,count*segments))))
    return mesh(name,vertices,faces,mat)


def box(name,center,dimensions,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=center)
    obj=bpy.context.object
    obj.name=name
    obj.dimensions=dimensions
    obj.data.materials.append(mat)
    return obj


def stone(name,center,size,mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=center)
    obj=bpy.context.object
    obj.name=name
    obj.scale=size
    obj.data.materials.append(mat)
    return obj


def aim(obj,point):
    obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()


def create():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    iron=material("Patinated plum iron",(.16,.067,.073))
    rim=material("Worn ochre rim",(.28,.115,.065))
    coal=material("Coal",(.024,.015,.021))
    ember=material("Banked embers",(.28,.031,.004),emission=.30)
    moss=material("Oxide and moss",(.119,.109,.03))
    outer=material("Vermilion flame", (1,.105,.006),emission=.38)
    middle=material("Amber flame", (1,.38,.012),emission=.55)
    inner=material("Golden flame", (1,.81,.11),emission=.57)

    body=ring_mesh("Shallow riveted iron basin",
        [(0,0,r,z) for r,z in ((.29,.44),(.64,.54),(.80,.69),(.81,.76),(.71,.77),
                              (.65,.69),(.54,.52),(.29,.49))],iron,closed=True)
    body.data.materials.append(rim)
    for index,face in enumerate(body.data.polygons):
        if 2<=index//24<=3:
            face.material_index=1
    ring_mesh("Brazier bottom",[(0,0,.31,.46),(0,0,.28,.50)],coal)
    for index,angle in enumerate((-pi/2,pi/6,5*pi/6),1):
        lower=Vector((.68*cos(angle),.68*sin(angle),.10))
        upper=Vector((.52*cos(angle),.52*sin(angle),.55))
        leg=box(f"Forged leg {index}",(lower+upper)/2,(.15,.18,(upper-lower).length),iron)
        leg.rotation_euler=(upper-lower).to_track_quat("Z","Y").to_euler()
        foot=box(f"Weathered shoe {index}",(lower.x,lower.y,.08),(.21,.20,.115),moss)
        foot.rotation_euler[2]=angle
        for tall,radius in ((.59,.68),(.44,.60)):
            stone(f"Rivet {index}",(radius*cos(angle),radius*sin(angle),tall),(.049,.049,.049),rim)

    rng=random.Random(178)
    for index in range(18):
        angle=index*2.399
        radius=.47*(index/17)**.5
        obj=stone(f"Charcoal {index:02}",(radius*cos(angle),radius*sin(angle),.535+rng.random()*.05),
                  (.07+rng.random()*.043,.066+rng.random()*.031,.054+rng.random()*.032),
                  ember if index in (4,8,14) else coal)
        obj.rotation_euler[2]=angle
    body_objects=set(bpy.data.objects)
    flames=[]
    for index,(x,y,w,h,lean,mat) in enumerate((
        (-.16,.07,.175,.53,-.13,outer),(.11,.058,.146,.43,.13,outer),
        (-.125,-.03,.135,.47,-.12,middle),(.08,-.03,.135,.37,.12,middle),
        (.015,-.18,.133,.28,.052,inner),(-.075,-.155,.066,.225,-.05,inner)),1):
        flame=ring_mesh(f"Flame tongue {index}",
          [(0,0,w*.54,0),(0,0,w,.12*h),(lean*.38,0,w*.60,.49*h),
           (lean*.61,0,w*.32,.76*h),(lean,0,.004,h)],mat,segments=7)
        flame.location=(x,y,.64)
        flames.append(flame)
    for frame in range(1,5):
        for index,obj in enumerate(flames):
            obj.scale=(1+.13*sin(frame*1.61+index*.71),1,1+.19*cos(frame*1.57+index*1.43))
            obj.rotation_euler[1]=.095*sin(frame*1.57+index*.85)
            obj.keyframe_insert("scale",frame=frame)
            obj.keyframe_insert("rotation_euler",frame=frame)

    bpy.ops.object.camera_add(location=(.9,-3.7,3.2))
    cam=bpy.context.object
    aim(cam,(0,0,.56))
    cam.data.type="ORTHO"
    cam.data.ortho_scale=2.14
    scene=bpy.context.scene
    scene.camera=cam
    for name,loc,color,power in (
        ("Warm harbor key",(-3,-4,4),(1,.52,.28),240),
        ("Cool sky fill",(2,1,4),(.53,.68,1),170)):
        bpy.ops.object.light_add(type="AREA",location=loc)
        light=bpy.context.object
        light.name,light.data.color,light.data.energy=name,color,power
        light.data.shape="DISK"
        light.data.size=3.5
        aim(light,(0,0,.5))
    scene.render.engine="CYCLES"
    scene.cycles.device="CPU"
    scene.cycles.samples=12
    scene.render.resolution_x=scene.render.resolution_y=128
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.image_settings.color_mode="RGBA"
    scene.render.film_transparent=True
    scene.view_settings.view_transform="Standard"
    scene.frame_start,scene.frame_end=1,4
    scene.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"铸铁火盆.blend"))

    if "--" in sys.argv and "--render-flames" in sys.argv[sys.argv.index("--")+1:]:
        for obj in body_objects:
            obj.hide_render=True
        for frame in range(1,5):
            scene.frame_set(frame)
            scene.render.filepath=str(ROOT/f"火焰原图-{frame}.png")
            bpy.ops.render.render(write_still=True)


if __name__=="__main__":
    create()
