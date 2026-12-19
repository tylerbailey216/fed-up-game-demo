extends RefCounted
## Describes an available manual action. Walking over loose parcels stays automatic.
static func current(game:Node) -> Dictionary:
	if not game.driving or game.paused or game.options.visible or game.garage.visible:return {}
	if game.cargo.can_repair_truck() and (not game.career or not game.career.panel.visible) and (not game.seasonal or not game.seasonal.panel.visible):return {"button":"exit","key":"X","text":preload("res://scripts/vehicle_access.gd").label(game),"target":game.van.global_position}
	if game.seasonal:
		if game.seasonal.panel.visible or game.career.panel.visible:return {}
		if game.seasonal.nearby():return {"button":"exit","key":"X","text":"FARM SUPPLY" if game.seasonal.returned() else "FARM CONTRACT" if not game.seasonal.borrowed() else ("RETURN TURKEY" if game.seasonal.completed() else "HAND OVER PARCEL"),"target":game.seasonal.FARM if not game.seasonal.borrowed() or game.seasonal.completed() else game.seasonal.STALL}
		if game.seasonal.borrowed():
			if game.cargo.can_enter_truck() or (preload("res://scripts/vehicle_access.gd").can_exit(game) and game.seasonal.route>=game.seasonal.points().size()):return {"button":"exit","key":"X","text":preload("res://scripts/vehicle_access.gd").label(game),"target":game.van.position}
			return {}
	if game.career and game.career.active():
		if game.career.panel.visible:return {}
		var kind:String=game.career.nearby_interaction()
		if kind.is_empty():return {}
		if kind=="source":return {"button":"exit","key":"X","text":"INSPECT SIGNAL","target":game.career.source_target}
		var label:String="RETURN UNIFORM" if kind=="uniform" else ("INSPECT ORB" if kind=="egg" else ("HAND OVER PARCEL" if kind=="handover" else ("ASK FOR WORK" if kind=="job" else "INSPECT")))
		return {"button":"exit","key":"X","text":label,"target":game.career.shop_target if kind in ["job","handover","job_details"] else game.career.target}
	if game.package_launch and game.package_launch.aiming:return {}
	if game.incident and game.incident.state in ["call","hatching","revealed","containment","disciplinary","assignment_failed"]:return {}
	if game.van.wrecked and not game.cargo.on_foot and not game.van.stunts.active and (not game.van.overturned or game.van.roll_settled):return {"button":"exit","key":"X","text":"EXIT VEHICLE","target":game.van.global_position}
	if game.package_launch and game.package_launch.can_aim():return {"button":"aim","key":"F","text":"TAKE & AIM","target":game.package_launch.target.global_position}
	if game.cargo and (game.cargo.can_enter_truck() or (preload("res://scripts/vehicle_access.gd").can_exit(game) and preload("res://scripts/delivery_instructions.gd").arrival(game.cargo).get("text","").begins_with("EXIT YOUR"))):return {"button":"exit","key":"X","text":preload("res://scripts/vehicle_access.gd").label(game),"target":game.van.global_position}
	if game.van.overturned and game.van.roll_settled and not game.van.wrecked and (not game.cargo or not game.cargo.on_foot):return {"button":"upright","key":"U","text":"RIGHT TRUCK","target":game.van.global_position}
	return {}
