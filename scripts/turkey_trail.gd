extends Node3D
## One employer-issued vehicle contract in the existing world, not a new mode.
const JOB="turkey-trail-harvest-001"
const ADDRESS="market-harvest-desk"
const FARM=Vector3(-102,0,92)
const WINTER_GATE=Vector3(-113,0,96.45)
const STALL=Vector3(-12,0,61)
const PARK=Vector3(-104,.15,85)
var game:Node
var ledger:RefCounted
var consignment:=preload("res://scripts/delivery_ledger.gd").new()
var receipt:Dictionary={}
var panel:PanelContainer
var portrait:=preload("res://scripts/speaker_portrait.gd").new()
var heading:Label
var copy:Label
var primary:Button
var cancel:Button
var marker:Label3D
var market_sign:Label3D
var route:=0
var prompt:=""
var reloading:=false

func borrowed() -> bool:return ledger.vehicle_loans.has("turkey")
func completed() -> bool:return ledger.contracts.get(JOB,"")=="completed"
func returned() -> bool:
	return completed() and not borrowed()

func exploring() -> bool:
	# Preserve the original orb's signal and the recoverable dumpster objective.
	if game.recovery_mode:return game.career.survey()
	return returned() and ledger.egg!="dumpster" and not ledger.original_equipped()

func eligible() -> bool:return ledger.employment=="terminated" and ledger.contracts.get("market_recovery","")=="completed"
func points() -> Array:
	return [Vector3(-46,0,51.5),Vector3(-46,0,85),Vector3(-104,0,85)] if completed() else [Vector3(-46,0,85),Vector3(-46,0,51.5),Vector3(-12,0,51.5)]
func target() -> Vector3:
	if borrowed() and game.cargo.on_foot and route<points().size():return game.van.position
	if borrowed() and route<points().size():return points()[route]
	return FARM if not borrowed() or completed() else STALL
func objective() -> String:
	if game.recovery_mode and borrowed() and not completed():return game.cargo.hunt.guidance().text
	if not borrowed():return "TURKEY TRAIL FARM / HARVEST JOB / FOLLOW GOLD MARKER" if not completed() else "FARM CONTRACT COMPLETE / "+game.inventory_hint()+" / EXPLORE"
	if game.van.wrecked:return "BORROWED TURKEY DISABLED / PAUSE > RETURN TO FARM TO RETRY"
	if game.cargo.on_foot and route<points().size():return "RETURN BESIDE BORROWED TURKEY / X OR ENTER TO REMOUNT"
	if route<points().size():return "HARVEST DELIVERY / STEER + GAS / FOLLOW FARM ROUTE" if not completed() else "ORB EARNED / RETURN BORROWED TURKEY / FOLLOW FARM ROUTE"
	return ("FARM / STOP, DISMOUNT, INSPECT DESK" if completed() else "MARKET HARVEST DESK / STOP, DISMOUNT, HAND OVER PARCEL")
func nearby() -> bool:
	if game.recovery_mode and borrowed() and not completed():return false
	if not game.cargo.on_foot:return false
	var destination:=FARM if not borrowed() or completed() else STALL
	return game.cargo.player_position().distance_to(destination)<3.5

func _ready() -> void:
	ledger=game.career.ledger
	build_world();build_panel()
	if borrowed() and not game.recovery_mode:consignment.begin(1,JOB);consignment.assign_destination(0,ADDRESS)
	if borrowed() and get_tree().get_meta("caught_return",false):
		get_tree().remove_meta("caught_return")
		while not game.driving:await get_tree().process_frame
	call_deferred("resume_contract")

