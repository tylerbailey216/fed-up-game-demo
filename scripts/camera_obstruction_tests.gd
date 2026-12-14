extends SceneTree
var game:Node
var failures:Array[String]=[]
func _initialize() -> void:call_deferred("run")
func check(value:bool,label:String) -> void:
	if not value:failures.append(label);push_error("CAMERA OBSTRUCTION TEST FAIL: "+label)
func frames(n:int) -> void:
	for i in n:await physics_frame
func run() -> void:
	set_meta("location","arcade");set_meta("fleet_fixture",{"deliveries":0,"selected":"truck"})
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames(8);game.start_drive();await frames(8)
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false);game.cargo.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0
	for person in game.city_life.citizens:person.set_physics_process(false)
	game.cargo.toggle_foot();game.cargo.actor.set_physics_process(false)
	var actor:Node=game.cargo.actor;var count:=0;var adjusted:=0
	for cover in game.highway.cutaway_buildings:
		if cover.get("kind","")!="building":continue
		var size:Vector3=cover.root.get_meta("building_dimensions",Vector3.ZERO)
		if size.y<15:continue
		actor.global_position=cover.root.global_position+Vector3(0,.2,-size.z*.5-1.0)
		await frames(2)
		for angle in [0.0,PI*.5,PI,PI*1.5]:
			game.fixed_camera.bearing=angle;game.fixed_camera.initialized=false;game.fixed_camera.update_camera(0)
			if game.fixed_camera.obstruction_adjusted:adjusted+=1
			check(not actor.sprite.no_depth_test,"Worker cannot paint through opaque world geometry")
			check(cover.root.visible,"Obstructing building remains visibly intact")
			check(actor.camera.global_position.distance_to(actor.position)>7,"Camera retains useful distance beside tall buildings")
			var excluded:Array[RID]=[actor.get_rid()]
			for height in [.4,1.0,1.8]:
				var target:Vector3=actor.position+actor.camera.global_basis.y*height+Vector3.UP*.025
				var ray:=PhysicsRayQueryParameters3D.create(actor.camera.global_position,target,1);ray.exclude=excluded
				check(game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"Complete worker silhouette has a clear physical sight line at height "+str(height))
		count+=1
		if count==3:break
	check(count==3 and adjusted>0,"Test reproduces real tall-building obstruction in winding neighborhood")
	game.cargo.on_foot=false;actor.set_enabled(false);game.van.overturned=true;game.van.roll_settled=true;game.van.wrecked=false
	game.action_prompt.action=preload("res://scripts/context_action.gd").current(game)
	check(game.action_prompt.action.get("button","")=="upright","Settled truck exposes recovery banner")
	check(preload("res://scripts/vehicle_access.gd").instruction(game,"RIGHT TRUCK","U")=="TAP OR CLICK TO RIGHT TRUCK","Recovery never advertises a camera shoulder button")
	game.action_prompt.activate();check(not game.van.overturned,"Activating banner rights the settled truck")
	print("CAMERA OBSTRUCTION + RECOVERY TEST ","PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
