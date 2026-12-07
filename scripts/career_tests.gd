extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("CAREER TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func run(game:Node) -> void:
	game.start_drive();await frames(6)
	var story:Node=game.career;var incident:Node=game.incident
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	for person in game.city_life.citizens:person.collision_layer=0;person.collision_mask=0;person.set_physics_process(false)
	var deliveries:int=game.fleet.deliveries
	game.cargo.complete=true;incident.dispatch.ignores=3;incident.dispatch.review_pending=true;incident.state="disciplinary";incident.line=2
	incident.advance();await frames(10)
	check(story.active() and game.cargo.on_foot and incident.state=="career_walk","Final review continues on foot without game over")
	check(not game.cargo.can_enter_truck() and game.fleet.deliveries==deliveries,"Company truck access ends without losing earned fleet progress")
	game.cargo.toggle_foot();check(game.cargo.on_foot,"Walking into truck cannot restore company access")
	var job:String=game.cargo.ledger.job_id;game.cargo.next_stage();check(game.cargo.ledger.job_id==job,"Replay cannot reset employment consequence")
	# Walk to the actual dumpster along the road. No arrival teleport or camera change.
	var driver:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driver)
	for target in [Vector3(35,0,51.5),Vector3(35,0,43.5)]:
		for frame in 1400:
			var delta:Vector3=target-game.cargo.actor.position
			if Vector2(delta.x,delta.z).length()<.6:break
			driver.point_stick(Vector2(delta.x,delta.z).normalized());await frames(1)
	driver.release();await frames(20)
	check(story.near_target(),"Worker can physically walk to reachable dumpster")
	var hint:Dictionary=preload("res://scripts/context_action.gd").current(game)
	check(story.prompt.is_empty() and hint.get("text","")=="RETURN UNIFORM" and hint.get("button","")=="exit","Approaching dumpster offers explicit inspect action without automatically opening it")
	story.interact();check(story.prompt=="uniform" and story.panel.visible,"Desktop/touch interaction opens uniform return")
	story.choose_primary();check(story.ledger.uniform=="dumpster" and game.cargo.actor.outfit=="civilian" and story.prompt=="egg","Returning uniform changes the existing character outfit")
	for direction in ["front","back","left","right"]:
		check(game.cargo.actor.frames["walk_"+direction].size()==12,"Civilian has twelve drawn frames: "+direction)
	story.choose_secondary();check(story.ledger.egg=="dumpster" and not story.panel.visible,"Leaving egg keeps it in the world and resumes exploration")
	story.interact();story.choose_primary();check(story.ledger.egg=="inventory" and story.ledger.uniform=="dumpster" and not story.egg_prop.visible,"Taking egg preserves stored uniform and unhatched identity")
	check(not story.ledger.take_egg() and game.fleet.deliveries==deliveries,"Repeated pickup gives no duplicate egg or delivery credit")
	# Traverse the civilian job on foot using the same screen-relative input as gameplay.
	for destination in [story.shop_target+Vector3(0,0,1.5),story.parcel_target,story.shop_target+Vector3(0,0,1.5)]:
		for frame in 1000:
			var offset:Vector3=destination-game.cargo.actor.position
			if Vector2(offset.x,offset.z).length()<.6:break
			driver.point_stick(Vector2(offset.x,offset.z).normalized());await frames(1)
		driver.release();await frames(12)
		if destination==story.parcel_target:
			check(story.ledger.contracts.get("market_recovery","")=="carrying","Walk-over pickup secures independent parcel")
		else:
			story.interact();check(story.prompt=="civilian_job","Reachable shop opens independent work interaction")
			story.choose_primary()
		var guide:Dictionary=preload("res://scripts/player_guidance.gd").raw_step(game.cargo)
		check(guide.target==story.guidance_target(),"Career HUD and arrow share the current job objective")
		if story.ledger.contracts.get("market_recovery","")=="accepted":check(guide.target==story.parcel_target,"Accepted job guides to parcel rather than dumpster")
	check(story.ledger.money==25 and story.ledger.contracts.get("market_recovery","")=="completed","Civilian job pays exactly once")
	check(not story.ledger.finish_civilian_job() and game.fleet.deliveries==deliveries,"Civilian reward cannot duplicate or credit FedUp deliveries")
	check(not story.ledger.vehicle_access("tank",true),"Qualification does not grant terminated worker company equipment")
	story.ledger.personal_vehicles.append("personal-test");check(story.ledger.vehicle_access("personal-test",false),"Personal ownership remains separate from employment")
	var store:=preload("res://scripts/career_state.gd").new();store.path="user://career_test.cfg";store.terminate();store.deposit_uniform();store.take_egg();store.accept_civilian_job();store.collect_civilian_parcel();store.finish_civilian_job()
	var loaded:=preload("res://scripts/career_state.gd").new();loaded.path=store.path;loaded.load_progress()
	check(loaded.employment=="terminated" and loaded.uniform=="dumpster" and loaded.egg=="inventory","Employment and both persistent objects survive save/load")
	check(loaded.money==25 and loaded.contracts.get("market_recovery","")=="completed" and not loaded.finish_civilian_job(),"Independent contract and reward receipt survive save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
	print("CAREER TEST PASS" if failures.is_empty() else "CAREER TEST FAIL: "+str(failures));get_tree().quit(0 if failures.is_empty() else 1)
