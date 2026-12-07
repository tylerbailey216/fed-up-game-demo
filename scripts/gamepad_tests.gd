extends SceneTree

func _initialize() -> void:
	var game=load("res://scripts/main.gd").new()
	game.configure_input();game.arcade=true
	var pad=load("res://scripts/gamepad_input.gd").new()
	pad.game=game;pad.configure_menus();pad.refresh()
	var accept:=InputEventJoypadButton.new();accept.button_index=JOY_BUTTON_A
	assert(InputMap.event_is_action(accept,"ui_accept"),"South face button confirms menus")
	check_axis("accelerate",JOY_AXIS_LEFT_Y,-1)
	check_axis("steer_right",JOY_AXIS_LEFT_X,1)
	check_axis("arcade_gas",JOY_AXIS_TRIGGER_RIGHT,1)
	check_axis("arcade_brake",JOY_AXIS_TRIGGER_LEFT,1)
	var count:int=InputMap.action_get_events("accelerate").size()
	pad.refresh()
	assert(InputMap.action_get_events("accelerate").size()==count,"Refresh must not duplicate bindings")
	game.arcade=false;pad.refresh()
	check_axis("accelerate",JOY_AXIS_TRIGGER_RIGHT,1)
	check_axis("brake_reverse",JOY_AXIS_TRIGGER_LEFT,1)
	var stick:=InputEventJoypadMotion.new();stick.axis=JOY_AXIS_LEFT_Y;stick.axis_value=-1
	assert(not InputMap.event_is_action(stick,"accelerate"),"Zen stick must not select gas/reverse")
	game.arcade=true;pad.refresh();check_axis("accelerate",JOY_AXIS_LEFT_Y,-1)
	pad.free();game.free()
	print("GAMEPAD PASS: directional movement, pedals, Zen reverse and profile switching")
	quit()

func check_axis(action:String,axis:int,value:float) -> void:
	var event:=InputEventJoypadMotion.new();event.axis=axis;event.axis_value=value
	assert(InputMap.event_is_action(event,action),"Missing controller axis: "+action)
