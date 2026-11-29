import bpy,sys,math
from mathutils import Vector
from pathlib import Path
src,dst=map(Path,sys.argv[sys.argv.index("--")+1:][:2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
if not meshes: raise RuntimeError("No mesh")
pts=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector([min(p[i] for p in pts) for i in range(3)])
hi=Vector([max(p[i] for p in pts) for i in range(3)])
center=(lo+hi)/2
size=max(hi-lo)
if size<=0: raise RuntimeError("Empty bounds")
scene=bpy.context.scene
bpy.ops.object.camera_add(location=center+Vector((1,-1,.85)).normalized()*size*3)
cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO";cam.data.ortho_scale=size*2.15;cam.data.clip_end=max(1000,size*10);scene.camera=cam
for vec,power in [((1,-2,3),650),((-2,1,2),180)]:
    bpy.ops.object.light_add(type="AREA",location=center+Vector(vec)*size)
    light=bpy.context.object;light.data.energy=power*size**2;light.data.shape="DISK";light.data.size=size*2
    light.rotation_euler=(center-light.location).to_track_quat("-Z","Y").to_euler()
scene.world=bpy.data.worlds.new("World");scene.world.use_nodes=True
scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.16,.16,.16,1)
scene.view_settings.view_transform="Standard"
scene.view_settings.exposure=-0.65
scene.view_settings.gamma=1.0
scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=12
scene.render.threads_mode="FIXED";scene.render.threads=2
scene.render.resolution_x=768;scene.render.resolution_y=768;scene.render.resolution_percentage=100
scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
scene.render.filepath=str(dst)
bpy.ops.render.render(write_still=True)
