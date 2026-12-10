extends Node
var failures:Array[String]=[]
const VEHICLES=["truck","semi","tank","sleigh","turkey"]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("WINDING TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func run(game:Node) -> void:
	var stage:=int(get_tree().get_meta("winding_vehicle",0))
	game.start_drive();await frames(5);game.cargo.set_physics_process(false)
	var guidance=preload("res://scripts/player_guidance.gd")
	var opening:Dictionary=guidance.step(game.cargo)
	check(opening.text.contains("PURPLE") and absf(opening.target.z-51.5)<1,"Opening guidance follows the road instead of pointing across the block")
	var presentation:Dictionary=game.dashboard.objective_presentation()
	check(presentation.text=="DRIVE THROUGH PURPLE CHECKPOINT" and presentation.detail.ends_with(" m"),"Opening task explains the route action and retains distance")
	check(preload("res://scripts/context_action.gd").current(game).is_empty(),"New game does not recommend exiting the van")
	var first_layout:Array=game.highway.route_points.duplicate();game.cargo.arcade_run.reset()
	check(first_layout!=game.highway.route_points,"New run varies checkpoint positions within safe corridors")
	game.fixed_camera.orbit(PI/2)
	check(is_equal_approx(game.fixed_camera.bearing,PI/2),"Manual camera bearing rotates")
	check(is_equal_approx(game.cargo.actor.camera_angle,PI/2),"Walking basis follows the rotated camera")
	game.fixed_camera.recenter()
	var copy=preload("res://scripts/guidance_copy.gd")
	check(copy.action("HAND OVER PARCEL","X",true)=="HAND OVER PARCEL","Touch action says what happens without an unrelated inspect instruction")
	check(copy.feedback("PACKAGE 02 / CORRECT ADDRESS!")=="PACKAGE DELIVERED" and copy.feedback("HARVEST DELIVERED / ONE VIOLET ORB STORED")=="DELIVERED / +1 POWER ORB","Delivery confirmations stay distinct from route objectives")
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	for citizen in game.city_life.citizens:citizen.set_physics_process(false);citizen.collision_layer=0;citizen.collision_mask=0
	var drive:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(drive)
	if game.highway.market_row:
		var market_checks:=preload("res://scripts/market_row_tests.gd").new()
		failures.append_array(await market_checks.run(game,drive))
	await drive.prepare(game,Vector3(-28,.15,51.5),-PI/2)
	drive.point_stick(Vector2.RIGHT);await frames(50)
	check(game.van.speed<.1,"Steering alone does not accelerate")
	Input.action_press("arcade_gas");await frames(90)
	check(game.van.speed>10.1,"Accelerator exceeds the former Mayhem limiter")
	Input.action_press("arcade_brake");await frames(120)
	check(game.van.speed<.1,"Brake takes precedence over a held accelerator")
	Input.action_release("arcade_brake");Input.action_release("arcade_gas");drive.release()
	await drive.prepare(game,Vector3(46,.15,51.5),PI)
	var points:Array[Vector3]=game.highway.winding_points
	Input.action_press("arcade_gas")
	for target in points:
		var arrived:=false
		for frame in 250:
			var offset:Vector3=target-game.van.position
			if Vector2(offset.x,offset.z).length()<3.4:arrived=true;break
			Input.action_press("arcade_gas",1.0 if game.van.speed<8 else 0.0)
			drive.point_stick(Vector2(offset.x,offset.z).normalized());await frames(1)
		check(arrived,"Winding bend is driveable by "+game.vehicle_id+" at "+str(target))
		if not arrived:break
	Input.action_release("arcade_gas");Input.action_press("arcade_brake");await frames(70);Input.action_release("arcade_brake");drive.release()
	check(not game.van.overturned and not game.van.wrecked,"Optional ramps and construction permit an upright ground bypass")
	check(game.package_launch.targets.size()==2 and game.cargo.ledger.destinations.size()==2,"Two real package addresses extend the existing manifest")
	if stage==0:
		var delivery:Node=game.package_launch
		game.van.position=Vector3(100,.15,87);game.van.rotation.y=0;game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
		game.cargo.arcade_run.route_index=0
		check(delivery.guidance_active() and game.dashboard.objective_presentation().text=="EXIT YOUR VAN","Arrival at 101 teaches exiting even before the first checkpoint")
		check(preload("res://scripts/context_action.gd").current(game).get("text","")=="EXIT VAN","Stopped van advertises the actual exit action")
		game.cargo.toggle_foot();game.cargo.actor.global_position=Vector3(103.5,.15,87)
		check(game.dashboard.objective_presentation().text=="TAKE THE PARCEL & AIM","After exiting, the next action is taking the parcel from the van")
		check(game.dashboard.package_counter_text()=="DELIVERIES 0 / 2","Normal hand-toss deliveries do not show the unrelated spill-recovery quota")
		game.cargo.arcade_run.route_index=1
		check(not game.dashboard.route_hint_active(),"Delivery instructions take priority over a competing checkpoint arrow while parked")
		check(guidance.raw_step(game.cargo).text.contains("TAKE & AIM"),"On-foot delivery guidance teaches taking the parcel rather than entering truck")
		delivery.begin_aim();check(delivery.aiming,"First district target can be aimed at from its pullout");delivery.launch();await frames(150)
		check(game.cargo.ledger.manifest[0]=="delivered" and delivery.package_id==1,"First real parcel landing advances to the second assigned address")
		check(game.dashboard.objective_presentation().text=="ENTER YOUR VAN","After a successful throw the player is explicitly guided back into the van")
		game.van.position=Vector3(148,.15,35);game.van.rotation.y=-PI/2;game.cargo.actor.global_position=Vector3(148,.15,38.5)
		delivery.begin_aim();delivery.power_slider.value=.5;delivery.launch();await frames(150)
		check(game.cargo.ledger.manifest[1]=="missed" and delivery.guidance_active(),"A missed second parcel remains recoverable and guided")
		game.cargo.actor.global_position=delivery.parcel.global_position+Vector3(0,0,2);await frames(2)
		drive.point_stick(Vector2.UP);await frames(45);drive.release()
		check(game.cargo.ledger.manifest[1]=="aboard","Walking over the missed second parcel restores the same package")
		game.cargo.actor.global_position=Vector3(148,.15,38.5)
		delivery.begin_aim();check(delivery.aiming,"Second pullout supports a real hand toss");delivery.launch();await frames(150)
		check(game.cargo.ledger.manifest[1]=="delivered" and game.cargo.ledger.ready(),"Both receiving addresses must be satisfied")
		game.cargo.actor.global_position=game.van.position+Vector3(0,0,3);game.cargo.toggle_foot()
		var ramp:Node3D=game.highway.ramps[0]
		await drive.prepare(game,ramp.to_global(Vector3(0,.15,-16)),-PI/2)
		var before:int=game.van.stunts.launch_serial
		Input.action_press("arcade_gas");drive.point_stick(Vector2.RIGHT);await frames(450)
		Input.action_release("arcade_gas");drive.release()
		check(game.van.stunts.launch_serial>before and game.van.stunts.peak_air_time>1.0,"Driving the optional ramp creates physical airtime / pos="+str(game.van.position)+" foot="+str(game.van.driver_on_foot)+" serial="+str(game.van.stunts.launch_serial)+" air="+str(game.van.stunts.peak_air_time))
		check(game.van.stunts.launch_serial==before+1,"One ramp pass triggers exactly one boosted takeoff")
		check(game.gameplay_feedback.audio_counts.ramp_boing==1 and game.gameplay_feedback.audio_counts.ramp_land>=1,"Ramp takeoff and landing request the dedicated comic cues")
	if not failures.is_empty():await game.quit_demo(1);return
	print("WINDING VEHICLE PASS / "+game.vehicle_id)
	if stage<VEHICLES.size()-1:
		get_tree().set_meta("winding_vehicle",stage+1);get_tree().set_meta("fleet_fixture",{"deliveries":5,"selected":VEHICLES[stage+1]});get_tree().reload_current_scene();return
	print("WINDING TEST PASS");await game.quit_demo(0)
