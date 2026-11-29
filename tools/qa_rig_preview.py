"""Produce a light contact sheet of actual posed geometry for visual rig QA.
Run inside Blender with -- <output directory>.
No modifications to the source blend file.
"""
import bpy, sys, json, math
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index("--")+1])
out.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene
meshes=[o for o in scene.objects if o.type=="MESH"]
rigs=[o for o in scene.objects if o.type=="ARMATURE"]
if not meshes or not rigs: raise RuntimeError("Missing geometry or rig")
rig=rigs[0]
scene.frame_set(1)
bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(v) for o in meshes for v in o.bound_box]
lo=Vector([min(p[i] for p in points) for i in range(3)])
hi=Vector([max(p[i] for p in points) for i in range(3)])
center=(lo+hi)/2
size=max(hi-lo)
camdata=bpy.data.cameras.new("QA_Camera")
cam=bpy.data.objects.new("QA_Camera",camdata)
scene.collection.objects.link(cam);scene.camera=cam
camdata.type="ORTHO";camdata.ortho_scale=size*1.6
scene.render.engine="CYCLES"
scene.cycles.device="CPU";scene.cycles.samples=6
scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
for p,power in [((3,-4,6),900),((-3,2,4),600)]:
    data=bpy.data.lights.new("QA_light","AREA");data.energy=power*size**2;data.size=size*3
    light=bpy.data.objects.new("QA_light",data);scene.collection.objects.link(light)
    light.location=center+Vector(p)*size
    light.rotation_euler=(center-light.location).to_track_quat("-Z","Y").to_euler()
for angle,label in [(-90,"front"),(-30,"threequarter"),(0,"side")]:
    a=math.radians(angle)
    cam.location=center+Vector((math.cos(a),math.sin(a),.2))*size*4
    cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
    for frame in (1,7,19):
        scene.frame_set(frame)
        scene.render.filepath=str(out/f"{label}_{frame:02d}.png")
        bpy.ops.render.render(write_still=True)
weights=[]
for mesh in meshes:
    empty=sum(not any(g.weight>0.00001 for g in v.groups) for v in mesh.data.vertices)
    weights.append({"mesh":mesh.name,"vertices":len(mesh.data.vertices),"unweighted":empty,"armature_modifiers":sum(m.type=="ARMATURE" for m in mesh.modifiers)})
(out/"qa.json").write_text(json.dumps({"bones":[b.name for b in rig.data.bones],"weights":weights,"actions":[a.name for a in bpy.data.actions],"status":"visual approval required"},indent=2))
