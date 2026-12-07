extends Node
var game:Node
func _process(_delta:float) -> void:
	if not OS.has_feature("web"):return
	var command:String=str(JavaScriptBridge.eval("window.fedupWindingCommand || ''"));JavaScriptBridge.eval("window.fedupWindingCommand=''")
	if command=="district":game.van.position=Vector3(108,.2,81);game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
	if command=="route_after_gate":game.cargo.arcade_run.route_index=1;game.cargo.arcade_run.refresh_marker()
	if command=="dispatch":game.cargo.complete=true;game.incident.state="delivery";game.incident.begin_call()
	if command=="ramp":
		game.cargo.set_physics_process(false);game.touch_controls.release_inputs();game.van.new_truck();game.van.position=game.highway.ramps[0].to_global(Vector3(0,.15,-16));game.van.rotation=Vector3(0,-PI/2,0);game.van.parking_brake=false;game.van.engine_on=true
		game.traffic.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0
	var rects:Dictionary={};var factor:float=game.hud.size.x/720
	for key in game.touch_controls.regions:
		var rect:Rect2=game.touch_controls.regions[key];rects[key]=[rect.get_center().x*factor,rect.get_center().y*factor]
	JavaScriptBridge.eval("window.fedupWinding="+JSON.stringify({"notice":game.dashboard.objective_presentation(),"route_hint":game.dashboard.route_hint_active(),"route_index":game.cargo.arcade_run.route_index,"objective":game.cargo.objective(),"air":game.van.stunts.peak_air_time,"jump":game.van.stunts.active,"jump_text":game.gameplay_feedback.jump_label.text,"jump_audio":game.gameplay_feedback.audio_counts.ramp_boing,"speed":game.van.speed,"position":[game.van.position.x,game.van.position.z],"on_foot":game.cargo.on_foot,"regions":rects,"viewport":[game.hud.size.x,game.hud.size.y],"targets":game.package_launch.targets.size(),"pedestrians":game.city_life.citizens.size(),"cars":game.traffic.cars.size()}))
