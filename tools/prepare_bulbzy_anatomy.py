"""Prepare editable anatomical landmarks on the original textured mesh.
Open the saved blend in Blender, adjust the named empties to actual joints.
No automatic skinning or animation is claimed at this stage.
"""
import bpy,sys
from pathlib import Path
from mathutils import Vector
src,dst=map(Path,sys.argv[sys.argv.index("--")+1:][:2])
if dst.exists(): raise RuntimeError("Existing anatomy scene preserved")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
if not meshes: raise RuntimeError("No mesh")
points=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector([min(p[i] for p in points) for i in range(3)])
hi=Vector([max(p[i] for p in points) for i in range(3)])
c=(lo+hi)/2; w,d,h=hi-lo
col=bpy.data.collections.new("ANATOMIE - deplacer les reperes")
bpy.context.scene.collection.children.link(col)
def marker(name,x,y,z):
    o=bpy.data.objects.new(name,None);col.objects.link(o)
    o.empty_display_type="SPHERE";o.empty_display_size=h*.025
    o.show_in_front=True;o.show_name=True
    o.location=(c.x+x*w,lo.y+y*d,lo.z+z*h)
    return o
marker("bassin",0,.45,.36)
marker("corps",0,.45,.60)
marker("tete",0,.45,.83)
for suffix,s in [("L",1),("R",-1)]:
    marker("epaule."+suffix,s*.27,.42,.55)
    marker("coude."+suffix,s*.36,.40,.39)
    marker("poignet."+suffix,s*.43,.36,.25)
    marker("hanche."+suffix,s*.15,.42,.26)
    marker("genou."+suffix,s*.18,.38,.14)
    marker("cheville."+suffix,s*.18,.35,.055)
    marker("orteil."+suffix,s*.18,.22,.025)
for i,(y,z) in enumerate([(.53,.24),(.68,.16),(.84,.12),(.97,.12)]):
    marker("queue.%02d"%i,0,y,z)
# Preserve texture resources and set a clean initial viewport.
bpy.ops.file.pack_all()
bpy.ops.object.select_all(action="DESELECT")
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            space=area.spaces.active
            space.shading.type="SOLID";space.shading.color_type="TEXTURE"
            space.region_3d.view_distance=max(w,d,h)*2.5
            space.region_3d.view_location=c
dst.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(dst))
print("Anatomical landmarks prepared; positions must be visually adjusted.")
