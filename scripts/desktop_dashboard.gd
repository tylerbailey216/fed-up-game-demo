extends RefCounted
## Desktop Mayhem adaptation of the illustrated mobile instruments.
const Ink=preload("res://scripts/dashboard_ink.gd")
const GOLD=Color("ffd044")
const CYAN=Color("8de0e9")
const CREAM=Color("f3ebd8")
const INK=Color("10121e")
const INSTRUMENTS=Rect2(836,548,420,138)
const CONTROLS=Rect2(266,580,550,106)

static func housing(c:Control,r:Rect2) -> void:
	Ink.plate(c,r,false,true)
	if c.illustration:
		var source:=Rect2(0,650,c.illustration.get_width(),150)
		var width:=r.size.x-12
		c.draw_texture_rect_region(c.illustration,Rect2(r.position+Vector2(6,5),Vector2(width,width*source.size.y/source.size.x)),source)
	Ink.hatch(c,Rect2(r.position+Vector2(8,r.size.y-13),Vector2(r.size.x-16,8)))

static func draw(c:Control) -> void:
	var factor:=minf(c.size.x/1280.0,c.size.y/720.0)
	c.draw_set_transform((c.size-Vector2(1280,720)*factor)/2,0,Vector2.ONE*factor)
	c.draw_brand()
	Ink.plate(c,Rect2(1012,78,242,48),false,true)
	c.caption(Vector2(1025,95),"DRIVER ENERGY" if c.cargo.on_foot else "TRUCK ENERGY",12,GOLD,true)
	c.draw_energy(Rect2(1025,102,216,14))
	preload("res://scripts/objective_ribbon.gd").paint(c,Rect2(365,64,610,86),24,13)
	if c.show_gps:c.draw_route()
	c.caption(Vector2(36,112),"%05.2f mi" % [c.distance/1609.344],13,CREAM)
	housing(c,INSTRUMENTS)
	if c.cargo.on_foot:worker(c)
	elif not c.action_prompt_visible:instruments(c)
	else:c.caption(Vector2(850,572),"TRUCK / UPRIGHT RECOVERY",17,GOLD,true)
	controls(c)
	if c.cargo.game.incident and c.cargo.game.incident.state=="assignment":
		var rules:RefCounted=c.cargo.game.incident.dispatch
		c.caption(Vector2(278,529),"RECOVER EIGHT AND DOCK / DAMAGE AFFECTS YOUR MEDAL" if c.cargo.hunt else "PLAN %d / ENERGY %d%% MIN / PEOPLE %d/5 / CARS %d/5" % [rules.ignores,rules.minimum_energy(),rules.pedestrians,rules.vehicles],15,GOLD,true)

static func instruments(c:Control) -> void:
	c.caption(Vector2(850,568),"TRUCK / LIVE INSTRUMENTS",14,GOLD,true)
	c.compact_art.gauge(c,Vector2(901,628),45,c.speed,40,"MPH",true)
	c.compact_art.gauge(c,Vector2(1000,627),35,c.vehicle.rpm/1000.0,5,"RPM x1000",false,25)
	c.compact_art.gauge(c,Vector2(1081,614),22,c.vehicle.fuel_gallons/c.vehicle.TANK_GALLONS,1,"E     F")
	Ink.icon(c,"fuel",Vector2(1056,660),.34,GOLD)
	c.caption(Vector2(1070,665),"%.1f GAL" % c.vehicle.fuel_gallons,13,CYAN,true)
	c.caption(Vector2(1133,594),"AUTOMATIC",13,CREAM,true)
	c.caption(Vector2(1160,626),c.gear,27,GOLD,true)
	c.caption(Vector2(1133,648),"%d F" % roundi(c.vehicle.temperature_f),14,CYAN,true)
	c.caption(Vector2(1133,668),"%d MI EST." % roundi(c.vehicle.fuel_gallons*18),12,CREAM)
	var flash:bool=fmod(c.vehicle.blink_time,1.0)<.5
	Ink.icon(c,"lights",Vector2(1123,565),.4,CYAN if c.vehicle.headlights else Color("55515a"))
	for side in [-1,1]:
		var active:bool=flash and (c.vehicle.hazards or c.vehicle.indicator==side)
		Ink.icon(c,"left" if side<0 else "right",Vector2(1160 if side<0 else 1230,565),.6,Color("78ec92") if active else Color("3f5353"))
	var warning:="ENGINE OFF" if not c.vehicle.engine_on else ("LOW FUEL" if c.vehicle.fuel_gallons<3 else ("ENGINE HOT" if c.vehicle.temperature_f>220 else ""))
	if not warning.is_empty():c.caption(Vector2(1130,540),warning,15,Color("ffad53"),true)

