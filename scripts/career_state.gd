extends RefCounted
## Small persistent story ledger, not a complete career/economy simulator.
const EGG_ID="dumpster-egg-001"
const UNIFORM_ID="driver-uniform-001"
var path:="user://fedup_career_preview.cfg"
var persistent:=true
var employment:="fedup"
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

func set_orb_equipped(value:bool) -> bool:
	if egg!="inventory":return false
	orb_equipped=value;save_progress();return true

func forfeit_orb() -> bool:
	if egg!="inventory":return false
	egg="dumpster";orb_equipped=false;save_progress();return true

func return_orb() -> bool:
	if egg!="inventory" or contracts.get("market_recovery","")!="completed":return false
	egg="source";orb_equipped=false;contracts["orb_return"]="completed";save_progress();return true

func vehicle_access(id:String,qualified:bool) -> bool:
	return personal_vehicles.has(id) or vehicle_loans.has(id) or (employment=="fedup" and qualified)

func accept_civilian_job() -> bool:
	if employment!="terminated" or uniform!="dumpster" or contracts.has("market_recovery"):return false
	contracts["market_recovery"]="accepted";occupation="independent_courier"
	if not contacts.has("market_shop"):contacts.append("market_shop")
	save_progress();return true

func collect_civilian_parcel() -> bool:
	if contracts.get("market_recovery","")!="accepted":return false
	contracts["market_recovery"]="carrying";save_progress();return true

func finish_civilian_job() -> bool:
	if contracts.get("market_recovery","")!="carrying" or reward_receipts.has("market_recovery"):return false
	contracts["market_recovery"]="completed";reward_receipts.append("market_recovery");money+=25
	occupation="independent";save_progress();return true

func load_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	if file.load(path)!=OK:return
	employment=str(file.get_value("career","employment","fedup"))
	uniform=str(file.get_value("objects",UNIFORM_ID,"worn"))
	egg=str(file.get_value("objects",EGG_ID,"dumpster"))
	orb_equipped=bool(file.get_value("objects","orb_equipped",false)) and egg=="inventory"
	encounter_seen=bool(file.get_value("career","encounter_seen",false))
	if employment not in ["fedup","terminated"]:employment="fedup"
	if uniform not in ["worn","dumpster"]:uniform="worn"
	if egg not in ["dumpster","inventory","source"]:egg="dumpster"
	occupation=str(file.get_value("profile","occupation","independent" if employment=="terminated" else "delivery_driver"))
	money=maxi(0,int(file.get_value("profile","money",0)))
	contacts=file.get_value("profile","contacts",[]);contracts=file.get_value("profile","contracts",{})
	reward_receipts=file.get_value("profile","reward_receipts",[])
	qualifications=file.get_value("access","qualifications",[]);personal_vehicles=file.get_value("access","personal_vehicles",[])
	vehicle_loans=file.get_value("access","vehicle_loans",{})

func save_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	file.set_value("career","schema",2);file.set_value("career","employment",employment)
	file.set_value("career","encounter_seen",encounter_seen)
	file.set_value("objects",UNIFORM_ID,uniform);file.set_value("objects",EGG_ID,egg)
	file.set_value("objects","orb_equipped",orb_equipped)
	file.set_value("profile","occupation",occupation);file.set_value("profile","money",money)
	file.set_value("profile","contacts",contacts);file.set_value("profile","contracts",contracts)
	file.set_value("profile","reward_receipts",reward_receipts)
	file.set_value("access","qualifications",qualifications);file.set_value("access","personal_vehicles",personal_vehicles)
	file.set_value("access","vehicle_loans",vehicle_loans)
	var error:=file.save(path+".tmp")
	if error==OK:error=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
	if error!=OK:push_error("Career preview save failed: "+str(error))

func terminate() -> bool:
	if employment=="terminated":return false
	employment="terminated";occupation="independent";vehicle_loans.clear();save_progress();return true

func deposit_uniform() -> bool:
	if employment!="terminated" or uniform!="worn":return false
	uniform="dumpster";encounter_seen=true;save_progress();return true

func take_egg() -> bool:
	if uniform!="dumpster" or egg!="dumpster":return false
	egg="inventory";encounter_seen=true;save_progress();return true
