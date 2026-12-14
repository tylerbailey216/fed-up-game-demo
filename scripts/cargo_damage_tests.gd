extends SceneTree
var game:Node
var failures:Array[String]=[]
func _initialize() -> void:call_deferred("run")
func check(value:bool,label:String) -> void:
	if not value:failures.append(label);push_error("CARGO DAMAGE TEST FAIL: "+label)
func frames(n:int) -> void:
	for i in n:await physics_frame
func crash() -> void:
	var van:Node=game.van
	van.position=Vector3(-35,.15,51.5);van.rotation.y=-PI/2;van.speed=0;van.velocity=Vector3.ZERO;van.planar_velocity=Vector3.ZERO
	await frames(80)
	check(not van.crash_contact_active,"Driving clear of the wall rearms impact detection")
	var serial:int=van.crash_serial
	van.speed=10;van.planar_velocity=Vector3.RIGHT*10
	Input.action_press("steer_right");Input.action_press("arcade_gas")
	for i in 240:
		await frames(1)
		if van.crash_serial>serial:break
	Input.action_release("steer_right");Input.action_release("arcade_gas");await frames(10)
	check(van.crash_serial>serial,"A real post-recovery wall impact reaches the damage system")
func run() -> void:
	set_meta("location","arcade");set_meta("fleet_fixture",{"deliveries":0,"selected":"truck"})
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames(8);game.start_drive();await frames(8)
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0
	for person in game.city_life.citizens:person.set_physics_process(false);person.collision_layer=0
	var cargo:Node=game.cargo
	for i in 3:cargo.damage_hit(1)
	await frames(10)
	check(cargo.spilled and game.van.wrecked and cargo.on_foot,"First depleted bar spills cargo and exits vehicle")
	var count:int=cargo.spawned;var job:String=cargo.ledger.job_id
	for item in cargo.packages:cargo.recover_package(item)
	await frames(240)
	check(cargo.load_restored and cargo.damage==0 and not game.van.wrecked,"Original packages refill energy once recovered")
	cargo.actor.position=game.van.position+Vector3(0,0,4);cargo.toggle_foot();await frames(3)
	check(not cargo.on_foot,"Vehicle can be reentered after recovery")
	var wall:=StaticBody3D.new();game.add_child(wall);wall.position=Vector3(-18,2,51.5)
	var hitbox:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(1,4,14);hitbox.shape=box;wall.add_child(hitbox)
	await frames(3)
	await crash()
	check(cargo.damage>0 and game.dashboard.energy_fraction()<1,"Recovered vehicle loses visible energy on a real new collision")
	for i in 10:
		if game.van.wrecked:break
		await crash()
	check(game.van.wrecked and cargo.damage==100 and cargo.on_foot,"A second depleted bar disables the vehicle again")
	check(cargo.spawned==count and cargo.ledger.secured() and cargo.ledger.job_id==job,"Second disable does not duplicate packages or reset the delivery ledger")
	cargo.actor.set_physics_process(false);cargo.actor.position=game.van.position+Vector3(0,0,4)
	check(cargo.can_repair_truck(),"Secured cargo offers roadside repair beside the vehicle")
	check(preload("res://scripts/context_action.gd").current(game).get("text","").begins_with("REPAIR"),"Repair is an explicit highlighted action")
	cargo.interact();await frames(2)
	check(cargo.damage==0 and not game.van.wrecked and cargo.spawned==count,"Repair refills energy without new cargo or delivery credit")
	cargo.damage_hit(.7);check(cargo.damage>0,"Damage remains active after a second repair")
	print("CARGO DAMAGE TEST ","PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
