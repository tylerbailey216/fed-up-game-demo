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
	var before:int=game.fleet.deliveries
	check(c.quota==(1 if c.hunt.harvest else 8),"assignment quota")
	for at in c.hunt.sites:
		check(is_equal_approx(at.y,.78),"ground-level manifest")
		game.van.position=at-Vector3.UP*.7
		await frames(4)
		check(not c.on_foot,"vehicle pickup")
	check(c.recovered==c.quota and c.ledger.aboard()==c.quota,"pickup quota")
	game.van.position=c.checkpoint_position+Vector3.UP*.1
	for tick in 420:
		await frames(1)
		if c.complete:break
	check(c.hunt.receipt.get("packages")==c.quota and not c.on_foot,"vehicle-only dock receipt")
	if not c.hunt.harvest:check(game.fleet.deliveries==before+1,"one recovery credit")
	check(c.complete,"dock "+str(c.hunt.mission)+" / "+str(c.hunt.hold)+" / "+str(game.van.position))
	await frames(75)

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
	if "--cooperate" in OS.get_cmdline_user_args():
		var clock_node:Node=game.town_clock
		var van:Node=game.van
		clock_node.set_hour(22)
		var alien:Node=game.city_life.citizens[4]
		van.position=Vector3(0,.12,10)
		alien.position=van.position+Vector3.RIGHT*5
		await frames(90)
		check(clock_node.crowd>0 and game.cargo.damage>0 and clock_node.mobility<1,"van impeded")
		game.cargo.damage=99.99
		await frames(8)
		check(game.caught and get_tree().paused,"van shadow capture")
		await frames(205)
		game=get_tree().current_scene
		check(game.menu.visible and not game.driving,"caught returns to menu")
		game.start_drive()
		await frames(18)
		story=game.incident
		ledger=game.career.ledger
	var morning:float=game.town_clock.hour
	await frames(12)
	check(game.town_clock.hour>morning,"Time advances before any orb contact")
	await recover()
	check(game.van.dock_locked and story.state=="delivery","report holds dock")
	await proceed()
	check(story.state=="call","dispatch")
	var defiant:bool="--defiant" in OS.get_cmdline_user_args()
	if not defiant:await first_signal(story,ledger)
	var cooperative:bool="--cooperate" in OS.get_cmdline_user_args()
	if cooperative:
		await investigate()
		story=game.incident
		ledger=game.career.ledger
	else:
		if not defiant:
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
		# Reproduce a looping skid carried into the company van handoff.
		game.van.tire_squeal=1.0
		game.audio_manager.players["tire_squeal"].play()
		story.skip();story.advance()
	check(ledger.dismissal==("h17_audit" if cooperative else "ignored_calls"),"dismissal reason")
	await frames(10)
	check(game.cargo.on_foot and game.career.active() and not game.van.dock_locked,"on foot")
	check(game.van.tire_squeal==0 and not game.audio_manager.players["tire_squeal"].playing,"van skid stops before uniform return")
	check(ledger.deposit_uniform(),"return uniform")
	if defiant:
		check(ledger.h17_logs==0 and ledger.egg=="dumpster" and ledger.take_egg(),"find the original at the dumpster")
	check(ledger.accept_civilian_job() and ledger.collect_civilian_parcel() and ledger.finish_civilian_job(),"market")
	check(ledger.accept_farm_job(),"loan")
	game.seasonal.reload_assignment()
	await frames(120)
	game=get_tree().current_scene
	check(game.vehicle_id=="turkey" and game.cargo.quota==1 and game.cargo.hunt.visible,"resume harvest")
	var music:AudioStreamPlayer=game.audio_manager.mount_theme
	check(music.playing and music.stream.loop and music.stream.resource_path.ends_with("chicken_run.mp3"),"Gobble Express theme")
	if cooperative:
		var start:Vector3=game.van.position
		var peak:=0.0
		var prints:int=game.tire_marks.emitted
		var jumped:=false
		Input.action_press("arcade_gas")
		for tick in 175:
			await frames(1)
			peak=maxf(peak,game.van.position.y-start.y)
			if game.van.arcade_drive.floating:jumped=true
		Input.action_release("arcade_gas")
		print("Turkey rise ",peak," marks ",game.tire_marks.emitted-prints)
		check(jumped and peak>2 and peak<4 and game.van.is_on_floor(),"hop and settle")
		check(game.tire_marks.emitted>prints and game.vehicle_visuals.fan!=null,"footprints and fan")
		game.van.position=start
		game.van.speed=0
		game.van.planar_velocity=Vector3.ZERO
		game.van.velocity=Vector3.ZERO
		await frames(12)
	var deliveries:int=game.fleet.deliveries
	await recover()
	check(game.seasonal.completed() and game.fleet.deliveries==deliveries,"seasonal credit")
	check(game.career.ledger.money==25 and game.career.ledger.seasonal_receipts.size()==1 and not game.career.ledger.complete_farm_job(game.cargo.hunt.receipt),"single bonus")
	check(game.incident.state=="harvest_orb" and game.incident.panel.portrait.speaker=="POWER ORB","silent farm bonus")
	await click_button(game.incident.panel.next)
	await frames(75)
	await proceed()
	check(game.van.active and not game.van.dock_locked and not game.cargo.hunt.visible,"return drive")
	game.van.position=game.seasonal.PARK
	game.van.speed=0
	game.cargo.toggle_foot()
	await frames(3)
	check(not music.playing,"dismount stops Chicken Run")
	game.cargo.actor.position=game.seasonal.FARM+Vector3.UP*.2
	game.cargo.interact()
	check(game.seasonal.prompt=="return","inspect farm desk")
	game.seasonal.confirm()
	await frames(140)
	game=get_tree().current_scene
	check(game.cargo.on_foot and not game.seasonal.borrowed() and game.seasonal.completed() and not game.cargo.hunt.visible,"back on foot")
	check(game.career.ledger.orb_count()==2 and game.career.ledger.money==25,"original and seasonal orbs after return")
	game.cargo.actor.position=game.seasonal.WINTER_GATE+Vector3(0,.2,-3)
	await frames(4)
	check(game.gate_available() and game.flight_button.is_visible_in_tree() and game.flight_button.text=="START WINTER JOB / EARN $100","winter gate after turkey return")
	var sound:Node=game.audio_manager.world_audio
	var gate_position:Vector3=game.cargo.actor.position
	Input.action_press("steer_right")
	await frames(20)
	check(sound.walking.playing and not sound.running.playing,"walk loop")
	Input.action_press("sprint")
	await frames(8)
	check(sound.running.playing and not sound.walking.playing,"run loop")
	Input.action_release("sprint")
	Input.action_release("steer_right")
	await frames(26)
	check(not sound.running.playing and not sound.walking.playing,"rest stops footsteps")
	game.cargo.actor.position=gate_position
	var town:Node=game.career
	game.cargo.actor.position=town.source_target+Vector3(0,.25,-1.5)
	check(town.nearby_interaction()=="source" and town.guidance_target()==town.source_target,"stored original after farm")
	game.cargo.interact()
	await frames(3)
	check(sound.orb.playing,"orb interaction cue")
	check(town.prompt=="source" and town.portrait.speaker=="BEACON","beacon responds")
	town.choose_secondary()
	check(town.survey() and town.ledger.orb_count()==2,"keep and trace")
	for i in 3:
		game.cargo.actor.position=town.relay_target()+Vector3.UP*.2
		await frames(80)
	check(town.scan_count()==3 and town.ledger.money==50,"paid relay circuit")
	check(town.decode_pending() and town.guidance_target()==town.source_target,"decode at transmitter")
	game.cargo.actor.position=town.source_target+Vector3(0,.25,-1.5)
	game.cargo.interact()
	check(town.heading.text=="THE THIRD NOTE","recording plays")
	town.choose_primary()
	check(not town.decode_pending() and town.panel.visible,"recording saved before orb choice")
	if cooperative:town.choose_secondary()
	else:
		town.choose_primary()
		check(town.ledger.egg=="source" and town.ledger.orb_count()==1 and town.nearby_interaction()=="source","return original only and revisit")
	game.cargo.actor.position=town.shop_target+Vector3.UP*.25
	game.cargo.interact()
	await frames(3)
	check(town.portrait.speaker=="MARKET" and town.primary.text.contains("$12"),"market speaker and offer")
	town.choose_primary()
	check(town.run_active() and town.ledger.run_state()=="pickup","accept independent work")
	var pickups:int=game.gameplay_feedback.audio_counts.package_pickup
	game.cargo.actor.position=town.guidance_target()+Vector3.UP*.25
	await frames(5)
	check(game.gameplay_feedback.audio_counts.package_pickup==pickups+1,"one market box sound")
	check(town.ledger.run_state()=="carrying" and town.guidance_target()==town.shop_target,"collect independent box")
	game.cargo.actor.position=town.shop_target+Vector3.UP*.25
	game.cargo.interact()
	town.choose_primary()
	await frames(3)
	check(sound.cash.playing,"market payment cue")
	sound.cash.stop()
	check(town.ledger.money==62 and not town.ledger.advance_run("carrying") and town.ledger.market_run().pay==18,"unique payout and new offer")
	game.cargo.actor.position=game.seasonal.FARM+Vector3.UP*.25
	game.cargo.interact()
	await frames(3)
	check(game.seasonal.portrait.speaker=="TURKEY TRAIL","farm portrait")
	game.seasonal.confirm()
	await frames(3)
	check(sound.cash.playing,"scanner purchase cue")
	check(town.ledger.money==22 and town.ledger.has_scanner() and not town.ledger.buy_scanner(),"single scanner purchase")
	game.seasonal.close()
	game.cargo.actor.position=town.relay_target()+Vector3(2.7,.25,0)
	await frames(40)
	check(town.scan_count()==4,"extended scan range")
	await night_case(town)
	var reason:String=game.career.ledger.dismissal
	if cooperative:
		game.return_to_menu()
		await frames(5)
		game.archive.open()
		await frames(4)
		check(game.archive.get_children().any(func(item):return item is Button and item.text=="FREE PLAY / TURKEY"),"archive unlocks")
		game.archive.back()
		game.start_button.grab_focus()
		await frames(5)
		check(game.new_game_button.is_visible_in_tree() and game.start_button.has_focus(),"story menu focus")
		await click_button(game.new_game_button)
		check(game.keep_story.has_focus(),"safe confirmation default")
		await click_button(game.keep_story)
		check(game.new_game_button.has_focus() and game.career.ledger.orb_count()==2,"cancel keeps progress")
		await click_button(game.new_game_button)
		for key in [KEY_DOWN,KEY_ENTER]:
			for down in [true,false]:
				var event:=InputEventKey.new()
				event.keycode=key
				event.pressed=down
				game.get_viewport().push_input(event,true)
			await frames(6)
			if key==KEY_DOWN:check(game.replace_story.has_focus(),"restart keyboard focus")
		await frames(60)
		game=get_tree().current_scene
		check(game.driving and game.cargo.quota==8 and game.vehicle_id=="truck","new game starts first shift")
		check(game.career.ledger.orb_count()==0 and game.career.ledger.money==0 and game.career.ledger.h17_logs==0 and game.incident.dispatch.ignores==0,"fresh career")
	await frames(60)
	if cooperative:await archive_test()
	if not failed:print("MANIFEST CAREER PASS / ",reason)
	get_tree().quit(1 if failed else 0)