func resume_contract() -> void:
	if not borrowed() and not get_tree().get_meta("farm_return",false):return
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.start_drive();game.career.activated=true
	game.cargo.actor.set_outfit("civilian")
	game.incident.state="career_walk";game.cargo.complete=true;game.cargo.checkpoint.hide();game.cargo.arcade_run.route_index=game.highway.route_points.size();game.cargo.arcade_run.refresh_marker()
	if game.package_launch:
		game.package_launch.panel.hide()
		for item in game.package_launch.targets:item.hide()
	game.van.position=PARK;game.van.rotation.y=-PI/2;game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO
	game.van.delivery_complete=false;game.van.active=true
	if game.cargo.hunt:
		game.cargo.hunt.suspend()
		if borrowed() and not completed():
			game.cargo.hunt.reset(JOB)
			game.cargo.complete=false
			game.cargo.checkpoint.show()
			game.incident.state="harvest"
	if borrowed() and completed():route=points().size()
	if borrowed():
		game.cargo.on_foot=false;game.cargo.actor.set_enabled(false);game.van.driver_on_foot=false;game.van.engine_on=true;game.van.parking_brake=false
	else:
		if not game.cargo.on_foot:game.cargo.toggle_foot()
		game.cargo.actor.position=FARM+Vector3(0,.2,-2);game.cargo.actor.velocity=Vector3.ZERO;game.cargo.actor.mark_checkpoint()
		game.van.hide();game.van.collision_layer=0;game.van.collision_mask=0;game.van.active=game.recovery_mode
		get_tree().remove_meta("farm_return")
	game.fixed_camera.update_camera(0);game.van.notify_driver(objective())

func leave_dock() -> void:
	if not completed() and not ledger.complete_farm_job(game.cargo.hunt.receipt):
		game.van.notify_driver("SAVE FAILED / RETRY BEFORE LEAVING");return
	game.cargo.hunt.suspend()
	game.cargo.checkpoint.hide()
	game.incident.state="career_walk"
	game.van.delivery_complete=false;game.van.active=true
	game.van.parking_brake=false;game.van.engine_on=true
	route=0
	game.van.notify_driver(objective())

func reload_assignment(returning:=false) -> void:
	if reloading:return
	reloading=true;game.touch_controls.release_inputs()
	if not ledger.persistent:get_tree().set_meta("seasonal_snapshot",ledger.snapshot())
	get_tree().set_meta("farm_return",returning);get_tree().set_meta("start_selected_location",true)
	await game.show_loading("TURKEY TRAIL / "+("RETURNING WORK VEHICLE..." if returning else "PREPARING YOUR BORROWED TURKEY..."))
	get_tree().reload_current_scene.call_deferred()

func interact() -> void:
	if not nearby():return
	game.touch_controls.release_inputs();game.cargo.actor.set_physics_process(false)
	prompt="info" if not eligible() else ("return" if borrowed() and completed() else ("delivery" if borrowed() else ("done" if completed() else "offer")))
	heading.text="TURKEY TRAIL FARM / HARVEST COURIER"
	match prompt:
		"info":copy.text="Looking for work? Help Corner Market find their missing box first. Then come back here. We'll lend you a turkey. Yes, you ride it.";primary.text="BACK TO CURRENT ASSIGNMENT"
		"offer":copy.text="Part-time harvest work! Borrow our Gobble Express turkey and take one produce parcel to the Market Harvest Desk. Park, dismount and hand it over. Your bonus: one collectible power orb from our promotional shipment. Paperwork stamp: H-17. DEMO CONTRACT: open year-round.";primary.text="ACCEPT JOB / BORROW TURKEY"
		"delivery":copy.text="Market Harvest Desk / correct produce parcel. Hand it over to complete this unique assignment and receive one promotional orb. Bring the borrowed turkey within 10 m.";primary.text="HAND OVER HARVEST PARCEL"
		"return":copy.text="Gobble Express is home! Keep the orb. When the H-17 crate arrived, the barn radio played three notes. Visit the H-17 transmitter. Corner Market has paid work. Come back here for a $40 signal scanner.";primary.text="RETURN BORROWED TURKEY"
		"done":copy.text="The turkey is off duty. The H-17 stamp on the bonus crate matches the one on that FedUp paperwork. Whoever packed it left the supplier line blank.";primary.text="CONTINUE EXPLORING"
	if game.recovery_mode and prompt=="return" and ledger.egg=="dumpster":
		copy.text="Gobble Express is home! Keep the farm orb. The transmitter needs the original H-17 orb. Check the dumpster where you left your uniform, then take it to the transmitter."
	if game.recovery_mode and prompt=="done":
		heading.text="FARM SUPPLY / BALANCE $%d" % ledger.money
		copy.text="Corner Market has paid work. Our scanner widens the beam and reads it faster. Even picks up the barn radio."
		primary.text="BUY SCANNER / $40" if ledger.money>=ledger.SCANNER_PRICE else "NEED $40 / CLOSE"
		if ledger.has_scanner():
			copy.text="Your scanner is tuned. Stay inside each cyan beam until the reading finishes. Looking for more work? Try Corner Market."
			primary.text="BACK TO TOWN"
	if game.recovery_mode and prompt=="offer":
		copy.text="Our harvest box fell off a truck. Ride Gobble Express to the gold area and bring the box to the FedUp bay. Hold GAS or Space to hop. Bring the bird back and keep the orb."
	cancel.text="NOT NOW";panel.show()

