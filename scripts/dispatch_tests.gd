extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("DISPATCH TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func quiet(game:Node) -> void:
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	for person in game.city_life.citizens:person.collision_layer=0;person.collision_mask=0;person.set_physics_process(false)
func run(game:Node) -> void:
	game.start_drive();await frames(4)
	var story:Node=game.incident;var dispatch:RefCounted=story.dispatch
	game.cargo.complete=true;story.begin_call();story.skip()
	check(story.state=="recall" and dispatch.ignores==0,"Fast-forward accepts recall without ignoring")
	story.reset();game.cargo.complete=true;story.begin_call();story.advance()
	check(story.answered and dispatch.ignores==0 and story.line==0,"Answer opens dialogue, not a repeat assignment")
	story.ignore_call()
	check(dispatch.active and dispatch.ignores==1 and story.state=="assignment","One deliberate ignore starts assignment")
	var attempt:int=dispatch.attempt;var job:String=game.cargo.ledger.job_id;var credit:int=game.fleet.deliveries
	story.ignore_call();check(dispatch.attempt==attempt,"Repeated taps cannot consume another ignore")
	check(game.city_life.citizens.size()==20 and game.traffic.cars.size()==12,"Bounded increased population")
	var pedestrian:Node=game.city_life.citizens[0];var before_position:Vector3=pedestrian.global_position
	pedestrian.cooldown=0;pedestrian.global_position=game.van.global_position-game.van.global_basis.z*1.5;game.van.planar_velocity=-game.van.global_basis.z*6
	pedestrian.check_contacts();check(dispatch.pedestrians==1,"Actual citizen contact detector feeds the review")
	pedestrian.global_position=before_position;game.van.planar_velocity=Vector3.ZERO
	game.van.player_vehicle_contact.emit(game.traffic.cars[0],6,4,true)
	check(dispatch.vehicles==1,"Vehicle collision signal feeds the review")
	dispatch.pedestrians=0;dispatch.vehicles=0;dispatch.last_contacts.clear()
	check(is_equal_approx(game.cargo.arcade_run.marker.scale.x,.8) and game.highway.route_points[0]==Vector3(46,0,22),"Smaller relocated route gates")
	dispatch.contact("vehicle",11,0,8,false);check(dispatch.vehicles==0,"Stationary or traffic-caused contacts do not count")
	for i in 10:dispatch.contact("vehicle",11,6,4,true)
	check(dispatch.vehicles==1,"One scrape cannot count repeatedly")
	for i in 6:dispatch.contact("pedestrian",100+i,6,4,true)
	check(not dispatch.can_complete() and story.state=="assignment_failed","Six meaningful contacts fail the review")
	check(game.fleet.deliveries==credit and not game.cargo.ledger.receipt_issued,"Failed review awards no receipt")
	story.advance();check(dispatch.ignores==1 and dispatch.attempt==attempt+1 and game.cargo.ledger.job_id!=job,"Retry starts a new manifest without another ignore")
	game.cargo.peak_damage=41;game.cargo.damage=0
	check(not dispatch.requirements_met(),"Repair cannot erase lowest energy")
	dispatch.can_complete();story.advance();quiet(game)
	# Real screen-relative input drives the relocated smaller gates and gold bay.
	var driver:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driver)
	await driver.drive_lap(game,false);failures.append_array(driver.failures)
	check(game.cargo.complete and not dispatch.active and game.fleet.deliveries==credit+1,"Successful assignment awards exactly once")
	game.cargo.update_checkpoint(2);check(game.fleet.deliveries==credit+1,"Completion cannot duplicate a receipt")
	await frames(100);check(story.state=="call","Successful assignment returns to Dispatch")
	story.skip();check(story.state=="recall" and dispatch.ignores==1,"Recall remains available after ignored assignment")
	# Accepting recall is still available, but choose the second opportunity for
	# this test and physically drive both further assignments without teleporting gates.
	for stage in [2,3]:
		story.reset();game.cargo.complete=true;story.begin_call();story.ignore_call()
		check(dispatch.ignores==stage and dispatch.active,"Next deliberate ignore advances one assignment")
		check(game.city_life.citizens.size()==16+stage*4 and game.traffic.cars.size()==10+stage*2,"Escalation population remains bounded")
		check(dispatch.minimum_energy()==50+stage*10,"Energy requirement escalates")
		game.cargo.peak_damage=101-dispatch.minimum_energy();game.cargo.damage=0
		check(not dispatch.requirements_met(),"Higher energy rule survives repair")
		dispatch.can_complete();var before_retry:int=dispatch.ignores;story.advance()
		check(dispatch.ignores==before_retry and story.state=="assignment","Later retry does not consume another ignore")
		quiet(game);await driver.drive_lap(game,false)
		check(game.cargo.complete and not dispatch.active and game.fleet.deliveries==credit+stage,"Each harder route is drivable and credited once")
		await frames(100)
		if stage==2:
			check(story.state=="call" and dispatch.call_message().contains("Employment at risk"),"Final-ignore warning is explicit")
			story.skip();check(story.state=="recall" and dispatch.ignores==2,"Second opportunity can still accept recall without another ignore")
		else:
			check(story.state=="disciplinary" and dispatch.review_pending,"Third successful assignment requires disciplinary review")
			var final_attempt:int=dispatch.attempt;story.ignore_call();check(dispatch.ignores==3 and dispatch.attempt==final_attempt,"Fourth ignore is impossible")
			story.skip();check(story.state=="disciplinary" and dispatch.review_pending,"Fast-forward cannot bypass the mandatory review")
			story.advance();check(story.state=="report" and dispatch.review_pending,"Review ends at a documented pending story checkpoint")
	failures.append_array(driver.failures)
	var store:=preload("res://scripts/dispatch_assignment.gd").new();store.path="user://dispatch_test.cfg";store.ignores=3;store.active=false;store.review_pending=true;store.attempt=3;store.history=[{"result":"failed"}];store.save_progress()
	var loaded:=preload("res://scripts/dispatch_assignment.gd").new();loaded.path=store.path;loaded.load_progress()
	check(loaded.ignores==3 and not loaded.active and loaded.review_pending and loaded.attempt==3 and loaded.history.size()==1,"Final review, counter and records survive save/load")
	loaded.story=story;loaded.history=dispatch.history.duplicate(true)
	var credited_before_resume:int=game.fleet.deliveries
	loaded.resume_review();check(story.state=="disciplinary" and game.cargo.ledger.receipt_issued and game.fleet.deliveries==credited_before_resume,"Reopening final review cannot restart delivery or award credit")
	var legacy:=ConfigFile.new();legacy.set_value("dispatch","ignores",1);legacy.set_value("dispatch","active",true);legacy.save(store.path)
	loaded.load_progress();check(loaded.ignores==1 and loaded.active and not loaded.review_pending,"First-assignment saves migrate without losing the pending run")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
	var old_fleet:=preload("res://scripts/fleet_progress.gd").new();old_fleet.path="user://dispatch_legacy_test.cfg";old_fleet.deliveries=3;old_fleet.selected="tank";old_fleet.save_progress()
	var preview_fleet:=preload("res://scripts/fleet_progress.gd").new();preview_fleet.path="user://dispatch_import_test.cfg";preview_fleet.legacy_import_path=old_fleet.path;preview_fleet.load_progress()
	check(preview_fleet.deliveries==3 and preview_fleet.selected=="tank" and preview_fleet.unlocked("semi"),"Preview imports already earned stable fleet access")
	preview_fleet.award({"job_id":"dispatch-import-test","packages":12});old_fleet.load_progress()
	check(old_fleet.deliveries==3,"Preview credit never modifies the stable save")
	for file in [old_fleet.path,preview_fleet.path]:DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("DISPATCH TEST PASS" if failures.is_empty() else "DISPATCH TEST FAIL: "+str(failures));get_tree().quit(0 if failures.is_empty() else 1)
