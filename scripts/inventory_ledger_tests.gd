extends SceneTree
var failures:Array[String]=[]
func check(value:bool,label:String) -> void:
	if not value:failures.append(label);push_error(label)
func _initialize() -> void:
	for screen in [Vector2(390,680),Vector2(844,390),Vector2(768,1024),Vector2(1280,720)]:
		var height:float=screen.y*720/screen.x
		var layout:=preload("res://scripts/hud_layout.gd")
		var regions:Dictionary=layout.regions(height,true)
		regions["gas"]=Rect2(590,height-140,112,60) if layout.wide(height) else Rect2(594,height-198,108,88)
		regions["brake"]=Rect2(590,height-72,112,60) if layout.wide(height) else Rect2(594,height-102,108,88)
		check(Rect2(0,0,720,height).encloses(regions.inventory),"Inventory control stays inside screen: "+str(screen))
		for key in regions:
			if key!="inventory":check(not regions.inventory.intersects(regions[key]),"Inventory avoids control "+key+str(screen))
	var store:=preload("res://scripts/career_state.gd").new();store.path="user://inventory_ui_test.cfg"
	var legacy:=ConfigFile.new();legacy.set_value("career","schema",2);legacy.set_value("objects",store.EGG_ID,"inventory");legacy.set_value("objects","orb_equipped",true);legacy.save(store.path)
	store.load_progress();check(store.original_equipped() and store.orb_count()==1,"Legacy disk save migrates without duplicate item")
	store.employment="terminated";store.uniform="dumpster";store.egg="inventory";store.orb_equipped=true;store.sync_orbs()
	check(store.original_equipped(),"Legacy original boolean migrates into item state")
	store.contracts["market_recovery"]="completed";check(store.accept_farm_job(),"Farm job accepted")
	var receipt:={"job_id":store.FARM_JOB,"packages":1}
	check(store.complete_farm_job(receipt),"One seasonal reward")
	var bonus:String=store.available_orb_id();store.set_orb_equipped(true);store.select_orb(store.EGG_ID)
	check(store.equipped_orb_id()==bonus and not store.original_equipped(),"Browsing original preserves equipped bonus and story signal")
	store.set_orb_equipped(false);check(store.equipped_orb_id()==bonus,"Storing selected stored item preserves active bonus")
	store.return_orb();check(store.equipped_orb_id()==bonus and store.egg=="source","Original return preserves bonus equipment")
	store.save_progress();var loaded:=preload("res://scripts/career_state.gd").new();loaded.path=store.path;loaded.load_progress()
	check(loaded.equipped_orb_id()==bonus and loaded.orb_equipped,"Bonus equipment survives reload with original returned")
	check(not loaded.complete_farm_job(receipt) and loaded.seasonal_receipts.size()==1,"Reward receipt prevents duplicate")
	loaded.select_orb(bonus);loaded.forfeit_orb();check(loaded.orb_count()==0 and not loaded.orb_equipped,"Forfeit removes effects and ownership")
	check(not loaded.complete_farm_job(receipt),"Forfeiture cannot regenerate unique reward")
	var recovered:=preload("res://scripts/career_state.gd").new();recovered.persistent=false;recovered.uniform="dumpster";recovered.egg="inventory";recovered.sync_orbs();recovered.forfeit_orb()
	check(recovered.egg=="dumpster" and recovered.take_egg() and recovered.orb_count()==1,"Original forfeiture retains existing world recovery")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
	print("INVENTORY LEDGER ","PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
