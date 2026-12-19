extends RefCounted
# Climb to the rim, then clear the lip under normal gravity. Roof contact and
# moving platforms are resolved by CharacterBody3D, not a camera offset.
var climbing:=false
var goal:=Vector3.ZERO
var mount:Node3D
var anchor:=Vector3.ZERO
var elapsed:=0.0
var perch:=false
var supported:=false
var peak:=0.0
var pressed:=false
var landing_speed:=0.0
var bounce_count:=0

static func register(root:Node3D,at:Vector3,kind:String,width:=1.0) -> void:
	var marker:=Marker3D.new()
	marker.position=at
	marker.set_meta("kind",kind)
	marker.set_meta("span",width)
	root.add_child(marker)
	marker.add_to_group("street_grip")

func reset() -> void:
	climbing=false
	supported=false
	perch=false
	mount=null
	pressed=false
	peak=0

func closest(actor:CharacterBody3D) -> bool:
	var game:Node=actor.game
	var near:=2.0
	var at:=actor.global_position
	var found:=false
	mount=null
	for prop in actor.get_tree().get_nodes_in_group("street_grip"):
		var local:Vector3=prop.to_local(at)
		var awning:bool=prop.get_meta("kind")=="awning"
		var edge:Vector3=prop.to_global(Vector3(clampf(local.x,-prop.get_meta("span")*.5,prop.get_meta("span")*.5) if awning else 0,0,0))
		var diff:=edge-at
		if diff.y<.35:continue
		diff.y=0
		if diff.length()>=near:continue
		near=diff.length()
		goal=edge
		perch=not awning
		found=true
	var cars:Array=[]
	cars.append_array(game.traffic.cars)
	if game.van.visible and not game.van.wrecked and not game.career.active():cars.append(game.van)
	for car in cars:
		if not car.visible or car.get_meta("off_shift",false):continue
		var local:Vector3=car.to_local(at)
		var own:bool=car==game.van
		var width:float=1.25 if own else car.body_width*.5
		var length:float=2.75 if own else car.body_length*.5
		var top:float=3.15 if own else float(car.definition.get("height",1.5))
		if local.y>=top-.2:continue
		var offset:=Vector3(clampf(local.x,.38-width,width-.38),top,clampf(local.z,.38-length,length-.38))
		var dist:=Vector2(offset.x-local.x,offset.z-local.z).length()
		if dist>=near:continue
		near=dist;mount=car;anchor=offset;goal=car.to_global(anchor)
		found=true;perch=false
	return found

func step(actor:CharacterBody3D,direction:Vector3,delta:float) -> void:
	var game:Node=actor.game
	var down:=Input.is_action_pressed("arcade_gas")
	var jump:=down and not pressed
	pressed=down
	if supported:
		if jump or direction.length()>.15:
			supported=false
			actor.velocity.y=6.7 if jump else 0.0
		else:
			actor.velocity=Vector3.ZERO
			return
	elif jump and actor.is_on_floor():
		game.town_clock.witness(actor)
		climbing=closest(actor)
		elapsed=0
		if not climbing:actor.velocity.y=6.0
	if climbing:
		elapsed+=delta
		if is_instance_valid(mount):goal=mount.to_global(anchor)
		var gap:=goal-actor.global_position
		if gap.y>-.08:
			actor.velocity=Vector3.UP*5
			if mount is RigidBody3D:actor.velocity+=mount.linear_velocity.slide(Vector3.UP)
		else:
			gap.y=0
			actor.velocity=gap.limit_length(10*delta)/delta
			if gap.length()<.12:
				climbing=false
				supported=perch
				peak=actor.global_position.y
		if elapsed>2.7 or Vector2(gap.x,gap.z).length()>4:climbing=false
	elif not supported:actor.velocity.y-=13*delta
	var old_y:=actor.global_position.y
	peak=maxf(peak,old_y)
	landing_speed=actor.velocity.y
	actor.move_and_slide()
	if climbing or supported:return
	if landing_speed<0:
		for prop in actor.get_tree().get_nodes_in_group("street_grip"):
			if prop.get_meta("kind")!="awning":continue
			var local:Vector3=prop.to_local(actor.global_position)
			if absf(local.x)>prop.get_meta("span")*.5 or absf(local.z)>.8:continue
			if old_y>=prop.global_position.y and local.y<=0:
				actor.global_position.y=prop.global_position.y+.02
				actor.velocity.y=9.4
				bounce_count+=1
				peak=actor.global_position.y
				game.town_clock.witness(actor)
				return
	if actor.is_on_floor():
		var fall:=peak-actor.global_position.y
		if fall>4.3 and landing_speed< -8:
			actor.energy=maxf(0,actor.energy-(fall-3)*7)
			if actor.energy<=0:
				actor.global_position=actor.checkpoint_position if actor.has_checkpoint else game.cargo.safe_foot_position
				actor.energy=100
				actor.velocity=Vector3.ZERO
			game.van.notify_driver("FALL / %d%% ENERGY" % ceili(actor.energy))
		peak=actor.global_position.y
		for i in actor.get_slide_collision_count():
			var hit:=actor.get_slide_collision(i)
			if hit.get_normal().y>.75 and hit.get_collider() is Node and hit.get_collider().is_in_group("traffic_vehicle"):
				game.town_clock.witness(actor)
