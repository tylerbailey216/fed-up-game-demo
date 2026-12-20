extends Node3D
var stages:Array=[]
var stage_index:=0
var quota:=12
var collision_count:=0
var game:Node
var actor:CharacterBody3D
var packages:Array[Dictionary]=[]
var spilled:=false
var recovered:=0
var spawned:=0
var damage:=0.0
var peak_damage:=0.0
var on_foot:=false
var carrying:Dictionary={}
var seen_collision:=0
var safe_foot_position:=Vector3.ZERO
var complete:=false
var armed:=false
var load_restored:=false
var checkpoint:Node3D
var checkpoint_position:=Vector3.ZERO
var checkpoint_hold:=0.0
var checkpoint_inside:=false
var checkpoint_trigger:=preload("res://scripts/delivery_zone_trigger.gd").new()
var remaining_notice:=0
var popup:=""
var popup_time:=0.0
var popup_last_at:=-10000
var safety:=preload("res://scripts/package_safety.gd").new()
var pickup_previous:=Vector3.ZERO
var hunt:Node3D
var arcade_run:Node3D
var zen_drive:RefCounted
var ledger:=preload("res://scripts/delivery_ledger.gd").new()
var unlocked_names:Array[String]=[]

func pause_packages(value:bool) -> void:
	for item in packages:
		if is_instance_valid(item.body): item.body.freeze=value or item.state!="loose"

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	stages=JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json")).stages
	quota=int(stages[stage_index].packages)
	ledger.begin(quota)
	actor=preload("res://scripts/delivery_worker.gd").new();actor.game=game;add_child(actor);actor.set_enabled(false)
	game.van.delivery_collision_rules=true
	seen_collision=game.van.crash_serial
	safety.cargo=self
	if game.get("zen")==true:
		zen_drive=preload("res://scripts/zen_drive.gd").new();zen_drive.cargo=self
		return
	build_checkpoint()
	if game.get("recovery_mode")==true:
		ledger=preload("res://scripts/recovery_manifest.gd").new()
		hunt=preload("res://scripts/lost_package_recovery.gd").new()
		hunt.cargo=self
	if game.arcade:
		arcade_run=preload("res://scripts/arcade_run.gd").new();arcade_run.cargo=self;add_child(arcade_run)
		if hunt:add_child(hunt)

func build_checkpoint() -> void:
	if game.get("zen")==true:return
	checkpoint=Node3D.new();add_child(checkpoint)
	if game.arcade:
		checkpoint_position=game.highway.delivery_position;checkpoint.rotation.y=game.highway.delivery_heading
	elif game.outerbelt:
		var road:Dictionary=game.highway.nearest_road(game.highway.spawn_position-game.van.global_basis.z*140)
		checkpoint_position=road.point
		checkpoint.rotation.y=game.highway.spawn_heading
	else:
		# A dedicated stop bay on the wide training-to-Superior Avenue access road.
		var start:=Vector3(250,0,-75)
		checkpoint_position=start.lerp(game.highway.entry,.40)
		var direction:Vector3=(game.highway.entry-start).normalized()
		checkpoint.rotation.y=atan2(-direction.x,-direction.z)
	checkpoint.position=checkpoint_position
	var art:Node=game.highway
	for side in [-1,1]:
		art.block(checkpoint,Vector3(side*5.8,.055,0),Vector3(.16,.045,15),Color("ffd044"))
		for z in [-7,7]:
			art.block(checkpoint,Vector3(side*5.8,1.35,z),Vector3(.18,2.7,.18),Color("272034"))
			art.block(checkpoint,Vector3(side*5.8,2.55,z),Vector3(.36,.2,.36),Color("ffd044"))
	for z in [-7,7]:
		art.block(checkpoint,Vector3(0,.06,z),Vector3(11.5,.05,.35),Color("fff1d2"))
	var sign:=Label3D.new();sign.text="FEDUP / DOCKING BAY" if game.get("recovery_mode")==true else "DEPOT / FINISH YOUR RUN\nDELIVER PARCELS, THEN STOP HERE";sign.font_size=56;sign.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	sign.pixel_size=.009;sign.outline_size=10;sign.modulate=Color("ffd044")
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sign.position=Vector3(0,4.8,0);checkpoint.add_child(sign)

func show_popup(message:String) -> void:
	var now:=Time.get_ticks_msec()
	if message==popup and now-popup_last_at<4000:return
	popup=message;popup_time=2.6;popup_last_at=now

