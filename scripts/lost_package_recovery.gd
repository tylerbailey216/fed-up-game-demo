extends Node3D
## The actor, damage model, roadside boxes and receipt sink remain shared.
const COUNT:=8
# Surveyed curb and loading apron coordinates. Each row is a difficulty band.
const POOLS:=[
	[Vector2(-28,44),Vector2(24,59),Vector2(38,25),Vector2(-38,22),
	Vector2(-54,-22),Vector2(-20,-44),Vector2(23,-59),Vector2(38,-20),
	Vector2(8,22),Vector2(-8,-26),Vector2(24,8),Vector2(-22,-8)],
	[Vector2(35,68),Vector2(67,94),Vector2(98,91),Vector2(155,42),
	Vector2(118,-6),Vector2(93,0),Vector2(63,0),Vector2(131,34)],
	[Vector2(68,69),Vector2(92,-22),Vector2(158,27),Vector2(116,84)]]
const MIX:=[5,2,1]
enum Phase { SEARCH, DOCKING, DOCKED }
var phase:=Phase.SEARCH
var cargo:Node
var game:Node
var sites:Array[Vector3]=[]
var parcels:Dictionary={}
var idle:=0.0
var hold:=0.0
var previous:Vector3
var flash:=0.0
var receipt:Dictionary={}
var pose:Transform3D
var inside:=false
var capture:=false

func _ready() -> void:
	game=cargo.game
	capture=OS.has_feature("web") and bool(JavaScriptBridge.eval("location.hostname==='127.0.0.1' && new URLSearchParams(location.search).has('capture')"))
	reset()

# Only mix sites from the approved pools. Each assignment still totals eight.
const JOBS:=[
	{"title":"MISPLACED MANIFEST","mix":MIX},
	{"title":"CONSTRUCTION CLEANUP","mix":[1,4,3]},
	{"title":"RUSH HOUR RECOVERY","mix":[6,1,1]},
	{"title":"LAST CALL / CITY SWEEP","mix":[2,3,3]},
	{"title":"H-17 / DOUBLE SCAN","mix":[4,3,1]},
	{"title":"H-17 / PAPER TRAIL","mix":[3,3,2]}]
var mission:=0

func title() -> String:
	if game.winter:return "WINTER WONDERLAND"
	return "TURKEY TRAIL" if harvest else JOBS[mission].title

func medal() -> String:
	# A roadside repair restores driving energy, never the shift's record.
	if cargo.spilled or cargo.arcade_run.energy_used>45:return "BRONZE"
	if cargo.arcade_run.energy_used<=10 and cargo.collision_count<=2:return "GOLD"
	return "SILVER"

func selection(seed_value:int) -> Array[Vector3]:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var chosen:Array[Vector3]=[]
	var mix:Array=[1,3,4] if game and game.practice.get("hard",false) else JOBS[mission].mix
	for tier in mix.size():
		var pool:Array=POOLS[tier].duplicate()
		for i in mix[tier]:
			var pin:Vector2=pool.pop_at(rng.randi_range(0,pool.size()-1))
			chosen.append(Vector3(pin.x,.78,pin.y))
	return chosen

var harvest:=false
var winter_job:Node

func suspend() -> void:
	hide()
	game.van.dock_locked=false

func reset(farm_job:="") -> void:
	show()
	harvest=not farm_job.is_empty()
	var dispatch:RefCounted=game.incident.dispatch if game.incident else null
	mission=0
	if not harvest and dispatch:
		if dispatch.active:mission=dispatch.ignores
		elif game.career.ledger.h17_logs in [1,2]:mission=3+game.career.ledger.h17_logs
	for node in parcels.values():node.queue_free()
	parcels.clear()
	phase=Phase.SEARCH
	hold=0;idle=0;flash=0;cargo.recovered=0;inside=false;receipt={}
	var next:=selection(712 if (game.automated_run or capture) and sites.is_empty() else randi())
	if game.automated_run and not sites.is_empty():next=selection(713)
	while next==sites:next=selection(randi())
	sites=next
	if harvest:sites.assign([Vector3(-28,.78,44)])
	if game.winter:
		if not winter_job:
			winter_job=preload("res://scripts/winter_job.gd").new()
			winter_job.game=game;add_child(winter_job)
		winter_job.clear_team()
		winter_job.plan(sites)
	if not harvest and (winter_job or mission>0):
		var awnings:=get_tree().get_nodes_in_group("street_grip").filter(func(node):return node.get_meta("kind")=="awning" and node.global_position.x>145)
		if not awnings.is_empty():sites[-1]=awnings.pick_random().global_position+Vector3.UP*.78
	cargo.quota=sites.size()
	cargo.ledger.assign(cargo.quota)
	if harvest:cargo.ledger.job_id=farm_job
	cargo.arcade_run.marker.hide()
	previous=game.van.position
	var gold:=golden_light()
	for id in cargo.quota:
		var box:=Node3D.new()
		add_child(box);box.position=sites[id];parcels[id]=box
		preload("res://scripts/package_visual.gd").build(box,1.25,game.highway.art)
		var beam:=MeshInstance3D.new()
		beam.mesh=gold
		box.add_child(beam)
		beam.position.y=1.95
		var tag:=Label3D.new()
		tag.text=("ROOFTOP" if sites[id].y>5 else "CLIMB AWNING" if sites[id].y>2 else "PICKUP");tag.font=preload("res://assets/fonts/Bangers-Regular.ttf")
		tag.font_size=46;tag.outline_size=10;tag.pixel_size=.018
		tag.position.y=3.1;tag.modulate=Color("ffd044")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		box.add_child(tag);tag.visible=false

