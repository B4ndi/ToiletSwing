extends SceneTree
## Pure, deterministic milestones: no user save, RNG, clock, shop or physics.
const Rewards := preload("res://PearlRewards.gd")
const Campaign := preload("res://CourseProgression.gd")
var seen := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	seen+=1
	if not ok:
		failures+=1
		push_error(message)

func _initialize() -> void:
	var all: Dictionary={}
	for key in Rewards.LAUNCH_KEYS: all[key]=true
	check(all.size()==50 and Rewards.LAUNCH_KEYS.size()==50, "Launch set has exactly 50 unique keys")
	for key in all:
		check(Campaign.index_of(key)>=0,"Frozen key names a real release course: "+key)
	# Future additions must not raise the requirement or count as launch clears.
	var extras: Dictionary={}
	for i in 55: extras["post_launch_%d"%i]=true
	var future:=all.duplicate()
	future.merge(extras)
	check(Rewards.launch_clear_count(extras)==0,"Non-launch courses cannot progress the release seal")
	check(not Rewards.unlocked("royal_pearl",100000,extras),"A legacy Pearl balance is not a tour clear")
	check(Rewards.launch_clear_count(future)==50 and Rewards.unlocked("royal_pearl",50,future),
		"New courses cannot move the finish line")
	for key in all:
		var missing:=future.duplicate()
		missing.erase(key)
		check(Rewards.launch_clear_count(missing)==49 and not Rewards.unlocked("royal_pearl",999,missing),
			"Missing "+key+" cannot be replaced by new courses or extra Pearls")
	for invalid in [false,null,1,-1,"true",{}]:
		var wrong:=all.duplicate()
		wrong["royal_throne"]=invalid
		check(Rewards.launch_clear_count(wrong)==49 and not Rewards.unlocked("royal_pearl",50,wrong),
			"Only verified true clear-map entries count")
	check(Rewards.unlocked("royal_pearl",0,all), "Final gift follows the exact clear set, not balance")
	for tier in [["enamel_nameplate",5],["pearl_bubbles",15],["pearl_cover",30]]:
		var id: String=tier[0]
		var threshold: int=tier[1]
		for n in range(-1,53):
			check(Rewards.unlocked(id,n,{})==(n>=threshold),"Lifetime gate "+id+" at "+str(n))
	check(not Rewards.unlocked("Pearl",500,all) and not Rewards.unlocked("bogus",1000,all),
		"Existing Pearl skin / unknown IDs are never cabinet items")
	for pair in [[0,"enamel_nameplate"],[4,"enamel_nameplate"],[5,"pearl_bubbles"],[14,"pearl_bubbles"],
			[15,"pearl_cover"],[29,"pearl_cover"],[30,"royal_pearl"],[999,"royal_pearl"]]:
		check(Rewards.next_locked(pair[0],{})==pair[1],"Next earned milestone at "+str(pair[0]))
	check(Rewards.next_locked(50,all)=="", "No unavailable next-milestone tease once collection is complete")
	var ids:=Rewards.IDS.duplicate()
	ids.reverse()
	var raw: Array=[true,1,"unknown","pearl_bubbles","pearl_bubbles",null]
	raw.append_array(ids)
	var before:=raw.duplicate(true)
	check(Rewards.sanitize_enabled(raw)==Rewards.IDS and raw==before,"Canonical, unique independent toggles; input isn't rewritten")
	check(Rewards.sanitize_enabled(PackedStringArray(["fake","pearl_cover","enamel_nameplate"]))==["enamel_nameplate","pearl_cover"],
		"Typed string lists safely restore only known effects")
	for invalid in [null,true,"pearl_bubbles",{"pearl_cover":true},32]:
		check(Rewards.sanitize_enabled(invalid).is_empty(),"Malformed cosmetic preferences restore nothing")
	check(Rewards.sanitize_enabled([]).is_empty(),"Locked or never-equipped effects are not automatically enabled")
	print("Pearl reward rules: %d/%d checks passed" % [seen-failures,seen])
	quit(1 if failures else 0)
