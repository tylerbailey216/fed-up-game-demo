extends RefCounted
## Small persistent story ledger, not a complete career/economy simulator.
const EGG_ID="dumpster-egg-001"
const UNIFORM_ID="driver-uniform-001"
var path:="user://fedup_career_preview.cfg"
var persistent:=true
var employment:="fedup"
var h17_logs:=0
var dismissal:=""
var uniform:="worn"
var egg:="dumpster"
var encounter_seen:=false
var occupation:="delivery_driver"
var money:=0
var contacts:Array=[]
var contracts:Dictionary={}
var reward_receipts:Array=[]
var qualifications:Array=[]
var personal_vehicles:Array=[]
var vehicle_loans:Dictionary={}
var orb_equipped:=false
var orbs:Dictionary={}
var selected_orb:=""
var seasonal_receipts:Dictionary={}
var save_error:Error=OK
const WINTER_JOB:="winter-wonderland-001"
const WINTER_PAY:=100
const FARM_JOB:="turkey-trail-harvest-001"

func sync_orbs() -> void:
	if egg in ["inventory","source"] and not orbs.has(EGG_ID):
		orbs[EGG_ID]={"type":"violet","state":"stored" if egg=="inventory" else "returned","job":"original-incident","supplier":"H-17"}
	if selected_orb.is_empty() and egg=="inventory":selected_orb=EGG_ID
	# Legacy saves stored only the boolean. Schema 3 item states are authoritative.
	if orb_equipped and equipped_orb_id().is_empty() and not available_orb_id().is_empty():orbs[available_orb_id()].state="equipped"
	var equipped:=equipped_orb_id()
	for id in orbs:
		if id!=equipped and orbs[id].state=="equipped":orbs[id].state="stored"
	orb_equipped=not equipped.is_empty()

func equipped_orb_id() -> String:
	for id in orbs:
		if orbs[id].state=="equipped":return id
	return ""

func select_orb(id:String) -> bool:
	var before:=snapshot()
	if not orbs.has(id) or orbs[id].state not in ["stored","equipped"]:return false
	selected_orb=id;return commit_seasonal(before)

func available_orb_id() -> String:
	if orbs.has(selected_orb) and orbs[selected_orb].state in ["stored","equipped"]:return selected_orb
	for id in orbs:
		if orbs[id].state in ["stored","equipped"]:return id
	return ""

func orb_count() -> int:
	var count:=0
	for item in orbs.values():
		if item.state in ["stored","equipped"]:count+=1
	return count

func original_equipped() -> bool:
	return equipped_orb_id()==EGG_ID

func cycle_orb() -> void:
	var before:=snapshot()
	var ids:Array=[]
	for id in orbs:
		if orbs[id].state in ["stored","equipped"]:
			orbs[id].state="stored";ids.append(id)
	if ids.is_empty():return
	selected_orb=ids[(ids.find(available_orb_id())+1)%ids.size()];orb_equipped=false;commit_seasonal(before)

func snapshot() -> Dictionary:
	var result:Dictionary={}
	for field in ["employment","h17_logs","dismissal","uniform","egg","orb_equipped","encounter_seen","occupation","money","contacts","contracts","reward_receipts","qualifications","personal_vehicles","vehicle_loans","orbs","selected_orb","seasonal_receipts"]:result[field]=get(field)
	return result.duplicate(true)

func restore(value:Dictionary) -> void:
	for field in value:
		if field in snapshot():set(field,value[field])
	sync_orbs()

func commit_seasonal(before:Dictionary) -> bool:
	save_progress()
	if not persistent or save_error==OK:return true
	restore(before);return false

func accept_farm_job() -> bool:
	if employment!="terminated" or contracts.get("market_recovery","")!="completed" or contracts.has(FARM_JOB):return false
	var before:=snapshot()
	contracts[FARM_JOB]="accepted";vehicle_loans["turkey"]={"employer":"turkey_trail","job":FARM_JOB};occupation="farm_courier"
	return commit_seasonal(before)