func confirm() -> void:
	if prompt=="done" and game.recovery_mode and not ledger.has_scanner() and ledger.money>=ledger.SCANNER_PRICE:
		if not ledger.buy_scanner():
			copy.text="Could not save purchase. You still have your money."
			return
		heading.text="SCANNER FITTED / $%d LEFT" % ledger.money
		copy.text="Walk into the wider cyan beam. A normal reading now takes half a second."
		primary.text="BACK TO TOWN"
		cancel.text="CLOSE"
		return
	match prompt:
		"offer":
			if ledger.accept_farm_job():reload_assignment();return
			copy.text="Could not save this assignment. No vehicle loan was issued. Try again when local saving is available.";return
		"delivery":
			if game.van.position.distance_to(STALL)>10:copy.text="Bring the borrowed turkey beside the market desk first. Follow the gold marker; stop and dismount.";return
			if receipt.is_empty():
				if not consignment.hand_over(0,ADDRESS):return
				receipt=consignment.receipt(true,true)
			if ledger.complete_farm_job(receipt):route=0;game.cargo.actor.mark_checkpoint();game.van.notify_driver("HARVEST DELIVERED / ONE VIOLET ORB STORED / RETURN THE FARM'S TURKEY")
			else:copy.text="Reward could not be saved. Try again; no additional orb has been granted.";return
		"return":
			if ledger.return_farm_vehicle():reload_assignment(true);return
			copy.text="Could not save the vehicle return. Your loan and reward remain recorded. Please try again.";return
	close()

func return_early() -> void:
	if not borrowed():game.van.notify_driver("NO BORROWED FARM VEHICLE TO RETURN");return
	if ledger.return_farm_vehicle():reload_assignment(true)
	else:game.van.notify_driver("COULD NOT SAVE FARM RETURN / LOAN PRESERVED / PLEASE RETRY")

func close() -> void:
	panel.hide();prompt="";game.cargo.actor.set_physics_process(game.cargo.on_foot);game.touch_controls.release_inputs()

func build_panel() -> void:
	panel=PanelContainer.new();panel.theme=game.menu.theme;game.hud.add_child(panel);panel.add_child(portrait)
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("201b30");skin.border_color=Color("ffd044");skin.set_border_width_all(3);skin.set_corner_radius_all(12);skin.set_content_margin_all(12);panel.add_theme_stylebox_override("panel",skin)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",8);panel.add_child(column)
	heading=Label.new();heading.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));heading.modulate=Color("ffd044");heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(heading)
	copy=Label.new();copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(copy)
	primary=Button.new();cancel=Button.new()
	for button in [primary,cancel]:button.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));column.add_child(button)
	primary.pressed.connect(confirm);cancel.pressed.connect(close);preload("res://scripts/action_marquee.gd").decorate(primary);panel.hide()

func label(at:Vector3,text:String,root:Node3D) -> Label3D:
	var sign:=Label3D.new();sign.font=preload("res://assets/fonts/Bangers-Regular.ttf");sign.text=text;sign.font_size=40;sign.pixel_size=.014;sign.modulate=Color("ffd044");sign.outline_size=8;sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED;root.add_child(sign);sign.position=at;return sign

