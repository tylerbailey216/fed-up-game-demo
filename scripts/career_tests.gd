extends Node
var failures:Array[String]=[]
func check(value:bool,message:String) -> void:
	if not value:failures.append(message);push_error("CAREER TEST FAIL: "+message)
func frames(count:int) -> void:
	for i in count:await get_tree().physics_frame
func run(game:Node) -> void:
	game.start_drive();await frames(6)
	var story:Node=game.career;var incident:Node=game.incident
	var access_key:=InputEventKey.new();access_key.keycode=KEY_I;access_key.pressed=true;Input.parse_input_event(access_key);await frames(3)
	check(story.prompt=="orb_inventory" and not story.primary.visible and story.dismiss.visible,"I opens a usable empty inventory directly from gameplay")
	access_key=InputEventKey.new();access_key.keycode=KEY_I;access_key.pressed=false;Input.parse_input_event(access_key)
	var select_button:=InputEventJoypadButton.new();select_button.button_index=JOY_BUTTON_BACK;select_button.pressed=true;Input.parse_input_event(select_button);await frames(3)
	check(not story.panel.visible,"Controller Select closes inventory directly")
	select_button=InputEventJoypadButton.new();select_button.button_index=JOY_BUTTON_BACK;select_button.pressed=false;Input.parse_input_event(select_button)
	game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.collision_layer=0;car.collision_mask=0;car.set_physics_process(false)
	for person in game.city_life.citizens:person.collision_layer=0;person.collision_mask=0;person.set_physics_process(false)
	var deliveries:int=game.fleet.deliveries
	game.cargo.complete=true;incident.dispatch.ignores=3;incident.dispatch.review_pending=true;incident.state="disciplinary";incident.line=2
	incident.advance();await frames(10)
	check(story.active() and game.cargo.on_foot and incident.state=="career_walk","Final review continues on foot without game over")
	check(not game.cargo.can_enter_truck() and game.fleet.deliveries==deliveries,"Company truck access ends without losing earned fleet progress")
	game.cargo.toggle_foot();check(game.cargo.on_foot,"Walking into truck cannot restore company access")
	var job:String=game.cargo.ledger.job_id;game.cargo.next_stage();check(game.cargo.ledger.job_id==job,"Replay cannot reset employment consequence")
	# Walk to the actual dumpster along the road. No arrival teleport or camera change.
	var driver:=preload("res://scripts/arcade_driving_tests.gd").new();add_child(driver)
	for target in [Vector3(35,0,51.5),Vector3(35,0,43.5)]:
		for frame in 1400:
			var delta:Vector3=target-game.cargo.actor.position
			if Vector2(delta.x,delta.z).length()<.6:break
			driver.point_stick(Vector2(delta.x,delta.z).normalized());await frames(1)
	driver.release();await frames(20)
	check(story.near_target(),"Worker can physically walk to reachable dumpster")
	var hint:Dictionary=preload("res://scripts/context_action.gd").current(game)
	check(story.prompt.is_empty() and hint.get("text","")=="RETURN UNIFORM" and hint.get("button","")=="exit","Approaching dumpster offers explicit inspect action without automatically opening it")
	story.interact();check(story.prompt=="uniform" and story.panel.visible,"Desktop/touch interaction opens uniform return")
	story.choose_primary();check(story.ledger.uniform=="dumpster" and game.cargo.actor.outfit=="civilian" and story.prompt=="egg","Returning uniform changes the existing character outfit")
	for direction in ["front","back","left","right"]:
		check(game.cargo.actor.frames["walk_"+direction].size()==12,"Civilian has twelve drawn frames: "+direction)
	story.choose_secondary();check(story.ledger.egg=="dumpster" and not story.panel.visible,"Leaving egg keeps it in the world and resumes exploration")
	story.interact();story.choose_primary();check(story.ledger.egg=="inventory" and story.ledger.uniform=="dumpster" and not story.egg_prop.visible,"Taking egg preserves stored uniform and unhatched identity")
	check(story.ledger.orb_count()==1,"First orb enters the inventory immediately even in a session without saving")
	check(not story.ledger.take_egg() and game.fleet.deliveries==deliveries,"Repeated pickup gives no duplicate egg or delivery credit")
	# Traverse the civilian job on foot using the same screen-relative input as gameplay.
	for destination in [story.shop_target+Vector3(0,0,1.5),story.parcel_target,story.shop_target+Vector3(0,0,1.5)]:
		for frame in 1000:
			var offset:Vector3=destination-game.cargo.actor.position
			if Vector2(offset.x,offset.z).length()<.6:break
			driver.point_stick(Vector2(offset.x,offset.z).normalized());await frames(1)
		driver.release();await frames(12)
		if destination==story.parcel_target:
			check(story.ledger.contracts.get("market_recovery","")=="carrying","Walk-over pickup secures independent parcel")
		else:
			story.interact();check(story.prompt=="civilian_job","Reachable shop opens independent work interaction")
			story.choose_primary()
		var guide:Dictionary=preload("res://scripts/player_guidance.gd").raw_step(game.cargo)
		check(guide.target==story.guidance_target(),"Career HUD and arrow share the current job objective")
		if story.ledger.contracts.get("market_recovery","")=="accepted":check(guide.target==story.parcel_target,"Accepted job guides to parcel rather than dumpster")
	check(story.ledger.money==25 and story.ledger.contracts.get("market_recovery","")=="completed","Civilian job pays exactly once")
	check(not story.ledger.finish_civilian_job() and game.fleet.deliveries==deliveries,"Civilian reward cannot duplicate or credit FedUp deliveries")
	check(not preload("res://scripts/player_guidance.gd").step(game.cargo).navigate,"Inventory guidance does not point at a misleading world destination")
	story.open_inventory();await frames(5)
	check(story.panel.visible and story.inventory_ui.card_buttons.size()==1 and not game.van.active and not game.cargo.actor.is_physics_processing(),"Inventory shows original card and suspends player controls")
	story.choose_secondary();check(story.inventory_ui.confirming and story.ledger.orb_count()==1,"Forfeit first press only opens confirmation")
	story.choose_primary();check(not story.inventory_ui.confirming and story.ledger.orb_count()==1,"Safe primary cancels forfeiture")
	var pad:=InputEventJoypadButton.new();pad.button_index=JOY_BUTTON_A;pad.pressed=true;Input.parse_input_event(pad);await frames(2)
	pad=InputEventJoypadButton.new();pad.button_index=JOY_BUTTON_A;pad.pressed=false;Input.parse_input_event(pad);await frames(2)
	check(story.ledger.original_equipped() and story.panel.visible,"Controller accept equips once and provides immediate visible feedback")
	pad=InputEventJoypadButton.new();pad.button_index=JOY_BUTTON_B;pad.pressed=true;Input.parse_input_event(pad);await frames(2)
	check(not story.panel.visible and game.cargo.actor.is_physics_processing(),"Controller back restores on-foot input")
	pad.pressed=false;Input.parse_input_event(pad)
	check(story.ledger.set_orb_equipped(true),"Owned orb can be equipped")
	check(story.guidance_target()==story.source_target,"Equipped orb leads to an unknown signal after paid job")
	story.ledger.set_orb_equipped(false)
	var worker:Node=game.cargo.actor;worker.mark_checkpoint();var safe:Vector3=worker.position
	worker.receive_vehicle_hit(worker.position-Vector3.RIGHT,5)
	check(worker.energy==75 and worker.hit_cooldown>0,"Vehicle impact drains bounded player energy")
	worker.receive_vehicle_hit(worker.position-Vector3.RIGHT,5)
	check(worker.energy==75,"Recovery cooldown prevents repeated contact drain")
	worker.position+=Vector3.RIGHT*3;worker.energy=10;worker.hit_cooldown=0;worker.receive_vehicle_hit(worker.position-Vector3.RIGHT,5)
	check(worker.energy==100 and worker.position.distance_to(safe)<.01 and story.ledger.money==25,"Empty energy returns to foot checkpoint without duplicating or losing rewards")
	story.ledger.set_orb_equipped(true)
	for destination in [Vector3(10,0,45),story.source_target+Vector3(0,0,-1.5)]:
		for frame in 1000:
			var offset:Vector3=destination-worker.position
			if Vector2(offset.x,offset.z).length()<.6:break
			driver.point_stick(Vector2(offset.x,offset.z).normalized());await frames(1)
		driver.release();await frames(12)
	check(story.nearby_interaction()=="source","Player physically walks from market to source without repositioning")
	story.interact();story.choose_primary()
	check(story.ledger.egg=="source" and not story.ledger.orb_equipped and story.objective().contains("DEMO STORY COMPLETE"),"Return finishes the new post-market objective and removes the effect")
	check(not story.ledger.vehicle_access("tank",true),"Qualification does not grant terminated worker company equipment")
	story.ledger.personal_vehicles.append("personal-test");check(story.ledger.vehicle_access("personal-test",false),"Personal ownership remains separate from employment")
	var store:=preload("res://scripts/career_state.gd").new();store.path="user://career_test.cfg";store.terminate();store.deposit_uniform();store.take_egg();store.accept_civilian_job();store.collect_civilian_parcel();store.finish_civilian_job()
	var loaded:=preload("res://scripts/career_state.gd").new();loaded.path=store.path;loaded.load_progress()
	check(loaded.employment=="terminated" and loaded.uniform=="dumpster" and loaded.egg=="inventory","Employment and both persistent objects survive save/load")
	check(loaded.money==25 and loaded.contracts.get("market_recovery","")=="completed" and not loaded.finish_civilian_job(),"Independent contract and reward receipt survive save/load")
	check(loaded.set_orb_equipped(true) and loaded.return_orb() and not loaded.orb_equipped and not loaded.return_orb(),"Source return removes orb effects once")
	loaded.save_progress();var returned:=preload("res://scripts/career_state.gd").new();returned.path=store.path;returned.load_progress()
	check(returned.egg=="source" and returned.contracts.get("orb_return","")=="completed","Returned orb stays returned across save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
	var temporary_save:="user://reset_regression_progress.cfg";var preferences:="user://reset_regression_preferences.cfg"
	for path in [temporary_save,preferences]:
		var file:=FileAccess.open(path,FileAccess.WRITE);file.store_string("regression fixture");file.close()
	check(game.erase_progress_paths([temporary_save])==OK and not FileAccess.file_exists(temporary_save) and FileAccess.file_exists(preferences),"Progress deletion clears only selected saves and preserves settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(preferences))
	game.confirm_new_game()
	var confirmation:ConfirmationDialog
	for child in game.get_children():
		if child is ConfirmationDialog:confirmation=child
	check(is_instance_valid(confirmation) and confirmation.visible,"Start over requires an explicit confirmation dialog")
	if is_instance_valid(confirmation):confirmation.queue_free()
	print("CAREER TEST PASS" if failures.is_empty() else "CAREER TEST FAIL: "+str(failures));get_tree().quit(0 if failures.is_empty() else 1)
