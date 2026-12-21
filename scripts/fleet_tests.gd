extends Node
var failures:Array[String]=[]
const IDS=["truck","semi","tank","sleigh","turkey"]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("FLEET TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func check_hitch(rig:Node) -> void:
	# Drive the visual joints through both directions across the yaw wrap.
	for direction in [-1,1]:
		var heading:float=direction*3.1
		var at:=Vector3.ZERO
		rig.articulate(heading,at,1.0/60,true)
		for i in 60:
			heading=wrapf(heading+direction*PI/60,-PI,PI)
			at+=Vector3.FORWARD.rotated(Vector3.UP,heading)*.18
			rig.articulate(heading,at,1.0/60,false)
		if rig.trailer:
			check(rig.trailer.rotation.y*direction<-.1 and absf(rig.trailer.rotation.y)<=.301,"semi pivots behind cab")
			check(rig.trailer.find_children("WheelPivot_*","Node3D",true,false).size()==2 and rig.trailer.is_ancestor_of(rig.doors[0]),"trailer wheels and doors")
		else:
			var prev:=0.0
			for link in [rig.pairs[1],rig.pairs[0],rig.sled]:
				var bend:float=-direction*link.rotation.y
				check(bend>prev and bend-prev<=.171,"lead, middle, rear, sled turn in order")
				prev=bend
			for cord in rig.traces:check(cord.transform.is_finite() and cord.scale.y>.6,"connected trace")
		for i in 100:
			at+=Vector3.FORWARD.rotated(Vector3.UP,heading)*.18
			rig.articulate(heading,at,1.0/60,false)
		check(absf(rig.rear_mount().rotation.y)<.002,"rig straightens after bend")
	rig.aligned=false

func run(game:Node) -> void:
	var step:=int(get_tree().get_meta("fleet_step",0))
	if step==0:
		var ledger:=preload("res://scripts/delivery_ledger.gd").new()
		var progress:=preload("res://scripts/fleet_progress.gd").new();progress.persistent=false
		check(progress.unlocked("truck") and not progress.unlocked("semi") and not progress.choose("tank") and not progress.choose("invalid"),"Locked and unknown vehicles cannot be selected")
		for delivery in 5:
			ledger.begin(12,"test-%d" % delivery);ledger.lose_load()
			check(not ledger.recover(100) and ledger.receipt(true,true).is_empty(),"Missing cargo cannot create a receipt")
			for id in 12:check(ledger.recover(id) and not ledger.recover(id),"Package identity is credited exactly once")
			ledger.lose_load();check(ledger.ready(),"Repeated spill signal cannot lose recovered cargo again")
			check(ledger.receipt(false,true).is_empty() and ledger.receipt(true,false).is_empty(),"Route and stopped truck required")
			var receipt:=ledger.receipt(true,true)
			check(progress.award(receipt) and not progress.award(receipt) and ledger.receipt(true,true).is_empty(),"Repeated receipt cannot grant duplicate delivery")
			check(progress.unlocked("semi") and progress.unlocked("tank")== (delivery>=2) and progress.unlocked("sleigh")== (delivery>=4),"Milestone unlock thresholds")
		progress.persistent=true;progress.path="user://fleet_test_only.cfg";progress.choose("sleigh")
		var restored:=preload("res://scripts/fleet_progress.gd").new();restored.path=progress.path;restored.load_progress()
		check(restored.selected=="sleigh" and restored.deliveries==5 and not restored.award({"job_id":"test-4","packages":12}),"Saved selection and receipt deduplication survive reload")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(progress.path))
	game.start_drive()
	await frames(3)
	check(game.vehicle_id==IDS[step],"Selected vehicle survives scene reload")
	if game.vehicle_id=="turkey":
		check(game.fleet.unlocked("turkey") and game.vehicle_visuals.turkey_legs.size()==2 and game.vehicle_visuals.wheels.is_empty(),"Thanksgiving mount is available with two articulated legs and no fake wheels")
		check(game.vehicle_visuals.turkey_rider and game.vehicle_visuals.turkey_rider.visible,"Mounted turkey has its FedUp rider")
	else:
		var expected_wheels:int={"truck":4,"semi":6,"tank":12,"sleigh":4}[game.vehicle_id]
		check(game.vehicle_visuals.wheels.size()==expected_wheels,"Every visible wheel is registered for live rolling animation")
	if game.vehicle_id in ["semi","sleigh"]:check_hitch(game.vehicle_visuals)
	if game.vehicle_id=="tank":check(game.van.vehicle_bounds.x>=4 and game.van.vehicle_bounds.z>=7 and game.van.vehicle_bounds.y>4,"Tank has a larger solid footprint than the semi, truck and sleigh")
	var driving:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driving)
	var before:int=game.fleet.deliveries
	failures.append_array(await driving.run(game,false))
	check(game.fleet.deliveries==before+1,"Actual route completion awards exactly one career delivery")
	if step==3:
		check(game.vehicle_visuals.reindeer_legs.size()==24,"Six reindeer each have four articulated legs")
		check(game.van.vehicle_bounds.z>=8.5 and game.van.vehicle_center.z<0,"Reindeer train has an extended forward solid footprint")
		check(not game.flight.effects_active() and not game.sleigh_snow.visible,"Grounded sleigh has no flight snow or bells")
		check(game.audio_manager.players.sleigh_bells.stream.get_length()>4 and game.audio_manager.players.sleigh_bells.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Supplied bells are a loaded looping audio stream")
		game.van.new_truck();game.van.parking_brake=false
		await frames(15)
		var ground:float=game.van.position.y
		game.flight.toggle();await frames(150)
		check(game.flight.enabled and game.van.position.y>ground+2.5 and game.van.position.y<ground+5,"Sleigh lifts into bounded collision-aware flight")
		check(game.flight.effects_active() and game.sleigh_snow.visible and game.sleigh_snow.multimesh.instance_count==72,"Airborne sleigh emits a bounded instanced 3D snow cloud")
		game.audio_manager._process(0)
		check(game.audio_manager.players.sleigh_bells.playing,"Bells start in flight")
		game.flight.toggle();var target:float=game.flight.target_y;game.flight.toggle()
		check(not game.flight.enabled and game.flight.target_y==target,"Repeated flight input cannot stack altitude during landing")
		check(game.flight.effects_active(),"Flight effects continue during descent")
		await frames(210)
		check(not game.flight.enabled and not game.flight.landing and game.van.is_on_floor(),"Sleigh physically lands and restores ground driving")
		game.audio_manager._process(0)
		check(not game.audio_manager.players.sleigh_bells.playing and not game.sleigh_snow.visible,"Landing stops bells and clears the snow cloud")
		game.flight.toggle();await frames(90)
	game.cargo.damage_hit(1);game.cargo.damage_hit(1)
	check(not game.cargo.spilled and not game.van.wrecked,"Surviving energy secures cargo for every vehicle")
	game.cargo.damage_hit(1);await frames(20)
	check(game.cargo.spilled and game.cargo.spawned==12 and game.cargo.on_foot and not game.flight.enabled,"Energy depletion spills one manifest, exits and cancels flight")
	if step==3:
		game.audio_manager._process(0)
		check(not game.sleigh_snow.visible and not game.audio_manager.players.sleigh_bells.playing,"Emergency flight cancellation clears snow and bells")
	if game.vehicle_id=="turkey":check(not game.vehicle_visuals.turkey_rider.visible,"Dismount hides the seated rider without removing the turkey")
	for item in game.cargo.packages:
		game.cargo.recover_package(item);game.cargo.recover_package(item)
	await frames(120)
	check(game.cargo.recovered==12 and game.cargo.ledger.ready() and game.cargo.load_restored and not game.van.wrecked,"All fleet vehicles retain immediate one-time pickup and repair")
	if not failures.is_empty():await game.quit_demo(1);return
	if step<IDS.size()-1:
		get_tree().set_meta("fleet_step",step+1)
		get_tree().set_meta("fleet_fixture",{"deliveries":5,"selected":IDS[step+1]})
		get_tree().reload_current_scene();return
	print("FLEET TEST PASS: receipts, unlock/save round trip, all five real-input route laps, sleigh flight and Thanksgiving mount")
	await game.quit_demo()