func remaining_packages() -> int:
	if zen_drive:return 0
	if hunt or game.package_launch:return ledger.unsecured_count()
	if arcade_run and not spilled:return 0 # The untouched manifest is already aboard.
	var count:=0
	for item in packages:
		if item.state!="loose":count+=1
	return maxi(0,quota-count)

func player_position() -> Vector3:
	return actor.global_position if on_foot else game.van.global_position

func clear_spill() -> void:
	for item in packages:
		if is_instance_valid(item.body):item.body.queue_free()
	packages.clear()
	safety.ready=false;safety.clock=0;safety.rescued=0;safety.audit_clock=0;safety.index=0

func spill() -> void:
	if zen_drive:return
	if spilled or damage<100:return
	# A repaired sleigh can spill again in the same job. Retire its prior
	# visuals and re-establish safe ground at this wreck, not the first one.
	if game.winter and load_restored:
		clear_spill()
		load_restored=false
	spilled=true;game.van.cargo_open=true
	ledger.lose_load()
	if hunt:
		# Found IDs survive a spill. Only the secured count starts over.
		game.gameplay_feedback.last_pickup_count=0
	if game.package_launch:recovered=quota-ledger.unsecured_count()
	for i in quota:drop_package()
	if hunt and ledger.unsecured_count()==0:
		load_restored=true;game.van.cargo_open=false
		return
	game.van.notify_driver("TRUCK DISABLED / Recover %d packages" % ledger.unsecured_count())

func drop_package() -> void:
	if zen_drive:return
	if not spilled or spawned>=quota:return
	var package_id:=spawned;spawned+=1
	if ledger.manifest[package_id]!="lost":return
	var van:Node=game.van
	var body:=RigidBody3D.new();body.mass=4;body.continuous_cd=true;body.linear_damp=.6;body.angular_damp=.8
	body.process_mode=Node.PROCESS_MODE_PAUSABLE
	# Packages do not collide with the player; collection happens before contact.
	body.collision_layer=4;body.collision_mask=1|4
	var physics:=PhysicsMaterial.new();physics.friction=.7;physics.bounce=.18;body.physics_material_override=physics
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.6,.51,.48);shape.shape=box;body.add_child(shape)
	preload("res://scripts/package_visual.gd").build(body,.6,game.highway.art)
	add_child(body)
	var fan:float=float(package_id%6)/5.0*2-1
	var row:float=floorf(package_id/6.0)
	body.global_position=van.body.to_global(Vector3(fan*.7,1.2+row*.56,3.05+float(package_id%3)*.54))
	body.linear_velocity=van.planar_velocity*.5+van.global_basis*Vector3(fan*(5+row),3.5+float(package_id%3),5+row*1.6)
	body.angular_velocity=Vector3(1+fan,fan*3,fan*2)
	packages.append({"body":body,"state":"loose","id":package_id})

func impact_damage(level:float) -> float:
	# Per distinct contact, based on its closing speed.
	if hunt:
		var severity:=clampf(level,.18,1.0)
		if severity<.35:return remap(severity,.18,.35,0,2)
		if severity<.7:return remap(severity,.35,.7,5,12)
		return remap(severity,.7,1.0,15,30)
	# Preserve the original curve for other modes and historical fixtures.
	return lerpf(6.0,44.0,pow(clampf((level-.18)/.82,0,1),1.35))

func damage_hit(level:float) -> void:
	if hunt and game.van.dock_locked:return
	if zen_drive:zen_drive.collision(level);return
	if (spilled and not load_restored) or complete or damage>=100:return
	var loss:=impact_damage(level)
	# Harmless touches still produce feedback but cannot cost a recovery medal.
	if hunt and loss<=0:return
	collision_count+=1
	var before:=damage
	damage=minf(100,damage+loss)
	peak_damage=maxf(peak_damage,damage)
	if arcade_run:arcade_run.energy_used+=damage-before
	if damage>=100:
		game.van.wrecked=true;game.van.engine_on=false;game.van.cruise=false
		if game.winter:
			# A roof wreck would strand both the repair prompt and loose cargo.
			if game.van.position.y>2 and not game.van.stunts.active:
				game.van.recover_to_road()
			game.flight.cancel()
			hunt.winter_job.scatter()
		if not spilled:spill()
		else:game.van.notify_driver("TRUCK DISABLED / CARGO SECURED / EXIT AND REPAIR BESIDE VEHICLE")
	elif hunt and level<.35:return
	elif hunt and level<.7 and ledger.aboard()>0:game.van.notify_driver("BONK! / CARGO RATTLED / LOAD SECURE")
	else:game.van.notify_driver("LOW TRUCK ENERGY / LOAD SECURED" if damage>=65 else "TRUCK DAMAGED / LOAD SECURED")

