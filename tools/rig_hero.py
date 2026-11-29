"""Create an adjustable humanoid rig prototype, with original GLB untouched.
Run inside Blender: blender -b -t 2 -P rig_hero.py -- model.glb output.blend
Do not use the generated prototype in production before checking deformation.
"""
import bpy, sys, math
from mathutils import Vector
from pathlib import Path
src,dst=map(Path,sys.argv[sys.argv.index("--")+1:][:2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
if not meshes: raise RuntimeError("No mesh")
if any(o.type=="ARMATURE" for o in bpy.context.scene.objects): raise RuntimeError("Already rigged")
bpy.ops.object.select_all(action="DESELECT")
for o in meshes: o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
if len(meshes)>1: bpy.ops.object.join()
mesh=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
pts=[mesh.matrix_world @ Vector(v) for v in mesh.bound_box]
lo=Vector([min(p[i] for p in pts) for i in range(3)])
hi=Vector([max(p[i] for p in pts) for i in range(3)])
w,d,h=hi-lo
if h<=0: raise ValueError("Invalid height")
cx,cy=(lo.x+hi.x)/2,(lo.y+hi.y)/2
def point(x,z,y=0): return (cx+x*w,cy+y*d,lo.z+z*h)
arm=bpy.data.armatures.new("NOXLY_Rig")
rig=bpy.data.objects.new("NOXLY_Rig",arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
mesh.select_set(False);rig.select_set(True)
rig.show_in_front=True
bpy.ops.object.mode_set(mode="EDIT")
def bone(n,a,b,parent=None):
    e=arm.edit_bones.new(n);e.head=a;e.tail=b
    if parent: e.parent=arm.edit_bones[parent]
bone("pelvis",point(0,.40),point(0,.52))
bone("spine",point(0,.52),point(0,.69),"pelvis")
bone("head",point(0,.69),point(0,.94),"spine")
for side,sign in [("L",1),("R",-1)]:
    bone("thigh."+side,point(.14*sign,.44),point(.15*sign,.23),"pelvis")
    bone("shin."+side,point(.15*sign,.23),point(.15*sign,.06),"thigh."+side)
    bone("foot."+side,point(.15*sign,.06),point(.15*sign,.035,-.15),"shin."+side)
    bone("upper_arm."+side,point(.18*sign,.66),point(.36*sign,.52),"spine")
    bone("forearm."+side,point(.36*sign,.52),point(.42*sign,.36),"upper_arm."+side)
bpy.ops.object.mode_set(mode="OBJECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
if not mesh.vertex_groups: raise RuntimeError("Automatic weights failed")
# A prototype in-place walk. No root translation.
scene=bpy.context.scene
scene.render.fps=24
scene.frame_start=1;scene.frame_end=24
for frame in (1,7,13,19,25):
    phase=2*math.pi*(frame-1)/24
    for side,sign in [("L",1),("R",-1)]:
        for name,angle in [("thigh",.38*sign*math.sin(phase)),("shin",.30*max(0,-sign*math.sin(phase))),("upper_arm",-.30*sign*math.sin(phase)),("forearm",.12)]:
            p=rig.pose.bones[name+"."+side]
            p.rotation_mode="XYZ";p.rotation_euler=(angle,0,0)
            p.keyframe_insert(data_path="rotation_euler",frame=frame,group=p.name)
if rig.animation_data and rig.animation_data.action: rig.animation_data.action.name="walk_prototype"
scene.frame_set(1)
dst.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(dst))
print("Prototype saved. Check front axis, joints, weights and foot contact in Blender.")