func nearby_points(focus:Vector3) -> Array:
	var result:=[]
	for id in parcels:
		if focus.distance_squared_to(sites[id])<400:result.append(sites[id])
	for item in cargo.packages:
		if item.state=="loose" and is_instance_valid(item.body) and focus.distance_to(item.body.position)<18:result.append(item.body.position)
	return result

func collect(id:int) -> bool:
	if not cargo.ledger.collect(id):return false
	var box:Node3D=parcels[id]
	parcels.erase(id)
	cargo.recovered+=1
	flash=1.1;idle=0
	game.gameplay_feedback.pickup(box.position,cargo.ledger.aboard(),cargo.quota)
	var tween:=box.create_tween().set_parallel()
	tween.tween_property(box,"position",game.van.position+Vector3.UP*2,.21)
	tween.tween_property(box,"scale",Vector3.ONE*.03,.21)
	tween.chain().tween_callback(box.queue_free)
	return true

# Local browser captures reposition only the van. Collection, dock and
# reward still use ordinary physics ticks. Disabled on public hosts.
func capture_frame() -> void:
	var command:String=str(JavaScriptBridge.eval("window.recoveryMove || ''"))
	if command!="":
		JavaScriptBridge.eval("window.recoveryMove=''")
		var van:Node=game.van
		if command=="recall" and game.incident.recalling():van.position=game.incident.target+Vector3(0,.1,5)
		elif command=="dock":
			if cargo.on_foot:
				cargo.actor.position=van.position+Vector3.RIGHT*3
				cargo.toggle_foot()
			van.position=cargo.checkpoint_position+Vector3.UP*.08
		elif command=="night" and game.town_clock:
			game.town_clock.set_hour(21)
			van.position=Vector3(-20,.15,-42)
		elif command=="sunrise" and game.town_clock:game.town_clock.set_hour(6.5)
		elif command=="winter":van.position=Vector3(-111,.1,92)
		elif command=="awning":
			if not cargo.on_foot:cargo.toggle_foot()
			for grip in game.get_tree().get_nodes_in_group("street_grip"):
				if grip.get_meta("kind")=="awning":
					cargo.actor.moves.reset()
					cargo.actor.global_position=grip.global_position+Vector3.UP
					cargo.actor.velocity=Vector3.ZERO
					break
		elif command=="beacon":
			game.career.ledger.h17_logs=1
			van.position=game.career.relay_target()+Vector3(6,.1,2)
		elif command=="caught":game.town_clock.caught()
		elif command=="works":
			van.position=Vector3(67,.1,83)
		elif command=="tower":
			van.position=Vector3(-24,.1,-51.5)
			game.fixed_camera.requested=PI
		elif command=="near" and not parcels.is_empty():van.position=sites[parcels.keys()[0]]+Vector3(-7,-.7,0)
		elif command=="ramp" and game.winter:
			van.position=Vector3(61,.12,77)
			van.rotation.y=-PI/2
		elif command=="box" and not parcels.is_empty():
			var site:=sites[parcels.keys()[0]]
			if site.y>2 and site.y<5:
				if not cargo.on_foot:cargo.toggle_foot()
				cargo.actor.position=site
			else:van.position=site-Vector3.UP*.7
		van.speed=0;van.planar_velocity=Vector3.ZERO;van.velocity=Vector3.ZERO
		previous=van.position
	var state:={"winter":game.winter,"flying":game.flight.enabled,"locked":game.van.dock_locked,"count":cargo.recovered,"secured":cargo.ledger.aboard(),"loose":cargo.ledger.unsecured_count(),"medal":receipt.get("medal",""),"story":game.incident.state if game.incident else "","done":cargo.complete,"cuts":game.highway.cutaway_count,"bearing":game.fixed_camera.bearing,"hold":hold,"flash":flash,"pos":[game.van.position.x,game.van.position.z]}
	if game.incident:
		state["logs"]=game.incident.investigation()
		state["orbs"]=game.career.ledger.orb_count()
		state["line"]=game.incident.line
		for key in ["next","skip","replay","menu"]:
			var button:Button={"next":game.incident.panel.next,"skip":game.incident.panel.skip_button,"replay":game.report.replay,"menu":game.report.garage}[key]
			if button.is_visible_in_tree() and not button.disabled:
				var point:=button.get_global_rect().get_center()/get_viewport().get_visible_rect().size
				state[key]=[point.x,point.y]
	JavaScriptBridge.eval("window.recoveryState="+JSON.stringify(state))

