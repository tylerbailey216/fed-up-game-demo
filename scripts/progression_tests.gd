extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("PROGRESSION TEST FAIL: "+message)
func fresh() -> RefCounted:
	var p:=preload("res://scripts/fleet_progress.gd").new();p.persistent=false;p.opportunities_enabled=true;return p
func run(game:Node) -> void:
	var p:=fresh()
	check(p.access_state("semi")=="undiscovered" and not p.choose("semi"),"New career cannot select semi")
	check(not p.start_trial("semi","freight_orientation") and not p.accept_contract("heavy_freight"),"Cannot bypass discovery")
	check(p.award({"job_id":"intro","packages":12}),"Intro receipt")
	check(p.access_state("semi")=="discovered" and not p.unlocked("semi"),"One delivery discovers without ownership")
	check(not p.start_trial("semi","unrelated") and p.start_trial("semi","freight_orientation"),"Trial restricted to configured assignment")
	check(p.access_state("semi")=="trial" and p.can_use("semi","freight_orientation") and not p.can_use("semi","other") and not p.choose("semi"),"Trial never becomes global garage access")
	p.end_trial();check(p.access_state("semi")=="discovered","Trial ends without ownership")
	check(p.accept_contract("heavy_freight") and not p.accept_contract("heavy_freight"),"Contract accepts once")
	check(not p.finish_contract("uncredited","truck",0,0,true),"Uncredited run cannot qualify")
	p.award({"job_id":"bad","packages":12});check(not p.finish_contract("bad","truck",0,1,true) and not p.unlocked("semi"),"Missed throw fails safely")
	check(p.accept_contract("heavy_freight"),"Retry is available")
	p.award({"job_id":"damaged","packages":12});check(not p.finish_contract("damaged","truck",44,0,true),"Damaged run fails")
	p.accept_contract("heavy_freight");p.award({"job_id":"qualified","packages":12})
	check(p.finish_contract("qualified","truck",20,0,true) and p.choose("semi"),"Valid standard-truck qualification owns semi")
	check(not p.finish_contract("qualified","truck",0,0,true) and not p.award({"job_id":"qualified","packages":12}),"Replay cannot duplicate receipt or qualification")
	check(p.unlocked("tank") and not p.unlocked("sleigh") and p.unlocked("turkey"),"Other thresholds remain unchanged")
	# Data-driven facts can qualify in different orders, without a fixed chain.
	p.opportunities["test"]={"vehicle":"sleigh","discover":[{"type":"discovery","id":"holiday"}],"unlock":[{"type":"story","id":"north"},{"type":"skill","id":"precision"}]}
	p.record_fact("skill","precision");p.record_fact("discovery","holiday");p.record_fact("story","north")
	check(p.unlocked("sleigh") and not p.record_fact("story","north"),"Independent event conditions are idempotent")
	p.persistent=true;p.path="user://progression_v2_test.cfg";p.save_progress()
	var saved:=fresh();saved.persistent=true;saved.path=p.path;saved.load_progress()
	check(saved.unlocked("semi") and saved.completed_contracts.has("heavy_freight") and saved.contract_jobs.has("qualified"),"Qualified ownership survives V2 save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.path))
	for count in [0,1,3,5]:
		var path:="user://progression_migration_test.cfg"
		var cfg:=ConfigFile.new();cfg.set_value("progress","deliveries",count);cfg.set_value("progress","vehicle","semi" if count>0 else "truck");cfg.set_value("progress","receipts",["legacy"]);cfg.save(path)
		var migrated:=fresh();migrated.persistent=true;migrated.path=path;migrated.load_progress()
		for v in migrated.catalog:check(migrated.unlocked(v.id)==(count>=int(v.deliveries)),"Legacy ownership preserved: "+str(v.id))
		migrated.start_trial("semi","freight_orientation");migrated.save_progress()
		var restored:=fresh();restored.persistent=true;restored.path=path;restored.load_progress()
		check(restored.deliveries==count and restored.unlocked("turkey") and restored.trial_vehicle.is_empty() and restored.receipts.has("legacy"),"V2 reload retains progress; trials expire")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Test the same runtime completion hook used by the actual collection bay.
	game.fleet.award({"job_id":"discovery-fixture","packages":12});game.fleet.accept_contract("heavy_freight")
	check(game.fleet.active_contract=="heavy_freight","Runtime contract accepted")
	game.fleet.finish_contract("not-receipted","truck",0,0,true)
	check(game.fleet.active_contract=="heavy_freight","Premature completion preserves active contract")
	game.garage.inspect("semi");check(game.garage.confirm.disabled,"Garage cannot depart in unowned semi")
	check(game.garage.contract_button.disabled,"Active contract cannot be stacked")
	game.package_prototype=true
	game.package_launch=preload("res://scripts/package_launch_prototype.gd").new();game.package_launch.game=game;game.add_child(game.package_launch)
	game.start_drive();game.van.position=Vector3(2,.2,51.5);game.van.speed=0;game.van.velocity=Vector3.ZERO
	for frame in 60:await get_tree().physics_frame
	game.cargo.toggle_foot();game.package_launch.begin_aim();game.package_launch.launch()
	for frame in 180:await get_tree().physics_frame
	check(game.cargo.ledger.manifest[0]=="delivered","Real parcel lands before qualification")
	game.cargo.toggle_foot();game.cargo.arcade_run.route_index=game.highway.route_points.size()
	game.van.position=game.cargo.checkpoint_position+Vector3.UP*.1;game.van.speed=0;game.van.velocity=Vector3.ZERO
	for frame in 160:await get_tree().physics_frame
	check(game.cargo.complete and game.fleet.unlocked("semi") and game.fleet.completed_contracts.has("heavy_freight"),"Actual collection-bay receipt qualifies once")
	if failures.is_empty():print("PROGRESSION TEST PASS / discovery, mission-scoped trials, contracts, replay, migration, save/load and garage")
	await game.quit_demo(0 if failures.is_empty() else 1)
