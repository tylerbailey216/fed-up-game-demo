extends RefCounted
## Shared words for one existing mount/dismount action on every input device.
static func name_for(game:Node) -> String:
	return {"truck":"VAN","semi":"SEMI","tank":"TANK","sleigh":"SLEIGH","turkey":"TURKEY"}.get(game.vehicle_id,"VEHICLE")

static func label(game:Node) -> String:
	if game.cargo.can_repair_truck():return "REPAIR "+name_for(game)
	return ("ENTER " if game.cargo.on_foot else "EXIT ")+name_for(game)

static func can_exit(game:Node) -> bool:
	return not game.cargo.on_foot and absf(game.van.speed)<=1 and not game.van.stunts.active and not game.flight.enabled and not game.flight.landing and (not game.van.overturned or game.van.roll_settled)

static func instruction(game:Node,verb:String,key:String="X") -> String:
	if key=="U":return "TAP OR CLICK TO RIGHT TRUCK"
	if game.touch_controls.enabled:return "TAP "+verb+(" AT TOP" if key=="X" else " BELOW")
	if not Input.get_connected_joypads().is_empty():return ("LEFT FACE BUTTON" if key=="X" else "TOP FACE BUTTON" if key=="F" else "BOTTOM FACE BUTTON")+": "+verb
	return "PRESS "+key+" TO "+verb
