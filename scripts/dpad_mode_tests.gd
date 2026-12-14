extends SceneTree
var game:Node
var failures:Array[String]=[]
func _initialize() -> void:call_deferred("run")
func frames(n:int) -> void:
	for i in n:await physics_frame
func check(value:bool,label:String) -> void:
	if not value:failures.append(label);push_error("DPAD TEST FAIL: "+label)
func button(index:int,down:bool) -> void:
	var event:=InputEventJoypadButton.new();event.device=3;event.button_index=index;event.pressed=down;event.pressure=float(down);Input.parse_input_event(event)
func axis(index:int,value:float) -> void:
	var event:=InputEventJoypadMotion.new();event.device=3;event.axis=index;event.axis_value=value;Input.parse_input_event(event)
func run() -> void:
	var zen:bool="--zen" in OS.get_cmdline_user_args()
	set_meta("location","city" if zen else "arcade");set_meta("game_mode","zen" if zen else "arcade");set_meta("fleet_fixture",{"deliveries":0,"selected":"truck"})
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames(8);game.start_drive();await frames(8)
	game.cargo.set_physics_process(false);game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0
	if not zen:game.van.position=Vector3(-35,.15,51.5);game.van.rotation.y=-PI/2
	var camera_before:float=game.van.camera_orbit if zen else game.fixed_camera.bearing
	var preset:int=game.fixed_camera.preset if not zen else int(game.van.camera_high)
	button(JOY_BUTTON_LEFT_SHOULDER,true);await frames(20);button(JOY_BUTTON_LEFT_SHOULDER,false)
	var camera_left:float=game.van.camera_orbit if zen else game.fixed_camera.bearing
	check(wrapf(camera_left-camera_before,-PI,PI)>.15,"L1 rotates the camera left while held")
	button(JOY_BUTTON_RIGHT_SHOULDER,true);await frames(20);button(JOY_BUTTON_RIGHT_SHOULDER,false)
	var camera_right:float=game.van.camera_orbit if zen else game.fixed_camera.bearing
	check(wrapf(camera_right-camera_left,-PI,PI)<-.15,"R1 rotates the camera right while held")
	check((game.fixed_camera.preset if not zen else int(game.van.camera_high))==preset,"Shoulders do not cycle the viewing distance")
	game.paused=true;camera_before=camera_right
	button(JOY_BUTTON_LEFT_SHOULDER,true);await frames(8);button(JOY_BUTTON_LEFT_SHOULDER,false)
	check(is_equal_approx(game.van.camera_orbit if zen else game.fixed_camera.bearing,camera_before),"Paused shoulder input cannot rotate the world")
	game.paused=false
	var initial:float=game.van.rotation.y
	button(JOY_BUTTON_DPAD_UP,true);await frames(70)
	check(game.van.speed>2,"D-pad Up accelerates without analog sticks or triggers")
	check(absf(wrapf(game.van.rotation.y-initial,-PI,PI))<.08,"Up retains the vehicle heading")
	if not zen:
		game.fixed_camera.bearing=PI/2;await frames(8)
		check(absf(wrapf(game.van.rotation.y-initial,-PI,PI))<.08,"Orbiting the camera does not reinterpret D-pad Up")
	var before:float=game.van.rotation.y
	button(JOY_BUTTON_DPAD_LEFT,true);await frames(25);button(JOY_BUTTON_DPAD_LEFT,false)
	check(wrapf(game.van.rotation.y-before,-PI,PI)>(.02 if zen else .08),"D-pad Left turns the vehicle left")
	await frames(25);before=game.van.rotation.y
	button(JOY_BUTTON_DPAD_RIGHT,true);await frames(25);button(JOY_BUTTON_DPAD_RIGHT,false)
	check(wrapf(game.van.rotation.y-before,-PI,PI)<(-.02 if zen else -.08),"D-pad Right turns the vehicle right")
	button(JOY_BUTTON_DPAD_DOWN,true);await frames(180)
	check(game.van.speed<.2,"Down overrides held Up and brakes")
	if zen:check(game.van.speed<-.2,"Holding Down reverses in Zen after stopping")
	else:check(game.van.speed>=0,"Mayhem Down brakes without selecting a hidden reverse direction")
	button(JOY_BUTTON_DPAD_UP,false);button(JOY_BUTTON_DPAD_DOWN,false)
	if not zen:
		axis(JOY_AXIS_LEFT_X,.9);await frames(2);check(not Input.is_action_pressed("controller_dpad_mode"),"Moving an analog stick restores screen-relative stick control")
		axis(JOY_AXIS_LEFT_X,0)
	game.van.speed=0;game.van.planar_velocity=Vector3.ZERO;game.van.velocity=Vector3.ZERO
	game.cargo.toggle_foot();await frames(5)
	var foot_camera:float=game.cargo.actor.camera_angle if zen else game.fixed_camera.bearing
	button(JOY_BUTTON_LEFT_SHOULDER,true);await frames(12);button(JOY_BUTTON_LEFT_SHOULDER,false)
	check(wrapf((game.cargo.actor.camera_angle if zen else game.fixed_camera.bearing)-foot_camera,-PI,PI)>.1,"Shoulder orbit also works on foot")
	var position:Vector3=game.cargo.actor.position
	button(JOY_BUTTON_DPAD_UP,true);await frames(20);button(JOY_BUTTON_DPAD_UP,false)
	check(game.cargo.actor.position.distance_to(position)>.25,"On-foot D-pad walking remains available")
	print("DPAD ","ZEN" if zen else "MAYHEM"," TEST ","PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
