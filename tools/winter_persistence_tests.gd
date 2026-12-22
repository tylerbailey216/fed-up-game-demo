extends SceneTree
## Headless, fixed 60 fps. Use a fresh fedup-persistence- profile only.
var g:Node
var failed:=false
const TITLE:="WINTER WONDERLAND"
func _initialize():call_deferred("run")
func frames(n:=40):
	for i in n:await physics_frame
func check(ok:bool,label:String):
	print("CHECK ",label," ",ok)
	if not ok:failed=true

func enter(gate:bool):
	if gate:
		g.start_drive()
		await frames()
		g.van.position=g.seasonal.WINTER_GATE
		g.van.speed=0
		check(g.gate_available(),"career gate available")
		g.flight_button.pressed.emit()
	else:g.archive.begin("winter")
	await frames()
	g=current_scene
	check(g.winter and g.practice.get("career_gate",false)==gate,"winter entry")
func dock(seconds:float,damage:=0.0):
	var hunt=g.cargo.hunt
	for i in 8:
		g.cargo.ledger.discover(i)
		check(hunt.collect(i),"secure "+str(i))
	g.cargo.arcade_run.elapsed=seconds
	g.cargo.arcade_run.energy_used=damage
	g.van.position=g.cargo.checkpoint_position+Vector3.UP*.1
	for i in 420:
		await physics_frame
		if g.cargo.complete:break
	await frames(70)
	check(g.cargo.complete and g.report.visible,"docked")
func leave():
	g.report.replay.pressed.emit()
	await frames()
	g=current_scene
	check(g.practice.is_empty() and g.menu.visible,"exit to career")

func run():
	if not "/fedup-persistence-" in OS.get_user_data_dir().replace("\\","/") or FileAccess.file_exists("user://fedup_career.cfg") or FileAccess.file_exists("user://fedup_fleet.cfg"):
		quit(2)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await frames()
	g=current_scene
	var l=g.career.ledger
	l.money=25
	l.contracts["test_keep"]=true
	l.save_progress()
	var path=l.path
	var original=FileAccess.get_file_as_bytes(path)
	check(not FileAccess.file_exists(g.fleet.path),"no fleet file")
	await enter(false)
	await dock(320,50.0)
	check(not g.archive.winter_paid and FileAccess.get_file_as_bytes(path)==original,"first archive score only")
	await leave()
	var first=g.fleet.recovery_records.get(TITLE,{})
	check(first.get("best")=="BRONZE" and first.get("fastest",0)>=320,"fresh score persists")
	await enter(true)
	var fleet_path=g.fleet.path
	g.fleet.path="user://missing/fleet.cfg"
	await dock(85)
	check(g.report.replay.text=="RETRY SAVE" and not g.archive.winter_paid,"failed score blocks reward")
	g.fleet.path=fleet_path
	g.career.ledger.path="user://missing/career.cfg"
	g.report.replay.pressed.emit()
	check(g.archive.winter_save_failed and FileAccess.get_file_as_bytes(path)==original,"failed career commit")
	g.career.ledger.path=path
	g.report.replay.pressed.emit()
	await frames(4)
	check(g.audio_manager.world_audio.cash.playing,"cash sound")
	check(g.archive.winter_paid and g.report.recovery_verdict().contains("$100"),"retry paid")
	check(g.archive.finish_winter(g.cargo.hunt.receipt) and g.career.ledger.money==125,"duplicate receipt")
	await leave()
	l=g.career.ledger
	check(g.start_button.text=="CONTINUE STORY","winter-only career")
	check(l.money==125 and l.seasonal_receipts.has(l.WINTER_JOB) and l.contracts.get("test_keep",false),"career reload")
	var best=g.fleet.recovery_records[TITLE].duplicate()
	check(best.best=="GOLD" and best.fastest<100,"improved score")
	await enter(true)
	await dock(450,20.0)
	check(not g.archive.winter_paid,"repeat gate unpaid")
	await leave()
	check(g.fleet.recovery_records[TITLE]==best,"slower replay keeps bests")
	await enter(false)
	await dock(50,50.0)
	check(g.cargo.hunt.receipt.medal=="BRONZE","faster lower medal")
	await leave()
	check(g.fleet.recovery_records[TITLE].fastest<60 and g.fleet.recovery_records[TITLE].best=="GOLD","archive improved time")
	check(g.career.ledger.money==125 and g.fleet.deliveries==0 and g.career.ledger.h17_logs==0 and g.incident.dispatch.ignores==0,"story isolated")
	print("WINTER PERSISTENCE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
