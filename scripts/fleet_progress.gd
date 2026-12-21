extends RefCounted
## Local/browser-local progression. Tests can inject a separate save path.
var catalog:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/player_vehicles.json")).vehicles
var deliveries:=0
var selected:="truck"
var receipts:Array=[]
var recovery_records:Dictionary={}
var path:="user://fedup_fleet.cfg"
var persistent:=true
var save_error:=OK
var opportunities_enabled:=false
var opportunities:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicle_opportunities.json"))
var owned:Array=[]
var discovered:Array=[]
var facts:Dictionary={}
var completed_contracts:Array=[]
var contract_jobs:Array=[]
var active_contract:=""
var trial_vehicle:=""
var trial_mission:=""
var current_mission:=""
var legacy_import_path:=""
var contract_notice:=""

func load_progress() -> void:
	if not persistent:return
	var cfg:=ConfigFile.new()
	var loaded:=preload("res://scripts/campaign_save.gd").read(cfg,path)
	if loaded==ERR_FILE_NOT_FOUND and not legacy_import_path.is_empty():loaded=cfg.load(legacy_import_path)
	if loaded!=OK:
		if loaded!=ERR_FILE_NOT_FOUND:save_error=loaded;return
		if opportunities_enabled:refresh_opportunities();save_progress()
		return
	deliveries=maxi(0,int(cfg.get_value("progress","deliveries",0)))
	receipts=cfg.get_value("progress","receipts",[])
	recovery_records=cfg.get_value("progress","recovery_records",{})
	selected=str(cfg.get_value("progress","vehicle","truck"))
	if opportunities_enabled:
		if int(cfg.get_value("progress","schema",1))<2:
			for vehicle in catalog:
				if deliveries>=int(vehicle.deliveries):owned.append(str(vehicle.id))
		else:
			owned=cfg.get_value("progress","owned",[]);discovered=cfg.get_value("progress","discovered",[])
			facts=cfg.get_value("progress","facts",{});completed_contracts=cfg.get_value("progress","contracts",[]);contract_jobs=cfg.get_value("progress","contract_jobs",[])
			active_contract=str(cfg.get_value("progress","active_contract",""))
		refresh_opportunities()
	if not unlocked(selected):selected="truck"
	if opportunities_enabled:save_progress()

func spec(id:String) -> Dictionary:
	for vehicle in catalog:
		if vehicle.id==id:return vehicle
	return catalog[0]

func unlocked(id:String) -> bool:
	for vehicle in catalog:
		if vehicle.id==id:
			if opportunities_enabled and has_opportunity(id):return owned.has(id)
			return deliveries>=int(vehicle.deliveries) or (opportunities_enabled and owned.has(id))
	return false

func choose(id:String) -> bool:
	if not unlocked(id):return false
	selected=id;save_progress();return true

func award(receipt:Dictionary) -> bool:
	if receipt.is_empty() or not receipt.has("job_id") or int(receipt.get("packages",0))<=0:return false
	if receipts.has(str(receipt.job_id)):return false
	var before:=snapshot() if persistent else {}
	if receipt.has("medal") and receipt.has("mission") and receipt.has("seconds"):
		var grades:=["BRONZE","SILVER","GOLD"]
		var record:Dictionary=recovery_records.get(receipt.mission,{})
		if grades.find(receipt.medal)>grades.find(record.get("best","")):record["best"]=receipt.medal
		record["fastest"]=minf(record.get("fastest",receipt.seconds),receipt.seconds)
		recovery_records[receipt.mission]=record
	receipts.append(str(receipt.job_id));deliveries+=1;refresh_opportunities();save_progress()
	if persistent and save_error!=OK:
		restore_snapshot(before)
		return false
	return true

func save_progress() -> void:
	if not persistent:return
	var cfg:=ConfigFile.new()
	cfg.set_value("progress","recovery_records",recovery_records)
	cfg.set_value("progress","deliveries",deliveries);cfg.set_value("progress","receipts",receipts)
	cfg.set_value("progress","vehicle",selected)
	if opportunities_enabled:
		cfg.set_value("progress","schema",2);cfg.set_value("progress","owned",owned);cfg.set_value("progress","discovered",discovered);cfg.set_value("progress","facts",facts)
		cfg.set_value("progress","contracts",completed_contracts);cfg.set_value("progress","contract_jobs",contract_jobs);cfg.set_value("progress","active_contract",active_contract)
	save_error=preload("res://scripts/campaign_save.gd").write(cfg,path)

