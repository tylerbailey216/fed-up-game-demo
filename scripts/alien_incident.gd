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
const REVEAL_SECONDS:=7.2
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
	["DISPATCH","All eight accounted for. Your power orb just called the scanner."],
	["DRIVER","Did it get through faster than I do?"],
	["DISPATCH","It sent coordinates. Drive into the gold marker at Public Lane and Cross Town. The van will stop automatically."]]

func tracking_signal() -> bool:
	return game.cargo.hunt!=null and game.career!=null and game.career.ledger.egg=="inventory"

func conversation() -> Array:
	return FOLLOW_UP if tracking_signal() else LINES

func activation_message() -> String:
	if tracking_signal():return "Your orb answered the signal. Same pulse, same H-17 stamp. Someone is using our cargo network to call it home."
	return "An extraterrestrial power source. FedUp shipped it as office supplies. Store the intact orb and log the signal with Dispatch."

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
		dispatch.persistent=not game.automated_run and not "--dispatch-qa" in OS.get_cmdline_user_args()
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
	elif state=="hatching":
		clock+=delta
		parcel.set_stage(0 if clock<1.3 else (1 if clock<3.0 else (2 if clock<4.8 else 3)))
		parcel.animate_reveal(clock)
		if clock>=REVEAL_SECONDS:state="revealed";marker.text="POWER ORB / LOCATION MARKED"
	panel.visible=state in ["call","hatching","revealed","assignment_failed","disciplinary"]
	if panel.visible:game.dashboard.queue_redraw()
	if OS.has_feature("web") and "--incident-qa" in OS.get_cmdline_user_args():publish_qa()

func lock_driver(value:bool) -> void:
	game.touch_controls.release_inputs();game.van.active=not value
	if value:
		game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO

func begin_call() -> void:
	if state!="delivery" or not game.cargo.complete:return
	state="call";line=0;answered=false;recalled_job=game.cargo.ledger.job_id;game.cargo.popup_time=0;lock_driver(true)
	if dispatch and dispatch.review_pending:state="disciplinary"

func advance() -> void:
	if state=="disciplinary":
		line+=1
		if line>=DISCIPLINARY_LINES.size():finish_review()
		return
	if state=="assignment_failed" and dispatch:dispatch.start_attempt(false);return
	if state=="call":
		if dispatch and not answered:answered=true;return
		line+=1
		if line>=conversation().size():begin_recall()
	elif state=="revealed":
		if game.career and game.career.ledger.egg=="dumpster":
			game.career.ledger.egg="inventory";game.career.ledger.sync_orbs();game.career.ledger.save_progress()
		state="report";report_dismissed=false;parcel.hide();reveal_driver.hide();marker.hide();game.cargo.checkpoint.show();lock_driver(game.recovery_mode);game.van.delivery_complete=true

func skip() -> void:
	if state=="call":begin_recall()
	elif state=="disciplinary":line=DISCIPLINARY_LINES.size()-1

func finish_review() -> void:
	if game.career:
		game.career.terminate()
		if game.cargo.hunt and dispatch:
			dispatch.review_pending=false;dispatch.save_progress()
		return
	state="report";report_dismissed=false;lock_driver(false);game.van.delivery_complete=true

func ignore_call() -> void:
	if dispatch:dispatch.ignore_call()

func begin_recall() -> void:
	if state!="call":return
	if game.cargo.hunt:
		game.cargo.hunt.suspend()
		marker.text="DISPATCH / H-17 SIGNAL\nAUTO-STOP"
	state="recall";report_dismissed=true;parcel.show();parcel.set_stage(0);marker.show()
	game.cargo.checkpoint.hide()
	game.van.delivery_complete=false;game.van.parking_brake=false;game.van.engine_on=true;lock_driver(false)
	game.van.notify_driver("PUBLIC LANE / DRIVE INTO GOLD MARKER TO AUTO-STOP")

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
	state="hatching";clock=0;marker.hide();lock_driver(true)
	parked_position=game.van.global_position;parked_vehicle_id=game.fleet.selected
	var side:Vector3=game.van.global_basis.x*(game.van.vehicle_bounds.x*.5+1.0)
	reveal_driver.global_position=parked_position+side+Vector3.UP*.05;reveal_driver.show()

func reveal_caption() -> String:
	if clock<1.3:return "Your orb hums near the H-17 carton. The scanner lights up in reply." if tracking_signal() else "FedUp tape. No address. A violet glow slips through the seams of the H-17 carton."
	if clock<3.0:return "A pulse lifts your orb over the carton." if tracking_signal() else "The flaps spring open. A black power orb floats above the packing slips."
	if clock<4.8:return "Violet hexagons flare across the intact surface. Every radio on the block plays the same three notes."
	return "The orb rises. Somewhere beyond Earth, a signal answers."

func reset() -> void:
	if dispatch:dispatch.restore_world()
	state="delivery";line=0;answered=false;clock=0;completion_age=0;report_dismissed=false;recalled_job=""
	parcel.hide();parcel.set_stage(0);reveal_driver.hide();marker.hide();panel.hide();lock_driver(false)
	game.cargo.checkpoint.show()
	marker.text="! RECALL / H-17 SIGNAL\nSTOP HERE"

func objective() -> String:
	if state=="containment":return "CLICK / TAP TOSS GEM / HIT GOLD GEM 3 TIMES"
	if state=="assignment" and game.cargo.hunt:return game.cargo.hunt.guidance().text
	if state=="assignment" and dispatch:return "PLAN %d / PEOPLE %d/5 / CARS %d/5 / ENERGY %d%% (%d%% MIN) / " % [dispatch.ignores,dispatch.pedestrians,dispatch.vehicles,roundi(100-maxf(dispatch.peak_damage,game.cargo.peak_damage)),dispatch.minimum_energy()]+game.cargo.arcade_run.guidance()
	if state=="disciplinary":return "MANDATORY DISPATCH REVIEW / NO FURTHER IGNORES"
	if state=="assignment_failed":return "PERFORMANCE REVIEW / RETRY THIS ASSIGNMENT"
	if state=="recall":return "RECALL / PUBLIC LANE / %d m / ENTER GOLD MARKER" % roundi(game.cargo.player_position().distance_to(target))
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
