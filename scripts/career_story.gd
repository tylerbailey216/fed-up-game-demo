extends Node3D
## Shared on-foot career continuation after the third ignored-call assignment.
var game:Node
var ledger:=preload("res://scripts/career_state.gd").new()
var target:=Vector3(35,0,40)
var dumpster:Node3D
var uniform_prop:Node3D
var egg_prop:Node3D
var marker:Label3D
var panel:PanelContainer
var portrait:=preload("res://scripts/speaker_portrait.gd").new()
var heading:Label
var message:Label
var primary:Button
var secondary:Button
var dismiss:Button
var next_orb:Button
var prompt:=""
var activated:=false
var shop_target:=Vector3(23,0,43)
var parcel_target:=Vector3(10,0,44)
var job_marker:Label3D
var market_kiosk:Node3D
var civilian_parcel:Node3D
var source_target:=Vector3(10,0,58)
var source_marker:Label3D
var returned_orb:Node3D
var inventory_was_active:=false
var inventory_ui:=preload("res://scripts/orb_inventory_ui.gd").new()

# Optional scans use surveyed public curbs, independent of parcel and orb receipts.
const RELAYS:=[Vector3(-38,0,22),Vector3(-20,0,-44),Vector3(38,0,-20),Vector3(35,0,68),Vector3(-28,0,44),Vector3(93,0,0)]
const CLUES:=["A TRUCK WITH NO DRIVER","TWO LABELS, ONE BOX","NO RETURN ADDRESS","THE BARN RADIO ANSWERS","A THIRD NOTE","A SIGNAL FROM ABOVE"]
var beacon:=preload("res://scripts/light_beacon.gd").new()
var dwell:=0.0
var scan_retry:=0.0
var pickup_retry:=0.0

func finished() -> bool:
	return ledger.contracts.get("manifest_complete",false)

func night_lead() -> bool:
	return after_farm() and ledger.contracts.has("relay_decoded") and scan_count() in [4,5]

func wait_for_dark() -> bool:
	return night_lead() and not game.town_clock.night

func final_lead() -> bool:
	return after_farm() and scan_count()==6 and not finished()

func needs_original() -> bool:
	return after_farm() and not finished() and ledger.egg=="dumpster"

func journal() -> String:
	if run_active():return "CORNER MARKET / $%d\n%s\nH-17 / %d OF 6 READINGS" % [ledger.money,objective(),scan_count()]
	if finished():return "DEMO COMPLETE / MISPLACED MANIFEST\nCorner Market is still hiring.\nYour evidence is saved for the next expansion."
	var lead:=objective().capitalize()
	if needs_original():lead="Take the original orb from the dumpster."
	elif final_lead():lead="Inspect the transmitter to open the manifest."
	elif wait_for_dark():lead="Wait at the transmitter until 8:00 PM."
	elif survey() and not night_lead():lead="Stand inside the cyan beam to record it."
	return "H-17 / %d OF 6 READINGS\n%s\nBalance $%d / %s" % [scan_count(),lead,ledger.money,"Scanner fitted" if ledger.has_scanner() else "Standard receiver"]

func scan_count() -> int:
	# Old endless survey totals are receipts, not proof of the new night steps.
	return int(ledger.contracts.get("case_readings",clampi(int(ledger.contracts.get("relay_scans",0)),0,4)))

func relay_id() -> int:
	return int(ledger.contracts.get("relay_next",4))

func relay_target() -> Vector3:
	if night_lead():
		if scan_count()==4:return Vector3(-20+sin(game.town_clock.hour*9)*10,0,-42)
		return Vector3(-8,0,-10)
	return RELAYS[relay_id()]

func after_farm() -> bool:
	return game.recovery_mode and game.seasonal and game.seasonal.returned()

func beacon_pending() -> bool:
	return after_farm() and ledger.egg=="inventory" and not ledger.contracts.has("beacon_deferred")

func decode_pending() -> bool:
	return after_farm() and scan_count()>=3 and not ledger.contracts.has("relay_decoded") and ledger.egg!="dumpster"

func survey() -> bool:
	return not finished() and not final_lead() and not wait_for_dark() and not run_active() and after_farm() and not decode_pending() and not beacon_pending() and ledger.egg!="dumpster"

func relay_unlocked() -> bool:
	if not game.recovery_mode or finished() or scan_count()>=6:return false
	if run_active():return false
	if scan_count()>=3 and (not after_farm() or not ledger.contracts.has("relay_decoded")):return false
	if wait_for_dark():return false
	return (active() or ledger.h17_logs>0 or (game.incident and game.incident.dispatch and game.incident.dispatch.ignores>0))

