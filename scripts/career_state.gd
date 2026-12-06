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

func load_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	if file.load(path)!=OK:return
	employment=str(file.get_value("career","employment","fedup"))
	uniform=str(file.get_value("objects",UNIFORM_ID,"worn"))
	egg=str(file.get_value("objects",EGG_ID,"dumpster"))
	encounter_seen=bool(file.get_value("career","encounter_seen",false))
	if employment not in ["fedup","terminated"]:employment="fedup"
	if uniform not in ["worn","dumpster"]:uniform="worn"
	if egg not in ["dumpster","inventory"]:egg="dumpster"

func save_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	file.set_value("career","schema",1);file.set_value("career","employment",employment)
	file.set_value("career","encounter_seen",encounter_seen)
	file.set_value("objects",UNIFORM_ID,uniform);file.set_value("objects",EGG_ID,egg)
	var error:=file.save(path+".tmp")
	if error==OK:error=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
	if error!=OK:push_error("Career preview save failed: "+str(error))

func terminate() -> bool:
	if employment=="terminated":return false
	employment="terminated";save_progress();return true

func deposit_uniform() -> bool:
	if employment!="terminated" or uniform!="worn":return false
	uniform="dumpster";encounter_seen=true;save_progress();return true

func take_egg() -> bool:
	if uniform!="dumpster" or egg!="dumpster":return false
	egg="inventory";encounter_seen=true;save_progress();return true
