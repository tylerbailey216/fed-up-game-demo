extends Node3D
## Misplaced Manifest recall and orb activation. Combat is not enabled.
var game:Node
var state:="delivery"
var line:=0
var clock:=0.0
var completion_age:=0.0
var report_dismissed:=false
var target:=Vector3(0,.05,0)
var parcel:Node3D
var marker:Label3D
var panel:Control
var recalled_job:=""
var dispatch:RefCounted
var answered:=false
var reveal_driver:Sprite3D
var parked_position:=Vector3.ZERO
var parked_vehicle_id:=""
var reveal_page:=0
const DISCIPLINARY_LINES=[
	"Three calls. Three trips to the bay. You found every box and somehow lost our number.",
	"The recoveries count. But the H-17 inquiry is still open, and you ignored three requests to help trace the signal.",
	"Your employment ends here. Leave the van at the bay and return your uniform at the marked dumpster."]
const LINES=[
	["DISPATCH","Eight packages checked in. Our scanner insists on nine."],
	["DRIVER","Did you count me? I was in the van."],
	["DISPATCH","The extra scan is coming from Public Lane. The carton carries our tape and a stamp that says H-17. No supplier."],
	["DRIVER","What did we lose this time?"],
	["DISPATCH","Something that powers itself. Our cargo system just asked me to plug it into the building."],
	["DRIVER","Please tell me you clicked Cancel."],
	["DISPATCH","Twice. Drive into the gold marker at Public Lane and Cross Town. The van will lock in place. Stand back."]]
const FOLLOW_UP=[
	["DISPATCH","Eight boxes. Two labels with the same H-17 barcode. One scanned on Tower Row while the other was in your van."],
	["DRIVER","Do I get mileage for being in two places at once?"],
	["DISPATCH","Check the reader where Public Lane meets Tower Row. Drive into the gold marker. Save the original scan."]]
const SIGNATURE=[
	["DISPATCH","The second copy lists you as the person who authorized every H-17 shipment."],
	["DRIVER","I can't even authorize a new pen."],
	["DISPATCH","The original is on the Depot Street reader at Cross Town. Drive into the gold marker and log the timestamp before they erase it."]]
const AUDIT=[
	["SUPERVISOR","We reviewed your scans. Every parcel accounted for. Every request followed. Excellent work."],
	["DRIVER","Then why is my badge on a shipment from before I worked here?"],
	["SUPERVISOR","You copied a restricted manifest. You're dismissed. The form says you authorized that, too."],
	["DISPATCH","Keep the carbon copy. Return the uniform at the marked dumpster, then ask at the Corner Market. I'll see what I can find on H-17."]]
const SIGNAL_SITES:=[Vector3(0,.05,0),Vector3(0,.05,-51.5),Vector3(-46,.05,0)]
const SIGNAL_ROADS:=["PUBLIC LANE","TOWER ROW","DEPOT STREET"]
var save_failed:=false

func investigation() -> int:
	if not game.cargo.hunt or not game.career:return 0
	return game.career.ledger.h17_logs

func audit_due() -> bool:
	return investigation()==3 and not game.career.active()

func begin_audit() -> void:
	state="disciplinary";line=0;report_dismissed=true
	game.van.delivery_complete=true
	lock_driver(true)

func review_length() -> int:
	return AUDIT.size() if audit_due() else DISCIPLINARY_LINES.size()

func tracking_signal() -> bool:
	return investigation()>0

func conversation() -> Array:
	if investigation()==2:return SIGNATURE
	return FOLLOW_UP if tracking_signal() else LINES