func update_relay(delta:float) -> void:
	var available:bool=game.driving and not game.paused and not game.options.visible and not panel.visible and not game.van.dock_locked and relay_unlocked()
	if game.seasonal and game.seasonal.panel.visible:available=false
	if not available:
		dwell=0
		beacon.hide()
		return
	var at:Vector3=game.cargo.player_position()
	var id:=relay_id()
	beacon.visible=at.distance_to(relay_target())<100
	var contact:=beacon.track(relay_target(),at,game.cargo.on_foot,ledger.has_scanner(),delta)
	var sign:=beacon.sign
	sign.text="STEP INTO THE LIGHT" if game.cargo.on_foot else "PARK, THEN WALK INTO THE LIGHT"
	scan_retry=maxf(0,scan_retry-delta)
	var duration:=.5 if ledger.has_scanner() else 1.0
	var moving:=night_lead() and scan_count()==4
	if moving:
		sign.text="STAY IN THE MOVING LIGHT"
		duration=2.5 if ledger.has_scanner() else 4.0
	elif night_lead():
		duration=1.5 if ledger.has_scanner() else 2.5
		if game.town_clock.alert>0:
			dwell=0
			sign.text="LOSE THE SHADOWS FIRST"
			return
	if not contact or scan_retry>0:
		dwell=0
		return
	dwell+=delta
	sign.text="SCANNING / %d%%" % mini(100,int(dwell*100/duration))
	if dwell<duration:return
	dwell=0
	var before:=ledger.snapshot()
	var count:=scan_count()+1
	var payment:=15 if count%3==0 else 5
	ledger.money+=payment
	ledger.contracts["case_readings"]=count
	ledger.contracts["relay_scans"]=int(ledger.contracts.get("relay_scans",0))+1
	var evidence:Array=ledger.contracts.get("evidence",[]).duplicate()
	evidence.append(id)
	ledger.contracts["evidence"]=evidence
	var choices:Array=[]
	for i in RELAYS.size():
		if not evidence.has(i):choices.append(i)
	ledger.contracts["relay_last"]=id
	if not choices.is_empty():ledger.contracts["relay_next"]=choices.pick_random()
	if not ledger.commit_seasonal(before):
		scan_retry=3
		game.van.notify_driver("H-17 / SAVE FAILED")
		return
	beacon.hide()
	if game.cargo.on_foot:game.cargo.actor.mark_checkpoint()
	var clue:String=CLUES[id] if count<=3 else ["CARRIER ACTIVE AFTER DARK","THE ECHO IS YOU","WAREHOUSE 17 FOUND"][count-4]
	game.van.notify_driver("H-17 +$%d / %s" % [payment,clue])

func active() -> bool:
	return ledger.employment=="terminated"

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(beacon);beacon.hide()
	if not game.dispatch_review:ledger.path="user://fedup_career.cfg"
	ledger.persistent=game.practice.is_empty() and not game.automated_run and not "--career-qa" in OS.get_cmdline_user_args()
	ledger.load_progress()
	if get_tree().has_meta("seasonal_snapshot"):ledger.restore(get_tree().get_meta("seasonal_snapshot"));get_tree().remove_meta("seasonal_snapshot")
	for vehicle in game.fleet.catalog:
		if game.fleet.unlocked(vehicle.id) and not ledger.qualifications.has(vehicle.id):ledger.qualifications.append(vehicle.id)
	ledger.save_progress();build_props();build_panel();build_civilian_job()
	if active():
		game.garage.hide();game.start_button.text="CONTINUE CONTRACT" if ledger.vehicle_loans.has("turkey") else "CONTINUE ON FOOT"
		call_deferred("begin_on_foot")

func build_props() -> void:
	dumpster=Node3D.new();add_child(dumpster);dumpster.position=target
	var m:=preload("res://scripts/fleet_models.gd").new();m.art=preload("res://scripts/fleet_art_style.gd").new();m.root=dumpster
	m.box(Vector3(0,.72,0),Vector3(2.7,1.35,1.5),Color("3f6860"))
	m.box(Vector3(0,1.43,0),Vector3(2.85,.16,1.62),Color("243c3e"))
	for x in [-1.1,0,1.1]:m.box(Vector3(x,.78,-.78),Vector3(.08,1.1,.08),Color("83a28c"))
	for x in [-1.1,1.1]:
		m.ball(Vector3(x,.13,.48),Vector3(.24,.26,.24),Color("202330"))
		m.rod(Vector3(x-.13,1,-.86),Vector3(x+.13,1,-.86),.045,Color("f3ebd8"))
	m.box(Vector3(0,.85,-.8),Vector3(.9,.34,.025),Color("f3ebd8"));m.batch()
	var lid:=Node3D.new();dumpster.add_child(lid);lid.position=Vector3(0,1.45,.75);lid.rotation.x=-1.0
	m.root=lid;m.box(Vector3(0,0,-.75),Vector3(2.85,.15,1.6),Color("324d4b"));m.batch()
	var solid:=StaticBody3D.new();dumpster.add_child(solid)
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(2.7,1.4,1.5);shape.shape=box;shape.position.y=.7;solid.add_child(shape)
	uniform_prop=Node3D.new();dumpster.add_child(uniform_prop);m.root=uniform_prop
	m.box(Vector3(-.55,1.57,0),Vector3(.9,.16,.65),Color("6a39a0"))
	m.box(Vector3(-.55,1.68,0),Vector3(.78,.09,.55),Color("f3ebd8"))
	m.ball(Vector3(-.55,1.85,.13),Vector3(.5,.25,.45),Color("6a39a0"));m.brand(Vector3(-.55,1.71,-.3),0,.22);m.batch()
	egg_prop=preload("res://scripts/alien_parcel.gd").new();dumpster.add_child(egg_prop);egg_prop.position=Vector3(.65,1.5,0);egg_prop.scale=Vector3.ONE*.7;egg_prop.set_stage(1)
	marker=Label3D.new();marker.font=preload("res://assets/fonts/Bangers-Regular.ttf");marker.font_size=42;marker.pixel_size=.014;marker.modulate=Color("ffd044");marker.outline_size=8;marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.position=target+Vector3.UP*3.2;add_child(marker)
	dumpster.hide();marker.hide()

