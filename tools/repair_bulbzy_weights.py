"""Repair Bulbzy skin weights with a decimated proxy and nearest-surface transfer.
Original prototype is never overwritten. Run in Blender background mode.
"""
import bpy, sys, json, math
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index("--")+1:]
dst=Path(args[0]); dst.parent.mkdir(parents=True,exist_ok=True)
if dst.exists(): raise RuntimeError("Output already exists; preserve it")
rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
mesh=next(o for o in bpy.context.scene.objects if o.type=="MESH")
scene=bpy.context.scene
scene.frame_set(1)
rig.data.pose_position="REST"
bpy.context.view_layer.update()
def activate(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True);bpy.context.view_layer.objects.active=o
def clear(o):
    for m in list(o.modifiers):
        if m.type=="ARMATURE": o.modifiers.remove(m)
    o.vertex_groups.clear()
def coverage(o):
    return sum(any(g.weight>1e-6 for g in v.groups) for v in o.data.vertices)
# Keep original geometry and materials, construct independent proxy.
proxy=mesh.copy();proxy.data=mesh.data.copy()
scene.collection.objects.link(proxy);proxy.name="QA_weight_proxy"
clear(proxy);clear(mesh)
activate(proxy)
dec=proxy.modifiers.new("Weight proxy decimation","DECIMATE")
dec.ratio=min(1.,18000/max(1,len(proxy.data.vertices)))
bpy.ops.object.modifier_apply(modifier=dec.name)
# Add tail controls. Body faces -Y in imported Blender coordinates.
# Tail extends towards +Y; these are approximate anatomical landmarks.
pts=[mesh.matrix_world @ Vector(v) for v in mesh.bound_box]
lo=Vector([min(p[i] for p in pts) for i in range(3)])
hi=Vector([max(p[i] for p in pts) for i in range(3)])
cx=(lo.x+hi.x)/2; h=hi.z-lo.z; d=hi.y-lo.y
activate(rig);bpy.ops.object.mode_set(mode="EDIT")
for n,a,b,p in [
    ("tail.01",(cx,lo.y+.48*d,lo.z+.26*h),(cx,lo.y+.66*d,lo.z+.20*h),"pelvis"),
    ("tail.02",(cx,lo.y+.66*d,lo.z+.20*h),(cx,lo.y+.84*d,lo.z+.16*h),"tail.01"),
    ("tail.03",(cx,lo.y+.84*d,lo.z+.16*h),(cx,hi.y,lo.z+.16*h),"tail.02")]:
    e=rig.data.edit_bones.new(n);e.head=rig.matrix_world.inverted()@Vector(a);e.tail=rig.matrix_world.inverted()@Vector(b);e.parent=rig.data.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")
activate(proxy);rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
count=coverage(proxy)
method="proxy automatic heat weights"
# A deterministic fallback assigns smooth weights by distances to rest bones.
# Only a prototype: anatomical inspection remains mandatory.
if count<len(proxy.data.vertices):
    method="proxy distance fallback"
    proxy.vertex_groups.clear()
    bones=[b for b in rig.data.bones if b.use_deform]
    segs=[(b.name,rig.matrix_world@b.head_local,rig.matrix_world@b.tail_local) for b in bones]
    groups={n:proxy.vertex_groups.new(name=n) for n,a,b in segs}
    scale=max(h,d,hi.x-lo.x)*.025
    for v in proxy.data.vertices:
        p=proxy.matrix_world@v.co; scores=[]
        for n,a,b in segs:
            ab=b-a; t=max(0.,min(1.,(p-a).dot(ab)/max(ab.length_squared,1e-12)))
            dist=(p-a-t*ab).length
            scores.append((dist,n))
        best=sorted(scores)[:3]
        ws=[(n,1/(dist+scale)**4) for dist,n in best];total=sum(w for n,w in ws)
        for n,w in ws: groups[n].add([v.index],w/total,"REPLACE")
    if not any(m.type=="ARMATURE" for m in proxy.modifiers):
        m=proxy.modifiers.new("Armature","ARMATURE");m.object=rig
if coverage(proxy)!=len(proxy.data.vertices): raise RuntimeError("Proxy weight coverage incomplete")
# Transfer rest pose weights from the proxy surface to original high-poly mesh.
for g in proxy.vertex_groups: mesh.vertex_groups.new(name=g.name)
activate(mesh)
m=mesh.modifiers.new("Proxy weight transfer","DATA_TRANSFER")
m.object=proxy;m.use_vert_data=True;m.data_types_verts={"VGROUP_WEIGHTS"}
m.vert_mapping="POLYINTERP_NEAREST";m.layers_vgroup_select_src="ALL";m.layers_vgroup_select_dst="NAME"
bpy.ops.object.modifier_apply(modifier=m.name)
if coverage(mesh)!=len(mesh.data.vertices): raise RuntimeError("Original mesh weight coverage incomplete")
m=mesh.modifiers.new("Deform","ARMATURE");m.object=rig
m.use_deform_preserve_volume=True
proxy_count=len(proxy.data.vertices)
bpy.data.objects.remove(proxy,do_unlink=True)
rig.data.pose_position="POSE"
# Tail sway supplements existing in-place walk.
for frame in (1,7,13,19,25):
    phase=2*math.pi*(frame-1)/24
    for i in range(1,4):
        p=rig.pose.bones[f"tail.{i:02}"];p.rotation_mode="XYZ";p.rotation_euler=(0,0,.12*math.sin(phase-i*.35))
        p.keyframe_insert(data_path="rotation_euler",frame=frame,group=p.name)
# Quantitatively test evaluated geometry; not just presence of vertex groups.
def sample(frame):
    scene.frame_set(frame);bpy.context.view_layer.update()
    ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());data=ev.to_mesh()
    try: return [data.vertices[i].co.copy() for i in range(0,len(data.vertices),max(1,len(data.vertices)//2000))]
    finally: ev.to_mesh_clear()
a,b=sample(7),sample(19)
motion=max((x-y).length for x,y in zip(a,b))
if motion<max(h,d)*1e-4: raise RuntimeError("No measurable animated deformation")
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(dst))
report={"method":method,"original_vertices":len(mesh.data.vertices),"proxy_vertices":proxy_count,"weighted_vertices":coverage(mesh),"unweighted":len(mesh.data.vertices)-coverage(mesh),"max_sampled_motion":motion,"status":"visual approval required"}
(dst.parent/"repair_report.json").write_text(json.dumps(report,indent=2))
print(json.dumps(report),flush=True)
