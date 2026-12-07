"""Cross real winning player center and head segments against actual static
visible mesh triangles/boxes in a separate physics space; does not change game."""
import os,sys,tempfile,pathlib,json,subprocess
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from visual_roster_audit import REPLAYS
P=pathlib.Path
HOOK="""
var probe_space := RID()
var probe_body := RID()
var probe_shapes : Array[Shape3D] = []
var probe_meshes := {}
var probe_names : Array = []
var probe_prev := Vector3.ZERO
var probe_tick := 0
var probe_seen := {}
var probe_ready := false
var probe_verified:=false
func _initialize():
    super._initialize()
    physics_frame.connect(_probe_frame)
func _finalize():
    if probe_body.is_valid(): PhysicsServer3D.free_rid(probe_body)
    if probe_space.is_valid(): PhysicsServer3D.free_rid(probe_space)
func _collect_mesh(obj:Node3D, mesh:Mesh, xf:Transform3D, name:String, layers:int):
    if mesh==null or xf.basis.determinant()<0.00001:return
    var bb := mesh.get_aabb()
    var size := bb.size*xf.basis.get_scale().abs()
    var metrics := [size.x,size.y,size.z]
    metrics.sort()
    if metrics[1]<0.95 or metrics[2]<2.25:return
    if layers & 1:return
    var shape:Shape3D
    if not probe_meshes.has(mesh):
        if mesh is BoxMesh:
            shape=BoxShape3D.new()
            shape.size=mesh.size
        else:
            shape=mesh.create_trimesh_shape()
            if shape is ConcavePolygonShape3D: shape.backface_collision=true
        if shape==null:return
        probe_meshes[mesh]=shape
        probe_shapes.append(shape)
    else:shape=probe_meshes[mesh]
    PhysicsServer3D.body_add_shape(probe_body,shape.get_rid(),xf)
    var mat:Material=obj.material_override
    if mat==null and mesh.get_surface_count()>0:mat=mesh.surface_get_material(0)
    var tag:=""
    if mat is ShaderMaterial and mat.shader:tag=mat.shader.resource_path
    elif mat is StandardMaterial3D:tag=str(mat.albedo_color)
    probe_names.append([name,str(xf*bb.get_center()),str(size),layers,tag,mesh.get_class()])
func _seed_probe(g):
    probe_space=PhysicsServer3D.space_create()
    PhysicsServer3D.space_set_active(probe_space,true)
    probe_body=PhysicsServer3D.body_create()
    PhysicsServer3D.body_set_mode(probe_body,PhysicsServer3D.BODY_MODE_STATIC)
    PhysicsServer3D.body_set_space(probe_body,probe_space)
    var skipped := []
    for fld in ["player","rider","roll","rope","plunger","coil","stall_backdrop","victory_paper"]:
        var n=g.get(fld)
        if n is Node:skipped.append(n)
    for kind in ["MeshInstance3D","MultiMeshInstance3D"]:
        for node in g.find_children("*",kind,true,false):
            if not node.is_visible_in_tree():continue
            var banned:=false
            for actor:Node in skipped:
                if node==actor or actor.is_ancestor_of(node):
                    banned=true;break
            if banned:continue
            var label:String=str(g.get_path_to(node))
            var layers:=0
            for child in node.get_children():
                if child is StaticBody3D:layers=layers|child.collision_layer
            if node is MeshInstance3D:
                _collect_mesh(node,node.mesh,node.global_transform,label,layers)
            elif node.multimesh!=null and node.multimesh.mesh!=null:
                var mm:MultiMesh=node.multimesh
                for j in mm.instance_count:
                    _collect_mesh(node,mm.mesh,node.global_transform*mm.get_instance_transform(j),label+" #"+str(j),layers)
    var dummy:=BoxShape3D.new()
    dummy.size=Vector3(4,4,4)
    probe_shapes.append(dummy)
    PhysicsServer3D.body_add_shape(probe_body,dummy.get_rid(),Transform3D(Basis.IDENTITY,Vector3(12000,0,0)))
    print("SCANNED ",probe_names.size())
    probe_ready=true
func _probe_frame():
    var g=current_scene
    if g==null or not g.has_method("level_key") or g.level_key()!=KEY or g.get("mode")!="play" or g.race_seconds<0.12:return
    if not probe_ready:
        _seed_probe(g)
        probe_prev=g.player.global_position
        return
    probe_tick+=1
    var pos:Vector3=g.player.global_position
    var dt:float=g.race_seconds
    if probe_prev.distance_to(pos)<0.003:return
    if probe_prev.distance_to(pos)>3:
        probe_prev=pos;return
    var query=PhysicsServer3D.space_get_direct_state(probe_space)
    if not query:return
    if not probe_verified:
        var posctrl=query.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(12000,10,0),Vector3(12000,-10,0)))
        if posctrl.is_empty():
            if probe_tick%30==0:push_error("No positive control in isolated physics space")
            return
        print("POSITIVE ",posctrl.position)
        probe_verified=true
    # These are reachable OFF-LINE directions, separate from a normal
    # rider crossing. A visible face with no real shape is confirmed with
    # a game-sized physics sphere at the exact ray/triangle intersection.
    if probe_tick%22==0 and dt>.8:
        var sphere:=SphereShape3D.new()
        sphere.radius=.34
        var origin:=pos+Vector3.UP*.45
        for direction:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.DOWN,Vector3.UP,
                Vector3(-1,-.4,-1),Vector3(1,-.4,-1),Vector3(-1,-.9,0),Vector3(1,-.9,0),Vector3(0,-.9,-1)]:
            var dir:=direction.normalized()
            var end:=origin+dir*31.0
            var viz=query.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end))
            if viz.is_empty():continue
            var idx:int=viz.shape
            if idx<0 or idx>=probe_names.size():continue
            var point:Vector3=viz.position
            var distance:float=point.distance_to(origin)
            if distance<.7: continue
            var world:Dictionary=g.surface_hit(origin,point+dir*1.4,g.player.collision_mask)
            if not world.is_empty():continue
            var sq:=PhysicsShapeQueryParameters3D.new()
            sq.shape=sphere
            sq.collision_mask=g.player.collision_mask
            sq.exclude=[g.player.get_rid()]
            sq.transform=Transform3D(Basis.IDENTITY,point)
            var overlaps:Array=g.get_world_3d().direct_space_state.intersect_shape(sq,1)
            if not overlaps.is_empty():continue
            var slot:="open"+str(idx)
            if probe_seen.has(slot) and float(probe_seen[slot])<=distance:continue
            probe_seen[slot]=distance
            print("BOUNDARY ",JSON.stringify({"time":dt,"position":str(point),"player":str(pos),"distance":distance,"name":probe_names[idx][0],"mesh_center":probe_names[idx][1],"mesh_size":probe_names[idx][2],"existing_mask":probe_names[idx][3],"mat":probe_names[idx][4],"mesh_type":probe_names[idx][5]}))
    for typ in ["body","head","camera"]:
        if typ=="camera" and probe_tick%6!=0:continue
        var offset := Vector3.UP*.95 if typ=="head" else Vector3.ZERO
        var start:Vector3=probe_prev+offset
        var end:Vector3=pos+offset
        if typ=="camera":
            start=pos+Vector3.UP*.65
            end=g.camera.global_position
        var ray:=PhysicsRayQueryParameters3D.create(start,end)
        ray.hit_back_faces=true
        ray.hit_from_inside=true
        var hit=query.intersect_ray(ray)
        if hit.is_empty():continue
        var idx:int=hit.shape
        if idx<0 or idx>=probe_names.size():continue
        var key:=str(typ)+str(idx)
        if probe_seen.has(key):continue
        # Reject decorative skins already protected at the same point by a
        # real fixture. A camera-only hit is reported SEPARATELY from clipping.
        var dir:=start.direction_to(end)
        var phys:Dictionary=g.surface_hit(start-dir*.53,end+dir*.53,g.player.collision_mask)
        if not phys.is_empty() and phys.position.distance_to(hit.position)<1.15:continue
        probe_seen[key]=true
        print("CROSS ",JSON.stringify({"type":typ,"time":dt,"position":str(hit.position),"name":probe_names[idx][0],"mesh_center":probe_names[idx][1],"mesh_size":probe_names[idx][2],"existing_mask":probe_names[idx][3]}))
    probe_prev=pos
"""
def run(config):
 k,proj,dest=config
 s,args=REPLAYS[k]; d=dest/k;d.mkdir(parents=True,exist_ok=True)
 with tempfile.TemporaryDirectory() as t:
  f=P(t)/'s.gd';f.write_text('extends "res://tests/%s.gd"\nconst SURFACE_COURSE_KEY:="%s"\n'%(s,k)+HOOK.replace("!=KEY","!=SURFACE_COURSE_KEY"))
  # Native render backend updates all MultiMesh transforms; draw loop stays off.
  cmd=['godot','--display-driver','x11','--rendering-method','gl_compatibility','--audio-driver','Dummy','--disable-render-loop','--path',str(proj),'--resolution','390x844','--fixed-fps','120','--script',str(f)]
  if args: cmd+=['--']+args
  with open(d/'solid_probe.log','w') as o:
   try:r=subprocess.run(cmd,stdout=o,stderr=subprocess.STDOUT,env=dict(os.environ,XDG_DATA_HOME=t+'/d',XDG_CONFIG_HOME=t+'/c',XDG_CACHE_HOME=t+'/ca'),timeout=160).returncode
   except subprocess.TimeoutExpired:r=124
  log=(d/'solid_probe.log').read_text().splitlines(); ev=[json.loads(l[6:]) for l in log if l.startswith('CROSS ')]
  print(k,r,[l for l in log if l.startswith('SCANNED')],[(e['type'],round(e['time'],2)) for e in ev if e['type']!='camera'][:20],flush=True)
  edges=[json.loads(l[9:]) for l in log if l.startswith('BOUNDARY ')]
  by_name={}
  for edge in edges:
   if edge['name'] not in by_name or edge['distance']<by_name[edge['name']]['distance']: by_name[edge['name']]=edge
  (d/'neighbouring_surfaces.json').write_text(json.dumps(sorted(by_name.values(),key=lambda e:e['distance']),indent=2))
  (d/'structural.json').write_text(json.dumps(ev,indent=2))
  return r==0 and any(l.startswith('POSITIVE ') for l in log) and not any(l.startswith('SCRIPT ERROR') for l in log)
if __name__=='__main__':
 if len(sys.argv)<3: raise SystemExit("Usage: python tests/visual_surface_probe.py PROJECT OUT [course ...] (requires a live X11 display)")
 proj=P(sys.argv[1]).resolve();dest=P(sys.argv[2]).resolve()
 with ThreadPoolExecutor(max_workers=3) as ex: ok=all(ex.map(run,[(k,proj,dest) for k in (sys.argv[3:] or REPLAYS)]))
 raise SystemExit(0 if ok else 1)