func next_stage() -> void:
	if game.alien_encounter and game.alien_encounter.active:return
	if game.career and game.career.active():game.van.notify_driver("EMPLOYMENT ENDED / YOUR STORY CONTINUES ON FOOT");return
	if zen_drive:return
	if not complete:return
	if game.incident:game.incident.reset()
	clear_spill()
	carrying={};actor.held.hide();actor.set_enabled(false)
	on_foot=false;game.van.driver_on_foot=false
	stage_index=0 # This demo ends at the first collection point; replay starts fresh.
	quota=int(stages[stage_index].packages)
	ledger.begin(quota)
	if game.package_launch:game.package_launch.reset()
	spilled=false;complete=false;recovered=0;spawned=0;damage=0;collision_count=0;load_restored=false
	peak_damage=0
	unlocked_names.clear()
	checkpoint_hold=0;checkpoint_inside=false;popup_time=0
	checkpoint_trigger.reset()
	game.van.cargo_open=false;game.van.new_truck();seen_collision=game.van.crash_serial
	game.van.active=true
	if is_instance_valid(game.get("gameplay_feedback")):game.gameplay_feedback.reset()
	if arcade_run:
		arcade_run.reset()
		if hunt:hunt.reset();return
		game.van.notify_driver("NEW DELIVERY / FOLLOW PURPLE MARKERS / STOP AT GOLD BAY")
	else:game.van.notify_driver("STAGE %d / %s / %d PACKAGES" % [stage_index+1,stages[stage_index].name,quota])

func can_repair_truck() -> bool:
	if game.winter and not hunt.winter_job.loose.is_empty():return false
	return not zen_drive and not complete and spilled and load_restored and ledger.secured() and on_foot and game.van.wrecked and damage>=100 and actor.position.distance_to(game.van.position)<=5 and not game.van.stunts.active and (not game.van.overturned or game.van.roll_settled)

func can_enter_truck() -> bool:
	if game.seasonal and game.seasonal.borrowed():return on_foot and not game.van.wrecked and actor.position.distance_to(game.van.position)<=5
	if game.career and game.career.active():return false
	return on_foot and (not complete or (game.incident and game.incident.recalling())) and not game.van.wrecked and actor.position.distance_to(game.van.position)<=5

func entry_instruction(touch:=false) -> String:
	if game.seasonal and game.seasonal.borrowed():return game.seasonal.objective()
	if game.career and game.career.active():return game.career.objective()
	if not on_foot:return ""
	if game.winter and not hunt.winter_job.loose.is_empty():
		return "FIND THE REINDEER / %d STILL MISSING" % hunt.winter_job.loose.size()
	if game.van.wrecked and load_restored:
		return preload("res://scripts/vehicle_access.gd").instruction(game,"REPAIR "+preload("res://scripts/vehicle_access.gd").name_for(game)) if can_repair_truck() else "RETURN BESIDE VEHICLE / REPAIR SECURED LOAD"
	if game.van.wrecked:return "COLLECT %d PACKAGES TO REPAIR TRUCK" % remaining_packages()
	if can_enter_truck():return "TAP ENTER TO DRIVE TRUCK" if touch else "PRESS X TO ENTER TRUCK"
	var meters:=roundi(actor.position.distance_to(game.van.position))
	return "TRUCK %d m / TAP ENTER WHEN BESIDE IT" % meters if touch else "TRUCK %d m / PRESS X WHEN BESIDE IT" % meters

