extends RefCounted
## Three deliberate ignores lead to review and the on-foot career.
var definitions:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/dispatch_assignments.json")).assignments
var review_pending:=false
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
	ignores=clampi(int(file.get_value("dispatch","ignores",0)),0,3)
	active=bool(file.get_value("dispatch","active",false)) and ignores>0
	review_pending=bool(file.get_value("dispatch","review_pending",ignores==3 and not active))
	attempt=maxi(0,int(file.get_value("dispatch","attempt",0)))
	history=file.get_value("dispatch","history",[])

func save_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	file.set_value("dispatch","ignores",ignores);file.set_value("dispatch","active",active)
	file.set_value("dispatch","attempt",attempt);file.set_value("dispatch","history",history)
	file.set_value("dispatch","review_pending",review_pending)
	if file.save(path+".tmp")==OK:
		var error:=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
		if error!=OK:push_error("Dispatch progress could not be saved: "+str(error))

func initialize() -> void:
	original_points=story.game.highway.route_points.duplicate();original_bay=story.game.cargo.checkpoint_position
	load_progress();initialized=true
	var replay:String=story.game.practice.get("id","")
	if replay in ["1","2","3"]:ignores=int(replay);active=true
	if replay=="dismissal":ignores=3;review_pending=true
	if story.game.cargo.hunt and story.game.career.active():return
	if story.game.cargo.hunt and story.audit_due():
		story.game.cargo.hunt.suspend()
		story.game.cargo.checkpoint.hide()
		story.game.cargo.complete=true
		story.begin_audit()
	elif active:start_attempt(true)
	elif review_pending:resume_review()
	elif story.game.cargo.hunt and story.game.career.ledger.h17_logs>0:
		story.game.cargo.hunt.reset()
	if story.game.cargo.hunt:story.game.update_case_briefing()

func resume_review() -> void:
	var cargo:Node=story.game.cargo
	for index in range(history.size()-1,-1,-1):
		var record_data:Dictionary=history[index]
		if record_data.get("result","")=="passed" and int(record_data.get("assignment",0))==3:
			cargo.ledger.begin(cargo.quota,str(record_data.job))
			cargo.peak_damage=100-float(record_data.minimum_energy)
			cargo.arcade_run.elapsed=float(record_data.seconds)
			break
	# A resumed review represents an already credited run, never another receipt.
	cargo.ledger.receipt_issued=true;cargo.complete=true
	cargo.arcade_run.route_index=story.game.highway.route_points.size();cargo.arcade_run.refresh_marker()
	story.state="disciplinary";story.line=0;story.report_dismissed=true
	story.game.van.delivery_complete=true;story.lock_driver(true)

func ignore_call() -> void:
	if story.state!="call" or ignores>=3 or review_pending:return
	ignores+=1;active=true;save_progress();start_attempt(false)

func definition() -> Dictionary:
	return definitions[clampi(ignores-1,0,definitions.size()-1)]

func minimum_energy() -> int:
	return int(definition().minimum_energy)

func call_message() -> String:
	if story.game.cargo.hunt:
		var reply:="You brought back eight boxes. Why did the scanner count nine? Pick up and help me find the extra one."
		match story.game.career.ledger.h17_logs:
			1:reply="The same box just showed up in two places. Can you check the scanner on Tower Row?"
			2:reply="Your name is on the H-17 forms. Did you sign them? Pick up. We need to check the original."
		var consequences:Array=["Skip this call and your next shift is at the roadworks.","Miss this one and you're on rush-hour duty.","Miss a third call and your boss will review your job after one last shift."]
		return reply+" "+consequences[mini(ignores,2)]
	if ignores==2:return "Two calls ignored. Employment at risk. Ignore again for the FINAL assignment: 80% energy, then a mandatory disciplinary call."
	return "Suspicious cargo reported. Ignore for assignment %d: %d%% energy, max 5 contacts per category. Answer or fast-forward to accept recall." % [ignores+1,int(definitions[mini(ignores,2)].minimum_energy)]

