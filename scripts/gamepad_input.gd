extends Node
## Uses Godot's standardized physical layout, independent of button lettering.
var game:Node
var profile:=""
var using_pad:=false
const DRIVE_ACTIONS=["controller_left","controller_right","controller_up","controller_down","controller_gas","controller_brake","controller_dpad_left","controller_dpad_right","controller_dpad_up","controller_dpad_down","controller_dpad_mode"]
var drive_state:Dictionary={}
var drive_device:=-1
var using_dpad:=false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	configure_menus()
	Input.joy_connection_changed.connect(func(device:int,connected:bool):
		if not connected and device==drive_device:clear_drive())
	refresh()

func configure_menus() -> void:
	for action in ["ui_accept","ui_cancel","ui_left","ui_right","ui_up","ui_down","camera_left","camera_right"]:
		if not InputMap.has_action(action):InputMap.add_action(action)
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion or event is InputEventJoypadButton:InputMap.action_erase_event(action,event)
	button("ui_accept",JOY_BUTTON_A);button("ui_cancel",JOY_BUTTON_B)
	for action in ["camera_left","camera_right"]:
		if not InputMap.has_action(action):InputMap.add_action(action)
	button("camera_left",JOY_BUTTON_LEFT_SHOULDER);button("camera_right",JOY_BUTTON_RIGHT_SHOULDER)
	for entry in [["ui_left",JOY_BUTTON_DPAD_LEFT,JOY_AXIS_LEFT_X,-1],["ui_right",JOY_BUTTON_DPAD_RIGHT,JOY_AXIS_LEFT_X,1],["ui_up",JOY_BUTTON_DPAD_UP,JOY_AXIS_LEFT_Y,-1],["ui_down",JOY_BUTTON_DPAD_DOWN,JOY_AXIS_LEFT_Y,1]]:
		button(entry[0],entry[1]);motion(entry[0],entry[2],entry[3])