func toggle_foot() -> void:
	if hunt and game.van.dock_locked:return
	if on_foot and game.career and game.career.active() and not (game.seasonal and game.seasonal.borrowed()):game.van.notify_driver("COMPANY VEHICLE RECLAIMED / CONTINUE ON FOOT");return
	if not on_foot and (game.flight.enabled or game.flight.landing) and not game.van.wrecked:
		game.van.notify_driver("LAND THE SLEIGH BEFORE STEPPING OUT");return
	if game.van.stunts.active:
		game.van.notify_driver("WAIT UNTIL THE TRUCK LANDS");return
	if on_foot:
		if game.van.wrecked:
			if game.winter:show_popup(entry_instruction());return
			show_popup("TRUCK DISABLED / %d PACKAGES LEFT" % remaining_packages() if remaining_packages()>0 else "PACKAGES RETURNING / PLEASE WAIT")
			return
		if not can_enter_truck():game.van.notify_driver(entry_instruction(game.dashboard.touch_input()));return
		on_foot=false;actor.set_enabled(false);game.van.driver_on_foot=false;game.van.parking_brake=false;game.van.engine_on=true;game.van.set_view(false)
		return
	if absf(game.van.speed)>1 and not game.van.wrecked:game.van.notify_driver("Stop before leaving the truck");return
	if game.van.overturned and not game.van.roll_settled:game.van.notify_driver("Wait for the truck to settle");return
	var at:Vector3=game.van.position+game.van.global_basis.x*3.5
	var found:=false
	for radius in [3.5,5.0,7.0,10.0]:
		for i in 12:
			var probe:Vector3=game.van.position+Vector3(cos(i*TAU/12),0,sin(i*TAU/12))*radius
			var ray:=PhysicsRayQueryParameters3D.create(probe+Vector3.UP*4,probe-Vector3.UP*8)
			ray.exclude=[game.van.get_rid()]
			if is_instance_valid(game.van.roll_body):ray.exclude.append(game.van.roll_body.get_rid())
			var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y<.85:continue
			# Exit at road level, never on a wall/vehicle roof selected by the ray.
			if not hit.collider is StaticBody3D or hit.position.y>game.van.position.y+.65:continue
			at=hit.position+Vector3.UP*.08
			var capsule:=CapsuleShape3D.new();capsule.radius=.34;capsule.height=1.7
			var query:=PhysicsShapeQueryParameters3D.new();query.shape=capsule;query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.9);query.collision_mask=1|8
			if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():found=true;break
		if found:break
	if not found:game.van.notify_driver("No safe space beside truck - recover it first");return
	on_foot=true;game.van.driver_on_foot=true;game.van.parking_brake=true;game.van.engine_on=false;game.van.set_view(false)
	actor.global_position=at;safe_foot_position=at;actor.velocity=Vector3.ZERO;actor.set_enabled(true)
	actor.camera_angle=preload("res://scripts/fixed_arcade_camera.gd").BEARING if game.arcade else game.van.rotation.y
	actor.facing=actor.camera_angle;actor.look_ahead=Vector3.ZERO;actor.update_camera(1)
	pickup_previous=actor.global_position
	game.van.notify_driver("ON FOOT - WASD move / Shift run / X enter truck")

func interact() -> void:
	if hunt and game.van.dock_locked:return
	if can_repair_truck():restore_load(true);return
	if game.seasonal:
		if game.seasonal.nearby():game.seasonal.interact();return
		if game.seasonal.borrowed():toggle_foot();return
	if game.career and game.career.active():game.career.interact();return
	if not complete or (game.incident and game.incident.recalling()):toggle_foot()

func secure_package(item:Dictionary,target:String) -> void:
	if item.state!="returning":return
	item.state="recovered"
	if is_instance_valid(item.body):
		var body:RigidBody3D=item.body
		body.freeze=true;body.collision_layer=0;body.collision_mask=0
		var slot:int=item.id
		if target=="truck":
			body.reparent(game.van.body,false)
			body.position=Vector3(-.5+(slot%2)*.9,.92+floori(slot/6.0)*.53,2.05-(floori(slot/2.0)%3)*.6)
		else:
			body.position=game.highway.depot+Vector3(-1.4+(slot%5)*.65,.28+floori(slot/10.0)*.52,-1.0+(floori(slot/5.0)%2)*.6)
		body.rotation=Vector3.ZERO;body.show()

func recover_package(item:Dictionary) -> void:
	if item.state!="loose":return
	var credited:bool=ledger.recover(int(item.id))
	if hunt and not credited:return
	item.state="returning"
	# Credit contact immediately. The star flight is presentation, never a
	# second pickup or a requirement to approach the rear of the truck.
	if not hunt:recovered+=1
	if is_instance_valid(game.get("gameplay_feedback")):game.gameplay_feedback.pickup(item.body.global_position,ledger.aboard() if hunt else recovered,quota)
	item.body.freeze=true;item.body.collision_layer=0;item.body.collision_mask=0;item.body.hide()
	var effect:=preload("res://scripts/package_return.gd").new();effect.cargo=self;effect.item=item;add_child(effect)

