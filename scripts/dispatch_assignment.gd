extends RefCounted
## First deliberately ignored call only. Later escalation and career branches are deferred.
var story:Node
var ignores:=0
var active:=false
var failed:=false
var attempt:=0
var pedestrians:=0
var vehicles:=0
var peak_damage:=0.0
var last_contacts:Dictionary={}
var history:Array=[]
var path:="user://fedup_dispatch_preview.cfg"
var persistent:=true
var original_points:Array=[]
var original_bay:=Vector3.ZERO
var initialized:=false
var elapsed:=0.0

func load_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	if file.load(path)!=OK:return
	ignores=clampi(int(file.get_value("dispatch","ignores",0)),0,1)
	active=bool(file.get_value("dispatch","active",false)) and ignores==1
	attempt=maxi(0,int(file.get_value("dispatch","attempt",0)))
	history=file.get_value("dispatch","history",[])

func save_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	file.set_value("dispatch","ignores",ignores);file.set_value("dispatch","active",active)
	file.set_value("dispatch","attempt",attempt);file.set_value("dispatch","history",history)
	if file.save(path+".tmp")==OK:
		var error:=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
		if error!=OK:push_error("Dispatch progress could not be saved: "+str(error))

func initialize() -> void:
	original_points=story.game.highway.route_points.duplicate();original_bay=story.game.cargo.checkpoint_position
	load_progress();initialized=true
	if active:start_attempt(true)

func ignore_call() -> void:
	if story.state!="call" or ignores>=1:return
	ignores=1;active=true;save_progress();start_attempt(false)

func start_attempt(resuming:bool) -> void:
	if not active:return
	if resuming:history.append({"attempt":attempt,"result":"interrupted"})
	attempt+=1;pedestrians=0;vehicles=0;peak_damage=0;elapsed=0;failed=false;last_contacts.clear()
	# This is a new job, not another award of the original completed manifest.
	story.game.cargo.complete=true;story.game.cargo.next_stage()
	story.state="assignment";story.report_dismissed=true
	configure_world();save_progress()
	story.lock_driver(false)
	story.game.van.notify_driver("PERFORMANCE PLAN / NEW ROUTE / 60% ENERGY / MAX 5 CONTACTS EACH" if not resuming else "ASSIGNMENT RESTARTED / SAME IGNORED CALL / NO EXTRA IGNORE")

func configure_world() -> void:
	var game:Node=story.game
	game.highway.route_points.assign([Vector3(46,0,22),Vector3(28,0,-51.5),Vector3(-46,0,-22),Vector3(-22,0,51.5)])
	game.cargo.arcade_run.marker.scale=Vector3(.8,1,.8);game.cargo.arcade_run.refresh_marker()
	# Only route gates shrink. The collection bay retains fleet-sized clearance.
	game.cargo.checkpoint_position=Vector3(24,0,51.5)
	game.cargo.checkpoint.position=game.cargo.checkpoint_position
	while game.city_life.citizens.size()<20:
		var source:Node=game.city_life.citizens[game.city_life.citizens.size()%16]
		game.city_life.add_citizen(source.route[0].lerp(source.route[1],.55),source.route,game.city_life.citizens.size())
	while game.traffic.cars.size()<12:
		var source:Node=game.traffic.cars[game.traffic.cars.size()-10]
		game.traffic.spawn_reference_car(source.model_kind,source.route,(source.waypoint+2)%source.route.size(),.65,5.6)
	game.city_life.select_nearby()

func contact(kind:String,identity:int,speed:float,closing:float,player_caused:bool) -> void:
	if not active or failed or story.state!="assignment" or not player_caused or speed<1.5 or closing<1.2:return
	var key:=kind+":"+str(identity)
	# Contact episodes re-arm only after separation, not during a long scrape.
	if last_contacts.has(key):return
	last_contacts[key]={"kind":kind,"id":identity,"time":elapsed}
	if kind=="pedestrian":pedestrians+=1
	elif kind=="vehicle":vehicles+=1

func update(delta:float) -> void:
	if not active or story.state!="assignment":return
	elapsed+=delta;peak_damage=maxf(peak_damage,story.game.cargo.peak_damage)
	var nearby:Dictionary={}
	for person in story.game.city_life.citizens:
		if person.global_position.distance_to(story.game.van.global_position)<10:nearby[person.get_instance_id()]=true
	for car in story.game.traffic.cars:
		if car.global_position.distance_to(story.game.van.global_position)<14:nearby[car.get_instance_id()]=true
	for key in last_contacts.keys():
		if not nearby.has(last_contacts[key].id) and elapsed-float(last_contacts[key].time)>=3:last_contacts.erase(key)

func restore_world() -> void:
	if not initialized or active:return
	var game:Node=story.game
	game.highway.route_points.assign(original_points)
	game.cargo.arcade_run.marker.scale=Vector3.ONE
	game.cargo.checkpoint_position=original_bay;game.cargo.checkpoint.position=original_bay
	while game.city_life.citizens.size()>16:game.city_life.citizens.pop_back().queue_free()
	while game.traffic.cars.size()>10:game.traffic.cars.pop_back().queue_free()

func requirements_met() -> bool:
	peak_damage=maxf(peak_damage,story.game.cargo.peak_damage)
	return pedestrians<=5 and vehicles<=5 and peak_damage<=40

func record(result:String) -> void:
	history.append({"attempt":attempt,"job":story.game.cargo.ledger.job_id,"result":result,"pedestrians":pedestrians,"vehicles":vehicles,"minimum_energy":100-peak_damage,"seconds":elapsed})
	save_progress()

func can_complete() -> bool:
	if not active:return true
	if failed:return false
	if requirements_met():return true
	failed=true;record("failed");story.state="assignment_failed";story.game.cargo.popup_time=0;story.lock_driver(true)
	return false

func completed() -> void:
	if not active:return
	record("passed");active=false;save_progress()
	story.state="delivery";story.completion_age=0

func summary() -> String:
	return "PEOPLE %d/5 / VEHICLES %d/5 / LOWEST ENERGY %d%% (MIN 60%%)" % [pedestrians,vehicles,roundi(100-maxf(peak_damage,story.game.cargo.peak_damage))]
