extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("BOSS TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func run(game:Node) -> void:
	game.start_drive();await frames(4)
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	var probe:=preload("res://scripts/alien_weak_point.gd").new()
	check(not probe.strike("body",1) and probe.hits==0,"Body contacts cannot count")
	check(probe.strike("gem",1) and not probe.strike("gem",1) and probe.hits==1,"One projectile cannot count twice")
	check(not probe.strike("gem",-1),"Invalid projectile identity is rejected")
	var boss:Node=game.alien_encounter;var story:Node=game.incident
	var deliveries:int=game.fleet.deliveries;var job:String=game.cargo.ledger.job_id
	game.van.position=story.target+Vector3(0,.1,6);game.van.speed=0;story.parcel.show();story.parcel.set_stage(3);story.begin_hatching();story.state="revealed"
	boss.begin();await frames(130)
	check(boss.active and not boss.growing and game.van.body.visible,"Growth yields a framed, separate nonhumanoid monster")
	boss.throw_at(boss.monster.gem.global_position+Vector3(7,0,0));await frames(200)
	check(boss.weak.hits==0 and boss.misses==1 and boss.shots.is_empty(),"A real ballistic miss replenishes without a hit")
	for i in 3:
		boss.throw_at(boss.monster.gem.global_position);await frames(115)
		check(boss.weak.hits==i+1,"Ballistic gem shot "+str(i+1)+" registers once")
	check(boss.weak.defeated() and boss.progress.prestige==1,"Exactly three gemstone hits contain the creature and award one prestige")
	check(game.fleet.deliveries==deliveries and game.cargo.ledger.job_id==job,"Containment cannot change the delivery receipt or manifest")
	check(not boss.progress.award(boss.ENCOUNTER_ID) and boss.progress.prestige==1,"Replay cannot farm the same encounter receipt")
	var saved:=preload("res://scripts/prestige_progress.gd").new();saved.path="user://boss-regression.cfg";saved.award("native-encounter")
	var loaded:=preload("res://scripts/prestige_progress.gd").new();loaded.path=saved.path;loaded.load_progress()
	check(loaded.prestige==1 and not loaded.award("native-encounter"),"Encounter receipts survive save/load without duplication")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved.path))
	boss.finish();check(not boss.active and story.state=="report" and boss.shots.is_empty(),"Leaving restores the ordinary dispatch report and clears projectiles")
	print("BOSS TEST PASS" if failures.is_empty() else "BOSS TEST FAIL: "+str(failures))
	await game.quit_demo(0 if failures.is_empty() else 1)
