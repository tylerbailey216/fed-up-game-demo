extends Node
var errors:Array[String]=[]
func check(ok:bool,message:String) -> void:
	if not ok:errors.append(message);push_error("TEST FAIL "+message)

func frames(n:int) -> void:
	for i in n:await get_tree().physics_frame

func check_loads() -> void:
	var ledger:=preload("res://scripts/recovery_manifest.gd").new()
	var order:=[7,2,5,1,6,3,0,4]
	for count in range(9):
		ledger.assign(8)
		var job:=ledger.job_id
		for id in order.slice(0,count):
			ledger.discover(id)
			check(ledger.collect(id) and not ledger.collect(id),"one pickup per ID")
		ledger.lose_load()
		ledger.lose_load()
		check(ledger.aboard()==0 and ledger.unsecured_count()==count,"only secured boxes spill")
		check(ledger.receipt(true,true).is_empty(),"no credit for incomplete load")
		for id in order.slice(0,count):
			check(ledger.recover(id) and not ledger.recover(id),"one recovery per lost ID")
		check(ledger.aboard()==count and ledger.unsecured_count()==0,"recovery preserves found count")
		for id in order.slice(count):
			check(not ledger.recover(id),"hidden boxes cannot be recovered")
			ledger.discover(id)
			check(ledger.collect(id),"remaining pickup")
		check(ledger.ready() and ledger.receipt(true,false).is_empty(),"full load waits for stop")
		var receipt:=ledger.receipt(true,true)
		check(receipt.get("packages")==8 and receipt.get("job_id")==job and ledger.receipt(true,true).is_empty(),"one full receipt for original job")

