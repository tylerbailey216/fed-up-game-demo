extends RefCounted
## Encounter receipts are independent of delivery receipts and vehicle ownership.
var path:="user://fedup_prestige.cfg"
var persistent:=true
var receipts:Dictionary={}
var prestige:=0
func load_progress() -> void:
	if not persistent:return
	var file:=ConfigFile.new()
	if file.load(path)!=OK:return
	var saved:Variant=file.get_value("prestige","encounters",{})
	if saved is Dictionary:receipts=saved
	prestige=receipts.size()
func award(encounter_id:String) -> bool:
	if encounter_id.is_empty() or receipts.has(encounter_id):return false
	receipts[encounter_id]=true;prestige=receipts.size()
	if persistent:
		var file:=ConfigFile.new();file.set_value("prestige","encounters",receipts)
		var error:=file.save(path+".tmp")
		if error==OK:error=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
		if error!=OK:push_error("Prestige save failed: "+str(error))
	return true
func opportunity() -> String:
	return "SPECIALIST CONTACT DISCOVERED / Future assignments are not yet playable" if prestige>0 else "Contain an elemental incident to attract specialist contacts"