func build_civilian_job() -> void:
	source_marker=Label3D.new();source_marker.font=preload("res://assets/fonts/Bangers-Regular.ttf");source_marker.text="H-17 TRANSMITTER / INSPECT";source_marker.font_size=40;source_marker.pixel_size=.014;source_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;source_marker.modulate=Color("cf65fa");source_marker.position=source_target+Vector3.UP*2.5;add_child(source_marker);source_marker.hide()
	var transmitter:=Node3D.new();add_child(transmitter);transmitter.position=source_target
	var tech:=preload("res://scripts/fleet_models.gd").new();tech.art=preload("res://scripts/fleet_art_style.gd").new();tech.root=transmitter
	tech.box(Vector3(0,.12,0),Vector3(1.6,.24,1.6),Color("201b30"))
	for side in [-1,1]:
		tech.rod(Vector3(side*.65,.2,0),Vector3(side*.65,1.15,0),.07,Color("6a39a0"))
		tech.ball(Vector3(side*.65,1.15,0),Vector3(.22,.22,.22),Color("cf65fa"))
	tech.batch()
	returned_orb=preload("res://scripts/alien_parcel.gd").new();transmitter.add_child(returned_orb);returned_orb.position.y=.25;returned_orb.scale=Vector3.ONE*.7;returned_orb.set_stage(1);returned_orb.hide()
	market_kiosk=Node3D.new();add_child(market_kiosk);market_kiosk.position=shop_target+Vector3(0,0,-2.5)
	var kiosk:=preload("res://scripts/fleet_models.gd").new();kiosk.art=preload("res://scripts/fleet_art_style.gd").new();kiosk.root=market_kiosk
	kiosk.box(Vector3(0,.65,0),Vector3(3.2,1.3,1.2),Color("ae543b"))
	kiosk.box(Vector3(0,1.32,.1),Vector3(3.5,.15,1.5),Color("f3ebd8"))
	for side in [-1,1]:kiosk.box(Vector3(side*1.5,2,0),Vector3(.12,1.5,.12),Color("201e2c"))
	for stripe in 8:kiosk.box(Vector3(-1.58+stripe*.45,2.85,0),Vector3(.45,.18,1.8),Color("ae543b") if stripe%2 else Color("f3ebd8"))
	kiosk.box(Vector3(0,2.45,0),Vector3(3.1,.6,.15),Color("201e2c"));kiosk.batch()
	var sign:=Label3D.new();market_kiosk.add_child(sign);sign.font=preload("res://assets/fonts/Bangers-Regular.ttf");sign.text="CORNER MARKET";sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sign.font_size=42;sign.pixel_size=.01;sign.position=Vector3(0,2.45,1.12);sign.modulate=Color("ffd044")
	var desk:=Label3D.new();market_kiosk.add_child(desk);desk.font=sign.font;desk.text="PARCEL DESK";desk.font_size=42;desk.pixel_size=.009;desk.position=Vector3(0,.8,.73);desk.billboard=BaseMaterial3D.BILLBOARD_ENABLED;desk.modulate=Color("ffd044")
	var solid:=StaticBody3D.new();market_kiosk.add_child(solid);var collider:=CollisionShape3D.new();var bounds:=BoxShape3D.new();bounds.size=Vector3(3.2,1.3,1.2);collider.shape=bounds;collider.position.y=.65;solid.add_child(collider)
	job_marker=Label3D.new();job_marker.font=preload("res://assets/fonts/Bangers-Regular.ttf");job_marker.font_size=40;job_marker.pixel_size=.014
	job_marker.modulate=Color("ffd044");job_marker.outline_size=8;job_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(job_marker)
	civilian_parcel=Node3D.new();add_child(civilian_parcel);civilian_parcel.position=parcel_target
	var model:=preload("res://scripts/fleet_models.gd").new();model.art=preload("res://scripts/fleet_art_style.gd").new();model.root=civilian_parcel
	model.box(Vector3(0,.3,0),Vector3(.65,.6,.55),Color("bc8855"));model.box(Vector3(0,.61,0),Vector3(.15,.025,.55),Color("f3ebd8"));model.batch()
	update_civilian_job()

func run_active() -> bool:
	return after_farm() and not ledger.run_state().is_empty()

func market_offer() -> void:
	var job:=ledger.market_run()
	heading.text="CORNER MARKET / BALANCE $%d" % ledger.money
	secondary.visible=true
	secondary.text="NOT NOW"
	match ledger.run_state():
		"pickup":
			message.text="Still looking for %s? Walk over the marked box, then come back for $%d." % [job.item,job.pay]
			primary.text="KEEP SEARCHING"
			secondary.visible=false
		"carrying":
			message.text="You found %s! Here's your pay." % job.item
			if not ledger.has_scanner():message.text+=" Turkey Trail sells a faster scanner."
			primary.text="HAND OVER / COLLECT $%d" % job.pay
		_:
			message.text="I'm missing %s. Bring the marked box back here on foot for $%d. No uniform required." % [job.item,job.pay]
			primary.text="TAKE JOB / $%d" % job.pay