func activation_message() -> String:
	if save_failed:return "Could not save the evidence. Check storage and try again. Your report is still open."
	match investigation():
		1:return "The scanner says this box was in my van and at Turkey Trail at the same time. Someone erased the sender's name. I'd better keep both scans."
		2:return "That's my employee number, but I didn't even work here six months ago. If I send this in, my supervisor will want to talk."
	return "That glow is coming from an alien power source. Who put 'office supplies' on the box? I'll keep the orb and send Dispatch the reading."

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	parcel=preload("res://scripts/alien_parcel.gd").new();add_child(parcel);parcel.position=target;parcel.rotation.y=PI;parcel.hide()
	marker=Label3D.new();marker.font=preload("res://assets/fonts/Bangers-Regular.ttf");marker.text="! RECALL / H-17 SIGNAL\nSTOP HERE";marker.position=target+Vector3.UP*4;marker.font_size=56;marker.pixel_size=.022;marker.modulate=Color("ffd044");marker.outline_size=12;marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(marker);marker.hide()
	panel=preload("res://scripts/incident_panel.gd").new();panel.story=self;game.hud.add_child(panel)
	build_reveal_driver()
	if game.dispatch_prototype:
		dispatch=preload("res://scripts/dispatch_assignment.gd").new();dispatch.story=self
		if not game.dispatch_review:dispatch.path="user://fedup_dispatch.cfg"
		if game.career_prototype and game.dispatch_review:dispatch.path="user://fedup_career_dispatch_preview.cfg"
		dispatch.persistent=game.practice.is_empty() and not game.automated_run and not "--dispatch-qa" in OS.get_cmdline_user_args()
		game.van.player_vehicle_contact.connect(func(other:Node,speed:float,closing:float,caused:bool):dispatch.contact("vehicle",other.get_instance_id(),speed,closing,caused))
		dispatch.call_deferred("initialize")

func blocking_report() -> bool:
	if game.cargo.hunt and state in ["delivery","harvest_report"]:return false
	return state!="report" or report_dismissed

func _process(delta:float) -> void:
	if not game.driving or game.paused or game.options.visible:panel.hide();return
	if game.cargo.hunt and game.cargo.hunt.capture and not game.cargo.hunt.visible:game.cargo.hunt.capture_frame()
	if dispatch:dispatch.update(delta)
	if state in ["call","hatching","revealed","assignment_failed","disciplinary"]:lock_driver(true)
	if state=="delivery" and not game.cargo.complete:completion_age=0
	if state=="delivery" and game.cargo.complete and not game.cargo.hunt:
		completion_age+=delta
		if completion_age>=1.4:begin_call()
	elif state=="recall" and not game.cargo.hunt:
		if not game.cargo.on_foot and not game.van.wrecked and not game.flight.enabled and not game.flight.landing and game.van.position.distance_to(target)<7 and absf(game.van.speed)<1:
			begin_activation()
	elif state in ["hatching","revealed"]:
		clock+=delta
		parcel.animate_reveal(clock)
	panel.visible=state in ["call","hatching","revealed","assignment_failed","disciplinary","harvest_orb"]
	if panel.visible:game.dashboard.queue_redraw()
	if OS.has_feature("web") and "--incident-qa" in OS.get_cmdline_user_args():publish_qa()

func lock_driver(value:bool) -> void:
	game.touch_controls.release_inputs();game.van.active=not value
	if value:
		game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO

func begin_call(persist:=true) -> void:
	if state!="delivery" or not game.cargo.complete:return
	if dispatch and persist and not dispatch.checkpoint("call"):return
	state="call";line=0;answered=false;recalled_job=game.cargo.ledger.job_id;game.cargo.popup_time=0;lock_driver(true)
	if dispatch and dispatch.review_pending:state="disciplinary"

func advance() -> void:
	if state=="harvest_orb":
		state="harvest_report"
		panel.hide()
		return
	if state=="hatching":
		reveal_page+=1
		parcel.set_stage(mini(3,reveal_page))
		if reveal_page>=page_count():state="revealed"
		return
	if state=="disciplinary":
		line+=1
		if line>=review_length():finish_review()
		return
	if state=="assignment_failed" and dispatch:dispatch.start_attempt(false);return
	if state=="call":
		if dispatch and not answered:
			if dispatch.checkpoint("call",true):answered=true
			return
		if line+1>=conversation().size():begin_recall()
		elif not dispatch or dispatch.checkpoint("call",true,line+1):line+=1
	elif state=="revealed":
		if game.cargo.hunt and game.career:
			save_failed=not game.career.ledger.log_signal()
			if save_failed:return
			if dispatch:
				dispatch.pending={}
				dispatch.journaled=false
		elif game.career and game.career.ledger.egg=="dumpster":
			var before:Dictionary=game.career.ledger.snapshot()
			game.career.ledger.egg="inventory"
			game.career.ledger.sync_orbs()
			save_failed=not game.career.ledger.commit_seasonal(before)
			if save_failed:return
		state="report";report_dismissed=false;parcel.hide();reveal_driver.hide();marker.hide();game.cargo.checkpoint.show();lock_driver(game.recovery_mode);game.van.delivery_complete=true

