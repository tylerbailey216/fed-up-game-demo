extends RefCounted
## Arrival guidance changes instructions, never delivery or route requirements.
const Access=preload("res://scripts/vehicle_access.gd")
static func arrival(cargo:Node) -> Dictionary:
	var game:Node=cargo.game
	if not cargo.arcade_run or cargo.complete or cargo.spilled or not game.package_launch:return {}
	if game.career and game.career.active():return {}
	if game.incident and game.incident.state not in ["delivery","assignment"]:return {}
	var launch:Node=game.package_launch
	var state:String=cargo.ledger.manifest.get(launch.package_id,"")
	var title:="DELIVERY %d/%d / %s" % [launch.package_id+1,launch.targets.size(),launch.target.address]
	var noun:=Access.name_for(game)
	if launch.aiming:return {"title":title,"text":"AIM, THEN THROW THE PARCEL","detail":Access.instruction(game,"THROW","ENTER")}
	if state=="in_flight":return {"title":title,"text":"WATCH YOUR PARCEL LAND","detail":"ORANGE TARGET = CORRECT ADDRESS"}
	if state=="missed":return {"title":title,"text":"WALK OVER THE MISSED PARCEL","detail":"AUTO-COLLECT, THEN RETRY BESIDE YOUR "+noun}
	if state in ["aboard","ready"] and game.van.position.distance_to(launch.target.position)<20:
		if not cargo.on_foot:
			if not Access.can_exit(game):return {"title":title,"text":"STOP BESIDE THE ADDRESS","detail":"HOLD BRAKE / THEN EXIT "+noun}
			return {"title":title,"text":"EXIT YOUR "+noun,"detail":Access.instruction(game,"EXIT "+noun)}
		if cargo.actor.position.distance_to(game.van.position)>=5:return {"title":title,"text":"WALK BESIDE YOUR "+noun,"detail":"YOUR PARCEL IS STILL IN THE VEHICLE"}
		if launch.can_aim():return {"title":title,"text":"TAKE THE PARCEL & AIM","detail":Access.instruction(game,"TAKE & AIM","F")}
	if cargo.on_foot and not game.van.wrecked:
		return {"title":"CONTINUE YOUR ROUTE","text":("ENTER YOUR " if cargo.can_enter_truck() else "RETURN TO YOUR ")+noun,"detail":Access.instruction(game,"ENTER "+noun) if cargo.can_enter_truck() else "WALK BESIDE IT TO GET IN"}
	if cargo.arcade_run.route_finished() and cargo.ledger.ready():return {"title":"ALL ADDRESSES DELIVERED","text":"RETURN TO THE DEPOT BAY","detail":"GOLD BAY / STOP THERE TO FINISH THE RUN"}
	return {}
