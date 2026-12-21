extends SceneTree
## Run headless --fixed-fps 60 --script tools/campaign_persistence_tests.gd
## with APPDATA/LOCALAPPDATA (XDG_DATA_HOME on Linux) set to a fresh
## temporary profile named fedup-persistence-<unique>. Never use player files.
var g:Node
func _initialize():call_deferred("run")
func wait_frames():
	for i in 12:await physics_frame
func boot(label:String):
	if g:reload_current_scene()
	else:change_scene_to_file("res://scenes/main.tscn")
	await wait_frames()
	g=current_scene
	g.start_drive()
	await wait_frames()
	print("Reloaded ",label)
func dock():
	for at in g.cargo.hunt.sites:
		g.van.position=at-Vector3.UP*.7
		for i in 5:await physics_frame
	g.van.position=g.cargo.checkpoint_position+Vector3.UP*.1
	for i in 420:
		await physics_frame
		if g.cargo.complete:break
	check(g.cargo.complete,"dock "+g.cargo.hunt.title())
var failed:=false
func check(value:bool,label:String):
	print("CHECK ",label," ",value)
	if not value:failed=true
func run():
	if not "/fedup-persistence-" in OS.get_user_data_dir().replace("\\","/") or FileAccess.file_exists("user://fedup_career.cfg") or FileAccess.file_exists("user://fedup_fleet.cfg") or FileAccess.file_exists("user://fedup_dispatch.cfg"):
		push_error("Use a new temporary fedup-persistence- profile.")
		quit(2)
		return
	var old:=ConfigFile.new()
	old.set_value("dispatch","ignores",0)
	old.save("user://fedup_dispatch.cfg")
	await boot("fresh")
	var path=g.incident.dispatch.path
	g.incident.dispatch.path="user://missing/dispatch.cfg"
	await dock()
	await wait_frames()
	check(g.incident.dispatch.dock_failed and g.fleet.deliveries==0 and g.report.replay.text=="RETRY SAVE","write failure blocks credit")
	g.incident.dispatch.path=path
	var fleet_path=g.fleet.path
	g.fleet.path="user://missing/fleet.cfg"
	g.report.replay.pressed.emit()
	check(g.incident.dispatch.dock_failed and g.fleet.deliveries==0 and g.fleet.receipts.is_empty(),"split write rollback")
	g.fleet.path=fleet_path
	await boot("journal recovery")
	var job=g.cargo.ledger.job_id
	check(g.cargo.complete and g.cargo.recovered==8 and g.fleet.deliveries==1 and g.van.dock_locked,"recovered single credit")
	await boot("report")
	check(g.fleet.deliveries==1 and g.cargo.ledger.job_id==job and g.report.visible,"report restart")
	g.incident.begin_call()
	await boot("call")
	check(g.incident.state=="call" and not g.incident.answered,"unresolved choice")
	g.incident.dispatch.path="user://missing/test.cfg"
	g.incident.ignore_call()
	check(g.incident.state=="call" and g.incident.dispatch.ignores==0 and g.incident.save_failed,"failed ignore")
	g.incident.dispatch.path=path
	g.incident.ignore_call()
	await boot("ignored")
	check(g.incident.state=="assignment" and g.cargo.hunt.mission==1 and g.incident.dispatch.ignores==1,"ignored assignment")
	await dock()
	await boot("cleanup docked")
	check(g.cargo.complete and g.cargo.hunt.mission==1 and g.fleet.deliveries==2 and g.incident.dispatch.history.back().result=="passed","ignored job report")
	g.incident.begin_call()
	g.incident.advance()
	g.incident.advance()
	await boot("answered")
	check(g.incident.answered and g.incident.line==1 and g.incident.state=="call","line restored")
	g.incident.skip()
	await boot("recall")
	check(g.incident.state=="recall" and not g.van.dock_locked and not g.cargo.hunt.visible,"cooperative decision")
	g.van.position=g.incident.target+Vector3.UP*.12
	for i in 60:await physics_frame
	check(g.incident.state=="hatching","activation")
	for i in g.incident.page_count():g.incident.advance()
	var l=g.career.ledger
	var career_path=l.path
	l.path="user://missing/ledger.cfg"
	g.incident.advance()
	check(g.incident.state=="revealed" and l.h17_logs==0 and l.orb_count()==0,"failed evidence rollback")
	l.path=career_path
	g.incident.advance()
	await boot("logged")
	check(g.cargo.hunt.mission==4 and g.career.ledger.h17_logs==1 and g.career.ledger.orb_count()==1 and g.fleet.deliveries==2,"logged once")
	l=g.career.ledger
	l.terminate()
	l.path="user://missing/ledger.cfg"
	check(not l.deposit_uniform() and l.uniform=="worn","uniform failed")
	l.path=career_path
	check(l.deposit_uniform() and l.accept_civilian_job() and l.collect_civilian_parcel(),"restored storage")
	l.path="user://missing/ledger.cfg"
	check(not l.finish_civilian_job() and l.money==0 and l.reward_receipts.is_empty() and l.contracts.market_recovery=="carrying","unpaid rollback")
	l.path=career_path
	check(l.finish_civilian_job() and not l.finish_civilian_job() and l.money==25,"retry paid once")
	await boot("saved")
	check(g.career.ledger.money==25 and g.career.ledger.reward_receipts.size()==1,"reload payment")
	l=g.career.ledger
	var stable=l.snapshot()
	l.path="user://missing/flags.cfg"
	check(not l.return_orb() and not l.forfeit_orb() and not l.set_orb_equipped(true) and not l.accept_farm_job() and stable==l.snapshot(),"failed unlocks and orb actions")
	l.path=career_path
	var before_dispatch=FileAccess.get_file_as_bytes(path)
	var before_delivery=g.fleet.deliveries
	g.archive.begin("1")
	await wait_frames()
	g=current_scene
	check(not g.career.ledger.persistent and not g.fleet.persistent and not g.incident.dispatch.persistent,"archive isolated")
	g.incident.dispatch.save_progress()
	g.career.ledger.save_progress()
	g.archive.leave()
	await wait_frames()
	g=current_scene
	check(g.fleet.deliveries==before_delivery and g.career.ledger.money==25 and FileAccess.get_file_as_bytes(path)==before_dispatch,"archive exit")
	# A pre-journal profile with a pending review retains the old resume path.
	var review:=ConfigFile.new()
	review.set_value("dispatch","review_pending",true)
	review.set_value("dispatch","ignores",3)
	review.save(path)
	var original:=ConfigFile.new()
	original.set_value("objects",l.EGG_ID,"inventory")
	original.save(career_path)
	await boot("legacy review")
	check(g.incident.state=="disciplinary" and g.career.ledger.h17_logs==1 and g.career.ledger.orb_count()==1,"legacy saves")
	g.incident.skip()
	g.career.ledger.path="user://missing/termination.cfg"
	g.incident.advance()
	check(g.incident.save_failed and g.incident.state=="disciplinary" and not g.career.active(),"failed review retains decision")
	g.career.ledger.path=career_path
	g.incident.advance()
	await boot("review committed")
	check(g.career.active() and g.cargo.on_foot and not g.incident.dispatch.review_pending,"dismissal retry")
	print("PERSISTENCE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)