func skip() -> void:
	if state=="call":begin_recall()
	elif state=="disciplinary" and not audit_due():line=review_length()-1

func finish_review() -> void:
	if game.career:
		var reason:="h17_audit" if audit_due() else "ignored_calls"
		if not game.career.terminate(reason):
			save_failed=true;line=review_length()-1;return
		save_failed=false
		if game.cargo.hunt and dispatch:
			dispatch.pending={};dispatch.review_pending=false;dispatch.save_progress()
		return
	state="report";report_dismissed=false;lock_driver(false);game.van.delivery_complete=true

func ignore_call() -> void:
	if dispatch:dispatch.ignore_call()

func begin_recall(persist:=true) -> void:
	if state!="call":return
	if dispatch and persist and not dispatch.checkpoint("recall",true):return
	if game.cargo.hunt:
		game.cargo.hunt.suspend()
		target=SIGNAL_SITES[investigation()]
		parcel.position=target;marker.position=target+Vector3.UP*4
		marker.text="DISPATCH / H-17 SIGNAL\nAUTO-STOP"
	state="recall";report_dismissed=true;parcel.show();parcel.set_stage(0);marker.show()
	game.cargo.checkpoint.hide()
	game.van.delivery_complete=false;game.van.parking_brake=false;game.van.engine_on=true;lock_driver(false)
	game.van.notify_driver(SIGNAL_ROADS[investigation()]+" / DRIVE INTO GOLD MARKER TO AUTO-STOP")

func try_secure_recall() -> bool:
	var van:Node=game.van
	if game.paused or game.options.visible or game.cargo.on_foot or van.wrecked or van.overturned:return false
	if game.flight.enabled or game.flight.landing or van.stunts.active or not van.is_on_floor():return false
	if van.position.distance_to(target)>=7.0:return false
	game.cargo.hunt.secure_here()
	begin_activation()
	return true

func build_reveal_driver() -> void:
	# Existing registered artwork, fixed scale and floor pivot; no generated replacement.
	var clip:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/worker_walk.json")).directions.front
	var pose:Dictionary=clip.frames[0];var r:Array=pose.region;var p:Array=pose.pivot
	var atlas:=AtlasTexture.new();atlas.atlas=load(clip.texture);atlas.region=Rect2(r[0],r[1],r[2],r[3]);atlas.filter_clip=true
	reveal_driver=Sprite3D.new();reveal_driver.texture=atlas;reveal_driver.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	reveal_driver.pixel_size=2.0/float(clip.height);reveal_driver.offset=Vector2(r[2]/2.0-(p[0]-r[0]),r[3]/2.0+(p[1]-r[1]-r[3]))
	reveal_driver.shaded=false;reveal_driver.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;add_child(reveal_driver);reveal_driver.hide()

# Retain the historical state token for the camera and regression fixtures.
func begin_hatching() -> void:
	begin_activation()

func begin_activation() -> void:
	state="hatching";reveal_page=0;clock=0;parcel.set_stage(0);marker.hide();lock_driver(true)
	parked_position=game.van.global_position;parked_vehicle_id=game.fleet.selected
	var side:Vector3=game.van.global_basis.x*(game.van.vehicle_bounds.x*.5+1.0)
	reveal_driver.global_position=parked_position+side+Vector3.UP*.05;reveal_driver.show()

func page_count() -> int:
	return 4 if investigation()==0 else 3

func reveal_caption() -> String:
	# The orb never speaks. These are observations and scanner readings.
	var pages:Array
	match investigation():
		1:pages=["The scanner shows two shipping records for one barcode.", "One box went to FedUp. The other went to Turkey Trail as an employee bonus.", "The orb vibrates. Both labels light up at the same spot. Each one bears the H-17 stamp."]
		2:pages=["Your employee number appears on the scanner. The signature line fills in by itself.", "The orb pulses three times. A date appears beneath the ink.", "The form was signed six months before FedUp hired you. The printer spits out a copy."]
		_:pages=["Violet light leaks through the seams of a FedUp box. The only marking is H-17.", "The flaps spring open. A black orb floats above the packing slips.", "The orb trembles. Violet hexagons flash across its surface, one after another.", "The orb rises. A matching pulse appears on the scanner, far beyond Earth."]
	return pages[reveal_page]