func update_civilian_job() -> void:
	if after_farm():
		var collecting:=ledger.run_state()=="pickup"
		var destination:Vector3=ledger.market_run().point if collecting else shop_target
		market_kiosk.show()
		civilian_parcel.position=destination
		civilian_parcel.visible=collecting
		job_marker.visible=collecting or game.cargo.player_position().distance_to(shop_target)>=4.3
		job_marker.position=destination+Vector3.UP*2.8
		job_marker.text="WALK OVER BOX" if collecting else ("MARKET / COLLECT PAY" if run_active() else "MARKET / PAID WORK")
		return
	var state:String=ledger.contracts.get("market_recovery","")
	var available:bool=active() and ledger.uniform=="dumpster"
	market_kiosk.visible=active()
	civilian_parcel.visible=available and state=="accepted"
	job_marker.visible=available and state!="completed" and (state=="accepted" or game.cargo.player_position().distance_to(shop_target)>=4.3)
	job_marker.position=(parcel_target if state=="accepted" else shop_target)+Vector3.UP*2.8
	job_marker.text="MARKET PARCEL / WALK OVER TO PICK UP" if state=="accepted" else ("MARKET SHOP / RETURN PARCEL / X OR INSPECT" if state=="carrying" else ("MARKET SHOP / JOB COMPLETE" if state=="completed" else "MARKET SHOP / HELP WANTED / X OR INSPECT"))

func build_panel() -> void:
	panel=PanelContainer.new();game.hud.add_child(panel);panel.add_child(portrait)
	var style:=StyleBoxFlat.new();style.bg_color=Color("201b30");style.border_color=Color("ffd044");style.set_border_width_all(3);style.set_corner_radius_all(14);style.set_content_margin_all(14);panel.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);panel.add_child(column)
	heading=Label.new();heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;heading.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));heading.modulate=Color("ffd044");column.add_child(heading)
	message=Label.new();message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"));message.modulate=Color("f3ebd8");column.add_child(message)
	primary=Button.new();secondary=Button.new()
	for button in [primary,secondary]:button.theme=game.menu.theme;button.focus_mode=Control.FOCUS_NONE;button.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));column.add_child(button)
	preload("res://scripts/action_marquee.gd").decorate(primary)
	primary.pressed.connect(choose_primary);secondary.pressed.connect(choose_secondary);panel.hide()
	dismiss=Button.new();dismiss.text="CLOSE / BACK TO PLAY";dismiss.theme=game.menu.theme;dismiss.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));column.add_child(dismiss);dismiss.pressed.connect(func():inventory_ui.back() if prompt=="orb_inventory" else close_panel());dismiss.hide()
	next_orb=Button.new();next_orb.text="SELECT NEXT ORB";next_orb.theme=game.menu.theme;next_orb.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));column.add_child(next_orb);column.move_child(next_orb,dismiss.get_index());next_orb.hide();next_orb.pressed.connect(func():ledger.cycle_orb();refresh_panel())

	inventory_ui.build(self,column)

func terminate(reason:="ignored_calls") -> bool:
	if not ledger.terminate(reason):return false
	begin_on_foot()
	return true

func begin_on_foot() -> void:
	if game.cargo.hunt:
		game.cargo.hunt.suspend()
		game.van.delivery_complete=false
	if ledger.vehicle_loans.has("turkey"):activated=true;return
	game.van.speed=0;game.van.planar_velocity=Vector3.ZERO;game.van.velocity=Vector3.ZERO
	game.van.parking_brake=true;game.van.engine_on=false;game.van.active=true
	if not game.cargo.on_foot:game.cargo.toggle_foot()
	if not game.cargo.on_foot:return
	activated=true;game.incident.state="career_walk";game.cargo.complete=true;game.cargo.checkpoint.hide();game.cargo.popup_time=0
	game.cargo.arcade_run.route_index=game.highway.route_points.size();game.cargo.arcade_run.refresh_marker()
	game.cargo.actor.set_outfit("civilian" if ledger.uniform=="dumpster" else "uniform")
	dumpster.show();marker.show();refresh_props()
	game.van.notify_driver("FEDUP EMPLOYMENT TERMINATED / CONTINUE ON FOOT / FOLLOW GOLD DUMPSTER MARKER")

func refresh_props() -> void:
	uniform_prop.visible=ledger.uniform=="dumpster";egg_prop.visible=ledger.egg=="dumpster"
	marker.text="DUMPSTER / RETURN UNIFORM" if ledger.uniform=="worn" else ("DUMPSTER / MYSTERIOUS POWER ORB" if ledger.egg=="dumpster" else "DUMPSTER / UNIFORM STORED")

func near_target() -> bool:
	return game.cargo.on_foot and game.cargo.actor.position.distance_to(target)<4.3

func guidance_target() -> Vector3:
	if run_active():return ledger.market_run().point if ledger.run_state()=="pickup" else shop_target
	if finished():return shop_target
	if needs_original():return target
	if wait_for_dark() or final_lead() or beacon_pending() or decode_pending():return source_target
	if survey():return relay_target()
	if game.seasonal and ledger.egg=="source":return game.seasonal.target()
	if ledger.uniform=="worn":return target
	if ledger.egg=="source":return source_target
	if ledger.contracts.get("market_recovery","")=="completed" and ledger.original_equipped():return source_target
	if ledger.contracts.get("market_recovery","")=="completed" and ledger.egg=="dumpster":return target
	if ledger.contracts.get("market_recovery","")=="completed":return target
	return parcel_target if ledger.contracts.get("market_recovery","")=="accepted" else shop_target