func tick(delta:float) -> void:
	if capture:capture_frame()
	if winter_job:winter_job.tick(delta)
	if phase!=Phase.SEARCH:
		lock_vehicle()
		if phase==Phase.DOCKING:advance_dock(delta)
		return
	var van:Node=game.van
	cargo.arcade_run.elapsed+=delta
	idle+=delta;flash=maxf(0,flash-delta)
	var at:Vector3=cargo.player_position()
	var usable:bool=not cargo.on_foot and not van.overturned and not van.wrecked and not van.stunts.active
	var start:=previous if previous.distance_to(at)<9 else at
	previous=at
	for id in parcels.keys():
		var point:=sites[id]
		var distance:=point.distance_to(at)
		var box:Node3D=parcels[id]
		var tag:Label3D=box.get_child(-1)
		tag.visible=distance<18 or ((idle>25 or parcels.size()==1) and distance<38)
		tag.no_depth_test=distance<18
		if tag.visible:preload("res://scripts/light_beacon.gd").fit_label(tag,21)
		if distance<24:cargo.ledger.discover(id)
		if point.y>5:
			if usable and game.flight.enabled and at.y>=point.y and Vector2(at.x-point.x,at.z-point.z).length()<4.6:collect(id)
		elif point.y>2:
			if cargo.on_foot and distance<2.0 and at.y>2.45:collect(id)
		elif usable and distance<14:
			var near:=Geometry3D.get_closest_point_to_segment(point,start,at)
			if near.distance_to(point)<4.6:collect(id)
	var local:Vector3=cargo.checkpoint.to_local(at)
	inside=absf(local.x)<4.65 and absf(local.z)<5.75 and absf(local.y)<1
	if inside and usable and cargo.ledger.ready() and van.is_on_floor():
		# Capture immediately, before the next throttle, steering or traffic tick.
		# Only the stationary hold can submit the receipt.
		phase=Phase.DOCKING
		secure_here()

# Capture the actual arrival pose at either stop. Only the depot submits cargo.
func secure_here() -> void:
	pose=game.van.global_transform
	game.van.dock_locked=true
	game.touch_controls.release_inputs()
	lock_vehicle()

func advance_dock(delta:float) -> void:
	hold+=delta
	if hold<.8:return
	# A traffic queue can occupy the center. Keep the entry pose while waiting.
	var van:Node=game.van
	for lateral in [0.0,-2.9,2.9]:
		var at_bay:Vector3=cargo.checkpoint.to_global(Vector3(lateral,.08,0))
		# If a queue never clears, unload where the vehicle already stopped
		# inside the bay. Never reposition it through another vehicle.
		var stay:bool=not van.recovery_space_clear(at_bay,cargo.checkpoint.rotation.y)
		if stay and (hold<2.5 or lateral!=2.9):continue
		var dispatch:RefCounted=game.incident.dispatch if game.incident else null
		if dispatch and not harvest and not dispatch.can_complete():return
		receipt=cargo.ledger.receipt(true,true)
		if receipt.is_empty():return
		receipt["medal"]=medal()
		receipt["mission"]=title()
		receipt["seconds"]=cargo.arcade_run.elapsed
		if not stay:pose=Transform3D(cargo.checkpoint.global_basis,at_bay)
		phase=Phase.DOCKED
		cargo.complete=true;van.delivery_complete=true
		lock_vehicle()
		if harvest:
			var awarded:bool=game.seasonal.ledger.complete_farm_job(receipt)
			game.incident.state="harvest_orb" if awarded else "harvest_report"
		else:
			if dispatch:dispatch.completed()
			game.fleet.award(receipt)
		if not game.practice.is_empty():game.archive.record(receipt)
		game.gameplay_feedback.completed()
		if capture:capture_frame()
		return

func lock_vehicle() -> void:
	var van:Node=game.van
	van.active=false;van.engine_on=false;van.parking_brake=true;van.cruise=false
	van.velocity=Vector3.ZERO;van.planar_velocity=Vector3.ZERO
	van.speed=0;van.lateral_speed=0;van.yaw_rate=0;van.steering=0
	van.throttle_load=0;van.rpm=0
	van.global_transform=pose

func stronger() -> bool:
	return idle>32 or parcels.size()==1

