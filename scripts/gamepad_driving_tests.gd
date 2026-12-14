extends SceneTree
var game:Node

func _initialize() -> void:call_deferred("run")
func frames(count:int) -> void:
	for i in count:await physics_frame
func check(value:bool,message:String) -> void:
	if not value:push_error("GAMEPAD DRIVING TEST FAIL: "+message);quit(1)
func pad_button(index:int,down:bool) -> void:
	var event:=InputEventJoypadButton.new();event.device=3;event.button_index=index;event.pressed=down;event.pressure=float(down)
	Input.parse_input_event(event)
func axis(index:int,value:float) -> void:
	var event:=InputEventJoypadMotion.new();event.device=3;event.axis=index;event.axis_value=value
	Input.parse_input_event(event)
func run() -> void:
	set_meta("location","arcade");set_meta("fleet_fixture",{"deliveries":0,"selected":"truck"})
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	await frames(5);game.start_drive();await frames(5)
	game.cargo.set_physics_process(false)
	game.van.position=Vector3(-28,.15,51.5);game.van.rotation.y=-PI/2;game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
	check(game.highway.get("manual_arcade")==true,"Test must use released winding arcade")
	pad_button(JOY_BUTTON_DPAD_RIGHT,true);await frames(15)
	check(game.van.speed<.2,"Direction alone preserves manual pedal rule")
	pad_button(JOY_BUTTON_DPAD_RIGHT,false)
	var before:Vector3=game.van.position
	axis(JOY_AXIS_TRIGGER_RIGHT,.9);await frames(75)
	check(game.van.speed>5 and game.van.position.distance_to(before)>3,"D-pad plus actual trigger events must drive truck")
	axis(JOY_AXIS_TRIGGER_LEFT,1);await frames(55)
	check(game.van.speed<.2,"Controller brake overrides held gas")
	axis(JOY_AXIS_TRIGGER_RIGHT,0);axis(JOY_AXIS_TRIGGER_LEFT,0)
	pad_button(JOY_BUTTON_A,true);await frames(60)
	check(game.van.speed>4,"Held bottom face button is a working gas fallback")
	pad_button(JOY_BUTTON_A,false);pad_button(JOY_BUTTON_B,true);await frames(60)
	check(game.van.speed<.2 and not game.paused,"Right face button brakes without pausing")
	pad_button(JOY_BUTTON_B,false);pad_button(JOY_BUTTON_DPAD_RIGHT,false);await frames(3)
	check(not Input.is_action_pressed("controller_gas") and not Input.is_action_pressed("controller_brake"),"Released pedals cannot stick")
	print("GAMEPAD DRIVING PASS: raw slot-3 events drive, brake and release in real winding arcade")
	quit()
