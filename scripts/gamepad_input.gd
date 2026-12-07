extends Node
## Uses Godot's standardized physical layout, independent of button lettering.
var game:Node
var profile:=""
var using_pad:=false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	configure_menus()
	refresh()

func configure_menus() -> void:
	for action in ["ui_accept","ui_cancel","ui_left","ui_right","ui_up","ui_down"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion or event is InputEventJoypadButton:InputMap.action_erase_event(action,event)
	button("ui_accept",JOY_BUTTON_A);button("ui_cancel",JOY_BUTTON_B)
	for entry in [["ui_left",JOY_BUTTON_DPAD_LEFT,JOY_AXIS_LEFT_X,-1],["ui_right",JOY_BUTTON_DPAD_RIGHT,JOY_AXIS_LEFT_X,1],["ui_up",JOY_BUTTON_DPAD_UP,JOY_AXIS_LEFT_Y,-1],["ui_down",JOY_BUTTON_DPAD_DOWN,JOY_AXIS_LEFT_Y,1]]:
		button(entry[0],entry[1]);motion(entry[0],entry[2],entry[3])

func motion(action:String,axis:int,value:float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.axis=axis;event.axis_value=value
	InputMap.action_add_event(action,event)

func button(action:String,index:int) -> void:
	var event:=InputEventJoypadButton.new()
	event.button_index=index
	InputMap.action_add_event(action,event)

func refresh() -> void:
	var directional:bool=game.arcade or (game.cargo and game.cargo.on_foot)
	var next:="directional" if directional else "simulator"
	if profile==next:return
	profile=next
	for action in ["accelerate","brake_reverse","steer_left","steer_right","arcade_gas","arcade_brake","sprint"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion or event is InputEventJoypadButton:InputMap.action_erase_event(action,event)
		InputMap.action_set_deadzone(action,.2)
	motion("steer_left",JOY_AXIS_LEFT_X,-1);motion("steer_right",JOY_AXIS_LEFT_X,1)
	button("steer_left",JOY_BUTTON_DPAD_LEFT);button("steer_right",JOY_BUTTON_DPAD_RIGHT)
	if directional:
		motion("accelerate",JOY_AXIS_LEFT_Y,-1);motion("brake_reverse",JOY_AXIS_LEFT_Y,1)
		button("accelerate",JOY_BUTTON_DPAD_UP);button("brake_reverse",JOY_BUTTON_DPAD_DOWN)
	else:
		motion("accelerate",JOY_AXIS_TRIGGER_RIGHT,1);motion("brake_reverse",JOY_AXIS_TRIGGER_LEFT,1)
	motion("arcade_gas",JOY_AXIS_TRIGGER_RIGHT,1);motion("arcade_brake",JOY_AXIS_TRIGGER_LEFT,1)
	button("sprint",JOY_BUTTON_LEFT_STICK)

func _process(_delta:float) -> void:
	refresh()
	if using_pad:focus_menu()

func focus_menu() -> void:
	var root:Control=null
	if game.menu and game.menu.is_visible_in_tree():root=game.menu
	if game.garage and game.garage.is_visible_in_tree():root=game.garage
	if game.incident and game.incident.panel.is_visible_in_tree():root=game.incident.panel
	if game.career and game.career.panel.is_visible_in_tree():root=game.career.panel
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
	if not event is InputEventJoypadButton or not event.pressed:return
	using_pad=true
	focus_menu()
	if event.button_index==JOY_BUTTON_B:
		if game.garage and game.garage.visible:
			game.garage.back_to_menu();get_viewport().set_input_as_handled();return
		if game.options and game.options.visible:
			game.toggle_options();get_viewport().set_input_as_handled();return
	# South/A remains Godot's native UI accept: never inject a second confirm.
	var key:int=0
	if event.button_index==JOY_BUTTON_START:key=KEY_ESCAPE
	elif event.button_index==JOY_BUTTON_BACK:key=KEY_TAB
	elif game.driving and not game.paused and not game.options.visible and not game.garage.visible:
		if (game.career and game.career.panel.is_visible_in_tree()) or (game.incident and game.incident.panel.is_visible_in_tree()) or (game.alien_encounter and game.alien_encounter.active):return
		match event.button_index:
			JOY_BUTTON_X:key=KEY_X
			JOY_BUTTON_Y:key=KEY_F
			JOY_BUTTON_RIGHT_SHOULDER:key=KEY_C
			JOY_BUTTON_LEFT_SHOULDER:key=KEY_U
			JOY_BUTTON_B:key=KEY_ESCAPE
			JOY_BUTTON_A:
				if game.package_launch and game.package_launch.aiming:key=KEY_ENTER
	if key==0:return
	get_viewport().set_input_as_handled()
	# Reuse the existing gameplay handlers, including their story/state guards.
	for pressed in [true,false]:
		var translated:=InputEventKey.new()
		translated.keycode=key;translated.physical_keycode=key;translated.pressed=pressed
		Input.parse_input_event(translated)