func guidance_label() -> String:
	if run_active():return "MARKET BOX" if ledger.run_state()=="pickup" else "CORNER MARKET"
	if finished():return "CORNER MARKET"
	if needs_original():return "DUMPSTER"
	if wait_for_dark() or final_lead() or beacon_pending() or decode_pending():return "TRANSMITTER / INSPECT"
	if night_lead():return "CYAN BEAM 5/6" if scan_count()==4 else "CYAN BEAM 6/6"
	if survey():return "WALK INTO THE LIGHT"
	if game.seasonal and ledger.egg=="source":return "TURKEY TRAIL FARM / HARVEST WORK"
	if ledger.uniform=="worn":return "DUMPSTER / RETURN UNIFORM"
	if ledger.egg=="source":return "POWER RETURNED / DEMO COMPLETE"
	if ledger.original_equipped():return "TRANSMITTER / INSPECT"
	if ledger.contracts.get("market_recovery","")=="completed":return "DUMPSTER / INVESTIGATE GLOW" if ledger.egg=="dumpster" else game.inventory_hint()
	return "MARKET PARCEL / WALK OVER" if ledger.contracts.get("market_recovery","")=="accepted" else "MARKET / INSPECT DESK"

func objective() -> String:
	if run_active():return "PICK UP THE MARKET BOX" if ledger.run_state()=="pickup" else "RETURN FOR $%d" % ledger.market_run().pay
	if finished():return "DEMO COMPLETE"
	if needs_original():return "RECOVER THE ORIGINAL ORB"
	if final_lead():return "OPEN THE FINAL MANIFEST"
	if wait_for_dark():return "WAIT AT THE TRANSMITTER"
	if decode_pending():return "DECODE THE SIGNAL"
	if beacon_pending():return "VISIT THE TRANSMITTER"
	if night_lead():return "STAY IN THE MOVING BEAM" if scan_count()==4 else "STAND IN THE LAST BEAM"
	if survey():return "ENTER CYAN BEAM %d/6" % (scan_count()+1)
	if game.seasonal and (ledger.egg=="source" or game.seasonal.exploring()):return game.seasonal.objective()
	if not active():return ""
	var inspect:String="TAP INSPECT" if game.touch_controls.enabled else "PRESS X"
	if ledger.uniform=="worn":return "RETURN UNIFORM AT DUMPSTER / "+inspect
	var state:String=ledger.contracts.get("market_recovery","")
	if state=="accepted":return "WALK OVER GOLD-MARKED MARKET PARCEL"
	if state=="carrying":return "RETURN TO MARKET DESK / "+inspect
	if ledger.egg=="source":return "POWER SOURCE RETURNED / DEMO STORY COMPLETE / EXPLORE OR START OVER"
	if state=="completed" and ledger.original_equipped():return "ORB REACTING / FOLLOW VIOLET SIGNAL / "+inspect
	if state=="completed":return "PAID $%d / INVESTIGATE THE GLOW AT THE DUMPSTER" % ledger.money if ledger.egg=="dumpster" else "ORB SECURED / "+game.inventory_hint()+" / EQUIP TO TEST ITS EFFECT"
	return "MARKET DESK / CLICK OR TAP TO ASK FOR WORK"

func nearby_interaction() -> String:
	if not active() or not game.cargo.on_foot:return ""
	if (ledger.original_equipped() or (after_farm() and ledger.egg in ["inventory","source"])) and ledger.contracts.get("market_recovery","")=="completed" and game.cargo.player_position().distance_to(source_target)<3:return "source"
	if ledger.uniform=="dumpster" and game.cargo.player_position().distance_to(shop_target)<4.3:
		var state:String=ledger.contracts.get("market_recovery","")
		return "handover" if state=="carrying" else ("job" if state.is_empty() else "job_details")
	if near_target():return "uniform" if ledger.uniform=="worn" else ("egg" if ledger.egg=="dumpster" else "stored")
	return ""

func interact() -> void:
	var kind:=nearby_interaction()
	if kind.is_empty():game.van.notify_driver(objective());return
	game.touch_controls.release_inputs();game.cargo.actor.velocity=Vector3.ZERO;game.cargo.actor.animation_speed=0;game.cargo.actor.set_physics_process(false)
	prompt="civilian_job" if kind in ["job","handover","job_details"] else kind
	refresh_panel();panel.show()

func speaker() -> String:
	if prompt=="egg":return "POWER ORB"
	if prompt=="ending":return "DISPATCH"
	if prompt=="orb_inventory":return ""
	if prompt=="civilian_job":return "MARKET"
	if prompt=="source" and not decode_pending():return "BEACON"
	return "DRIVER" if ledger.uniform=="worn" else "YOU"

