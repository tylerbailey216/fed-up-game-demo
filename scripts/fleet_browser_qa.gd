extends Node
## Explicit qa=fleet fixture. Career remains ephemeral; never loaded in normal play.
var game:Node
var clock:=0.0
var review_camera:Camera3D
func _process(delta:float) -> void:
	clock+=delta
	if clock<.1:return
	clock=0
	var command:String=str(JavaScriptBridge.eval("window.fedupFleetCommand || ''"))
	if not command.is_empty():
		JavaScriptBridge.eval("window.fedupFleetCommand=''")
		if command=="review":
			game.fixed_camera.set_process(false);game.van.set_physics_process(false);game.vehicle_visuals.set_physics_process(false)
			review_camera=Camera3D.new();review_camera.fov=36;game.add_child(review_camera)
			var target:Vector3=game.van.position+game.van.global_basis*game.van.vehicle_center+Vector3.UP*2
			review_camera.position=target+Vector3(10,7,-14);review_camera.look_at(target);review_camera.make_current()
			game.highway.update_cutaways(review_camera,target,false,0)
		elif command=="review_end":
			if is_instance_valid(review_camera):review_camera.queue_free()
			game.van.camera.make_current();game.fixed_camera.set_process(true);game.van.set_physics_process(true);game.vehicle_visuals.set_physics_process(true)
		elif command=="unlock":
			for i in 5:game.fleet.award({"job_id":"fixture-%d" % i,"packages":12})
			game.garage.inspect(game.fleet.selected)
		elif command=="discover":game.fleet.award({"job_id":"qa-intro","packages":12});game.garage.inspect("semi")
		elif command=="garage":
			game.return_to_menu();game.has_started=false;game.open_garage()
		elif command=="overlay_garage":game.garage.show()
		elif command=="flight":game.flight.toggle()
		elif command=="resume":game.start_drive()
		elif command=="complete":
			game.van.position=game.cargo.checkpoint_position+Vector3.UP*.1
			game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO
			game.cargo.arcade_run.route_index=game.highway.route_points.size()
			game.cargo.update_checkpoint(1.3)
	var cards:Array=[]
	for card in game.garage.cards:
		var rect:Rect2=card.get_global_rect()
		cards.append({"id":card.vehicle.id,"locked":card.locked,"x":rect.get_center().x,"y":rect.get_center().y,"rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y]})
	var confirm:Rect2=game.garage.confirm.get_global_rect()
	var state:Dictionary={"garage":game.garage.visible,"vehicle":game.vehicle_id,"driving":game.driving,"deliveries":game.fleet.deliveries,"cards":cards,"confirm":[confirm.get_center().x,confirm.get_center().y],"disabled":game.garage.confirm.disabled,"viewport":[game.garage.size.x,game.garage.size.y],"y":game.van.position.y,"flight":game.flight.enabled,"wheels":game.vehicle_visuals.wheels.size()}
	if game.progression_prototype:
		state.access=game.fleet.access_state("semi");state.contract=game.fleet.active_contract;state.owned=game.fleet.unlocked("semi");state.trial=game.fleet.current_mission
		for key in ["contract_button","trial_button"]:
			var button:Button=game.garage.get(key);var rect:=button.get_global_rect();state[key]=[rect.get_center().x,rect.get_center().y];state[key+"_rect"]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	state.legs=game.vehicle_visuals.turkey_legs.size()
	state.menu=game.menu.visible
	state.start_text=game.start_button.text
	state.confirm_text=game.garage.confirm.text
	state.options=game.options.visible
	state.tab=game.options.tabs.current_tab
	state.buttons=[]
	menu_controls(game.menu,state.buttons)
	menu_controls(game.options,state.buttons)
	state.checks={}
	for field in game.options.checks:state.checks[field]=game.dashboard.get(field)
	state.volume=game.master_volume
	state.muted=game.options.mute_toggle.button_pressed
	state.headlights=game.van.headlights
	state.tabs=[]
	state.tab_sizes=[]
	var tab_bar:TabBar=game.options.tabs.get_tab_bar()
	for i in tab_bar.tab_count:
		var bounds:Rect2=tab_bar.get_tab_rect(i);bounds.position+=tab_bar.global_position
		state.tabs.append([bounds.get_center().x,bounds.get_center().y])
		state.tab_sizes.append([bounds.size.x,bounds.size.y])
	state.touch_regions={}
	for key in game.touch_controls.regions:
		var point:Vector2=game.touch_controls.regions[key].get_center()*game.touch_controls.size.x/720
		state.touch_regions[key]=[point.x,point.y]
	state.reindeer=game.vehicle_visuals.reindeer_legs.size()/4
	state.snow=is_instance_valid(game.sleigh_snow) and game.sleigh_snow.visible
	state.bells=game.audio_manager.players.sleigh_bells.playing
	state.actions=[]
	state.complete=game.cargo.complete
	state.card_min=game.garage.cards[0].custom_minimum_size.y
	state.detail_min=game.garage.detail.get_combined_minimum_size().y
	state.detail_width=game.garage.detail.size.x
	state.window=[game.get_window().size.x,game.get_window().size.y]
	for report in game.hud.get_children():
		if report.get_script()==preload("res://scripts/delivery_report.gd"):
			var point:Vector2=report.garage.get_global_rect().get_center();state.report_garage=[point.x,point.y]
	for action in game.garage.actions:
		var bounds:Rect2=action.get_global_rect();state.actions.append([bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y])
	if game.flight_button:
		var button:Vector2=game.flight_button.get_global_rect().get_center();state.flight_button=[button.x,button.y]
	JavaScriptBridge.eval("window.fedupFleet="+JSON.stringify(state))

func menu_controls(node:Node,items:Array) -> void:
	if node is Control and not node.is_visible_in_tree():return
	if node is BaseButton or node is Slider or node is TabBar:
		var rect:Rect2=node.get_global_rect()
		var clip:Rect2=Rect2(Vector2.ZERO,game.get_viewport().get_visible_rect().size)
		var ancestor:Node=node.get_parent()
		while ancestor is Control:
			if ancestor.clip_contents:clip=clip.intersection(ancestor.get_global_rect())
			ancestor=ancestor.get_parent()
		items.append({"text":node.text if node is BaseButton else node.get_class(),"rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"clip":[clip.position.x,clip.position.y,clip.size.x,clip.size.y],"pressed":node.button_pressed if node is BaseButton else false})
	for child in node.get_children():menu_controls(child,items)