func build_winter_gate(m:RefCounted) -> void:
	# Snow falls year-round at the winter paddock.
	var base:=WINTER_GATE
	var ink:=Color("221b39")
	var ice:=Color("bbf5fc")
	for side in [-1,1]:
		var foot:Vector3=base+Vector3.RIGHT*side*4.35
		m.box(foot+Vector3.UP*2.3,Vector3(.58,4.6,.58),ink)
		for j in 9:
			m.box(foot+Vector3.UP*(.25+j*.48),Vector3(.46,.46,.63),Color("db3753") if j%2==0 else ice)
		m.ball(foot+Vector3.UP*4.75,Vector3.ONE*.89,m.GOLD)
		for k in 3:
			var pine:=CylinderMesh.new()
			pine.top_radius=0;pine.bottom_radius=1.45-k*.23;pine.height=2.1;pine.radial_segments=8
			var at:Vector3=foot+Vector3(side*1.95,1.35+k*.94,1.1)
			m.shape(pine,at,Color("20615c"))
			m.shape(pine,at+Vector3.UP*.37,ice,Vector3(.7,.72,.7))
	m.box(base+Vector3.UP*3.7,Vector3(9,1.5,.45),ink)
	m.box(base+Vector3.UP*4.49,Vector3(9.3,.18,.6),ice)
	for k in 15:m.ball(base+Vector3(-3.92+k*.56,2.88,-.27),Vector3.ONE*.23,[ice,m.GOLD,Color("ff5577")][k%3])
	m.batch()
	var banner:=label(base+Vector3(0,6.55,0),"WINTER WONDERLAND",self)
	banner.modulate=ice;banner.pixel_size=.026;banner.no_depth_test=true
	var soon:=label(base+Vector3(0,4.88,0),"STOP HERE / OR USE MISSION ARCHIVE",self)
	soon.pixel_size=.019;soon.no_depth_test=true
	var snow:=CPUParticles3D.new()
	snow.position=base+Vector3.UP*6
	snow.amount=96;snow.lifetime=4.0;snow.preprocess=3.0
	snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents=Vector3(6,.3,2)
	snow.gravity=Vector3(.16,-.75,0)
	snow.initial_velocity_min=.12;snow.initial_velocity_max=.52
	var flake:=BoxMesh.new();flake.size=Vector3.ONE*.085
	var white:=StandardMaterial3D.new();white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material=white;snow.mesh=flake;add_child(snow)