func areas() -> Array[Vector3]:
	var areas_out:Array[Vector3]=[]
	for id in parcels:
		areas_out.append(sites[id].snapped(Vector3(12,1,12)))
	return areas_out

func guidance() -> Dictionary:
	var at:Vector3=cargo.player_position()
	var step:={"text":"%d / %d FOUND" % [cargo.recovered,cargo.quota],"label":"SEARCH GOLD AREAS","target":at,"navigate":false}
	if phase==Phase.DOCKED:step.text="SHIFT COMPLETE";step.label=title()
	elif cargo.on_foot:
		var ride:="SLEIGH" if winter_job else ("TURKEY" if harvest else "VAN")
		step.target=game.van.position;step.navigate=true;step.label="YOUR "+ride
		step.text=("REPAIR YOUR " if cargo.can_repair_truck() else "RETURN TO YOUR ")+ride
		if cargo.can_repair_truck():step.label=preload("res://scripts/vehicle_access.gd").instruction(game,"REPAIR "+ride)
		elif cargo.can_enter_truck():step.label=preload("res://scripts/vehicle_access.gd").instruction(game,"ENTER "+ride)
		if cargo.ledger.unsecured_count()>0:
			step.text="%d SECURED / %d LOOSE" % [cargo.ledger.aboard(),cargo.ledger.unsecured_count()]
			step.label="WALK TO BOX"
			var best:=INF
			for item in cargo.packages:
				if item.state=="loose" and is_instance_valid(item.body) and at.distance_to(item.body.position)<best:
					step.target=item.body.position;best=at.distance_to(step.target)
	elif game.van.overturned:step.text="RIGHT YOUR VEHICLE";step.label="WAIT UNTIL SETTLED"
	elif phase==Phase.DOCKING:step.text="DOCKING";step.label="WAIT FOR CLEAR BAY" if hold>=.8 else "HOLD POSITION"
	elif cargo.ledger.ready():
		step.text="ENTER THE GOLD BAY" if inside else "RETURN TO FEDUP"
		step.target=cargo.checkpoint_position;step.label="DOCKING BAY";step.navigate=true
	elif inside:
		step.text="%d PACKAGES REMAINING" % (cargo.quota-cargo.recovered)
		step.label="FIND THE HARVEST PARCEL" if harvest else "RETURN WITH ALL EIGHT"
	elif flash>0:
		step.text="%d / %d SECURED" % [cargo.ledger.aboard(),cargo.quota]
		if mission==4 and cargo.recovered==4:step.label="DUPLICATE BARCODE"
		if mission==5 and cargo.recovered==4:step.label="YOUR ID ON THE LABEL"
	elif stronger() and not parcels.is_empty():
		var best:=INF
		for area in areas():
			if area.distance_to(at)<best:best=area.distance_to(at);step.target=area
		step.label="SEARCH AREA";step.navigate=true
	if phase==Phase.SEARCH and not cargo.on_foot and not cargo.ledger.ready() and not game.van.overturned and not game.van.wrecked:
		if harvest:step.text="FIND THE HARVEST PARCEL"
		elif cargo.recovered==0 and not inside:
			step.text=["EIGHT MISSING / SEARCH DOWNTOWN","SEARCH THE ROADWORKS / 0 OF 8","HEAVY TRAFFIC / FIND EIGHT","FINAL SWEEP / FIND EIGHT","CHECK EIGHT LABELS / FIND BOXES","TRACE EIGHT H-17 BOXES"][mission]
	if phase==Phase.SEARCH:
		if winter_job:winter_job.guide(step,at)
		if not harvest and not game.van.wrecked and not game.flight.enabled and not game.flight.landing and not cargo.ledger.unsecured_count():
			for id in parcels:
				if sites[id].y>2 and sites[id].y<5 and (at.distance_to(sites[id])<24 or parcels.size()==1):
					step.text="CLIMB THE AWNING" if cargo.on_foot else "PARK BY THE AWNING"
					step.target=sites[id];step.label="HIGH PACKAGE";step.navigate=true
	return step

func golden_light() -> CylinderMesh:
	var mesh:=CylinderMesh.new()
	mesh.height=5.0
	mesh.bottom_radius=1.35
	mesh.top_radius=.88
	mesh.cap_top=false
	mesh.cap_bottom=false
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
void fragment(){
	float rays=pow(0.5+0.5*cos(UV.x*75.398),6.0);
	float pulse=0.92+0.08*sin(3.0*TIME);
	float rim=smoothstep(0.0,0.72,abs(dot(NORMAL,VIEW)));
	ALBEDO=mix(vec3(1.0,0.69,0.06),vec3(1.0,0.96,0.56),rays);
	ALPHA=rim*pulse*pow(UV.y,1.18)*(0.54+0.32*rays);
}
"""
	mesh.material=mat
	return mesh
