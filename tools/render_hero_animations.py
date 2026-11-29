import bpy, json, math, sys
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index("--")+1:]
source, output=map(Path,args[:2])
output.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
rigs=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
actions=list(bpy.data.actions)
report={"model":source.name,"rigs":len(rigs),"actions":[a.name for a in actions],"exported":[]}
if not meshes or not rigs or not actions:
    report["status"]="No existing rigged animation; manual rigging required"
    (output/"animation_report.json").write_text(json.dumps(report,indent=2))
    sys.exit(0)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.device="CPU"
scene.cycles.samples=12
scene.render.resolution_x=256
scene.render.resolution_y=256
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA"
points=[o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo=Vector([min(p[i] for p in points) for i in range(3)])
hi=Vector([max(p[i] for p in points) for i in range(3)])
center=(lo+hi)/2
size=max(hi-lo)
cam_data=bpy.data.cameras.new("SpriteCamera")
cam=bpy.data.objects.new("SpriteCamera",cam_data)
scene.collection.objects.link(cam)
scene.camera=cam
cam_data.type="ORTHO"
cam_data.ortho_scale=size*1.65
for pos,power in [(Vector((3,-4,6)),900),(Vector((-4,2,4)),600)]:
    data=bpy.data.lights.new("Softbox","AREA")
    data.energy=power*max(size,0.1)**2
    data.shape="DISK";data.size=size*3
    light=bpy.data.objects.new("Softbox",data)
    scene.collection.objects.link(light)
    light.location=center+pos*size
    light.rotation_euler=(center-light.location).to_track_quat("-Z","Y").to_euler()
for kind,words in [("walk",("walk","marche","walking")),("idle",("idle","stand","repos"))]:
    action=next((a for a in actions if any(w in a.name.lower() for w in words)),None)
    if action is None: continue
    rig=rigs[0]
    rig.animation_data_create()
    rig.animation_data.action=action
    for track in rig.animation_data.nla_tracks: track.mute=True
    start,end=action.frame_range
    for direction,angle in [("se",-45),("ne",45)]:
        radians=math.radians(angle)
        cam.location=center+Vector((math.cos(radians),math.sin(radians),0.7))*size*4
        cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
        for i in range(8):
            frame=start+(end-start)*i/8
            scene.frame_set(int(frame),subframe=frame-int(frame))
            target=output/f"{kind}_{direction}_{i:02d}.png"
            scene.render.filepath=str(target)
            bpy.ops.render.render(write_still=True)
            report["exported"].append(target.name)
report["status"]="Rendered existing actions; visual approval required"
(output/"animation_report.json").write_text(json.dumps(report,indent=2))