func refresh_panel() -> void:
	inventory_ui.backdrop.hide();inventory_ui.restore_actions();inventory_ui.root.hide();message.show()
	dismiss.visible=prompt=="orb_inventory"
	next_orb.visible=prompt=="orb_inventory" and ledger.orb_count()>1
	if prompt=="source" and finished() and ledger.egg=="source":
		heading.text="BEACON ONLINE / DEMO COMPLETE"
		message.text="All six signals arrived. Our people finally have a way home. The market still needs a finder. Apparently the last order of waffles went into orbit."
		primary.disabled=false;primary.text="BACK TO TOWN";secondary.visible=false;return
	if prompt=="source" and final_lead():
		heading.text="WAREHOUSE 17 / MANIFEST RECOVERED"
		message.text="Six signals. One address. Our warehouse is in orbit. The shadows were trying to board the next shipment home. Your name is on the manifest under CARGO. Please tell me you kept the receipt."
		primary.disabled=false;primary.text="FILE MANIFEST / FINISH DEMO";secondary.text="NOT YET";secondary.visible=true;return
	if prompt=="source" and wait_for_dark():
		heading.text="H-17 / NIGHT SHIFT"
		message.text="See that light moving down the sidewalk? Stay inside it after dark. If a shadow spots you, it calls the others. Run, change direction four times or step under a steady streetlight. Lose them before stepping into the last beam."
		primary.disabled=false;primary.text="WAIT UNTIL "+preload("res://scripts/display_format.gd").clock(20);secondary.text="STAY IN TOWN";secondary.visible=true;return
	if prompt=="ending":
		heading.text="MISPLACED MANIFEST / DEMO COMPLETE"
		message.text="I saved your evidence. One more thing. That tracking number goes to the moon. Take a break, check the new gate at Turkey Trail, or pick up more work at Corner Market."
		primary.disabled=false;primary.text="CONTINUE EXPLORING";secondary.visible=false;return
	if prompt=="source" and decode_pending():
		heading.text="THE THIRD NOTE"
		message.text="That's my voice on all three recordings. I'm telling myself not to sign for crate H-17. But the date says tomorrow. And why can I hear Gobble Express in the background?"
		primary.disabled=false;primary.text="SAVE RECORDING";secondary.visible=false;return
	if prompt=="source":
		heading.text="A SIGNAL ANSWERS"
		message.text="The transmitter plays three notes. A voice answers. 'Courier, that orb powers our beacon. Please send it home.' A second H-17 signal flickers near Turkey Trail. Returning this orb ends its effects."
		if after_farm():
			if ledger.egg=="source":
				heading.text="BEACON ONLINE"
				message.text="The voice returns. 'We have power. Your farm shipment carried a copy of our call.' Step inside the cyan beams. Bring the first three recordings here. After dark, follow the moving light and lose the shadows before the last reading."
				if ledger.contracts.has("relay_decoded"):message.text="The recording is safe. Follow the cyan beam. After dark, stay inside the moving light, then lose the shadows before the last reading."
				primary.disabled=false;primary.text="TRACE SIGNALS";secondary.visible=false;return
			if finished():
				message.text="The manifest is safe. You can still return the original orb or keep it. Your farm bonus stays with you."
			else:message.text="We sent the same distress call twice. The first orb can power our beacon. Can you send it back? Keep the one you earned at the farm. You can follow the cyan lights either way."
		primary.disabled=false;primary.text="RETURN ORIGINAL ORB";secondary.text="KEEP IT FOR NOW";secondary.visible=true;return
	if prompt=="orb_inventory":
		inventory_ui.refresh();return
	primary.disabled=false
	if prompt=="civilian_job":
		var state:String=ledger.contracts.get("market_recovery","")
		if after_farm():market_offer();return
		heading.text="MARKET SHOP / INDEPENDENT WORK"
		message.text="FedUp lost our parcel down the street. Find the gold box on foot and bring it back for $25. You can keep the stories about your last boss." if state.is_empty() else ("Walk over the marked parcel, then return here. The shop parcel is separate from FedUp cargo." if state=="accepted" else ("That's our parcel! Hand it over to receive your $25 payment." if state=="carrying" else "Thanks! Turkey Trail needs a finder too. Their bonus crates keep humming. Balance $%d." % ledger.money))
		if state.is_empty() and ledger.dismissal=="h17_audit":
			message.text="That H-17 stamp on your slip? Same as the farm's bonus crates. Find our missing gold parcel on foot and bring it here for $25. I'll point you toward Turkey Trail."
		primary.text="ACCEPT JOB / $25" if state.is_empty() else ("HAND OVER PARCEL / COLLECT $25" if state=="carrying" else "CONTINUE EXPLORING")
		secondary.text="NOT NOW";secondary.visible=state.is_empty();return
	heading.text="OUT OF UNIFORM / ANOTHER BEGINNING"
	message.text=("They really want my uniform in the dumpster? Hang on. Something under that cardboard is humming along with my orb." if ledger.egg=="inventory" else "I'll leave the uniform here. Wait. There's a box under the cardboard. It says H-17, and it's glowing.") if prompt=="uniform" else ("A black orb rises out of the H-17 box. Its violet markings pulse as it hovers above the cardboard. The label reads POWER SOURCE." if prompt=="egg" else "Your uniform is here. The H-17 paperwork gives a weight, a tracking number and absolutely no supplier.")
	if prompt=="uniform" and ledger.dismissal=="h17_audit":
		message.text="My employee number is right there on the carbon copy. I'll keep it, drop off this uniform and see if Corner Market is hiring."
	if prompt=="egg" and needs_original():
		message.text="There it is. The original H-17 orb is still in the dumpster. My readings are safe. I need this orb to use the transmitter."
	primary.text="RETURN UNIFORM" if prompt=="uniform" else ("TAKE THE ORB" if prompt=="egg" else ("OPEN ORB INVENTORY" if ledger.egg=="inventory" else "CONTINUE ON FOOT"))
	secondary.text="NOT YET" if prompt=="uniform" else "LEAVE ORB / KEEP EXPLORING";secondary.visible=prompt!="stored"