func start_attempt(resuming:bool) -> void:
	if not active:return
	if resuming:history.append({"assignment":ignores,"attempt":attempt,"result":"interrupted"})
	attempt+=1;pedestrians=0;vehicles=0;peak_damage=0;elapsed=0;failed=false;last_contacts.clear()
	# This is a new job, not another award of the original completed manifest.
	story.game.cargo.complete=true;story.game.cargo.next_stage()
	story.state="assignment";story.report_dismissed=true
	configure_world();save_progress()
	story.lock_driver(false)
	if story.game.cargo.hunt:
		story.game.van.notify_driver(story.game.cargo.hunt.title()+" / RECOVER EIGHT AND DOCK")
		return
	story.game.van.notify_driver("%s / %d%% ENERGY / MAX 5 CONTACTS EACH%s" % [str(definition().title),minimum_energy()," / EMPLOYMENT AT RISK" if ignores==2 else ""] if not resuming else "ASSIGNMENT RESTARTED / SAME IGNORED CALL / NO EXTRA IGNORE")

func configure_world() -> void:
	var game:Node=story.game
	var spec:=definition();var points:Array[Vector3]=[]
	if not game.cargo.hunt:
		for point in spec.points:points.append(Vector3(float(point[0]),0,float(point[1])))
		game.highway.route_points.assign(points)
		game.cargo.arcade_run.marker.scale=Vector3(float(spec.scale),1,float(spec.scale));game.cargo.arcade_run.refresh_marker()
		# Only route gates shrink. The collection bay retains fleet-sized clearance.
		game.cargo.checkpoint_position=Vector3(float(spec.bay_x),0,51.5)
		game.cargo.checkpoint.position=game.cargo.checkpoint_position
	game.city_life.simulation_limit=int(spec.pedestrians)
	while game.city_life.citizens.size()<int(spec.pedestrians):
		var source:Node=game.city_life.citizens[game.city_life.citizens.size()%16]
		var fraction:float=.35 if game.city_life.citizens.size()>=24 else .55
		game.city_life.add_citizen(source.route[0].lerp(source.route[1],fraction),source.route,game.city_life.citizens.size())
	while game.traffic.cars.size()<int(spec.traffic):
		var source:Node=game.traffic.cars[game.traffic.cars.size()-10]
		var edge:int=(source.waypoint+2)%source.route.size();var fraction:=.65
		var found:=false
		for offset in source.route.size():
			for part in [.65,.25,.85,.45]:
				var candidate_edge:int=(edge+offset)%source.route.size()
				var candidate:Vector3=source.route[candidate_edge].lerp(source.route[(candidate_edge+1)%source.route.size()],part)
				var clear:bool=candidate.distance_to(game.van.position)>14
				for car in game.traffic.cars:
					if candidate.distance_to(car.position)<10:clear=false;break
				if clear:edge=candidate_edge;fraction=part;found=true;break
			if found:break
		if not found:break # Never overlap cars just to meet the density target.
		game.traffic.spawn_reference_car(source.model_kind,source.route,edge,fraction,5.6)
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
	game.city_life.simulation_limit=24
	while game.city_life.citizens.size()>16:game.city_life.citizens.pop_back().queue_free()
	while game.traffic.cars.size()>10:game.traffic.cars.pop_back().queue_free()

func requirements_met() -> bool:
	peak_damage=maxf(peak_damage,story.game.cargo.peak_damage)
	return pedestrians<=5 and vehicles<=5 and peak_damage<=100-minimum_energy()

func record(result:String) -> void:
	history.append({"assignment":ignores,"attempt":attempt,"job":story.game.cargo.ledger.job_id,"result":result,"pedestrians":pedestrians,"vehicles":vehicles,"minimum_energy":100-peak_damage,"seconds":elapsed})
	if story.game.cargo.hunt and result=="passed":
		history.back()["medal"]=story.game.cargo.hunt.receipt.medal
		history.back()["mission"]=story.game.cargo.hunt.title()
	save_progress()

func can_complete() -> bool:
	if not active:return true
	if story.game.cargo.hunt:return story.game.cargo.ledger.ready()
	if failed:return false
	if requirements_met():return true
	failed=true;record("failed");story.state="assignment_failed";story.game.cargo.popup_time=0;story.lock_driver(true)
	return false

func completed() -> void:
	if not active:return
	record("passed");active=false;review_pending=ignores==3;save_progress()
	story.state="delivery";story.completion_age=0

func summary() -> String:
	return "PEOPLE %d/5 / VEHICLES %d/5 / LOWEST ENERGY %d%% (MIN %d%%)" % [pedestrians,vehicles,roundi(100-maxf(peak_damage,story.game.cargo.peak_damage)),minimum_energy()]
