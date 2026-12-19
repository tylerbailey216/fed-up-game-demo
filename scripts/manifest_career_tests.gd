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

func click_button(button:Button) -> void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=button.get_global_rect().intersection(get_viewport().get_visible_rect()).get_center()
		event.global_position=event.position
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		game.get_viewport().push_input(event,true)
		await frames(2)

func proceed() -> void:
	var report:Control=game.hud.get_node("DeliveryReport")
	check(report.visible and not report.replay.disabled,"report ready / "+game.incident.state)
	await click_button(report.replay)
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
	story.advance()
	for line in story.conversation().size():story.advance()
	check(story.recalling() and not game.van.dock_locked and not game.cargo.hunt.visible,"recall")
	var credit:int=game.fleet.deliveries
	game.van.position=story.target+Vector3(0,.1,9)
	await frames(3)
	check(story.recalling() and not game.van.dock_locked,"outside recall zone")
	game.van.position=story.target+Vector3(0,.05,6)
	game.van.speed=15;game.van.planar_velocity=Vector3.FORWARD*15
	Input.action_press("arcade_gas")
	await frames(5)
	var parked:Transform3D=game.van.global_transform
	check(game.van.dock_locked and game.van.speed==0 and parked.origin.distance_to(story.target)<7,"moving recall auto-stop")
	game.cargo.interact();game.reset_van()
	game.van.position.x+=1;game.van.velocity=Vector3.RIGHT*10;game.van.yaw_rate=2
	await frames(455)
	Input.action_release("arcade_gas")
	check(game.van.global_transform.is_equal_approx(parked) and game.van.velocity==Vector3.ZERO and game.van.yaw_rate==0 and not game.cargo.on_foot,"recall holds through activation")
	check(story.state=="revealed","reveal")
	await click_button(story.panel.next)
	check(story.state=="report","clicked Store Orb / Log Signal")
	Input.action_press("arcade_gas")
	Input.action_press("ui_accept")
	await frames(110)
	var report:Control=game.hud.get_node("DeliveryReport")
	check(Input.is_action_pressed("ui_accept") and story.state=="report","held confirm cannot skip the report")
	check(report.visible and not report.replay.disabled and not report.garage.disabled,"signal report accepts pointer with held inputs")
	await click_button(report.garage)
	check(not game.driving and game.menu.visible,"signal report main menu")
	Input.action_release("arcade_gas")
	Input.action_release("ui_accept")
	game.start_drive()
	await frames(50)
	check(game.van.dock_locked and game.van.global_transform.is_equal_approx(parked) and game.fleet.deliveries==credit,"resume at signal without duplicate credit")
	check(ledger.egg=="inventory" and ledger.orb_count()==1 and story.tracking_signal(),"intact original orb")
	check(story.conversation()==story.FOLLOW_UP,"follow-up acknowledges stored orb")
	for down in [true,false]:
		var confirm:=InputEventJoypadButton.new()
		confirm.button_index=JOY_BUTTON_A
		confirm.pressed=down
		game.get_viewport().push_input(confirm,true)
		await frames(3)
	check(game.driving and game.van.active and not game.van.dock_locked and not game.cargo.complete and game.cargo.hunt.visible and game.cargo.recovered==0,"signal report next shift")
	await recover()
	await proceed()
	for i in 3:
		story.ignore_call()
		await frames(6)
		check(story.state=="assignment" and game.cargo.hunt.visible,"assignment")
		var hunt:Node=game.cargo.hunt
		check(hunt.mission==i+1 and hunt.sites.size()==8,"job selection")
		check(not story.dispatch.can_complete(),"no credit with missing cargo")
		var before:int=game.fleet.deliveries
		if i==0:
			game.cargo.damage_hit(1);game.cargo.damage_hit(1)
			story.dispatch.vehicles=7
		elif i==1:game.cargo.damage_hit(1)
		await recover()
		check(game.fleet.recovery_records.get(hunt.title(),{}).get("best")==hunt.receipt.get("medal"),"record by assignment")
		check(game.fleet.deliveries==before+1 and story.dispatch.history.back().get("medal")==["BRONZE","SILVER","GOLD"][i],"dock credit and medal %d" % i)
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