func complete_farm_job(receipt:Dictionary) -> bool:
	if str(receipt.get("job_id",""))!=FARM_JOB or int(receipt.get("packages",0))!=1 or contracts.get(FARM_JOB,"")!="accepted" or seasonal_receipts.has(FARM_JOB) or not vehicle_loans.has("turkey"):return false
	var before:=snapshot();var id:=FARM_JOB+"-orb-001"
	contracts[FARM_JOB]="completed";seasonal_receipts[FARM_JOB]=receipt.duplicate(true)
	for item in orbs.values():
		if item.state=="equipped":item.state="stored"
	orbs[id]={"type":"violet","state":"stored","job":FARM_JOB,"supplier":"H-17"};selected_orb=id;orb_equipped=false
	return commit_seasonal(before)

func return_farm_vehicle() -> bool:
	if not vehicle_loans.has("turkey"):return false
	var before:=snapshot();vehicle_loans.erase("turkey");occupation="independent"
	if contracts.get(FARM_JOB,"")=="accepted":contracts.erase(FARM_JOB)
	return commit_seasonal(before)

func set_orb_equipped(value:bool) -> bool:
	var before:=snapshot()
	sync_orbs();var id:=available_orb_id()
	if id.is_empty():return false
	if value:
		for item in orbs.values():
			if item.state=="equipped":item.state="stored"
	selected_orb=id;orbs[id].state="equipped" if value else "stored"
	orb_equipped=not equipped_orb_id().is_empty();return commit_seasonal(before)

func forfeit_orb() -> bool:
	var before:=snapshot()
	sync_orbs();var id:=available_orb_id()
	if id.is_empty():return false
	orbs[id].state="forfeited"
	if id==EGG_ID:egg="dumpster"
	selected_orb="";orb_equipped=not equipped_orb_id().is_empty();return commit_seasonal(before)

func return_orb() -> bool:
	var before:=snapshot()
	if egg!="inventory" or contracts.get("market_recovery","")!="completed":return false
	sync_orbs();orbs[EGG_ID].state="returned";selected_orb=""
	egg="source";orb_equipped=not equipped_orb_id().is_empty();contracts["orb_return"]="completed";return commit_seasonal(before)

func vehicle_access(id:String,qualified:bool) -> bool:
	return personal_vehicles.has(id) or vehicle_loans.has(id) or (employment=="fedup" and qualified)

const SCANNER_PRICE:=40
const RUNS:=[
	{"item":"coffee beans","point":Vector3(38,0,25),"pay":12},
	{"item":"a crate of peaches","point":Vector3(-28,0,44),"pay":18},
	{"item":"our emergency waffle iron","point":Vector3(35,0,68),"pay":14},
	{"item":"a box of return labels","point":Vector3(-38,0,22),"pay":22}]

func market_run() -> Dictionary:
	return RUNS[int(contracts.get("market_paid",0))%RUNS.size()]

func run_state() -> String:
	return contracts.get("market_run","")

func advance_run(expected:String) -> bool:
	if contracts.get(FARM_JOB)!="completed" or not vehicle_loans.is_empty() or expected!=run_state():return false
	var before:=snapshot()
	match expected:
		"":contracts["market_run"]="pickup"
		"pickup":contracts["market_run"]="carrying"
		"carrying":
			money+=market_run().pay
			contracts["market_paid"]=int(contracts.get("market_paid",0))+1
			contracts.erase("market_run")
		_:return false
	return commit_seasonal(before)

func has_scanner() -> bool:
	return contracts.get("farm_scanner",false)

func buy_scanner() -> bool:
	if contracts.get(FARM_JOB)!="completed" or vehicle_loans.has("turkey") or money<SCANNER_PRICE or has_scanner():return false
	var before:=snapshot()
	money-=SCANNER_PRICE
	contracts["farm_scanner"]=true
	return commit_seasonal(before)

func accept_civilian_job() -> bool:
	var before:=snapshot()
	if employment!="terminated" or uniform!="dumpster" or contracts.has("market_recovery"):return false
	contracts["market_recovery"]="accepted";occupation="independent_courier"
	if not contacts.has("market_shop"):contacts.append("market_shop")
	return commit_seasonal(before)

func collect_civilian_parcel() -> bool:
	var before:=snapshot()
	if contracts.get("market_recovery","")!="accepted":return false
	contracts["market_recovery"]="carrying";return commit_seasonal(before)

