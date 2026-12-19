extends Node3D
## Delivery Mayhem's post-delivery alien incident. Combat is not enabled.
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
	"Three ignored calls. Three assignments. Dispatch has escalated your file to a mandatory employment review.",
	"Completing the deliveries does not resolve the unauthorized cargo report. Your supervisor will decide what happens next.",
	"Your employment has ended. Leave the van here and return your uniform. Your story continues on foot."]
const LINES=[
	["DISPATCH","Outstanding work! Every package accounted for. Just one minor issue."],
	["DRIVER","What kind of issue?"],
	["DISPATCH","One parcel is missing from the paperwork. It contains an unregistered power orb. Its energy signature is very unstable."],
	["DRIVER","You sent me out with WHAT?!"],
	["DISPATCH","The carton is stamped H-17, with no supplier name. We're reviewing who authorized it. Go back to Public Lane and bring that parcel in."],
	["DRIVER","And if someone has already activated it?"],
	["DISPATCH","Keep your distance. Someone else may be looking for it. RECALL ORDER: Public Lane / Cross Town."]]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	parcel=preload("res://scripts/alien_parcel.gd").new();add_child(parcel);parcel.position=target;parcel.rotation.y=PI;parcel.hide()
	marker=Label3D.new();marker.font=preload("res://assets/fonts/Bangers-Regular.ttf");marker.text="! RECALL / ALIEN PARCEL\nSTOP HERE";marker.position=target+Vector3.UP*4;marker.font_size=56;marker.pixel_size=.022;marker.modulate=Color("ffd044");marker.outline_size=12;marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(marker);marker.hide()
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
	if dispatch:dispatch.update(delta)
	if state in ["call","hatching","revealed","assignment_failed","disciplinary"]:lock_driver(true)
	if state=="delivery" and not game.cargo.complete:completion_age=0
	if state=="delivery" and game.cargo.complete and not game.cargo.hunt:
		completion_age+=delta
		if completion_age>=1.4:begin_call()
	elif state=="recall":
		if not game.cargo.on_foot and not game.van.wrecked and not game.flight.enabled and not game.flight.landing and game.van.position.distance_to(target)<7 and absf(game.van.speed)<1:
			begin_hatching()
	elif state=="hatching":
		clock+=delta
		parcel.set_stage(0 if clock<1.3 else (1 if clock<3.0 else (2 if clock<4.8 else 3)))
		parcel.animate_reveal(clock)
		parcel.hatchling.look_up=.45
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
		if line>=LINES.size():begin_recall()
	elif state=="revealed":
		if game.career and game.career.ledger.egg=="dumpster":
			game.career.ledger.egg="inventory";game.career.ledger.save_progress()
		state="report";report_dismissed=false;parcel.hide();reveal_driver.hide();marker.hide();game.cargo.checkpoint.show();lock_driver(false);game.van.delivery_complete=true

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
	if game.cargo.hunt:game.cargo.hunt.suspend()
	state="recall";report_dismissed=true;parcel.show();parcel.set_stage(0);marker.show()
	game.cargo.checkpoint.hide()
	game.van.delivery_complete=false;game.van.parking_brake=false;game.van.engine_on=true;lock_driver(false)
	game.van.notify_driver("RECALL / PUBLIC LANE AT CROSS TOWN / FOLLOW GOLD MARKER")

func build_reveal_driver() -> void:
	# Existing registered artwork, fixed scale and floor pivot; no generated replacement.
	var clip:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/worker_walk.json")).directions.front
	var pose:Dictionary=clip.frames[0];var r:Array=pose.region;var p:Array=pose.pivot
	var atlas:=AtlasTexture.new();atlas.atlas=load(clip.texture);atlas.region=Rect2(r[0],r[1],r[2],r[3]);atlas.filter_clip=true
	reveal_driver=Sprite3D.new();reveal_driver.texture=atlas;reveal_driver.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	reveal_driver.pixel_size=2.0/float(clip.height);reveal_driver.offset=Vector2(r[2]/2.0-(p[0]-r[0]),r[3]/2.0+(p[1]-r[1]-r[3]))
	reveal_driver.shaded=false;reveal_driver.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;add_child(reveal_driver);reveal_driver.hide()

func begin_hatching() -> void:
	state="hatching";clock=0;marker.hide();lock_driver(true)
	parked_position=game.van.global_position;parked_vehicle_id=game.fleet.selected
	var side:Vector3=game.van.global_basis.x*(game.van.vehicle_bounds.x*.5+1.0)
	reveal_driver.global_position=parked_position+side+Vector3.UP*.05;reveal_driver.show()

func reveal_caption() -> String:
	if clock<1.3:return "You found the missing carton. Your vehicle is parked beside it. A violet glow leaks through the cardboard..."
	if clock<3.0:return "The carton gives way: a black hexagonal shell, pulsing violet. Step back!"
	if clock<4.8:return "The glowing hexagons brighten. Energy ripples across the intact shell..."
	return "The intact orb levitates. A distant extraterrestrial signal answers its pulse."

func reset() -> void:
	if dispatch:dispatch.restore_world()
	state="delivery";line=0;answered=false;clock=0;completion_age=0;report_dismissed=false;recalled_job=""
	parcel.hide();parcel.set_stage(0);reveal_driver.hide();marker.hide();panel.hide();lock_driver(false)
	game.cargo.checkpoint.show()
	marker.text="! RECALL / ALIEN PARCEL\nSTOP HERE"

func objective() -> String:
	if state=="containment":return "CLICK / TAP TOSS GEM / HIT GOLD GEM 3 TIMES"
	if state=="assignment" and dispatch:return "PLAN %d / PEOPLE %d/5 / CARS %d/5 / ENERGY %d%% (%d%% MIN) / " % [dispatch.ignores,dispatch.pedestrians,dispatch.vehicles,roundi(100-maxf(dispatch.peak_damage,game.cargo.peak_damage)),dispatch.minimum_energy()]+game.cargo.arcade_run.guidance()
	if state=="disciplinary":return "MANDATORY DISPATCH REVIEW / NO FURTHER IGNORES"
	if state=="assignment_failed":return "PERFORMANCE REVIEW / RETRY THIS ASSIGNMENT"
	if state=="recall":return "RECALL / PUBLIC LANE / %d m / STOP AT GOLD MARKER" % roundi(game.cargo.player_position().distance_to(target))
	if state=="call":return "URGENT DISPATCH CALL / UNREGISTERED POWER ORB"
	if state=="hatching":return "POWER ORB / ENERGY SURGE"
	if state=="revealed":return "ORB LOCATION MARKED / REPORT TO DISPATCH"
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