func reset() -> void:
	if dispatch:dispatch.restore_world()
	save_failed=false
	state="delivery";line=0;answered=false;clock=0;completion_age=0;report_dismissed=false;recalled_job=""
	parcel.hide();parcel.set_stage(0);reveal_driver.hide();marker.hide();panel.hide();lock_driver(false)
	game.cargo.checkpoint.show()
	marker.text="! RECALL / H-17 SIGNAL\nSTOP HERE"

func objective() -> String:
	if state=="containment":return "CLICK / TAP TOSS GEM / HIT GOLD GEM 3 TIMES"
	if state=="assignment" and game.cargo.hunt:return game.cargo.hunt.guidance().text
	if state=="assignment" and dispatch:return "PLAN %d / PEOPLE %d/5 / CARS %d/5 / ENERGY %d%% (%d%% MIN) / " % [dispatch.ignores,dispatch.pedestrians,dispatch.vehicles,roundi(100-maxf(dispatch.peak_damage,game.cargo.peak_damage)),dispatch.minimum_energy()]+game.cargo.arcade_run.guidance()
	if state=="disciplinary":return "H-17 / EMPLOYMENT REVIEW" if audit_due() else "MANDATORY DISPATCH REVIEW / NO FURTHER IGNORES"
	if state=="assignment_failed":return "PERFORMANCE REVIEW / RETRY THIS ASSIGNMENT"
	if state=="recall":return "RECALL / %s / %d m / ENTER GOLD MARKER" % [SIGNAL_ROADS[mini(investigation(),2)],roundi(game.cargo.player_position().distance_to(target))]
	if state=="call":return "URGENT DISPATCH CALL / UNREGISTERED POWER ORB"
	if state=="hatching":return "POWER ORB / ENERGY SURGE"
	if state=="revealed":return "SIGNAL FOUND / LOG WITH DISPATCH"
	return ""

func recalling() -> bool:
	return state=="recall"

func publish_qa() -> void:
	var command:String=str(JavaScriptBridge.eval("window.fedupIncidentCommand || ''"));JavaScriptBridge.eval("window.fedupIncidentCommand=''")
	if command=="fail_review" and dispatch and "--dispatch-qa" in OS.get_cmdline_user_args():
		for i in 6:dispatch.contact("pedestrian",9000+i,6,4,true)
	if command=="finish_delivery":
		game.van.position=game.cargo.checkpoint_position+Vector3.UP*.1;game.van.speed=0;game.van.planar_velocity=Vector3.ZERO;game.van.velocity=Vector3.ZERO
		game.cargo.arcade_run.route_index=game.highway.route_points.size();game.cargo.update_checkpoint(1.3)
	if command=="arrive":game.van.position=target+Vector3(0,.1,5);game.van.speed=0
	if command=="quiet":
		game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
		for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
		for citizen in game.city_life.citizens:citizen.collision_layer=0;citizen.collision_mask=0;citizen.set_physics_process(false)
	JavaScriptBridge.eval("window.fedupReveal="+JSON.stringify({"truck_visible":game.van.body.visible,"driver_visible":reveal_driver.visible,"vehicle":game.fleet.selected,"parked_vehicle":parked_vehicle_id,"open_carton":parcel.open_carton.visible,"fragments":parcel.fragments.visible}))
	var next:Vector2=panel.next.get_global_rect().get_center();var skip_at:Vector2=panel.skip_button.get_global_rect().get_center()
	JavaScriptBridge.eval("window.fedupIncident="+JSON.stringify({"state":state,"line":line,"stage":parcel.stage,"active":game.van.active,"position":[game.van.position.x,game.van.position.z],"deliveries":game.fleet.deliveries,"quota":game.cargo.quota,"next":[next.x,next.y],"skip":[skip_at.x,skip_at.y],"ignore":[panel.ignore_button.get_global_rect().get_center().x,panel.ignore_button.get_global_rect().get_center().y],"ignores":dispatch.ignores if dispatch else 0,"attempt":dispatch.attempt if dispatch else 0,"people":game.city_life.citizens.size(),"cars":game.traffic.cars.size(),"viewport":[panel.size.x,panel.size.y],"panel":[panel.card.position.x,panel.card.position.y,panel.card.size.x,panel.card.size.y]}))