func finish_civilian_job() -> bool:
	var before:=snapshot()
	if contracts.get("market_recovery","")!="carrying" or reward_receipts.has("market_recovery"):return false
	contracts["market_recovery"]="completed";reward_receipts.append("market_recovery");money+=25
	occupation="independent";return commit_seasonal(before)

func load_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	if preload("res://scripts/campaign_save.gd").read(file,path)!=OK:return
	employment=str(file.get_value("career","employment","fedup"))
	uniform=str(file.get_value("objects",UNIFORM_ID,"worn"))
	egg=str(file.get_value("objects",EGG_ID,"dumpster"))
	orb_equipped=bool(file.get_value("objects","orb_equipped",false)) and egg=="inventory"
	encounter_seen=bool(file.get_value("career","encounter_seen",false))
	if employment not in ["fedup","terminated"]:employment="fedup"
	if uniform not in ["worn","dumpster"]:uniform="worn"
	if egg not in ["dumpster","inventory","source"]:egg="dumpster"
	# Before V4 the original orb was the only proof of a completed recall.
	var prior:=1 if employment=="fedup" and egg=="inventory" else 0
	h17_logs=clampi(int(file.get_value("career","h17_logs",prior)),0,3)
	dismissal=str(file.get_value("career","dismissal","ignored_calls" if employment=="terminated" else ""))
	occupation=str(file.get_value("profile","occupation","independent" if employment=="terminated" else "delivery_driver"))
	money=maxi(0,int(file.get_value("profile","money",0)))
	contacts=file.get_value("profile","contacts",[]);contracts=file.get_value("profile","contracts",{})
	reward_receipts=file.get_value("profile","reward_receipts",[])
	qualifications=file.get_value("access","qualifications",[]);personal_vehicles=file.get_value("access","personal_vehicles",[])
	vehicle_loans=file.get_value("access","vehicle_loans",{})
	orbs=file.get_value("orbs","items",{});selected_orb=str(file.get_value("orbs","selected",""));seasonal_receipts=file.get_value("orbs","seasonal_receipts",{})
	sync_orbs()

func save_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	sync_orbs()
	file.set_value("career","schema",3);file.set_value("career","employment",employment)
	file.set_value("career","encounter_seen",encounter_seen)
	file.set_value("career","h17_logs",h17_logs)
	file.set_value("career","dismissal",dismissal)
	file.set_value("objects",UNIFORM_ID,uniform);file.set_value("objects",EGG_ID,egg)
	file.set_value("objects","orb_equipped",orb_equipped)
	file.set_value("orbs","items",orbs);file.set_value("orbs","selected",selected_orb);file.set_value("orbs","seasonal_receipts",seasonal_receipts)
	file.set_value("profile","occupation",occupation);file.set_value("profile","money",money)
	file.set_value("profile","contacts",contacts);file.set_value("profile","contracts",contracts)
	file.set_value("profile","reward_receipts",reward_receipts)
	file.set_value("access","qualifications",qualifications);file.set_value("access","personal_vehicles",personal_vehicles)
	file.set_value("access","vehicle_loans",vehicle_loans)
	save_error=preload("res://scripts/campaign_save.gd").write(file,path)

func log_signal() -> bool:
	if employment!="fedup" or h17_logs>=3:return false
	var before:=snapshot()
	if h17_logs==0 and egg=="dumpster":
		egg="inventory"
		sync_orbs()
	h17_logs+=1
	return commit_seasonal(before)

func terminate(reason:="ignored_calls") -> bool:
	if employment=="terminated":return false
	var before:=snapshot()
	employment="terminated";dismissal=reason;occupation="independent";vehicle_loans.clear()
	return commit_seasonal(before)

func deposit_uniform() -> bool:
	var before:=snapshot()
	if employment!="terminated" or uniform!="worn":return false
	uniform="dumpster";encounter_seen=true;return commit_seasonal(before)

func take_egg() -> bool:
	var before:=snapshot()
	if uniform!="dumpster" or egg!="dumpster":return false
	orbs.erase(EGG_ID);egg="inventory";encounter_seen=true;sync_orbs();return commit_seasonal(before)