func archive_test() -> void:
	for id in ["4","2","farm","ending","free_turkey","free_van"]:
		game.archive.begin(id)
		await frames(55)
		game=get_tree().current_scene
		check(not game.career.ledger.persistent and not game.incident.dispatch.persistent and not game.fleet.persistent,"replay isolated")
		if id.is_valid_int():check(game.cargo.hunt.mission==int(id) and game.driving,"replay "+id)
		if id=="farm":check(game.vehicle_id=="turkey" and game.cargo.hunt.harvest,"turkey replay")
		if id=="ending":check(game.career.final_lead() and game.cargo.on_foot,"ending replay")
		if id.begins_with("free_"):
			check(not game.cargo.hunt.visible and game.driving and game.vehicle_id==("truck" if id=="free_van" else "turkey"),"free play")
			var original:Vector3=game.van.position
			game.van.position=game.seasonal.WINTER_GATE+Vector3(0,.15,-4)
			check(game.gate_available(),"winter gate from "+id)
			game.van.position=original
			check((game.audio_manager.mount_theme!=null)==(id=="free_turkey"),"only themed mounts load music")
	game.cargo.toggle_foot()
	await frames(12)
	var worker:Node=game.cargo.actor
	check(game.cargo.on_foot,"free walk")
	worker.global_position=game.van.to_global(Vector3(2,.25,0))
	await frames(20)
	Input.action_press("arcade_gas")
	await frames(6)
	Input.action_release("arcade_gas")
	await frames(70)
	check(worker.is_on_floor() and worker.global_position.y>2.8,"climb van roof")
	worker.moves.reset()
	var bus:Node=game.traffic.cars[7]
	worker.global_position=bus.to_global(Vector3(0,float(bus.definition.height)+.12,0))
	worker.velocity=Vector3.ZERO
	var before_bus:Vector3=bus.global_position
	await frames(32)
	check(worker.is_on_floor() and bus.to_local(worker.global_position).y>float(bus.definition.height)-.2,"bus roof is walkable")
	check(bus.position.distance_to(before_bus)>.05,"bus in motion")
	worker.moves.reset()
	var post:Node
	var awning:Node
	for grip in get_tree().get_nodes_in_group("street_grip"):
		if grip.get_meta("kind")=="signal":post=grip
		if grip.get_meta("kind")=="awning":awning=grip
	check(post!=null and awning!=null,"registered traversal spots")
	if not post or not awning:return
	worker.global_position=post.global_position*Vector3(1,0,1)+Vector3(1,.2,0)
	await frames(22)
	Input.action_press("arcade_gas")
	await frames(5)
	Input.action_release("arcade_gas")
	await frames(110)
	check(worker.moves.supported and worker.position.y>5,"post perch")
	Input.action_press("steer_right")
	await frames(75)
	Input.action_release("steer_right")
	check(worker.energy<100,"fall drains energy")
	worker.moves.reset()
	worker.global_position=awning.global_position+Vector3.UP
	worker.velocity=Vector3.ZERO
	await frames(33)
	check(worker.moves.bounce_count>0 and worker.velocity.y>0,"awning rebound")
	check(worker.sprite.visible and worker.sprite.no_depth_test,"visible above awning")
	worker.moves.reset()
	worker.position=Vector3(0,.2,0)
	await frames(15)
	var unit:Node=game.town_clock.patrols[0].car
	check(unit.model_kind=="police","only patrol cars pursue")
	unit.position=Vector3(6,.1,0)
	await frames(2)
	game.town_clock.witness(worker)
	check(unit.pursuing_player,"police witness")
	game.town_clock.escape_time=0
	unit.position=worker.position+Vector3.RIGHT*2.7
	await frames(4)
	check(game.caught,"police catch")
	await frames(190)
	game=get_tree().current_scene
	check(game.menu.visible and game.practice.is_empty(),"police exit replay")