func save_warning() -> void:
	message.text="Could not save. Check storage and try again. Your progress has not changed."

func choose_primary() -> void:
	if prompt=="stored" and ledger.egg=="inventory":open_inventory();return
	if prompt=="ending":close_panel();return
	if prompt=="source":
		if final_lead():
			var before:=ledger.snapshot()
			ledger.contracts["manifest_complete"]=true
			if not ledger.commit_seasonal(before):
				message.text="Could not save the manifest. Check storage and retry."
				return
			prompt="ending";refresh_panel();return
		if wait_for_dark():
			var old_hour:float=game.town_clock.hour
			game.town_clock.set_hour(20)
			ledger.save_progress()
			if ledger.persistent and ledger.save_error!=OK:
				game.town_clock.set_hour(old_hour)
				save_warning()
				return
			close_panel();return
		if decode_pending():
			var prior:=ledger.snapshot()
			ledger.contracts["relay_decoded"]=true
			if not ledger.commit_seasonal(prior):save_warning();return
			refresh_panel()
			return
		if ledger.egg=="source":close_panel();return
		if not ledger.return_orb():save_warning();return
		game.cargo.actor.mark_checkpoint();game.van.notify_driver("POWER RESTORED / "+objective());close_panel();return
	if prompt=="orb_inventory":
		inventory_ui.primary_action();return
	if prompt=="civilian_job":
		if after_farm():
			var state:=ledger.run_state()
			var pay:int=ledger.market_run().pay
			if state!="pickup" and not ledger.advance_run(state):
				message.text="Could not save the job. Check storage and try again."
				return
			if state=="carrying":game.van.notify_driver("PAYMENT RECEIVED / +$%d" % pay)
			update_civilian_job()
			close_panel()
			return
		if ledger.contracts.get("market_recovery","").is_empty():
			if not ledger.accept_civilian_job():save_warning();return
		elif ledger.contracts.get("market_recovery","")=="carrying":
			var before:=ledger.money
			if not ledger.finish_civilian_job():save_warning();return
			if ledger.money>before:game.van.notify_driver("PAYMENT RECEIVED / +$%d" % (ledger.money-before))
		game.cargo.actor.mark_checkpoint();update_civilian_job();close_panel();return
	if prompt=="uniform":
		if not ledger.deposit_uniform():save_warning();return
		game.cargo.actor.set_outfit("civilian");refresh_props();prompt="egg" if ledger.egg=="dumpster" else "stored";refresh_panel();return
	if prompt=="egg":
		if not ledger.take_egg():save_warning();return
		refresh_props();game.van.notify_driver("ORIGINAL ORB RECOVERED" if after_farm() else "ORB STORED / "+game.inventory_hint()+" / EQUIP TO DISCOVER ITS EFFECT")
	close_panel()

func choose_secondary() -> void:
	if prompt=="source" and after_farm() and not decode_pending() and not final_lead() and not wait_for_dark():
		var prior:=ledger.snapshot()
		ledger.contracts["beacon_deferred"]=true
		if not ledger.commit_seasonal(prior):save_warning();return
	if prompt=="orb_inventory":inventory_ui.secondary_action();return
	close_panel()

func open_inventory() -> void:
	game.start_drive()
	inventory_was_active=game.van.active;game.van.active=false;game.touch_controls.release_inputs()
	game.hud.move_child(inventory_ui.backdrop,-1);game.hud.move_child(panel,-1)
	inventory_ui.confirming=false;prompt="orb_inventory";refresh_panel();panel.show()
	if primary.disabled:dismiss.grab_focus()
	else:primary.grab_focus()
	if game.cargo.on_foot:game.cargo.actor.set_physics_process(false)

func close_panel() -> void:
	if prompt=="orb_inventory":game.van.active=inventory_was_active
	inventory_ui.backdrop.hide();panel.hide();prompt="";game.touch_controls.release_inputs();game.cargo.actor.set_physics_process(true)