func run(game:Node) -> void:
	check_loads()
	game.start_drive()
	await frames(16)
	var records:=preload("res://scripts/fleet_progress.gd").new()
	records.path="user://v3_record_test.cfg"
	var ticket:={"job_id":"slow","packages":8,"medal":"GOLD","mission":"test","seconds":50.0}
	check(records.award(ticket) and not records.award(ticket),"record only once")
	ticket.job_id="fast";ticket.medal="BRONZE";ticket.seconds=30.0
	check(records.award(ticket),"second receipt")
	var restored:=preload("res://scripts/fleet_progress.gd").new()
	restored.path=records.path;restored.load_progress()
	check(restored.deliveries==2 and restored.recovery_records.get("test",{})=={"best":"GOLD","fastest":30.0},"independent saved bests")
	var c:Node=game.cargo
	var h:Node=c.hunt
	var v:Node=game.van
	var cam:Node=game.fixed_camera
	check(c.impact_damage(.18)==0 and c.impact_damage(.34)<=2,"bump")
	check(c.impact_damage(.35)>=5 and c.impact_damage(.69)<=12,"bonk")
	check(c.impact_damage(.7)>=15 and c.impact_damage(1)==30,"crash")
	check(h.medal()=="GOLD","clean rating")
	var signals:int=v.collision_serial
	for i in 3:
		v.crash_contact_active=false;v.collision_cooldown=0
		v.register_collision(2,2)
		await frames(2)
	check(v.collision_serial==signals+3 and c.collision_count==0 and h.medal()=="GOLD","harmless taps retain feedback and rating")
	for pair in [[2,20],[20,2]]:
		v.crash_contact_active=false;v.collision_cooldown=0
		v.register_collision(20,pair[0])
		v.register_collision(20,pair[1])
		await frames(2)
		check(c.damage==30 and c.collision_count==1,"strongest simultaneous impact")
		c.damage=0;c.collision_count=0
	v.crash_contact_active=false;v.collision_cooldown=0
	for i in 60:
		v.register_collision(12,5)
		await frames(1)
	check(c.collision_count==1 and is_equal_approx(c.damage,c.impact_damage(.25)),"sustained scrape charged once")
	v.crash_contact_active=false;v.collision_cooldown=0
	c.damage=0;c.peak_damage=0;c.collision_count=0;c.arcade_run.energy_used=0
	c.collision_count=3
	check(h.medal()=="SILVER","three contacts cap gold")
	c.collision_count=0
	check(not c.arcade_run.marker.visible and game.package_launch==null,"route suppressed")
	check(h.sites.size()==8 and h.sites==h.selection(712),"deterministic manifest")
	for tier in h.POOLS:
		for xy in tier:
			var point:=Vector3(xy.x,.8,xy.y)
			var query:=PhysicsShapeQueryParameters3D.new()
			var sphere:=SphereShape3D.new();sphere.radius=.55;query.shape=sphere
			query.transform=Transform3D(Basis.IDENTITY,point);query.collision_mask=1
			var hits:Array=game.get_world_3d().direct_space_state.intersect_shape(query)
			for hit in hits:
				if hit.collider is StaticBody3D:check(false,"occupied site "+str(point)+" "+str(hit.collider.get_path()))
			var street:Dictionary=game.highway.nearest_road(point)
			check(street.distance<10.1 and street.distance>5.2,"roadside "+str(point)+" gap "+str(street.distance))
			var approach:Vector3=street.point.move_toward(Vector3(point.x,0,point.z),5.1)
			query.transform=Transform3D(Basis.IDENTITY,approach+Vector3.UP*1.3)
			sphere.radius=1.04
			for hit in game.get_world_3d().direct_space_state.intersect_shape(query):
				if hit.collider is StaticBody3D:check(false,"blocked approach "+str(point))
			check(approach.distance_to(point)<4.6,"pickup radius "+str(point))
	var original:int=h.mission
	for job in h.JOBS.size():
		h.mission=job
		var layouts:Dictionary={}
		for n in 64:
			var sample:Array=h.selection(n)
			layouts[str(sample)]=true
			check(sample.size()==8,"eight packages for "+h.title())
			for pin in sample:
				check(sample.count(pin)==1 and is_equal_approx(pin.y,.78),"unique ground assignments")
				var xy:=Vector2(pin.x,pin.z)
				check(h.POOLS.any(func(pool):return pool.has(xy)),"approved roadside pin")
		check(layouts.size()>1,"varied layouts for "+h.title())
	h.mission=original
	cam.orbit(1.8)
	check(cam.bearing==0,"no instant drag")
	var start:Vector3=v.camera.global_position
	cam.update_camera(.016)
	check(start.distance_to(v.camera.global_position)<2.0 and cam.bearing>0,"bounded orbit")
	for i in 60:cam.update_camera(.016)
	cam.recenter()
	check(cam.bearing>1.6,"smooth reset")
	cam.cycle_view()
	check(cam.zoom_factor==1.0,"preset does not snap")
	cam.update_camera(.016)
	check(cam.zoom_factor>1 and cam.zoom_factor<1.1,"damped zoom")
	cam.recenter()
	for i in 60:cam.update_camera(.016)
	check(absf(cam.bearing)<.01,"recenter")
	var cover:Dictionary=game.highway.cutaway_buildings[0]
	var mid:Vector3=cover.bounds.get_center()
	v.camera.global_position=mid+Vector3(0,14,-16)
	game.highway.update_cutaways(v.camera,mid+Vector3(0,-mid.y,22),false,.2)
	check(cover.get("fade",0.0)>.8 and is_instance_valid(cover.collider),"fade without collision loss")
	game.highway.restore_cutaways()
	check(cover.get("fade",0.0)==0,"restore facade")
	v.position=c.checkpoint_position+Vector3.UP*.1
	await frames(80)
	check(not c.complete and h.inside,"reject early dock")
	for i in 5:
		v.position=h.sites[i]-Vector3.UP*.7
		await frames(3)
		check(c.recovered==i+1 and not h.collect(i),"only once "+str(i))
	v.position=Vector3(-26,.1,51.5)
	await frames(4)
	for hit in 4:c.damage_hit(1)
	await frames(12)
	check(c.recovered==5 and c.ledger.aboard()==0 and h.medal()=="BRONZE","five found survive wreck")
	check(c.packages.size()==5 and c.on_foot and c.ledger.unsecured_count()==5,"spill collected IDs only")
	for item in c.packages:
		if item.state=="loose":
			item.body.freeze=true;item.body.position=c.actor.position+Vector3.UP*.5
			await frames(2)
		c.recover_package(item)
	check(c.ledger.manifest.values().count("recovered")==5,"recovered IDs retained")
	check(c.ledger.aboard()==5 and c.recovered==5 and not v.wrecked,"recovery and repair")
	check(c.damage==0 and c.arcade_run.energy_used==100,"repair keeps actual pre-repair energy in performance")
	c.actor.position=v.position+Vector3(3,0,0);c.interact()
	await frames(4)
	check(not c.on_foot,"reentry")
	for i in range(5,8):
		v.position=h.sites[i]-Vector3.UP*.7
		await frames(3)
	check(c.ledger.ready() and c.recovered==8,"quota")
	check(c.ledger.aboard()==8,"all aboard")
	var before:int=game.fleet.deliveries
	# Occupy the center lane, leaving the other docking poses available.
	var obstruction:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var block:=BoxShape3D.new();block.size=Vector3(.7,2,.7)
	shape.shape=block;obstruction.add_child(shape);game.add_child(obstruction)
	obstruction.position=c.checkpoint_position+Vector3.UP
	v.position=c.checkpoint.to_global(Vector3(2.9,.1,0))
	v.speed=9;v.planar_velocity=Vector3.RIGHT*9
	Input.action_press("arcade_gas");Input.action_press("steer_left")
	await frames(6)
	check(v.dock_locked and h.hold>0 and not c.complete and v.speed==0,"automatic stop before submission")
	var entry:Transform3D=v.global_transform
	c.interact();game.reset_van();c.damage_hit(1)
	v.position.z+=1;v.velocity=Vector3(8,0,0);v.yaw_rate=2
	await frames(12)
	check(v.global_transform.is_equal_approx(entry) and not c.on_foot and v.velocity==Vector3.ZERO and not c.complete,"secure through hold")
	block.size=Vector3(.7,2,12)
	await frames(65)
	check(v.dock_locked and not c.complete and game.fleet.deliveries==before,"all lanes blocked")
	block.size=Vector3(.7,2,.7)
	await frames(12)
	check(c.ledger.aboard()==8 and h.receipt.get("medal")=="BRONZE","repair preserves rating and IDs")
	check(c.complete and game.fleet.deliveries==before+1 and c.ledger.receipt(true,true).is_empty(),"single receipt")
	var pose:Transform3D=v.global_transform
	check(absf(c.checkpoint.to_local(v.position).x)>2,"occupied center avoided")
	obstruction.queue_free()
	Input.action_press("arcade_gas");v.velocity=Vector3(10,0,0);v.yaw_rate=3;v.position.x+=.4
	await frames(12)
	Input.action_release("arcade_gas");Input.action_release("steer_left")
	check(v.global_transform.is_equal_approx(pose) and v.velocity==Vector3.ZERO and v.yaw_rate==0 and game.fleet.deliveries==before+1,"dock lock")
	var old:String=c.ledger.job_id
	var old_sites:Array=h.sites.duplicate()
	c.next_stage();await frames(5)
	check(h.sites!=old_sites and c.ledger.job_id!=old and h.parcels.size()==8 and c.recovered==0 and v.active and not v.dock_locked,"new shift")
	# An empty wreck and a later disable must both allow roadside repair.
	for hit in 4:c.damage_hit(1)
	await frames(6)
	check(c.on_foot and c.packages.is_empty() and c.can_repair_truck(),"empty wreck can repair")
	c.interact();c.interact();await frames(4)
	check(not c.on_foot and not v.wrecked,"empty wreck reentry")
	# Drive a roadside pass with real accelerator input, without landing on the box.
	var point:Vector3=h.sites[0]
	var road:Vector3=game.highway.nearest_road(point).point
	var outward:Vector3=(point-road).normalized()
	outward.y=0;outward=outward.normalized()
	var tangent:=Vector3(-outward.z,0,outward.x)
	v.position=road+outward*4.5-tangent*10+Vector3.UP*.1
	v.rotation.y=atan2(-tangent.x,-tangent.z)
	var drive:=preload("res://scripts/arcade_driving_tests.gd").new()
	add_child(drive)
	drive.point_stick(Vector2(tangent.x,tangent.z));Input.action_press("arcade_gas")
	for i in 180:
		await frames(1)
		if not h.parcels.has(0):break
	check(not h.parcels.has(0) and absf(v.speed)>2,"moving pickup from roadside")
	Input.action_release("arcade_gas");drive.release()
	# Allow the final pickup tween and its queued parcel to finish before shutdown.
	await frames(30)
	print("RECOVERY PASS" if errors.is_empty() else str(errors))
	await game.quit_demo(0 if errors.is_empty() else 1)
