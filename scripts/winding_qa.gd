extends Node
var game:Node
func _process(_delta:float) -> void:
	if not OS.has_feature("web"):return
	var command:String=str(JavaScriptBridge.eval("window.fedupWindingCommand || ''"));JavaScriptBridge.eval("window.fedupWindingCommand=''")
	if command=="occlusion_review":
		game.van.set_physics_process(false);game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
		game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.set_physics_process(false)
		for person in game.city_life.citizens:person.set_physics_process(false)
		if not game.cargo.on_foot:game.cargo.toggle_foot()
		for cover in game.highway.cutaway_buildings:
			if cover.get("kind","")!="building":continue
			var dimensions:Vector3=cover.root.get_meta("building_dimensions",Vector3.ZERO)
			if dimensions.y<15:continue
			game.cargo.actor.global_position=cover.root.global_position+Vector3(0,.2,-dimensions.z*.5-1.0)
			game.cargo.actor.set_physics_process(false);break
		game.fixed_camera.bearing=0;game.fixed_camera.initialized=false;game.fixed_camera.update_camera(0)
	if command=="feedback_review":game.dashboard.feedback_text="CHECKPOINT CLEARED";game.dashboard.feedback_time=30
	if command=="district":game.van.position=Vector3(108,.2,81);game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
	if command=="route_after_gate":game.cargo.arcade_run.route_index=1;game.cargo.arcade_run.refresh_marker()
	if command in ["arrival_101","arrival_202"]:
		game.van.set_physics_process(false);game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
		for person in game.city_life.citizens:person.collision_layer=0;person.collision_mask=0;person.set_physics_process(false)
		game.van.position=Vector3(100,.15,87) if command=="arrival_101" else Vector3(148,.15,35);game.van.rotation.y=0 if command=="arrival_101" else -PI/2;game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO
		game.fixed_camera.initialized=false;game.fixed_camera.update_camera(0)
	if command in ["spill_review","recover_review","repeat_wreck_review"]:
		game.van.set_physics_process(false);game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
		game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO
		for car in game.traffic.cars:car.freeze=true;car.set_physics_process(false)
		for person in game.city_life.citizens:person.set_physics_process(false)
		if command=="recover_review":
			for item in game.cargo.packages:
				game.cargo.recover_package(item)
		else:
			for hit in range(3):game.cargo.damage_hit(1)
			game.cargo.actor.global_position=game.van.global_position+Vector3(0,0,4);game.cargo.actor.set_physics_process(false)
	if command=="dispatch":game.cargo.complete=true;game.incident.state="delivery";game.incident.begin_call()
	if command=="desktop_recovery":
		game.van.overturned=true;game.van.roll_settled=true;game.update_hud(0,"N",0)
	if command in ["market_review","market_review_foot","parcel_review","parcel_frontage_review"]:
		game.van.set_physics_process(false);game.cargo.set_physics_process(false);game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.set_physics_process(false)
		for person in game.city_life.citizens:person.set_physics_process(false);person.set_process(false)
		game.van.position=Vector3(158,.2,35);game.van.rotation.y=-PI/2;game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
		game.cargo.arcade_run.route_index=2;game.package_launch.targets[0].confirmed=true;game.cargo.ledger.manifest[0]="delivered"
		game.package_launch.package_id=1;game.package_launch.target=game.package_launch.targets[1]
		if command in ["parcel_review","parcel_frontage_review"]:
			game.van.position=Vector3(112,.2,87);game.cargo.arcade_run.route_index=1
			game.package_launch.targets[0].confirmed=false;game.cargo.ledger.manifest[0]="aboard"
			game.package_launch.package_id=0;game.package_launch.target=game.package_launch.targets[0]
			if command=="parcel_frontage_review":game.van.position=Vector3(126,.2,122)
		if command=="market_review_foot":
			game.cargo.toggle_foot();game.cargo.actor.global_position=game.van.global_position+Vector3(0,0,4);game.cargo.actor.set_physics_process(false)
		game.fixed_camera.preset=0;game.fixed_camera.initialized=false;game.fixed_camera.update_camera(0);game.update_hud(0,"N",0)
	if command=="ramp":
		game.cargo.set_physics_process(false);game.touch_controls.release_inputs();game.van.new_truck();game.van.position=game.highway.ramps[0].to_global(Vector3(0,.15,-16));game.van.rotation=Vector3(0,-PI/2,0);game.van.parking_brake=false;game.van.engine_on=true
		game.traffic.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0
	var rects:Dictionary={};var factor:float=game.hud.size.x/720
	for key in game.touch_controls.regions:
		var rect:Rect2=game.touch_controls.regions[key];rects[key]=[rect.get_center().x*factor,rect.get_center().y*factor]
	var camera:Camera3D=game.cargo.actor.camera if game.cargo.on_foot else game.van.camera
	JavaScriptBridge.eval("window.fedupMarket="+JSON.stringify({"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000,"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,"memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"camera_position":[camera.global_position.x,camera.global_position.y,camera.global_position.z],"camera_rotation":[camera.global_rotation.x,camera.global_rotation.y,camera.global_rotation.z],"fov":camera.fov,"bearing":game.fixed_camera.BEARING}))
	if game.highway.market_row:JavaScriptBridge.eval("window.fedupMarket.geometry="+JSON.stringify(game.highway.market_row.render_stats()))
	if game.highway.parcel_avenue:JavaScriptBridge.eval("window.fedupMarket.extension_geometry="+JSON.stringify(game.highway.parcel_avenue.render_stats()))
	JavaScriptBridge.eval("window.fedupMarket.map_expanded="+JSON.stringify(game.dashboard.expanded_map)+";window.fedupMarket.on_foot="+JSON.stringify(game.cargo.on_foot))
	var delivery_ui:Dictionary={"aiming":game.package_launch.aiming,"delivered":game.package_launch.targets[0].confirmed,"vehicle_action":preload("res://scripts/vehicle_access.gd").label(game)}
	delivery_ui.delivered_count=0
	for target in game.package_launch.targets:
		if target.confirmed:delivery_ui.delivered_count+=1
	delivery_ui.recovery_hint=preload("res://scripts/vehicle_access.gd").instruction(game,"RIGHT TRUCK","U");delivery_ui.recovery_rect=[game.action_prompt.hit.position.x,game.action_prompt.hit.position.y,game.action_prompt.hit.size.x,game.action_prompt.hit.size.y];delivery_ui.overturned=game.van.overturned;delivery_ui.obstruction=game.fixed_camera.obstruction_adjusted;delivery_ui.depth_test=not game.cargo.actor.sprite.no_depth_test
	delivery_ui.damage=game.cargo.damage;delivery_ui.spawned=game.cargo.packages.size();delivery_ui.load_restored=game.cargo.load_restored;delivery_ui.repairable=game.cargo.can_repair_truck();delivery_ui.wrecked=game.van.wrecked
	var feedback:Rect2=game.dashboard.feedback_bounds()
	delivery_ui.feedback_rect=[feedback.position.x,feedback.position.y,feedback.size.x,feedback.size.y];delivery_ui.feedback=game.dashboard.feedback_text if game.dashboard.feedback_time>0 else "";delivery_ui.controllers=Input.get_connected_joypads().size();delivery_ui.bearing=game.fixed_camera.bearing
	var compact:bool=game.dashboard.compact_layout()
	var wide:bool=compact and preload("res://scripts/hud_layout.gd").wide(game.hud.size.y/factor)
	var body_px:int=(18 if wide else 28) if compact else 24
	var width:float=(330 if wide else 612) if compact else 546
	var ribbon=preload("res://scripts/objective_ribbon.gd")
	delivery_ui.objective_layout=ribbon.text_layout(game.dashboard.objective_presentation().text,width,body_px)
	delivery_ui.objective_layout.compact=compact
	for item in [["aim",game.package_launch.aim_button],["throw",game.package_launch.launch_button],["cancel",game.package_launch.cancel_button],["view",game.camera_shortcut],["gps",game.hud_shortcuts.get_child(1)]]:
		if item[1].is_visible_in_tree():
			var rect:Rect2=item[1].get_global_rect();delivery_ui[item[0]]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	JavaScriptBridge.eval("window.fedupMarket.delivery_ui="+JSON.stringify(delivery_ui)+";window.fedupMarket.view_preset="+str(game.fixed_camera.preset))
	JavaScriptBridge.eval("window.fedupWinding="+JSON.stringify({"notice":game.dashboard.objective_presentation(),"route_hint":game.dashboard.route_hint_active(),"route_index":game.cargo.arcade_run.route_index,"objective":game.cargo.objective(),"air":game.van.stunts.peak_air_time,"jump":game.van.stunts.active,"jump_text":game.gameplay_feedback.jump_label.text,"jump_audio":game.gameplay_feedback.audio_counts.ramp_boing,"speed":game.van.speed,"position":[game.van.position.x,game.van.position.z],"on_foot":game.cargo.on_foot,"regions":rects,"viewport":[game.hud.size.x,game.hud.size.y],"targets":game.package_launch.targets.size(),"pedestrians":game.city_life.citizens.size(),"cars":game.traffic.cars.size()}))