func check_ribbon() -> void:
	const Ribbon=preload("res://scripts/objective_ribbon.gd")
	# Desktop and both compact orientations, minus ribbon margins.
	for size in [Vector2i(546,24),Vector2i(330,18),Vector2i(612,28)]:
		for message in ["RECOVER THE ORIGINAL ORB","OPEN THE FINAL MANIFEST","STAY IN THE MOVING BEAM","STAND IN THE LAST BEAM","EQUIP THE ORIGINAL ORB","WAIT AT THE TRANSMITTER","FIND THE HARVEST PARCEL","RETURN THE TURKEY","ENTER THE GOLD BAY","7/8 / LAND ON A CLEAR STREET","7/8 / LINE UP WITH THE RAMP","FIND REINDEER / 5 OF 6 SAFE","RUN OR TURN FAST / 100%"]:
			var layout:=Ribbon.text_layout(message,size.x,size.y)
			check(layout.lines.size()==1 and layout.lines[0]==message,"retain HUD detail for "+message)

func night_case(town:Node) -> void:
	check_ribbon()
	var cycle:Node=game.town_clock
	var actor:Node=game.cargo.actor
	cycle.set_hour(14)
	actor.position=town.source_target+Vector3(0,.25,-1.5)
	game.cargo.interact()
	for pair in cycle.lighting.headlight_sets:check(not pair.visible,"daytime headlights off")
	for signal_lens in game.traffic.lamps:check(not signal_lens.glow.visible,"daytime signals have no halo")
	var lamp=cycle.lighting.lamps[0]
	check(not lamp.visible and not cycle.lighting.in_light(lamp.global_position),"daytime streetlights off")
	check(town.wait_for_dark() and town.primary.text.contains("8:00 PM"),"night option")
	town.choose_primary()
	await frames(25)
	var alien:Node=game.city_life.citizens[4]
	var friend:Node=game.city_life.citizens[5]
	for pair in cycle.lighting.headlight_sets:check(pair.visible,"nighttime headlights on")
	var traffic:Node=game.traffic
	var original:String=traffic.ns_light
	for color in ["RED","AMBER","GREEN"]:
		traffic.ns_light=color
		traffic.refresh_signal_lenses()
		for lens in traffic.lamps:
			if lens.axis!="NS":continue
			check(lens.glow.visible==(lens.state==color),"only active lens glows")
			check(lens.glow.material_override.albedo_color.is_equal_approx(Color(traffic.SIGNAL_COLORS[lens.state],.78)),"signal halo hue")
			for street in cycle.lighting.lamps:check(street.get_parent()!=lens.lens.get_parent(),"signal is not a shelter")
	traffic.ns_light=original
	traffic.refresh_signal_lenses()
	for condition in [lamp.Condition.OFF,lamp.Condition.DAMAGED,lamp.Condition.BROKEN,lamp.Condition.FLICKERING]:
		lamp.condition=condition
		lamp.refresh(true)
		check(not cycle.lighting.in_light(lamp.global_position),"unreliable lamps cannot shelter")
	lamp.condition=lamp.Condition.STEADY
	actor.position=lamp.global_position+Vector3.RIGHT
	alien.position=actor.position+Vector3.RIGHT
	alien.pursuing=true
	cycle.alert=5
	cycle.grace=0
	await frames(4)
	check(not alien.pursuing and alien.retreat_left>0 and cycle.alert==0 and cycle.grace>0,"steady lamp ends chase")
	cycle.grace=0
	alien.retreat_left=0
	check(game.audio_manager.world_audio.crickets.playing,"night crickets")
	check(cycle.night and alien.sprite.modulate.r<.1,"night silhouettes")
	check(game.traffic.cars.any(func(car):return not car.visible) and game.city_life.citizens.any(func(p):return not p.visible),"night population")
	actor.mark_checkpoint()
	actor.position=Vector3(0,.15,10)
	alien.position=actor.position+Vector3.RIGHT*.8
	friend.position=actor.position+Vector3.RIGHT*14
	await frames(5)
	check(cycle.crowd>0 and actor.energy<100 and cycle.mobility<1 and friend.pursuing,"crowd and alert")
	for direction in [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:cycle.shake(direction,.12)
	check(cycle.grace>0 and cycle.mobility==1 and not alien.pursuing,"shake free")
	actor.energy=100
	for frame in 175:
		if town.scan_count()!=4:break
		actor.position=town.relay_target()+Vector3.UP*.2
		await frames(1)
	check(town.scan_count()==5,"moving signal")
	cycle.alert=5
	actor.position=town.relay_target()+Vector3.UP*.2
	await frames(40)
	check(town.scan_count()==5 and town.dwell==0,"cannot record while chased")
	for direction in [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:cycle.shake(direction,.12)
	await frames(105)
	check(town.scan_count()==6 and not town.relay_unlocked(),"finite survey")
	if town.ledger.egg=="inventory":
		town.ledger.select_orb(town.ledger.EGG_ID)
		check(town.ledger.forfeit_orb(),"forfeit original after six")
		town.refresh_props()
		var hud:Dictionary=game.dashboard.base_objective()
		check(town.guidance_target()==town.target and hud.text=="RECOVER THE ORIGINAL ORB" and hud.detail.contains("DUMPSTER"),"recover original HUD")
		actor.position=town.target+Vector3.UP*.25
		game.cargo.interact()
		check(town.prompt=="egg","recover at dumpster")
		town.choose_primary()
		check(town.scan_count()==6 and town.ledger.egg=="inventory","readings retained")
	check(town.guidance_target()==town.source_target and game.dashboard.base_objective().text=="OPEN THE FINAL MANIFEST","final transmitter HUD")
	actor.position=town.source_target+Vector3(0,.25,-1.5)
	game.cargo.interact()
	check(town.primary.text.contains("FINISH DEMO"),"final choice")
	town.choose_primary()
	check(town.finished() and town.heading.text.contains("DEMO COMPLETE"),"demo ending")
	town.choose_primary()
	cycle.set_hour(9)
	await frames(25)
	check(not alien.pursuing and alien.sprite.modulate==Color.WHITE,"day restored")

func reload_profile() -> void:
	get_tree().set_meta("seasonal_snapshot",game.career.ledger.snapshot())
	get_tree().reload_current_scene.call_deferred()
	await frames(35)
	game=get_tree().current_scene
	game.start_drive()
	await frames(6)

func investigate() -> void:
	var store:=preload("res://scripts/career_state.gd").new()
	store.path="user://manifest_v4_test.cfg"
	var old:=ConfigFile.new()
	old.set_value("objects",store.EGG_ID,"inventory")
	old.save(store.path)
	store.load_progress()
	check(store.h17_logs==1 and store.orb_count()==1,"migrate employed orb save")
	check(store.log_signal(),"save second log")
	var loaded:=preload("res://scripts/career_state.gd").new()
	loaded.path=store.path;loaded.load_progress()
	check(loaded.h17_logs==2 and loaded.orb_count()==1,"evidence survives save")
	loaded.contracts[loaded.FARM_JOB]="completed"
	loaded.money=39
	check(not loaded.buy_scanner() and loaded.money==39,"insufficient funds")
	loaded.money=60
	check(loaded.buy_scanner() and not loaded.buy_scanner() and loaded.advance_run("") and loaded.advance_run("pickup"),"purchase and pickup")
	store.load_progress()
	check(store.has_scanner() and store.money==20 and store.run_state()=="carrying","equipment and box survive reload")
	check(store.advance_run("carrying") and store.money==32,"resume paid work")
	for stage in [1,2]:
		check(game.cargo.hunt.mission==3+stage,"investigation shift")
		await recover()
		await proceed()
		var story:Node=game.incident
		check(story.state=="call" and story.investigation()==stage,"correct call")
		if stage==1:story.skip()
		else:
			story.advance()
			for i in story.conversation().size():story.advance()
		check(story.recalling() and story.target==story.SIGNAL_SITES[stage],"new reader")
		game.van.position=story.target+Vector3(0,.1,5)
		await frames(465)
		check(story.state=="hatching" and story.reveal_page==0,"wait for scanner reader")
		for page in story.page_count():await click_button(story.panel.next)
		check(story.state=="revealed" and game.van.dock_locked,"reader stop")
		await click_button(story.panel.next)
		await frames(80)
		check(story.state=="report" and story.investigation()==stage+1 and game.career.ledger.orb_count()==1,"one orb across logs")
		await proceed()
		if stage==2:check(story.state=="disciplinary" and story.dispatch.ignores==0,"cooperative review")
		await reload_profile()
	var audit:Node=game.incident
	check(audit.state=="disciplinary" and audit.audit_due() and not game.cargo.hunt.visible,"resume pending review")
	for i in audit.review_length():
		await frames(3)
		check(audit.panel.portrait.speaker==audit.AUDIT[i][0],"review speaker")
		await click_button(audit.panel.next)

func first_signal(story:Node,ledger:RefCounted) -> void:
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
	const Format=preload("res://scripts/display_format.gd")
	check(Format.clock(0)=="12:00 AM" and Format.clock(12.5)=="12:30 PM" and Format.date({"month":2,"day":9,"year":2026})=="02/09/2026","clock and calendar")
	for page in story.page_count():
		check(story.state=="hatching" and story.reveal_page==page and story.panel.portrait.speaker=="POWER ORB","manual orb page")
		await click_button(story.panel.next)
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