func snapshot() -> Dictionary:
	return {"deliveries":deliveries,"selected":selected,"receipts":receipts.duplicate(),"recovery_records":recovery_records.duplicate(true),"owned":owned.duplicate(),"discovered":discovered.duplicate(),"facts":facts.duplicate(),"completed_contracts":completed_contracts.duplicate(),"contract_jobs":contract_jobs.duplicate(),"active_contract":active_contract}

func restore_snapshot(value:Dictionary) -> void:
	for key in value:
		if key in ["deliveries","selected","receipts","recovery_records","owned","discovered","facts","completed_contracts","contract_jobs","active_contract"]:set(key,value[key])

func has_opportunity(id:String) -> bool:
	for definition in opportunities.values():
		if definition.vehicle==id:return true
	return false

func conditions_met(conditions:Array) -> bool:
	for condition in conditions:
		var kind:String=condition.type;var id:String=condition.id
		if kind=="deliveries":
			if deliveries<int(condition.minimum):return false
		elif kind=="contract":
			if not completed_contracts.has(id):return false
		elif kind in ["story","skill","discovery"]:
			if not facts.get(kind+":"+id,false):return false
		else:return false
	return true

func record_fact(kind:String,id:String) -> bool:
	if not opportunities_enabled or not kind in ["story","skill","discovery"] or id.is_empty():return false
	var key:=kind+":"+id
	if facts.get(key,false):return false
	facts[key]=true;refresh_opportunities();save_progress();return true

func refresh_opportunities() -> void:
	if not opportunities_enabled:return
	for vehicle in catalog:
		if not has_opportunity(vehicle.id) and deliveries>=int(vehicle.deliveries) and not owned.has(vehicle.id):owned.append(str(vehicle.id))
	for definition in opportunities.values():
		if conditions_met(definition.discover) and not discovered.has(definition.vehicle):
			discovered.append(definition.vehicle)
			if not owned.has(definition.vehicle):contract_notice="NEW OPPORTUNITY / HEAVY FREIGHT / VEHICLE GARAGE"
		if conditions_met(definition.unlock) and not owned.has(definition.vehicle):owned.append(definition.vehicle)

func access_state(id:String) -> String:
	if unlocked(id):return "owned"
	if trial_vehicle==id and trial_mission==current_mission and not trial_mission.is_empty():return "trial"
	return "discovered" if discovered.has(id) else "undiscovered"

func start_trial(id:String,mission:String) -> bool:
	for definition in opportunities.values():
		if definition.vehicle==id and discovered.has(id) and definition.trial_mission==mission:
			trial_vehicle=id;trial_mission=mission;current_mission=mission;return true
	return false

func end_trial() -> void:
	trial_vehicle="";trial_mission="";current_mission=""

func can_use(id:String,mission:String="") -> bool:
	return unlocked(id) or (not mission.is_empty() and mission==trial_mission and mission==current_mission and trial_vehicle==id)

func accept_contract(id:String) -> bool:
	if not opportunities_enabled or not opportunities.has(id) or not discovered.has(opportunities[id].vehicle) or not active_contract.is_empty():return false
	active_contract=id;selected="truck";end_trial();save_progress();return true

func finish_contract(job:String,vehicle:String,damage:float,misses:int,accurate:bool) -> bool:
	if active_contract.is_empty() or not receipts.has(job) or contract_jobs.has(job):return false
	var id:=active_contract;var definition:Dictionary=opportunities[id]
	contract_jobs.append(job);active_contract=""
	var passed:=vehicle=="truck" and damage<=float(definition.maximum_damage) and misses<=int(definition.maximum_misses) and accurate
	if passed:
		if not completed_contracts.has(id):completed_contracts.append(id)
		contract_notice="FREIGHT QUALIFIED / LONG HAUL PERMANENTLY AVAILABLE"
	else:contract_notice="FREIGHT RETRY / FINISH WITH 80% ENERGY AND NO MISSED THROWS"
	refresh_opportunities();save_progress();return passed
