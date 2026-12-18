extends Node
var failures:Array=[]
func check(value:bool,text:String) -> void:
	if not value:failures.append(text);push_error("SEASONAL TEST FAIL: "+text)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func walk(game:Node,driver:Node,to:Vector3) -> void:
	for i in 2200:
		var delta:Vector3=to-game.cargo.actor.position
		if Vector2(delta.x,delta.z).length()<.6:break
		driver.point_stick(Vector2(delta.x,delta.z).normalized());await frames(1)
	driver.release();await frames(10)
	check(game.cargo.actor.position.distance_to(to)<1.5,"Worker physically reaches "+str(to))
func drive(game:Node,driver:Node,to:Vector3) -> void:
	Input.action_press("arcade_gas",.65)
	for i in 2400:
		var delta:Vector3=to-game.van.position
		if Vector2(delta.x,delta.z).length()<2:break
		driver.point_stick(Vector2(delta.x,delta.z).normalized());await frames(1)
	Input.action_release("arcade_gas");Input.action_press("arcade_brake");await frames(45);driver.release();Input.action_release("arcade_brake")
	print("FARM DRIVE / target=",to," actual=",game.van.position," foot=",game.cargo.on_foot)
	check(game.van.position.distance_to(to)<5,"Borrowed turkey physically drives to "+str(to))
func run(game:Node) -> void:
	await frames(25)
	var phase:=int(get_tree().get_meta("farm_test_phase",0));var farm:Node=game.seasonal;var ledger:RefCounted=game.career.ledger
	var driver:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driver)
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.linear_velocity=Vector3.ZERO
	if phase==0:
		check(game.vehicle_id=="truck" and not game.garage.visible,"Career opening assigns starter van without vehicle selection")
		ledger.employment="terminated";ledger.uniform="dumpster";ledger.egg="source";ledger.contracts["market_recovery"]="completed";ledger.money=25
		game.start_drive();game.career.begin_on_foot();await frames(10)
		for to in [Vector3(-46,0,65),Vector3(-46,0,85),farm.FARM+Vector3(0,0,-1.5)]:await walk(game,driver,to)
		check(farm.nearby(),"Farm offer is reachable on foot")
		farm.interact();check(farm.prompt=="offer","Inspect opens explicit farm offer")
		for child in game.get_children():
			if child.get_script()==preload("res://scripts/gamepad_input.gd"):
				child.using_pad=true;child.focus_menu();check(game.get_viewport().gui_get_focus_owner()==farm.primary,"Controller focuses the farm accept action")
		var back:=InputEventJoypadButton.new();back.button_index=JOY_BUTTON_B;back.pressed=true;Input.parse_input_event(back);await frames(2)
		check(not farm.panel.visible and not farm.borrowed(),"Controller cancel closes offer without accepting a loan")
		back=InputEventJoypadButton.new();back.button_index=JOY_BUTTON_B;back.pressed=false;Input.parse_input_event(back)
		farm.interact()
		if not failures.is_empty():await finish(game);return
		get_tree().set_meta("farm_test_phase",1);farm.confirm();return
	if phase==1:
		check(game.vehicle_id=="turkey" and farm.borrowed() and not game.cargo.on_foot,"Accepted job reloads assigned turkey and valid temporary loan")
		check(not ledger.personal_vehicles.has("turkey") and ledger.money==25,"Loan is separate from ownership and money")
		check(not farm.consignment.hand_over(0,"wrong-address") and not ledger.complete_farm_job({"job_id":"wrong","packages":1}),"Wrong address and wrong assignment cannot credit a harvest reward")
		for to in [Vector3(-46,0,85),Vector3(-46,0,51.5),Vector3(-12,0,51.5)]:await drive(game,driver,to)
		check(preload("res://scripts/context_action.gd").current(game).get("text","")=="EXIT TURKEY","Arrival highlights dismounting before walking to the harvest desk")
		game.cargo.interact();await frames(10);await walk(game,driver,farm.STALL)
		farm.interact();farm.confirm();await frames(5)
		check(farm.completed() and ledger.seasonal_receipts.size()==1 and ledger.orb_count()==1,"Valid handoff grants exactly one persistent seasonal orb")
		check(not ledger.complete_farm_job(farm.receipt) and not ledger.complete_farm_job({"job_id":"wrong","packages":1}),"Duplicate and wrong-job receipts grant no rewards")
		check(ledger.set_orb_equipped(true),"Seasonal orb supports existing equipment effect")
		await walk(game,driver,game.van.position+Vector3(0,0,3));game.cargo.interact();await frames(8)
		check(not game.cargo.on_foot,"Borrowed turkey can be remounted after handoff")
		for to in [Vector3(-46,0,51.5),Vector3(-46,0,85),Vector3(-104,0,85)]:await drive(game,driver,to)
		check(preload("res://scripts/context_action.gd").current(game).get("text","")=="EXIT TURKEY","Returning the borrowed vehicle highlights dismounting before the farm desk")
		game.cargo.interact();await frames(8);await walk(game,driver,farm.FARM)
		check(farm.nearby(),"Farm return desk remains reachable beside borrowed vehicle")
		farm.interact()
		if not failures.is_empty():await finish(game);return
		get_tree().set_meta("farm_test_phase",2);farm.close();farm.reload_assignment();return
	if phase==2:
		check(farm.borrowed() and farm.completed() and farm.route==farm.points().size(),"Completed loan resumes at farm with return-desk guidance instead of a new outbound trip")
		game.cargo.interact();await frames(8);await walk(game,driver,farm.FARM)
		farm.interact();get_tree().set_meta("farm_test_phase",3);farm.confirm();return
	check(not farm.borrowed() and farm.completed() and game.cargo.on_foot and ledger.orb_count()==1,"Return reloads on foot and preserves the single orb reward")
	var guide:Dictionary=preload("res://scripts/player_guidance.gd").step(game.cargo)
	check(not guide.navigate and str(guide.text).begins_with("FARM CONTRACT COMPLETE /"),"Completed farm does not route back to the desk")
	check(not farm.marker.visible,"No extra floating marker after returning the loan")
	check(not ledger.accept_farm_job(),"Completed unique contract cannot be farmed for more orbs")
	var store:=preload("res://scripts/career_state.gd").new();store.path="user://seasonal_test.cfg";store.restore(ledger.snapshot());store.save_progress()
	var loaded:=preload("res://scripts/career_state.gd").new();loaded.path=store.path;loaded.load_progress()
	check(loaded.seasonal_receipts.size()==1 and loaded.orb_count()==1 and not loaded.vehicle_loans.has("turkey"),"Reward and returned loan survive disk save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path));await finish(game)
func finish(game:Node) -> void:
	print("SEASONAL TEST PASS" if failures.is_empty() else "SEASONAL TEST FAIL: "+str(failures));await game.quit_demo(0 if failures.is_empty() else 1)
