extends RefCounted
## One next action shared by HUD, GPS and the edge marker in ordinary Mayhem.
static func step(cargo:Node) -> Dictionary:
	if cargo.get("hunt") and cargo.hunt.visible:return cargo.hunt.guidance()
	if cargo.get("hunt") and cargo.game.van.dock_locked:
		return {"text":cargo.game.incident.objective() if cargo.game.incident.state!="report" else "SIGNAL LOGGED","target":cargo.player_position(),"label":"VAN SECURED","navigate":false}
	var result:=raw_step(cargo)
	# Menu actions have no world destination. Do not send players back to the
	# dumpster just to open an orb that is already in their inventory.
	result.navigate=not str(result.text).begins_with("ORB SECURED /") and not str(result.text).begins_with("FARM CONTRACT COMPLETE /")
	if not cargo.on_foot and cargo.game.highway.get("manual_arcade")==true and not cargo.complete and not cargo.game.van.overturned:
		var goal:Vector3=result.target
		result.target=preload("res://scripts/road_guidance.gd").next_point(cargo.game.highway,cargo.player_position(),goal)
		if result.target.distance_to(goal)>1:result.label="PURPLE TURN" if str(result.label).begins_with("PURPLE") else "NEXT TURN"
	return result

static func raw_step(cargo:Node) -> Dictionary:
	var game:Node=cargo.game
	var touch:bool=game.touch_controls.enabled
	var walk:String="WALK" if touch else "X: WALK"
	if game.seasonal and game.seasonal.borrowed():return {"text":game.seasonal.objective(),"target":game.seasonal.target(),"label":("YOUR TURKEY" if cargo.on_foot else "NEXT TURN") if game.seasonal.route<game.seasonal.points().size() else ("FARM DESK" if game.seasonal.completed() else "HARVEST DESK")}
	if game.seasonal and game.seasonal.nearby() and not game.seasonal.returned():return {"text":"TURKEY TRAIL JOB DESK / X OR INSPECT","target":game.seasonal.FARM,"label":"FARM / INSPECT"}
	if game.career and game.career.active():
		var story:Node=game.career
		return {"text":story.objective(),"target":story.guidance_target(),"label":story.guidance_label()}
	if game.incident and game.incident.recalling() and cargo.on_foot:return {"text":cargo.entry_instruction(touch),"target":game.van.global_position,"label":"RETURN TO TRUCK"}
	if game.van.wrecked and cargo.load_restored and cargo.spilled:
		var repair:String="EXIT VEHICLE / CARGO SECURED" if not cargo.on_foot else (cargo.entry_instruction(touch))
		return {"text":repair,"target":game.van.global_position,"label":"VEHICLE / REPAIR"}
	if not cargo.on_foot and game.van.wrecked:return {"text":"TRUCK DISABLED / WAIT TO EXIT / THEN RECOVER BOXES","target":game.van.global_position,"label":"TRUCK DISABLED"}
	if not cargo.on_foot and game.van.overturned:
		return {"text":"LET TRUCK SETTLE / "+("TAP RECOVER" if touch else "PRESS U TO RECOVER"),"target":game.van.global_position,"label":"TRUCK RECOVERY"}
	if game.incident and game.incident.state not in ["delivery","assignment","career_walk"]:
		return {"text":game.incident.objective() if not game.incident.objective().is_empty() else "CHOOSE YOUR NEXT ACTION IN DISPATCH REPORT","target":game.incident.target,"label":"DISPATCH"}
	if cargo.spilled and not cargo.load_restored:
		var item:Dictionary=cargo.safety.nearest()
		return {"text":"WALK OVER BOXES / %d LEFT" % cargo.remaining_packages(),"target":item.body.global_position if not item.is_empty() else game.van.global_position,"label":"RECOVER BOXES"}
	if cargo.complete and cargo.get("hunt"):return {"text":"MANIFEST CLOSED / CHECK DISPATCH","target":cargo.checkpoint_position,"label":"DISPATCH"}
	if cargo.complete:return {"text":"DELIVERY COMPLETE / DISPATCH CALL INCOMING","target":cargo.checkpoint_position,"label":"DELIVERY COMPLETE"}
	var launch:Node=game.package_launch
	if launch and launch.guidance_active():
		var state:String=cargo.ledger.manifest.get(launch.package_id,"")
		if state=="missed":return {"text":"MISSED BOX / WALK OVER IT TO RETRY","target":launch.parcel.global_position,"label":"WALK OVER THIS BOX"}
		if state=="in_flight":return {"text":"PARCEL IN FLIGHT / WATCH THE LANDING","target":launch.target.global_position,"label":launch.target.address}
		if cargo.on_foot:
			if launch.aiming:return {"text":"AIM ARC AT ORANGE ADDRESS / THEN THROW","target":launch.target.global_position,"label":launch.target.address}
			if cargo.actor.global_position.distance_to(game.van.global_position)>=5:return {"text":"RETURN BESIDE TRUCK TO TAKE YOUR PARCEL","target":game.van.global_position,"label":"TRUCK / TAKE PARCEL"}
			if not launch.can_aim():return {"text":"MOVE TRUCK CLOSER TO ADDRESS / ENTER TRUCK","target":game.van.global_position,"label":"ENTER TRUCK"}
			return {"text":"TAKE & AIM"+(" / TAP BUTTON" if touch else " / PRESS F"),"target":game.van.global_position,"label":"YOUR VEHICLE / TAKE PARCEL"}
		var near:bool=game.van.global_position.distance_to(launch.target.global_position)<20
		return {"text":("BRAKE BY GOLD BAY / "+walk) if near else "DRIVE TO "+launch.target.address,"target":launch.target.global_position,"label":launch.target.address}
	if cargo.on_foot:return {"text":cargo.entry_instruction(touch),"target":game.van.global_position,"label":"ENTER TRUCK"}
	if cargo.arcade_run and not cargo.arcade_run.route_finished():
		var first:bool=cargo.arcade_run.route_index==0 and game.van.distance<8
		return {"text":("STEER + GAS / FOLLOW PURPLE MARKER" if touch else "WASD + SPACE GAS / FOLLOW PURPLE") if first else "DRIVE THROUGH PURPLE ROUTE %d/%d" % [cargo.arcade_run.route_index+1,game.highway.route_points.size()],"target":cargo.arcade_run.target(),"label":"PURPLE ROUTE %d" % (cargo.arcade_run.route_index+1)}
	return {"text":"STOP IN GOLD BAY / HOLD BRAKE TO FINISH","target":cargo.checkpoint_position,"label":"GOLD BAY / FULL STOP"}