static func worker(c:Control) -> void:
	if c.cargo.game.package_launch and c.cargo.game.package_launch.panel.visible:
		c.caption(Vector2(850,568),"DELIVERY / AIMING" if c.cargo.game.package_launch.aiming else "DELIVERY / READY TO TOSS",16,GOLD,true)
		return
	var career:bool=c.cargo.game.career and c.cargo.game.career.active() and not (c.cargo.hunt and c.cargo.hunt.visible)
	var exploring:bool=career and c.cargo.game.seasonal and c.cargo.game.seasonal.exploring()
	Ink.icon(c,"exit",Vector2(864,581),.65,CYAN)
	c.caption(Vector2(887,588),"ON FOOT / EXPLORE" if career else "ON FOOT / PACKAGE RECOVERY",19,GOLD,true)
	if career:
		c.caption(Vector2(854,618),"H-17 SURVEY" if exploring else "ORB SECURED" if c.cargo.game.career.ledger.egg=="inventory" else "NEW BEGINNING",24,CREAM,true)
	else:c.caption(Vector2(854,620),c.package_counter_text() if c.cargo.spilled or c.cargo.hunt else "LOAD SECURED",29,c.package_counter_color(),true)
	if c.cargo.can_enter_truck():
		Ink.plate(c,Rect2(850,634,390,35),true,true)
		c.caption(Vector2(865,659),"X  ENTER TURKEY" if c.cargo.game.seasonal and c.cargo.game.seasonal.borrowed() else "X  ENTER TRUCK",19,GOLD,true)
	else:
		c.caption(Vector2(854,648),"STEP INTO THE LIGHT" if exploring else "FOLLOW THE MARKER" if career else (("RETURN BESIDE VEHICLE / REPAIR" if c.cargo.load_restored else "WALK OVER LOOSE BOXES") if c.vehicle.wrecked else "RETURN TO YOUR VEHICLE"),16,CYAN,true)

static func controls(c:Control) -> void:
	var pad:bool=not Input.get_connected_joypads().is_empty()
	var rect:=Rect2(266,548,550,138) if pad else CONTROLS
	var at:=rect.position+Vector2(14,21)
	Ink.plate(c,rect,false,true)
	c.caption(at,"CONTROLS / GAMEPAD" if pad else "CONTROLS / KEYBOARD",14,GOLD,true)
	var walking:bool=c.cargo.on_foot
	var pedals:bool=c.cargo.game.highway.get("manual_arcade")==true
	var movement:="WASD / ARROWS  WALK      SHIFT  RUN" if walking else ("WASD / ARROWS  DIRECTION    SPACE  GAS    SHIFT  BRAKE" if pedals else "WASD / ARROWS  POINT TO DRIVE / RELEASE TO STOP")
	if pad:movement="D-PAD / STICK: WALK" if walking else ("D-PAD: LEFT/RIGHT STEER / UP GAS / DOWN BRAKE + REVERSE" if c.cargo.game.zen else "D-PAD: LEFT/RIGHT STEER / UP GAS / DOWN BRAKE")
	c.caption(at+Vector2(0,27),movement,18,CREAM,true)
	var action:Dictionary=preload("res://scripts/context_action.gd").current(c.cargo.game)
	var hint:="APPROACH A MARKED OBJECT" if walking else "X  DISMOUNT" if c.cargo.game.seasonal and c.cargo.game.seasonal.borrowed() else "X  EXIT VEHICLE"
	if not action.is_empty():hint=str(action.key)+"  "+str(action.text)
	if pad:hint="WEST: "+str(action.get("text","INTERACT" if walking else "EXIT VEHICLE"))
	if action.get("button","")=="upright":hint="TAP OR CLICK TO RIGHT TRUCK"
	c.caption(at+Vector2(0,52),hint,17,GOLD,true)
	c.caption(at+Vector2(0,77),(("A / RT: GAS   B / LT: BRAKE   L1/R1: CAMERA   SELECT: DASHBOARD" if c.cargo.game.zen else "A / RT: GAS   B / LT: BRAKE   L1/R1: CAMERA   SELECT: INVENTORY") if pad else "DRAG: CAMERA   G: RESET   C: VIEW   M: GPS"),15,CYAN,true)
	if pad:
		c.caption(at+Vector2(0,103),("STICK: STEER / RIGHT STICK: CAMERA / START: PAUSE" if c.cargo.game.zen else "STICK: DIRECTION / RIGHT STICK: CAMERA / R3: VIEW / START: PAUSE") if not walking else "PAD: STICK WALK / STICK CLICK RUN / WEST INTERACT",13,GOLD,true)
