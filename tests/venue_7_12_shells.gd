extends SceneTree
## Independent of the winning input tapes. Cast at real off-route walls, the
## prize approach, and four distinct water planes using the live physics space.
const BACKING := preload("res://prototypes/VenueShell.gd").LAYER
const SAMPLES := {
	"Laundromat": [
		[Vector3(73.5,-0.77,-154.4),Vector3(90,-0.77,-154.4),"Curved facade"],
		[Vector3(21.92,-5.55,-331.33),Vector3(21.92,-5.55,-349.0),"Dispatch wall"]],
	"Clocktower": [
		[Vector3(68.04,-3.8,-161.21),Vector3(68.04,-20,-161.21),"Winding paving"],
		[Vector3(-4.09,4.59,-222.49),Vector3(-4.09,4.59,-226.2),"Balcony masonry"]],
	"AlpineGondolas":[
		[Vector3(77.98,27.62,-171.72),Vector3(77.98,21.5,-171.72),"Ski apron"],
		[Vector3(-1.43,1.32,-8.69),Vector3(-1.43,1.32,8.8),"Base station"]],
	"OrbitalRestroom":[
		[Vector3(-8.48,16.15,-52.64),Vector3(-8.48,35.8,-52.64),"Station spine"],
		[Vector3(-25.68,7.58,-533.98),Vector3(-25.68,7.58,-555.0),"Crew quarters"]],
	"Pinball":[
		[Vector3(36.8,0,-360),Vector3(36.8,0,-373),"Backglass foot"],
		[Vector3(-26.5,-4.91,-263.67),Vector3(-26.5,-4.91,-259.2),"Outer wireform"]],
	"MiniGolf":[
		[Vector3(-9.0,14,-145),Vector3(-9.0,14,-151),"Sign hanger"],
		[Vector3(40.5,1.4,-287.96),Vector3(40.5,-7,-298),"Clubhouse bank"]]}
var passed := 0
var failed := 0
func check(ok: bool, msg: String):
	if ok: passed+=1
	else:
		failed+=1
		push_error(msg)
func _initialize(): call_deferred("run")
func run():
	for venue: String in SAMPLES:
		var dir := "prototypes" if venue not in ["Pinball","MiniGolf"] else "expansion"
		var game = load("res://%s/%s.tscn" % [dir,venue]).instantiate()
		root.add_child(game)
		await physics_frame
		await physics_frame
		check((game.player.collision_mask & BACKING)!=0,venue+": scenery excluded from player mask")
		for s: Array in SAMPLES[venue]:
			var hit: Dictionary=game.surface_hit(s[0],s[1],BACKING)
			check(not hit.is_empty() and hit.collider.is_in_group("break_floor"),venue+": missing solid "+s[2])
			if hit.is_empty(): continue
			check((hit.collider.collision_layer & 1)==0,venue+": backing became a grapple surface")
			# A real sphere moved continuously through the entire span must
			# meet the surface too. A successful raycast alone isn't enough.
			check(game.player.test_move(Transform3D(Basis.IDENTITY,s[0]),s[1]-s[0]),venue+": high-speed rider sweep passed through "+s[2])
		if venue=="MiniGolf":
			for center:Vector3 in [Vector3(-8,-14.69,-71),Vector3(-59,-14.69,-138),Vector3(25,-14.69,-222),Vector3(59,-14.69,-255)]:
				var p:=center+Vector3(3.5,0,-3.5)
				var hit:Dictionary=game.surface_hit(p+Vector3.UP*1.5,p-Vector3.UP,BACKING)
				check(not hit.is_empty() and hit.collider.is_in_group("water") and absf(hit.position.y-p.y)<.04,"Dry or misplaced koi water at "+str(p))
		elif venue=="OrbitalRestroom":
			var at:Vector3=game.MOUTH
			var n:Vector3=game.IN_DIR
			check(game.surface_hit(at-n*2.0,at+n*2.0,BACKING).is_empty(),"Backing closes the violet aperture")
		elif venue=="Clocktower":
			check(game.surface_hit(Vector3(-12,3.2,-215),Vector3(-9.5,3.2,-215),BACKING).is_empty(),"Old phantom balcony pier intersects return arc")
		game.free()
	print("Course shell checks: %d passed, %d failed" % [passed,failed])
	quit(0 if failed==0 else 1)