func restore_load(roadside:=false) -> void:
	if game.winter:
		if not hunt.winter_job.loose.is_empty() or not ledger.secured():return
		for id in ledger.manifest:
			if ledger.manifest[id]=="recovered":ledger.manifest[id]="aboard"
		ledger.load_lost=false;spawned=0;spilled=false
	load_restored=true;damage=0
	var van:Node=game.van
	if van.overturned:van.recover_upright()
	van.wrecked=false;van.flip_count=0;van.engine_on=not on_foot;van.cruise=false
	van.cargo_open=false;van.speed=0;van.velocity=Vector3.ZERO;van.planar_velocity=Vector3.ZERO
	van.crash_contact_active=true;van.crash_origin=van.position;van.crash_clear_time=0
	if hunt:
		show_popup("TEAM READY / ENTER THE SLEIGH" if game.winter else "REPAIR COMPLETE / RETURN TO THE VAN")
		return
	show_popup("ROADSIDE REPAIR COMPLETE / CARGO SECURED\nENTER VEHICLE TO CONTINUE" if roadside else "ALL %d SECURED / TRUCK READY\nENTER TRUCK, THEN STOP AT COLLECTION" % quota)

func update_checkpoint(delta:float) -> void:
	if zen_drive:return
	var at:Vector3=checkpoint.to_local(player_position())
	var inside:bool=absf(at.x)<5.5 and absf(at.z)<7 and absf(at.y)<3
	var eligible:bool=not on_foot and game.van.is_on_floor() and not game.van.overturned and not game.van.stunts.active and not game.flight.enabled and not game.flight.landing
	var midpoint:bool=checkpoint_trigger.update(at,5.5,7,3,eligible)
	if (midpoint or (on_foot and inside and not checkpoint_inside)) and not complete:
		if not on_foot and (not arcade_run or arcade_run.route_finished()) and is_instance_valid(game.get("gameplay_feedback")):game.gameplay_feedback.delivery_zone()
		remaining_notice=remaining_packages()
		if remaining_notice>0:show_popup("COLLECTION INCOMPLETE\n%d MORE PACKAGES TO COLLECT" % remaining_notice)
		elif arcade_run and not arcade_run.route_finished():show_popup("FOLLOW THE PURPLE ROUTE / %d MARKERS LEFT" % (game.highway.route_points.size()-arcade_run.route_index))
		elif game.package_launch and not ledger.ready():show_popup("COMPLETE ASSIGNED ORANGE DELIVERY TARGETS / WALK / TAKE & AIM")
		elif not delivery_ready():show_popup("PACKAGES RETURNING / WAIT FOR THE LOAD")
		else:show_popup("COLLECTION POINT / STOP THE TRUCK")
	if not inside and checkpoint_inside and popup.begins_with("COLLECTION"):popup_time=0
	checkpoint_inside=inside
	if complete:return
	if not inside or not checkpoint_trigger.reached or not eligible or not delivery_ready() or absf(game.van.speed)>.35:
		checkpoint_hold=0;return
	checkpoint_hold+=delta
	if checkpoint_hold>=1.2:
		if game.incident and game.incident.dispatch and not game.incident.dispatch.can_complete():checkpoint_hold=0;return
		complete=true;game.van.parking_brake=true;game.van.engine_on=false
		game.van.delivery_complete=true
		var qualification_attempt:bool=game.fleet.opportunities_enabled and not game.fleet.active_contract.is_empty()
		if game.fleet.award(ledger.receipt(true,true)):
			if game.fleet.opportunities_enabled:
				var accurate:bool=game.package_launch!=null and ledger.manifest.get(0)=="delivered"
				if game.fleet.finish_contract(ledger.job_id,game.vehicle_id,peak_damage,game.package_launch.misses if game.package_launch else 999,accurate):unlocked_names.append(str(game.fleet.spec("semi").name))
			for vehicle in game.fleet.catalog:
				if not game.seasonal_enabled and int(vehicle.deliveries)==game.fleet.deliveries and game.fleet.unlocked(vehicle.id):unlocked_names.append(str(vehicle.name))
		game.van.speed=0;game.van.planar_velocity=Vector3.ZERO;game.van.velocity=Vector3.ZERO
		if is_instance_valid(game.get("gameplay_feedback")):game.gameplay_feedback.completed()
		show_popup("DEMO COMPLETE!\nALL %d PACKAGES DELIVERED" % quota)
		if qualification_attempt:show_popup(game.fleet.contract_notice)
		if game.fleet.opportunities_enabled and game.fleet.current_mission=="freight_orientation":
			game.fleet.end_trial();game.van.active=false
			if get_tree().has_meta("freight_trial"):get_tree().remove_meta("freight_trial")
			show_popup("ORIENTATION COMPLETE / LOAN RETURNED / VISIT VEHICLE GARAGE")
		if game.incident and game.incident.dispatch:game.incident.dispatch.completed()