func build_world() -> void:
	var world:Node=game.highway
	for section in [[Vector3(-46,0,51.5),Vector3(-46,0,85)],[Vector3(-46,0,85),Vector3(-110,0,85)]]:
		world.road(section[0],section[1],"TURKEY TRAIL ACCESS")
		var side:Vector3=Vector3(-(section[1]-section[0]).z,0,(section[1]-section[0]).x).normalized()*8.5
		for sign_value in [-1,1]:world.streets.walkway(section[0]+side*sign_value,section[1]+side*sign_value,3.0,"")
	world.streets.raised(Vector3(-14,0,62),Vector3(-10,0,62),3.0)
	world.streets.finish()
	var m:=preload("res://scripts/fleet_models.gd").new();m.art=preload("res://scripts/fleet_art_style.gd").new();m.root=self
	# Farm is an intentional spacious-site exception, away from urban frontages.
	m.box(Vector3(-110,3,67),Vector3(18,6,14),Color("a64c36"));m.box(Vector3(-110,6.1,67),Vector3(19,.3,15),Color("292735"))
	var roof:=PrismMesh.new();roof.size=Vector3(19,3,15);m.shape(roof,Vector3(-110,7.5,67),Color("292735"))
	for x in [-116,-104]:m.box(Vector3(x,3,74.1),Vector3(.18,5.8,.16),Color("f3ebd8"))
	for x in [-118,-102]:
		m.box(Vector3(x,3,74.1),Vector3(.22,6,.22),Color("f3ebd8"))
		m.box(Vector3(x,3,74.3),Vector3(1.8,1.8,.15),Color("262331"));m.box(Vector3(x,3,74.4),Vector3(1.5,1.5,.1),Color("8ec4cf"))
	m.box(Vector3(-110,2,74.2),Vector3(5,4,.2),Color("f3ebd8"));m.box(Vector3(-110,2,74.4),Vector3(4.5,3.6,.1),Color("48265f"))
	for side in [-1,1]:m.rod(Vector3(-110,0.3,74.5),Vector3(-110+side*2.1,3.7,74.5),.055,Color("ffd044"))
	# Inset barn doors, cream trim and contrasting slats inside the existing facade.
	for side in [-1,1]:
		for plank in 4:
			m.box(Vector3(-110+side*(3.1+plank*.74),2.9,74.04),Vector3(.62,5.6,.06),Color("bd5336"))
		m.box(Vector3(-110+side*1.08,2,74.49),Vector3(.13,3.55,.1),Color("37213f"))
	m.box(Vector3(-110,4.38,74.2),Vector3(6,.25,.5),Color("272335"))
	m.box(Vector3(-110,4.55,74.2),Vector3(6,.1,.52),Color("ffc443"))
	for i in 7:m.box(Vector3(-123+i*3,.7,96.5),Vector3(.12,1.4,.12),Color("b98b55"))
	m.box(Vector3(-114,.65,96.5),Vector3(18,.12,.12),Color("f3ebd8"));m.box(Vector3(-114,1.1,96.5),Vector3(18,.12,.12),Color("f3ebd8"))
	for center in [FARM+Vector3(0,0,2),STALL+Vector3(0,0,2)]:
		m.box(center+Vector3.UP*.6,Vector3(4,1.2,1.3),Color("754d37"))
		for side in [-1,1]:m.rod(center+Vector3(side*1.9,0,0),center+Vector3(side*1.9,3,0),.07,Color("262331"))
		# Ink-edged canopy, striped valance and gold counter rail.
		m.box(center+Vector3(0,2.9,0),Vector3(4.16,.16,2.42),Color("252032"))
		for stripe in 8:
			var tone:=Color("f78c2f") if stripe%2 else Color("fff1d0")
			var x:float=-1.75+stripe*.5
			m.box(center+Vector3(x,3.04,0),Vector3(.5,.15,2.3),tone)
			m.box(center+Vector3(x,2.77,-1.17),Vector3(.48,.45,.12),tone)
		m.box(center+Vector3(0,1.14,0),Vector3(4.1,.18,1.4),Color("252032"))
		m.box(center+Vector3(0,1.25,0),Vector3(4.08,.08,1.38),Color("ffbf35"))
		for i in 5:m.ball(center+Vector3(-1.4+i*.7,1.3,0),Vector3(.45,.4,.4),Color("e98932"))
	m.box(Vector3(-99,.4,94),Vector3(1.1,.8,1),Color("bb8b58"))
	m.box(Vector3(-99,.81,94),Vector3(.22,.03,1.02),Color("ffe0a2"))
	m.box(Vector3(-99,.42,93.49),Vector3(.68,.38,.03),Color("fff1d0"))
	m.batch()
	if game.recovery_mode:build_winter_gate(m)
	label(Vector3(-110,9.5,74),"TURKEY TRAIL FARM",self)
	market_sign=label(STALL+Vector3(0,3.8,2),"MARKET HARVEST DESK",self)
	label(Vector3(-99,1.3,94),"BONUS STOCK / H-17",self)
	marker=label(FARM+Vector3.UP*3,"FARM JOB / INSPECT",self)
	# Props keep their footprint; the receiving aisle remains open.
	for data in [[Vector3(-110,3,67),Vector3(18,6,14)],[FARM+Vector3(0,.6,2),Vector3(4,1.2,1.3)],[STALL+Vector3(0,.6,2),Vector3(4,1.2,1.3)]]:
		var body:=StaticBody3D.new();add_child(body);body.position=data[0];var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=data[1];shape.shape=box;body.add_child(shape)

func _process(_delta:float) -> void:
	if OS.has_feature("web") and "--seasonal-qa" in OS.get_cmdline_user_args():publish_qa()
	if not game.driving:return
	market_sign.visible=not borrowed() and not game.recovery_mode
	if game.recovery_mode and borrowed() and game.cargo.hunt.visible:
		marker.hide();return
	marker.visible=eligible() and not returned() and not nearby() and game.cargo.player_position().distance_to(target())>8
	marker.position=target()+Vector3.UP*3;marker.text="FARM / INSPECT" if not borrowed() else ("RETURN FARM VEHICLE" if completed() else "HARVEST DELIVERY")
	if borrowed() and not game.cargo.on_foot and route<points().size() and game.van.position.distance_to(points()[route])<6:route+=1
	if panel.visible:
		var size:Vector2=game.hud.size;var css:=float(game.get_window().size.y)
		if OS.has_feature("web"):css=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
		var ratio:=size.y/maxf(1,css);var width:=minf(740,size.x-24);panel.size.x=width;copy.custom_minimum_size.x=width-24
		heading.add_theme_font_size_override("font_size",roundi(22*ratio));copy.add_theme_font_size_override("font_size",roundi(17*ratio))
		for button in [primary,cancel]:button.custom_minimum_size.y=44*ratio;button.add_theme_font_size_override("font_size",roundi(18*ratio))
		panel.size.y=0;panel.position=Vector2((size.x-width)*.5,size.y-panel.get_combined_minimum_size().y-12)
		portrait.present(panel,"MARKET" if prompt=="delivery" else "TURKEY TRAIL",ratio)

