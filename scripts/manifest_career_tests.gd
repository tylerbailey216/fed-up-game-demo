extends Node
## Follow the public career across the farm vehicle scene change without real saves.
var game:Node
var failed:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		push_error("MANIFEST CAREER FAIL / "+label)
		failed=true

func frames(n:int) -> void:
	for i in n:await get_tree().physics_frame

func recover() -> void:
	var c:Node=game.cargo
	for at in c.hunt.sites:
		game.van.position=at-Vector3.UP*.7
		await frames(4)
	check(c.recovered==c.quota,"pickup quota")
	game.van.position=c.checkpoint_position+Vector3.UP*.1
	await frames(125)

func proceed() -> void:
	var report:Control=game.hud.get_node("DeliveryReport")
	check(report.visible and not report.replay.disabled,"report ready / "+game.incident.state)
	report.replay.pressed.emit()
	await frames(3)

func run(scene:Node) -> void:
	game=scene
	game.start_drive()
	await frames(18)
	var story:Node=game.incident
	var ledger:RefCounted=game.career.ledger
	await recover()
	check(game.van.dock_locked and story.state=="delivery","report holds dock")
	await proceed()
	check(story.state=="call","dispatch")
	story.advance();story.skip()
	check(story.recalling() and not game.van.dock_locked and not game.cargo.hunt.visible,"recall")
	game.van.position=story.target+Vector3(0,.1,5)
	await frames(460)
	check(story.state=="revealed","reveal")
	story.advance()
	await frames(110)
	check(ledger.egg=="inventory","intact original orb")
	await proceed()
	await recover()
	await proceed()
	for i in 3:
		story.ignore_call()
		await frames(6)
		check(story.state=="assignment" and game.cargo.hunt.visible,"assignment")
		if i==0:
			game.cargo.peak_damage=99
			var before:int=game.fleet.deliveries
			await recover()
			check(story.state=="assignment_failed" and game.fleet.deliveries==before,"reject failed shift")
			story.advance()
			await frames(6)
		await recover()
		await proceed()
	check(story.state=="disciplinary","review")
	story.skip();story.advance()
	await frames(10)
	check(game.cargo.on_foot and game.career.active() and not game.van.dock_locked,"on foot")
	check(ledger.deposit_uniform() and ledger.accept_civilian_job() and ledger.collect_civilian_parcel() and ledger.finish_civilian_job(),"market")
	check(ledger.accept_farm_job(),"loan")
	game.seasonal.reload_assignment()
	await frames(120)
	game=get_tree().current_scene
	check(game.vehicle_id=="turkey" and game.cargo.quota==1 and game.cargo.hunt.visible,"resume harvest")
	var deliveries:int=game.fleet.deliveries
	await recover()
	check(game.seasonal.completed() and game.fleet.deliveries==deliveries,"seasonal credit")
	check(game.career.ledger.money==25 and game.career.ledger.seasonal_receipts.size()==1 and not game.career.ledger.complete_farm_job(game.cargo.hunt.receipt),"single bonus")
	await proceed()
	check(game.van.active and not game.van.dock_locked and not game.cargo.hunt.visible,"return drive")
	game.van.position=game.seasonal.PARK
	game.van.speed=0
	game.cargo.toggle_foot()
	game.cargo.actor.position=game.seasonal.FARM+Vector3.UP*.2
	game.cargo.interact()
	check(game.seasonal.prompt=="return","inspect farm desk")
	game.seasonal.confirm()
	await frames(140)
	game=get_tree().current_scene
	check(game.cargo.on_foot and not game.seasonal.borrowed() and game.seasonal.completed() and not game.cargo.hunt.visible,"back on foot")
	if not failed:print("MANIFEST CAREER PASS")
	get_tree().quit(1 if failed else 0)
