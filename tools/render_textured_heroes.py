import bpy,sys,math,json
from pathlib import Path
from mathutils import Vector
src,out=map(Path,sys.argv[sys.argv.index("--")+1:][:2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
scene=bpy.context.scene
rig=next(o for o in scene.objects if o.type=="ARMATURE")
meshes=[o for o in scene.objects if o.type=="MESH"]
pts=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector([min(p[i] for p in pts) for i in range(3)])
hi=Vector([max(p[i] for p in pts) for i in range(3)])
size=max(hi-lo); center=(lo+hi)/2
scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=8
scene.render.threads_mode="FIXED";scene.render.threads=2
scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100
scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
scene.view_settings.view_transform="Standard";scene.view_settings.exposure=-.4
scene.world=bpy.data.worlds.new("World");scene.world.use_nodes=True
scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.2,.2,.2,1)
for pos,power in [((2,-3,4),850),((-3,2,3),350)]:
    bpy.ops.object.light_add(type="AREA",location=center+Vector(pos)*size)
    l=bpy.context.object;l.data.energy=power*size**2;l.data.size=size*2
    l.rotation_euler=(center-l.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add()
cam=bpy.context.object;cam.data.type="ORTHO";cam.data.ortho_scale=size*2.15;scene.camera=cam
actions=list(bpy.data.actions)
rig.animation_data_create()
for track in rig.animation_data.nla_tracks:track.mute=True
report={}
for kind,count in [("idle",4),("walk",8),("run",8),("attack",6),("shoot",6),("dodge",4),("death",6)]:
    a=next((x for x in actions if kind in x.name.lower() or (kind == 'dodge' and 'dash' in x.name.lower())),None)
    if a is None:
        report[kind]="missing";continue
    rig.animation_data.action=a
    start,end=a.frame_range
    for direction,angle in [("se",-45),("ne",45)]:
        rad=math.radians(angle)
        cam.location=center+Vector((math.cos(rad),math.sin(rad),.7))*size*4
        cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
        folder=out/(kind+"_"+direction);folder.mkdir(parents=True,exist_ok=True)
        for i in range(count):
            frame=start+(end-start)*i/(count if kind in ("idle","walk","run") else max(1,count-1))
            scene.frame_set(int(frame),subframe=frame-int(frame))
            target=folder/f"{i:03}.png"
            if target.is_file() and target.stat().st_size>100 and "--refresh" not in sys.argv:continue
            scene.render.filepath=str(target)
            bpy.ops.render.render(write_still=True)
    report[kind]="rendered"
(out/"report.json").write_text(json.dumps(report,indent=2))