func button_point(button:Button) -> Array:
	var at:=button.get_global_rect().get_center();return [at.x,at.y]

func publish_qa() -> void:
	var command:=str(JavaScriptBridge.eval("window.fedupSeasonalCommand || ''"));JavaScriptBridge.eval("window.fedupSeasonalCommand=''")
	if command=="offer":
		ledger.employment="terminated";ledger.uniform="dumpster";ledger.egg="inventory";ledger.contracts["market_recovery"]="completed";ledger.money=25;ledger.sync_orbs()
		game.career.begin_on_foot();game.cargo.actor.position=FARM+Vector3(0,.2,-2);game.cargo.actor.velocity=Vector3.ZERO
	if command=="market" and borrowed():
		game.van.position=Vector3(-12,.15,51.5);game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO;route=3
		if not game.cargo.on_foot:game.cargo.toggle_foot()
		game.cargo.actor.position=STALL+Vector3.UP*.2;game.cargo.actor.velocity=Vector3.ZERO
	if command=="return" and borrowed() and completed():
		game.van.position=PARK;game.van.speed=0;game.van.velocity=Vector3.ZERO;game.van.planar_velocity=Vector3.ZERO;route=3
		if not game.cargo.on_foot:game.cargo.toggle_foot()
		game.cargo.actor.position=FARM+Vector3(0,.2,-1);game.cargo.actor.velocity=Vector3.ZERO
	if command=="inventory_review":
		ledger.employment="terminated";ledger.uniform="dumpster";ledger.egg="inventory";ledger.contracts["market_recovery"]="completed";ledger.money=25;ledger.sync_orbs()
		ledger.accept_farm_job();ledger.complete_farm_job({"job_id":JOB,"packages":1});game.career.open_inventory()
	if command=="inventory":game.career.open_inventory()
	if command=="close_inventory":game.career.close_panel()
	if command=="duplicate":ledger.complete_farm_job({"job_id":JOB,"packages":1})
	var inventory:Dictionary={}
	for key in ["primary","secondary","dismiss","next_orb"]:
		var button:Button=game.career.get(key);inventory[key]=button_point(button)
	var screen:Vector2=game.hud.size
	var stick:Vector2=game.touch_controls.regions.stick.get_center()*screen.x/720 if game.touch_controls.regions.has("stick") else Vector2.ZERO
	inventory["cards"]=[]
	for button in game.career.inventory_ui.card_buttons:inventory.cards.append(button_point(button))
	var access:Vector2=Vector2.ZERO
	if game.touch_controls.enabled and game.touch_controls.regions.has("inventory"):access=game.touch_controls.regions.inventory.get_center()*screen.x/720
	elif game.hud_shortcuts:access=game.hud_shortcuts.get_child(0).get_global_rect().get_center()
	inventory["access"]=[access.x,access.y]
	inventory["vehicle_position"]=[game.van.position.x,game.van.position.z]
	inventory["selected"]=ledger.available_orb_id();inventory["equipped"]=ledger.equipped_orb_id();inventory["confirming"]=game.career.inventory_ui.confirming
	JavaScriptBridge.eval("window.fedupSeasonal="+JSON.stringify({"vehicle_action":game.touch_controls.exit_label(),"stick":[stick.x,stick.y],"borrowed":borrowed(),"completed":completed(),"orbs":ledger.orb_count(),"receipts":ledger.seasonal_receipts.size(),"vehicle":game.vehicle_id,"on_foot":game.cargo.on_foot,"prompt":prompt,"primary":button_point(primary),"cancel":button_point(cancel),"viewport":[screen.x,screen.y],"panel":[panel.position.x,panel.position.y,panel.size.x,panel.size.y],"inventory":inventory,"inventory_panel":[game.career.panel.position.x,game.career.panel.position.y,game.career.panel.size.x,game.career.panel.size.y],"inventory_prompt":game.career.prompt,"objective":objective(),"energy":game.cargo.actor.energy}))
