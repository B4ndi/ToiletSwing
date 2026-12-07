#!/usr/bin/env python3
"""Record native portrait frames on known live swing-input replays.
Run under a working OpenGL display, e.g. python3 tests/visual_roster_audit.py
--project . --out /tmp/captures. Real chase camera; no game-side positions set.
The same script compares snapshots before and after a visual change.
"""
import argparse, json, os, pathlib, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
P=pathlib.Path
REPLAYS={
 "level1":("giant_bathroom",[]),"level2":("water_park_ordinary_route",[]),
 "level3":("crane_yard",[]),"level4":("cruise_ship",[]),"level5":("shopping_atrium",[]),
 "festival":("prototype_festival",[]),"laundry":("prototype_laundry",[]),"clock":("prototype_clock",[]),
 "gondola":("prototype_gondola",["nominal"]),"orbit":("prototype_orbit",[]),
 "pinball":("expansion_pinball",[]),"minigolf":("expansion_minigolf",[]),
 "aquarium":("expansion_aquarium",["ordinary"]),"canopy":("expansion_canopy",[]),
 "baggage":("expansion_baggage",[]),"hotel":("expansion_hotel",[]),
 "museum":("expansion_museum",[]),"desert":("expansion_desert",[]),
 "sewer":("expansion_sewer",["ordinary"]),"foundry":("expansion_foundry",[]),
 "roadworks":("workshop_routes",[]),"hardware":("workshop_routes",["--hardware"]),
 "pottery":("clay_garden_replay",[]),"garden":("clay_garden_replay",["--garden"]),
 "record_shop":("batch_record_shop",[]),"mail_train":("mail_train_replay",[]),
 "backstage":("backstage_routes",[]),"rainy_rooftops":("rainy_rooftops_replay",[]),
 "sushi_bar":("sushi_bar_routes",[]),"radio_array":("radio_array_routes",[]),
 "bakery":("bakery_routes",[]),"fossil_dig":("fossil_dig_routes",[]),
 "movie_backlot":("movie_backlot_routes",[]),"kite_beach":("kite_beach_routes",[]),
 "after_hours_library":("after_hours_library_routes",[]),
 "sewing_studio":("sewing_studio_routes",[]),"salt_flats":("salt_flats_routes",[]),
 "skate_bowl":("skate_bowl_routes",[]),"phone_repair":("phone_repair_routes",[]),
 "lantern_canal_market":("lantern_canal_market_routes",[]),
 "dragon_parade":("dragon_parade_routes",[]),"ice_sculpture_trail":("ice_sculpture_trail_routes",[]),
 "paper_city_blueprint":("paper_city_blueprint_routes",[]),"wind_up_toy_workshop":("wind_up_toy_workshop_routes",[]),
 "lake_buoy_regatta":("lake_buoy_regatta_routes",[]),
 "giant_dog_groomer":("groomer_routes",[]),
 "echo_cavern":("echo_cavern_routes",[]),
 "plumbing_dispatch_hq":("plumbing_dispatch_routes",[]),
 "last_roll_warehouse":("last_roll_warehouse_routes",[]),
 "royal_throne":("royal_throne_routes",[]),
}
HOOK='''
var audit_index := 0
var audit_next := .38
func _initialize():
    RenderingServer.render_loop_enabled = false
    physics_frame.connect(_audit_tick)
    super._initialize()

func _audit_tick():
    var g = current_scene
    if g == null or not g.has_method("level_key") or g.level_key()!=AUDIT_COURSE_KEY or g.get("mode")!="play" or g.get("race_seconds")==null: return
    var t:float=g.race_seconds
    if t<audit_next: return
    RenderingServer.force_draw(false)
    var img:Image = root.get_texture().get_image()
    if img==null or img.is_empty() or img.get_size()!=Vector2i(390,844):
        push_error("Audit readback failed, expected native 390x844")
        quit(1);return
    var fname:String="%02d.png"%audit_index
    var path:=OS.get_environment("SWING_AUDIT_OUT").path_join(fname)
    if img.save_png(path)!=OK: push_error("Cannot save "+path);quit(1);return
    var arm:float=g.camera.global_position.distance_to(g.player.global_position)
    var gresult := {"file":fname,"time":t,"player":str(g.player.position),"camera":str(g.camera.global_position),"chase_arm":arm,"key":AUDIT_COURSE_KEY,"attached":g.attached}
    print("AUDIT ",JSON.stringify(gresult))
    audit_index+=1
    audit_next+=2.4
'''
def main():
 ap=argparse.ArgumentParser(description=__doc__)
 ap.add_argument('--project',default='.');ap.add_argument('--out',required=True)
 ap.add_argument('--jobs',type=int,default=2);ap.add_argument('keys',nargs='*')
 a=ap.parse_args(); base=P(a.project).resolve();out=P(a.out).resolve();out.mkdir(parents=True,exist_ok=True)
 def do(key):
  test,args=REPLAYS[key]; dest=out/key;dest.mkdir(exist_ok=True)
  with tempfile.TemporaryDirectory(prefix="swing-audit-"+key) as tmp:
   root=P(tmp);gd=root/'visual.gd'
   # Godot's .gd parser does not mix inherited tabs and spaces within a function.
   gd.write_text(f'extends "res://tests/{test}.gd"\nconst AUDIT_COURSE_KEY:="{key}"\n'+HOOK)
   env=dict(os.environ,XDG_DATA_HOME=str(root/'data'),XDG_CONFIG_HOME=str(root/'config'),XDG_CACHE_HOME=str(root/'cache'),SWING_AUDIT_OUT=str(dest))
   cmd=['godot','--path',str(base),'--display-driver','x11','--rendering-method','gl_compatibility','--audio-driver','Dummy','--resolution','390x844','--disable-render-loop','--fixed-fps','120','--script',str(gd)]
   if args: cmd+=['--',*args]
   try:
    with open(dest/'replay.log','w') as f: p=subprocess.run(cmd,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=150)
    log=(dest/'replay.log').read_text()
    metrics=[json.loads(x[6:]) for x in log.splitlines() if x.startswith("AUDIT ")]
    errors=[x for x in log.splitlines() if x.startswith(("SCRIPT ERROR","Parse Error","USER ERROR"))]
    res={'key':key,'status':p.returncode,'samples':len(metrics),'script_errors':errors,'frames':metrics}
   except subprocess.TimeoutExpired:res={'key':key,'status':124,'samples':len(list(dest.glob('*.png')))}
   (dest/'replay.json').write_text(json.dumps(res,indent=2))
   print(f"{key}: exit {res['status']}, {res['samples']} actual chase frames",flush=True)
   return bool(res['status'] or not res['samples'] or res.get('script_errors'))
 with ThreadPoolExecutor(max_workers=a.jobs) as pool: failed=list(pool.map(do,a.keys or REPLAYS))
 return int(any(failed))
if __name__=='__main__':raise SystemExit(main())