func delivery_ready() -> bool:
	if hunt:return ledger.ready()
	if zen_drive:return false
	if arcade_run:return arcade_run.route_finished() and (not spilled or load_restored) and ledger.ready()
	return load_restored

func _physics_process(delta:float) -> void:
	if not game.driving:return
	if hunt and game.van.dock_locked:
		if hunt.visible:hunt.tick(delta)
		else:hunt.lock_vehicle()
		return
	if hunt and game.incident and game.incident.recalling() and game.incident.try_secure_recall():return
	if game.career and game.career.active() and not (hunt and hunt.visible):
		if on_foot and actor.is_on_floor():safe_foot_position=actor.position
		safety.update(delta);return
	popup_time=maxf(0,popup_time-delta)
	if zen_drive:
		armed=false
		if seen_collision!=game.van.crash_serial:
			seen_collision=game.van.crash_serial;zen_drive.collision(game.van.collision_level)
		if on_foot and actor.is_on_floor():safe_foot_position=actor.position
		zen_drive.update(delta)
		return
	armed=game.outerbelt or game.highway.entered
	if seen_collision!=game.van.crash_serial:
		seen_collision=game.van.crash_serial
		if armed:damage_hit(game.van.crash_level if hunt else game.van.collision_level)
	if game.van.wrecked and not on_foot and (not game.van.overturned or game.van.roll_settled):toggle_foot()
	var at:=player_position()
	if on_foot:
		if actor.is_on_floor():safe_foot_position=actor.position
	safety.update(delta)
	for item in packages:
		if item.state!="loose" or not is_instance_valid(item.body):continue
		var body:RigidBody3D=item.body
		# Contact-range pickup; the 60 Hz step cannot skip a box at sprint speed.
		var start:Vector3=pickup_previous if pickup_previous.distance_to(at)<2 else at
		var near:=Geometry2D.get_closest_point_to_segment(Vector2(body.global_position.x,body.global_position.z),Vector2(start.x,start.z),Vector2(at.x,at.z))
		if on_foot and near.distance_to(Vector2(body.global_position.x,body.global_position.z))<1.15 and absf(at.y-body.global_position.y)<1.8:recover_package(item)
	pickup_previous=at
	if spilled and ledger.secured() and not load_restored:
		if game.winter:load_restored=true
		else:restore_load()
	if hunt:
		if hunt.visible:hunt.tick(delta)
		return
	if arcade_run:arcade_run.update(delta)
	update_checkpoint(delta)

func objective() -> String:
	if hunt and hunt.visible:return hunt.guidance().text
	if game.highway.get("manual_arcade")==true:return preload("res://scripts/player_guidance.gd").step(self).text
	if game.career and game.career.active():return game.career.objective()
	if game.arcade and game.fleet.opportunities_enabled and game.fleet.current_mission=="freight_orientation" and not complete:return "FREIGHT ORIENTATION / LOAN SEMI / "+arcade_run.guidance()
	if game.arcade and game.fleet.opportunities_enabled and not game.fleet.active_contract.is_empty() and not complete:
		if peak_damage>20 or (game.package_launch and game.package_launch.misses>0):return "FREIGHT PRACTICE / QUALIFICATION MISSED / FINISH ROUTE, THEN RETRY IN GARAGE"
		return "HEAVY FREIGHT / 80% ENERGY / NO MISSED THROWS / "+("LAND PARCEL 01, THEN GOLD BAY" if arcade_run and arcade_run.route_finished() else "FOLLOW PURPLE ROUTE")
	if game.incident and not game.incident.objective().is_empty():return game.incident.objective()
	if zen_drive:return zen_drive.objective()
	if complete:return "DEMO COMPLETE / ALL %d DELIVERED" % quota
	if game.package_launch and not game.package_launch.objective().is_empty():return game.package_launch.objective()
	if on_foot and not game.van.wrecked:return entry_instruction()
	if arcade_run and (not spilled or load_restored):return arcade_run.guidance()
	if load_restored:return "STOP AT GOLD COLLECTION BAY / GPS"
	if not armed:return "TRAINING / Push past orange barrels to enter downtown"
	if not spilled:return "STAGE %d / %d PACKAGES SECURED" % [stage_index+1,quota]
	return "WALK OVER BOXES / %d LEFT / %d SECURED" % [remaining_packages(),recovered]