func _process(_delta:float) -> void:
	if game.recovery_mode:update_relay(_delta)
	if OS.has_feature("web") and "--career-qa" in OS.get_cmdline_user_args():publish_qa()
	if ledger.orb_equipped and not ledger.available_orb_id().is_empty() and game.driving and not game.paused and game.van.engine_on and game.van.temperature_f>100:
		game.van.temperature_f=move_toward(game.van.temperature_f,100,_delta*4)
	if game.seasonal and game.seasonal.borrowed() and prompt!="orb_inventory":return
	if not active() and prompt!="orb_inventory":return
	source_marker.visible=(ledger.original_equipped() or (after_farm() and ledger.egg in ["inventory","source"])) and ledger.contracts.get("market_recovery","")=="completed"
	returned_orb.visible=ledger.egg=="source"
	update_civilian_job()
	pickup_retry=maxf(0,pickup_retry-_delta)
	if pickup_retry==0 and run_active() and ledger.run_state()=="pickup" and game.driving and not game.paused and game.cargo.on_foot and not game.options.visible and not panel.visible and not game.seasonal.panel.visible:
		if game.cargo.player_position().distance_to(civilian_parcel.position+Vector3.UP*.3)<1.6:
			if ledger.advance_run("pickup"):
				update_civilian_job()
				game.gameplay_feedback.cue("package_pickup",.55)
				game.van.notify_driver("MARKET PARCEL COLLECTED")
			else:
				pickup_retry=3
				game.van.notify_driver("MARKET PICKUP / SAVE FAILED")
	marker.visible=active() and not near_target() and (needs_original() or not ledger.orb_equipped) and ledger.egg=="dumpster"
	if pickup_retry==0 and game.driving and not game.paused and not game.options.visible and not panel.visible and ledger.contracts.get("market_recovery","")=="accepted" and game.cargo.player_position().distance_to(parcel_target+Vector3.UP*.3)<1.4:
		if ledger.collect_civilian_parcel():
			game.gameplay_feedback.cue("package_pickup",.55)
			game.van.notify_driver("MARKET PARCEL COLLECTED / RETURN TO MARKET SHOP / GOLD MARKER")
		else:
			pickup_retry=3
			game.van.notify_driver("MARKET PICKUP / SAVE FAILED / TRY AGAIN")
	if not game.driving:game.start_button.text="CONTINUE ON FOOT"
	if active() and not activated and game.driving:begin_on_foot()
	if not game.driving or game.paused or game.options.visible:panel.hide();return
	if not prompt.is_empty():panel.show()
	if not panel.visible:return
	var size:Vector2=game.hud.size;var ratio:float=size.y/maxf(1,game.get_window().size.y)
	if OS.has_feature("web"):ratio=size.y/maxf(1,float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height")))
	var width:float=minf(740*ratio,size.x-24*ratio) if prompt=="orb_inventory" else minf(740,size.x-32);panel.size.x=width;message.custom_minimum_size.x=width-32
	heading.add_theme_font_size_override("font_size",roundi(23*ratio));message.add_theme_font_size_override("font_size",roundi(18*ratio))
	for button in [primary,secondary,dismiss,next_orb]:button.custom_minimum_size.y=maxf(44,44*ratio);button.add_theme_font_size_override("font_size",roundi(18*ratio))
	if prompt=="orb_inventory":inventory_ui.layout(ratio)
	panel.size.y=0;panel.position=Vector2((size.x-width)*.5,(size.y-panel.get_combined_minimum_size().y)*.5 if prompt=="orb_inventory" else size.y-panel.get_combined_minimum_size().y-20)
	portrait.present(panel,speaker(),ratio,prompt in ["uniform","stored"])

func publish_qa() -> void:
	var command:String=str(JavaScriptBridge.eval("window.fedupCareerCommand || ''"));JavaScriptBridge.eval("window.fedupCareerCommand=''")
	if command=="terminate":
		game.cargo.complete=true;game.incident.dispatch.ignores=3;game.incident.dispatch.review_pending=true;game.incident.state="disciplinary";game.incident.line=2;game.incident.advance()
	if command=="shop" and active():game.cargo.actor.position=shop_target+Vector3(0,.25,1.5);game.cargo.actor.velocity=Vector3.ZERO
	if command=="parcel" and active():game.cargo.actor.position=parcel_target+Vector3.UP*.25;game.cargo.actor.velocity=Vector3.ZERO
	if command=="inventory":open_inventory()
	if command=="source" and active():game.cargo.actor.position=source_target+Vector3(0,.25,-1.5);game.cargo.actor.velocity=Vector3.ZERO
	if command=="approach" and active():game.cargo.actor.position=target+Vector3(0,.25,3.5);game.cargo.actor.velocity=Vector3.ZERO
	var inspect:=Vector2.ZERO
	if game.touch_controls.regions.has("exit"):inspect=game.touch_controls.regions.exit.get_center()*game.hud.size.x/720
	var a:Vector2=primary.get_global_rect().get_center();var b:Vector2=secondary.get_global_rect().get_center()
	JavaScriptBridge.eval("window.fedupCareer="+JSON.stringify({"orb_equipped":ledger.orb_equipped,"dismiss":[dismiss.get_global_rect().get_center().x,dismiss.get_global_rect().get_center().y],"energy":game.cargo.actor.energy,"money":ledger.money,"contract":ledger.contracts.get("market_recovery",""),"active":active(),"on_foot":game.cargo.on_foot,"outfit":game.cargo.actor.outfit,"uniform":ledger.uniform,"egg":ledger.egg,"prompt":prompt,"inspect":[inspect.x,inspect.y],"primary":[a.x,a.y],"secondary":[b.x,b.y],"viewport":[game.hud.size.x,game.hud.size.y],"panel":[panel.position.x,panel.position.y,panel.size.x,panel.size.y],"position":[game.cargo.actor.position.x,game.cargo.actor.position.z],"guidance_target":[guidance_target().x,guidance_target().z],"objective":objective(),"guidance_label":guidance_label(),"interaction":nearby_interaction(),"action_hint":preload("res://scripts/context_action.gd").current(game),"action_badge":[game.action_prompt.hit.get_global_rect().get_center().x,game.action_prompt.hit.get_global_rect().get_center().y],"touch":game.touch_controls.enabled,"deliveries":game.fleet.deliveries}))