func motion(action:String,axis:int,value:float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.device=-1
	event.axis=axis;event.axis_value=value
	InputMap.action_add_event(action,event)

func button(action:String,index:int) -> void:
	var event:=InputEventJoypadButton.new()
	event.device=-1
	event.button_index=index
	InputMap.action_add_event(action,event)

func refresh() -> void:
	for action in DRIVE_ACTIONS:
		if not InputMap.has_action(action):InputMap.add_action(action,.2)
	var directional:bool=game.arcade or (game.cargo and game.cargo.on_foot)
	var walking:bool=game.cargo and game.cargo.on_foot
	var digital_vehicle:bool=game.arcade and not walking and (not game.highway or game.highway.get("manual_arcade")==true)
	var next:="walking" if walking else ("digital_vehicle" if digital_vehicle else "directional" if directional else "simulator")
	if profile==next:return
	profile=next
	for action in ["accelerate","brake_reverse","steer_left","steer_right","arcade_gas","arcade_brake","sprint"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion or event is InputEventJoypadButton:InputMap.action_erase_event(action,event)
		InputMap.action_set_deadzone(action,.2)
	motion("steer_left",JOY_AXIS_LEFT_X,-1);motion("steer_right",JOY_AXIS_LEFT_X,1)
	if not digital_vehicle:
		button("steer_left",JOY_BUTTON_DPAD_LEFT);button("steer_right",JOY_BUTTON_DPAD_RIGHT)
	if directional:
		motion("accelerate",JOY_AXIS_LEFT_Y,-1);motion("brake_reverse",JOY_AXIS_LEFT_Y,1)
		if not digital_vehicle:
			button("accelerate",JOY_BUTTON_DPAD_UP);button("brake_reverse",JOY_BUTTON_DPAD_DOWN)
	else:
		motion("accelerate",JOY_AXIS_TRIGGER_RIGHT,1);motion("brake_reverse",JOY_AXIS_TRIGGER_LEFT,1)
		button("accelerate",JOY_BUTTON_A);button("brake_reverse",JOY_BUTTON_B)
		button("accelerate",JOY_BUTTON_DPAD_UP);button("brake_reverse",JOY_BUTTON_DPAD_DOWN)
	motion("arcade_gas",JOY_AXIS_TRIGGER_RIGHT,1);motion("arcade_brake",JOY_AXIS_TRIGGER_LEFT,1)
	button("arcade_gas",JOY_BUTTON_A);button("arcade_brake",JOY_BUTTON_B)
	button("sprint",JOY_BUTTON_LEFT_STICK)

func _process(_delta:float) -> void:
	if camera_available():
		var turn:float=Input.get_axis("camera_right","camera_left")
		var web_turn:float=web_camera_shoulders()
		if absf(web_turn)>.05:turn=web_turn
		var devices:=Input.get_connected_joypads()
		if game.arcade and not devices.is_empty():
			var stick:=Input.get_joy_axis(devices[0],JOY_AXIS_RIGHT_X)
			if absf(stick)>.2:turn=clampf(turn-stick,-1,1)
		if absf(turn)>.05:
			if game.arcade:game.fixed_camera.orbit(turn*_delta*1.8)
			elif game.cargo and game.cargo.on_foot:game.cargo.actor.orbit_camera(turn*_delta*1.8)
			else:game.van.orbit_camera(turn*_delta*1.8)
	refresh()
	if not vehicle_driving():clear_drive()
	if using_pad:focus_menu()

func web_camera_shoulders() -> float:
	if not OS.has_feature("web"):return 0.0
	return float(JavaScriptBridge.eval("(()=>{if(!document.hasFocus())return 0;const pads=Array.from(navigator.getGamepads?.()||[]);let turn=0;for(const p of pads){if(!p?.connected)continue;const compatible=p.mapping==='standard'||/8bitdo/i.test(p.id);const held=p.buttons.map((b,i)=>b.pressed?i:-1).filter(i=>i>=0);window.fedupController={id:p.id,mapping:p.mapping,pressed:held,shoulderFallback:compatible};if(compatible)turn+=Number(!!p.buttons[4]?.pressed)-Number(!!p.buttons[5]?.pressed);}return Math.max(-1,Math.min(1,turn));})()"))

func camera_available() -> bool:
	if game.report_open():return false
	if OS.has_feature("web") and not bool(JavaScriptBridge.eval("document.hasFocus()")):return false
	if not game.driving or game.paused or (game.options and game.options.visible) or (game.garage and game.garage.visible):return false
	if game.career and game.career.panel.visible:return false
	if game.seasonal and game.seasonal.panel.visible:return false
	if game.incident and game.incident.panel.visible:return false
	if game.alien_encounter and game.alien_encounter.active:return false
	if game.package_launch and game.package_launch.aiming:return false
	return true

func arcade_driving() -> bool:
	return game.arcade and vehicle_driving()

func vehicle_driving() -> bool:
	if game.report_open():return false
	if game.get("van") and game.van.get("dock_locked"):return false
	if game.seasonal and game.seasonal.panel.visible:return false
	if game.career and game.career.panel.visible:return false
	return game.driving and not game.paused and not (game.cargo and game.cargo.on_foot) and not (game.options and game.options.visible) and not (game.garage and game.garage.visible)

func clear_drive() -> void:
	drive_state.clear();drive_device=-1;using_dpad=false
	for action in DRIVE_ACTIONS:
		if InputMap.has_action(action):Input.action_release(action)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:clear_drive()

func drive_event(event:InputEvent) -> void:
	if not vehicle_driving():return
	if not event is InputEventJoypadButton and not event is InputEventJoypadMotion:return
	if drive_device!=event.device:clear_drive();drive_device=event.device
	if event is InputEventJoypadMotion:
		drive_state["axis_%d" % event.axis]=event.axis_value
	else:drive_state["button_%d" % event.button_index]=float(event.pressed)
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:using_dpad=true
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y] and absf(event.axis_value)>.25:using_dpad=false
	var x:float=drive_state.get("axis_%d" % JOY_AXIS_LEFT_X,0)
	var y:float=drive_state.get("axis_%d" % JOY_AXIS_LEFT_Y,0)
	var values:Dictionary={
		"controller_left":maxf(0,-x),
		"controller_right":maxf(0,x),
		"controller_up":maxf(0,-y),
		"controller_down":maxf(0,y),
		"controller_gas":maxf(maxf(0,drive_state.get("axis_%d" % JOY_AXIS_TRIGGER_RIGHT,0)),drive_state.get("button_%d" % JOY_BUTTON_A,0)),
		"controller_brake":maxf(maxf(0,drive_state.get("axis_%d" % JOY_AXIS_TRIGGER_LEFT,0)),drive_state.get("button_%d" % JOY_BUTTON_B,0))}
	for direction in ["left","right","up","down"]:
		var buttons:Dictionary={"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN}
		values["controller_dpad_"+direction]=drive_state.get("button_%d" % buttons[direction],0) if using_dpad else 0.0
	values["controller_dpad_mode"]=float(using_dpad)
	for action in values:
		if values[action]>.2:Input.action_press(action,values[action])
		else:Input.action_release(action)

func focus_menu() -> void:
	var root:Control=game.report if game.report_open() else null
	if game.menu and game.menu.is_visible_in_tree():root=game.menu
	if game.garage and game.garage.is_visible_in_tree():root=game.garage
	if game.incident and game.incident.panel.is_visible_in_tree():root=game.incident.panel
	if game.career and game.career.panel.is_visible_in_tree():root=game.career.panel
	if game.seasonal and game.seasonal.panel.is_visible_in_tree():root=game.seasonal.panel
	if game.alien_encounter and game.alien_encounter.panel.is_visible_in_tree():root=game.alien_encounter.panel
	if game.package_launch and game.package_launch.aiming:root=game.package_launch.panel
	if game.options and game.options.is_visible_in_tree():root=game.options
	if root==null:return
	var choices:Array[Control]=[]
	for node in root.find_children("*","Control",true,false):
		if node.is_visible_in_tree() and ((node is BaseButton and not node.disabled) or node is Slider):
			node.focus_mode=Control.FOCUS_ALL;choices.append(node)
	var focused:=get_viewport().gui_get_focus_owner()
	if not choices.is_empty() and (focused==null or not focused.is_visible_in_tree() or not root.is_ancestor_of(focused)):choices[0].grab_focus()

func _input(event:InputEvent) -> void:
	drive_event(event)
	if not event is InputEventJoypadButton or not event.pressed:return
	using_pad=true
	focus_menu()
	if game.report_open():return
	# Some web D-input 8BitDo devices expose raw shoulder slots as Back/Guide.
	# Do not translate those same physical presses into inventory shortcuts.
	if OS.has_feature("web") and event.button_index in [4,5]:
		var raw_shoulder:bool=bool(JavaScriptBridge.eval("Array.from(navigator.getGamepads?.()||[]).some(p=>p?.connected&&p.mapping!=='standard'&&/8bitdo/i.test(p.id)&&!!p.buttons["+str(event.button_index)+"]?.pressed)"))
		if raw_shoulder:get_viewport().set_input_as_handled();return

	if event.button_index==JOY_BUTTON_B:
		if game.career and game.career.prompt=="orb_inventory" and game.career.panel.visible:
			game.career.inventory_ui.back();get_viewport().set_input_as_handled();return
		if game.seasonal and game.seasonal.panel.visible:
			game.seasonal.close();get_viewport().set_input_as_handled();return
		if game.garage and game.garage.visible:
			game.garage.back_to_menu();get_viewport().set_input_as_handled();return
		if game.options and game.options.visible:
			game.toggle_options();get_viewport().set_input_as_handled();return
	# South/A remains Godot's native UI accept: never inject a second confirm.
	var key:int=0
	if event.button_index==JOY_BUTTON_START:key=KEY_ESCAPE
	elif event.button_index==JOY_BUTTON_BACK:key=KEY_I if game.arcade and game.driving else KEY_TAB
	elif game.driving and not game.paused and not game.options.visible and not game.garage.visible:
		if game.get("van") and game.van.get("dock_locked"):return
		if (game.seasonal and game.seasonal.panel.is_visible_in_tree()) or (game.career and game.career.panel.is_visible_in_tree()) or (game.incident and game.incident.panel.is_visible_in_tree()) or (game.alien_encounter and game.alien_encounter.active):return
		match event.button_index:
			JOY_BUTTON_X:key=KEY_X
			JOY_BUTTON_Y:key=KEY_F
			JOY_BUTTON_RIGHT_STICK:key=KEY_C
			JOY_BUTTON_B:
				if game.package_launch and game.package_launch.aiming:key=KEY_ESCAPE
			JOY_BUTTON_A:
				if game.package_launch and game.package_launch.aiming:key=KEY_ENTER
		# In ordinary driving these are held pedals, not UI accept/cancel.
		if key==0 and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B]:
			get_viewport().set_input_as_handled();return
	if key==0:return
	get_viewport().set_input_as_handled()
	# Reuse the existing gameplay handlers, including their story/state guards.
	for pressed in [true,false]:
		var translated:=InputEventKey.new()
		translated.keycode=key;translated.physical_keycode=key;translated.pressed=pressed
		Input.parse_input_event(translated)
