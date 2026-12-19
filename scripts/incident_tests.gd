extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("INCIDENT TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func run(game:Node) -> void:
	game.start_drive();await frames(4)
	var story:Node=game.incident
	check(game.arcade and story.state=="delivery" and not story.parcel.visible,"Story starts with an unchanged normal delivery")
	# This route is genuinely driven; completion is never fixture-teleported.
	var driving:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driving)
	# Isolate deterministic route input from ambient NPC contacts, as fleet QA does.
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	for citizen in game.city_life.citizens:citizen.collision_layer=0;citizen.collision_mask=0;citizen.set_physics_process(false)
	await driving.drive_lap(game,false);failures.append_array(driving.failures)
	await frames(100)
	check(story.state=="call" and not game.van.active,"Completed delivery leads to the urgent call")
	var delivered:int=game.fleet.deliveries;var job:String=game.cargo.ledger.job_id
	for i in story.LINES.size():story.advance()
	check(story.state=="recall" and game.van.active and not game.van.delivery_complete,"Full dialogue restores driving for recall")
	check(game.cargo.complete and game.cargo.ledger.job_id==job and game.fleet.deliveries==delivered,"Recall preserves the completed manifest and its single receipt")
	# Drive from the real delivery bay to the recall point with screen-relative input.
	var origin:Vector3=game.van.position
	for frame in 1600:
		var delta:Vector3=story.target-game.van.position
		var desired:=Vector2(delta.x,delta.z)
		var throttle:float=1 if desired.length()>4 else 0
		if desired.length()>0:desired=desired.normalized()*throttle
		Input.action_press("steer_right",maxf(0,desired.x));Input.action_press("steer_left",maxf(0,-desired.x))
		Input.action_press("accelerate",maxf(0,-desired.y));Input.action_press("brake_reverse",maxf(0,desired.y))
		await frames(1)
		if story.state!="recall":break
	for action in ["steer_right","steer_left","accelerate","brake_reverse"]:Input.action_release(action)
	check(origin.distance_to(game.van.position)>30 and story.state=="hatching","Actual drive-back reaches recall without repositioning")
	check(story.reveal_driver.visible and game.van.position.distance_to(story.parked_position)<.1,"Reveal accounts for the driver and the unchanged parked vehicle")
	await frames(460)
	check(story.state=="hatching" and story.reveal_page==0,"No timed advance")
	for page in story.page_count():story.advance()
	check(story.state=="revealed" and story.parcel.stage==3,"Power orb completes its activation reveal")
	check(game.van.body.visible and story.parcel.shell.visible and not story.parcel.fragments.visible and not story.parcel.hatchling.visible,"Orb stays intact; no creature or broken shell replaces it")
	check(game.fleet.selected==story.parked_vehicle_id and story.parcel.open_carton.visible,"Selected vehicle identity and the opened source carton are preserved")
	check(game.fleet.deliveries==delivered and game.cargo.ledger.job_id==job,"Hatching cannot award another receipt or change cargo")
	story.advance();check(story.state=="report","Reveal returns to the dispatch report")
	game.cargo.next_stage();check(story.state=="delivery" and not game.cargo.complete and not story.parcel.visible,"Replay resets narrative and hides old assets")
	game.cargo.complete=true;story.begin_call();story.skip()
	check(story.state=="recall" and game.van.active,"Skip reaches the same recall objective")
	story.reset();check(story.line==0 and story.state=="delivery","Narrative reset is repeatable")
	print("INCIDENT TEST PASS" if failures.is_empty() else "INCIDENT TEST FAIL: "+str(failures))
	await game.quit_demo(0 if failures.is_empty() else 1)
