extends Control
## Original vector-drawn comic cockpit. Numbers use live vehicle telemetry.
var speed := 0.0
var gear := "N"
var steering := 0.0
var phase := 0.0
var distance := 0.0
var inside := false
var font: Font
var title_font: Font
var mirror_texture: Texture2D
var illustration: Texture2D
var vehicle: Node
var navigation: Node
var show_gps := true
var show_mirror := true
var show_controls := false
var expanded_map := false
var traffic: Node
var cargo: Node
var last_redraw_us := 0
var action_prompt_visible:=false
var pickup_pulse:=0.0
var pickup_increment:=0
var seen_recovered:=0
var compact_art:=preload("res://scripts/compact_dashboard.gd").new()
var touch_preview:=false # Native layout review only; normal play uses the device.
var objective_attention:=0.0
var previous_objective:=""
var clock_heading:=""
var feedback_text:=""
var feedback_time:=0.0
var feedback_seen:=""
const INK := Color("10121e")
const PANEL := Color("202332")
const CREAM := Color("f3ebd8")
const CYAN := Color("8de0e9")
const GOLD := Color("ffd044")
const PURPLE := Color("6a39a0")
const BODY_FACE=preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const BOLD_FACE=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const LOGO_FACE=preload("res://assets/fonts/Bangers-Regular.ttf")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The same bundled faces as touch controls, menus and the dispatch report.
	font=BODY_FACE;title_font=BOLD_FACE
	if ResourceLoader.exists("res://assets/art/cockpit_illustrated_v2.png"):
		illustration = load("res://assets/art/cockpit_illustrated_v2.png")

func _process(delta:float) -> void:
	if not cargo:return
	var feedback_key:=str(cargo.popup_last_at)+":"+str(vehicle.notice_last_at)
	if feedback_key!=feedback_seen:
		feedback_seen=feedback_key
		var latest:String=cargo.popup if mission_message_active() else vehicle.notice
		var brief:=preload("res://scripts/guidance_copy.gd").feedback(latest)
		if not brief.is_empty():feedback_text=brief;feedback_time=3.0
	if feedback_time>0 and cargo.game.driving and not cargo.game.paused:
		feedback_time=maxf(0,feedback_time-delta);queue_redraw()
	var current:Dictionary=objective_presentation()
	if OS.has_feature("web") and ("--seasonal-qa" in OS.get_cmdline_user_args() or "--career-qa" in OS.get_cmdline_user_args()):
		JavaScriptBridge.eval("window.fedupGuidance="+JSON.stringify({"objective":current,"feedback":feedback_text if feedback_time>0 else "","action":preload("res://scripts/context_action.gd").current(cargo.game)}))
	var timed:bool=cargo.game.get("town_clock")!=null or cargo.game.get("zen_clock")!=null
	var key:String=str(current.text) if timed else str(current.title)+str(current.text)
	if timed and str(current.title)!=clock_heading:
		clock_heading=str(current.title)
		queue_redraw()
	if key!=previous_objective:
		previous_objective=key;objective_attention=3.0;queue_redraw()
	if objective_attention>0 and cargo.game.driving and not cargo.game.paused:
		objective_attention=maxf(0,objective_attention-delta);queue_redraw()
	if cargo.recovered!=seen_recovered:
		pickup_increment=maxi(0,cargo.recovered-seen_recovered)
		pickup_pulse=.55 if pickup_increment>0 else 0.0
		seen_recovered=cargo.recovered;queue_redraw()
	if pickup_pulse>0 and cargo.game.driving and not cargo.game.paused and not cargo.game.options.visible:
		pickup_pulse=maxf(0,pickup_pulse-delta);queue_redraw()

func package_counter_text() -> String:
	if cargo.hunt and cargo.hunt.visible:return "%d / %d FOUND" % [cargo.recovered,cargo.quota]
	if not cargo.spilled and cargo.game.package_launch:
		var delivered:=0
		for target in cargo.game.package_launch.targets:
			if target.confirmed:delivered+=1
		return "DELIVERIES %d / %d" % [delivered,cargo.game.package_launch.targets.size()]
	return "%02d / %02d SECURED" % [cargo.recovered,cargo.quota]

func package_counter_color() -> Color:
	return CREAM.lerp(GOLD,clampf(pickup_pulse/.55,0,1))

func update_state(kph: float, current_gear: String, meters: float, steer: float, angle: float, cockpit: bool) -> void:
	speed = kph/1.609344
	gear = current_gear
	distance = meters
	steering = steer
	phase = angle
	inside = cockpit
	# Keep telemetry current; reuse the recorded drawing between HUD updates.
	# Vehicle simulation and character animation retain their own cadence.
	var now := Time.get_ticks_usec()
	if now-last_redraw_us >= 33333:
		last_redraw_us=now
		queue_redraw()

func caption(at: Vector2, value: String, size_px: int, color := CREAM, bold := false) -> void:
	var face: Font = title_font if bold else font
	draw_string(face,at+Vector2(1,2),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,INK)
	draw_string(face,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)

func shape(points: Array, fill: Color, width := 4.0) -> void:
	var pts := PackedVector2Array(points)
	draw_colored_polygon(pts,fill)
	pts.append(pts[0])
	draw_polyline(pts,INK,width,true)

func panel(rect: Rect2, color := PANEL, border := GOLD, width := 3) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(width+3)
	style.set_corner_radius_all(12)
	draw_style_box(style,rect.grow(3))
	style.border_color = border
	style.set_border_width_all(width)
	draw_style_box(style,rect)

func dial(center: Vector2, radius: float, value: float, maximum: float, label: String) -> void:
	draw_circle(center,radius+5,INK)
	draw_circle(center,radius+1,Color("827983"))
	draw_circle(center,radius-1,Color("ccc1b2"))
	for ring in 18:
		var shade := Color("101723").lerp(Color("2b3745"),ring/40.0)
		draw_circle(center+Vector2(0,ring*0.03),radius-3-ring*1.5,shade)
	draw_arc(center,radius-2,0,TAU,80,CREAM,2,true)
	draw_arc(center,radius-7,PI*1.03,PI*1.52,32,Color(0.75,0.85,0.9,0.18),3,true)
	if maximum == 5:
		draw_arc(center,radius-7,deg_to_rad(364),deg_to_rad(420),22,Color("d86250"),3,true)
	var tick_count := 25 if maximum == 5 else 50
	var tick_group := 5
	for i in tick_count+1:
		var angle := deg_to_rad(140.0+i*280.0/tick_count)
		var direction := Vector2(cos(angle),sin(angle))
		var major := i%tick_group == 0
		draw_line(center+direction*(radius-(13 if major else 8)),center+direction*(radius-5),CREAM,2 if major else 1,true)
		if major:
			var number := str(roundi(float(i)/tick_count*maximum))
			var pos := center+direction*(radius-23)
			draw_string(font,pos-Vector2(7,-4),number,HORIZONTAL_ALIGNMENT_LEFT,-1,10,CREAM)
	var angle := deg_to_rad(140+clampf(value/maximum,0,1)*280)
	var direction := Vector2(cos(angle),sin(angle))
	draw_line(center-direction*9,center+direction*(radius-16),INK,6,true)
	draw_line(center-direction*9,center+direction*(radius-16),Color("ff694b"),3,true)
	draw_circle(center,5,INK)
	draw_circle(center,2,CREAM)
	var label_width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	caption(center+Vector2(-label_width/2,radius*0.78),label,10)

func _draw() -> void:
	if compact_layout():
		draw_compact()
		draw_package_guide()
		draw_feedback()
		return
	if desktop_arcade():
		preload("res://scripts/desktop_dashboard.gd").draw(self)
		draw_package_guide()
		draw_feedback()
		return
	var factor:=minf(size.x/1280.0,size.y/720.0)
	draw_set_transform((size-Vector2(1280,720)*factor)/2,0,Vector2.ONE*factor)
	if inside:
		draw_cab()
	draw_brand()
	if zen_mode():
		panel(Rect2(1012,78,242,48))
		caption(Vector2(1025,108),"ZEN DRIVE / NO RUSH",18,CYAN,true)
	else:
		panel(Rect2(1012,78,242,48))
		caption(Vector2(1025,95),"DRIVER ENERGY" if cargo and cargo.on_foot else "TRUCK ENERGY",12,GOLD,true)
		draw_energy(Rect2(1025,102,216,14))
	if cargo:
		preload("res://scripts/objective_ribbon.gd").paint(self,Rect2(365,64,610,86),24,13)
	if show_gps:
		draw_route()
	if not inside and not (cargo and cargo.on_foot):
		panel(Rect2(1012,533,242,151))
		caption(Vector2(1032,565),"GROUND SPEED",13,GOLD,true)
		caption(Vector2(1030,622),"%03d" % roundi(speed),55,CREAM,true)
		caption(Vector2(1150,621),"mph",21,CYAN,true)
		caption(Vector2(1034,656),gear+"  /  AUTOMATIC",15)
		if vehicle:
			caption(Vector2(1034,676),"FUEL %.1f GAL / %d MI EST." % [vehicle.fuel_gallons,roundi(vehicle.fuel_gallons*18)],11,GOLD)
			draw_status()
	if cargo and cargo.on_foot:
		if not zen_mode() and not (cargo.game.career and cargo.game.career.active()):
			panel(Rect2(1012,533,242,64),PANEL,GOLD if pickup_pulse>0 else PURPLE,2)
			caption(Vector2(1026,557),package_counter_text(),22,package_counter_color(),true)
			caption(Vector2(1028,580),"AUTO RETURN / +%d" % pickup_increment if pickup_pulse>0 else "RETURN TO VAN" if cargo.hunt and cargo.ledger.secured() else "WALK OVER LOOSE PACKAGES",11,CYAN)
		caption(Vector2(278,701),"X INSPECT NEARBY / WASD MOVE / SHIFT RUN / C VIEW" if cargo.game.career and cargo.game.career.active() else ("X ENTER TRUCK / WASD SCREEN MOVE / SHIFT RUN / C OVERVIEW" if cargo.arcade_run else "X ENTER TRUCK WHEN NEAR / WASD WALK / SHIFT RUN / DRAG LOOK / G RECENTER"),14,CREAM,true)
		if cargo.can_enter_truck():
			preload("res://scripts/dashboard_ink.gd").plate(self,Rect2(1004,606,252,54),false,true)
			caption(Vector2(1020,640),"[X]  ENTER TRUCK",22,GOLD,true)
	elif cargo and cargo.arcade_run:
		caption(Vector2(278,701),("WASD: DIRECTION / SPACE: GAS / SHIFT: BRAKE / C VIEW / X WALK" if cargo and cargo.game.highway.get("manual_arcade")==true else "WASD / ARROWS: POINT TO DRIVE / RELEASE TO STOP / C VIEW / X WALK"),12,CREAM,true)
	elif show_controls:
		caption(Vector2(278,701),"WASD DRIVE  Q/E BLINKERS  H HAZARD  L LIGHTS  TAB OPTIONS",12,CREAM,true)
	else:
		caption(Vector2(278,701),("WASD: DIRECTION / SPACE: GAS / SHIFT: BRAKE / C VIEW / X WALK" if cargo and cargo.game.highway.get("manual_arcade")==true else "WASD / ARROWS: POINT TO DRIVE / RELEASE TO STOP / C VIEW / X WALK") if cargo and cargo.arcade_run else ("WASD WALK / SHIFT RUN / X ENTER / DRAG LOOK / G RECENTER" if cargo and cargo.on_foot else "TAB OPTIONS / M MAP / C VIEW / DRAG LOOK / G RECENTER / ESC PAUSE"),12,CREAM,true)
	caption(Vector2(36,112),"%05.2f mi" % [distance/1609.344],13,CREAM)
	draw_package_guide()
	if cargo and cargo.game.incident and cargo.game.incident.state=="assignment":
		var rules:RefCounted=cargo.game.incident.dispatch
		caption(Vector2(278,680),"RECOVER ALL EIGHT / DAMAGE AFFECTS YOUR MEDAL" if cargo.hunt else "PLAN %d / ENERGY %d%% MIN / PEOPLE %d/5 / CARS %d/5" % [rules.ignores,rules.minimum_energy(),rules.pedestrians,rules.vehicles],14,GOLD)

	draw_feedback()

func draw_feedback() -> void:
	if feedback_time<=0 or not cargo or not cargo.arcade_run or not cargo.game.driving or cargo.game.paused:return
	if cargo.game.career and cargo.game.career.panel.visible:return
	if cargo.game.seasonal and cargo.game.seasonal.panel.visible:return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var ratio:=size.x/720.0 if compact_layout() else minf(size.x/1280.0,size.y/720.0)
	var rect:=feedback_bounds()
	panel(rect,PANEL,GOLD,2)
	draw_string(BOLD_FACE,rect.position+Vector2(16,25)*ratio,feedback_text,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(22*ratio),CREAM)

func feedback_bounds() -> Rect2:
	var ratio:=size.x/720.0 if compact_layout() else minf(size.x/1280.0,size.y/720.0)
	var h:=size.y/ratio
	var px:=roundi(22*ratio)
	var width:=minf(size.x-24*ratio,BOLD_FACE.get_string_size(feedback_text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+32*ratio)
	var y:=size.y-(preload("res://scripts/hud_layout.gd").deck_height(h)+50)*ratio if compact_layout() else (size.y-720*ratio)*.5+170*ratio
	return Rect2(Vector2((size.x-width)*.5,y),Vector2(width,36*ratio))

func draw_package_guide() -> void:
	if not cargo:return
	if desktop_arcade() and expanded_map:return
	var recall:bool=cargo.game.incident and cargo.game.incident.recalling()
	var career:bool=cargo.game.career and cargo.game.career.active()
	if cargo.complete and not recall and not career:return
	if zen_mode() and not cargo.on_foot:return
	var camera:Camera3D=cargo.actor.camera if cargo.on_foot else vehicle.camera
	var target:=Vector3.ZERO
	var label:=""
	var tone:=GOLD
	if cargo.game.highway.get("manual_arcade")==true:
		var step:Dictionary=preload("res://scripts/player_guidance.gd").step(cargo)
		if not step.get("navigate",true):return
		target=step.target+Vector3.UP;label=step.label
		if label.begins_with("PURPLE"):tone=Color("c995ff")
	elif career:
		target=cargo.game.career.guidance_target()+Vector3.UP;label=cargo.game.career.guidance_label()
	elif recall and not cargo.on_foot:
		target=cargo.game.incident.target+Vector3.UP;label="RECALL / ALIEN PARCEL"
	elif cargo.game.package_launch and cargo.game.package_launch.guidance_active():
		var launch:Node3D=cargo.game.package_launch
		var missed:bool=cargo.ledger.manifest.get(launch.package_id)=="missed"
		target=(launch.parcel.global_position if missed else launch.target.global_position)+Vector3.UP
		label="BOX %02d / RECOVER" % (launch.package_id+1) if missed else launch.target.address
	elif cargo.on_foot:
		var item:Dictionary=cargo.safety.nearest()
		if not item.is_empty():
			target=item.body.global_position+Vector3.UP*.9
			label="BOX %02d" % (int(item.id)+1)
		elif cargo.arcade_run or zen_mode():
			target=vehicle.global_position+Vector3.UP;label="TRUCK";tone=CYAN
		else:return
	elif cargo.arcade_run:
		target=cargo.arcade_run.target()+Vector3.UP*.4
		label="COLLECTION" if cargo.arcade_run.route_finished() else "ROUTE %d/%d" % [cargo.arcade_run.route_index+1,cargo.game.highway.route_points.size()]
		tone=CYAN if cargo.arcade_run.route_finished() else Color("c995ff")
	else:return
	var checkpoint:Vector3=cargo.arcade_run.target()+Vector3.UP*.4 if route_hint_active() else target
	if route_hint_active() and tone==Color("c995ff") and target.distance_to(checkpoint)>4:
		label="FOLLOW ROAD";tone=CYAN
	var badge:=draw_navigation_marker(target,label,tone)
	if route_hint_active() and (target.distance_to(checkpoint)>4 or tone!=Color("c995ff")):
		draw_navigation_marker(checkpoint,"PURPLE ROUTE %d/%d" % [cargo.arcade_run.route_index+1,cargo.game.highway.route_points.size()],Color("c995ff"),badge)

func route_hint_active() -> bool:
	if cargo and cargo.hunt:return false
	if cargo and not preload("res://scripts/delivery_instructions.gd").arrival(cargo).is_empty():return false
	return cargo and cargo.arcade_run and not cargo.complete and not cargo.arcade_run.route_finished() and not (cargo.game.career and cargo.game.career.active()) and (not cargo.game.incident or cargo.game.incident.state in ["delivery","assignment"])

func draw_navigation_marker(target:Vector3,label:String,tone:Color,avoid:=Rect2()) -> Rect2:
	var camera:Camera3D=cargo.actor.camera if cargo.on_foot else vehicle.camera
	var projected:=camera.unproject_position(target)
	var center:=size/2
	var compact:=compact_layout();var factor:=size.x/720 if compact else minf(size.x/1280,size.y/720)
	var design_height:=size.y/factor
	var top:float=(240 if design_height>=600 else 90)*factor if compact else 145*factor
	var bottom:float=size.y-(preload("res://scripts/hud_layout.gd").deck_height(design_height)+20)*factor if compact else size.y-155*factor
	if cargo.arcade_run and compact:bottom-=35*factor
	bottom=maxf(top+45,bottom)
	var bounds:=Rect2(Vector2(22,top),Vector2(size.x-44,bottom-top))
	if cargo.arcade_run and not compact:bounds=Rect2((size-Vector2(1280,720)*factor)*.5+Vector2(260,145)*factor,Vector2(730,385)*factor)
	if desktop_arcade():bounds=Rect2((size-Vector2(1280,720)*factor)*.5+Vector2(260,155)*factor,Vector2(730,350)*factor)
	var behind:=camera.is_position_behind(target)
	if behind:projected=center-(projected-center)
	# Leave room for the compact GPS when pointing to a distant story target.
	if compact and not expanded_map and cargo.game.career and cargo.game.career.active():
		if label=="UNKNOWN SIGNAL / INSPECT":label="SIGNAL"
		var gps:=compact_map_rect()
		if maxf(projected.y,top)<gps.end.y*factor+16:
			bounds.size.x=gps.position.x*factor-bounds.position.x-18
	var at:=projected.clamp(bounds.position,bounds.end)
	var edge:bool=behind or not bounds.has_point(projected)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if edge:
		var direction:Vector2=(projected-center).normalized()
		if direction.is_zero_approx():direction=Vector2.DOWN
		var side:=Vector2(-direction.y,direction.x)
		shape([at+direction*12,at-direction*8+side*7,at-direction*8-side*7],tone,2)
	else:
		shape([at+Vector2(0,-9),at+Vector2(7,0),at+Vector2(0,9),at+Vector2(-7,0)],tone,2)
	var meters:=roundi(cargo.player_position().distance_to(target))
	label+=" / %d m" % meters
	var css_width:float=get_window().size.x
	if OS.has_feature("web"):css_width=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().width"))
	var font_size:=clampi(roundi(13*size.x/maxf(320,css_width)),12,64)
	var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var label_at:=Vector2(clampf(at.x-width/2,bounds.position.x+8,bounds.end.x-width-8),minf(at.y+28,bottom+28))
	var badge:=Rect2(label_at+Vector2(-6,-font_size-2),Vector2(width+12,font_size+10))
	if avoid.has_area() and badge.intersects(avoid.grow(8)):
		var shift:=Vector2(0,-badge.size.y-12)
		if badge.position.y+shift.y<bounds.position.y:shift.y=-shift.y
		badge.position+=shift;label_at+=shift
	panel(badge,PANEL,tone,1)
	caption(label_at,label,font_size,tone)
	return badge

func status_message() -> String:
	if cargo and cargo.game.highway.get("manual_arcade")==true:return cargo.objective()
	if cargo and cargo.game.career and cargo.game.career.active():return cargo.game.career.objective()
	if cargo and cargo.on_foot and not vehicle.wrecked and not cargo.complete:return cargo.entry_instruction(touch_input()).to_upper()
	var message:String=cargo.objective() if cargo else ""
	if vehicle.notice_time>0:message=vehicle.notice
	if mission_message_active():
		message=cargo.popup
		if message.begins_with("COLLECTION INCOMPLETE"):message="%d PACKAGES LEFT / CHECK GPS" % cargo.remaining_notice
		elif message.begins_with("ALL "):message="ALL %d SECURED / TRUCK READY" % cargo.quota
		elif message.begins_with("DEMO COMPLETE"):message="ALL %d DELIVERED / ROUTE COMPLETE" % cargo.quota
	if message.begins_with("ON FOOT"):message="ON FOOT / WALK OVER PACKAGES"
	if message.begins_with("TRAINING COMPLETE"):message="DOWNTOWN OPEN / LIVE TRAFFIC"
	return message.replace("\n"," / ").to_upper()

func mission_message_active() -> bool:
	return cargo and cargo.popup_time>0 and (vehicle.notice_time<=0 or cargo.popup_last_at>=vehicle.notice_last_at)

func message_time() -> float:
	if cargo and cargo.game.highway.get("manual_arcade")==true:return 0
	if cargo and cargo.game.career and cargo.game.career.active():return 0
	if cargo and cargo.on_foot and not vehicle.wrecked and not cargo.complete:return 0
	return cargo.popup_time if mission_message_active() else vehicle.notice_time

func objective_presentation() -> Dictionary:
	var result:=base_objective()
	if cargo and cargo.game.get("zen_clock"):
		result.title=cargo.game.zen_clock.stamp()+" / "+str(result.title)
	if cargo and cargo.game.get("town_clock"):
		var cycle:Node=cargo.game.town_clock
		var time:String=cycle.stamp()
		if str(cargo.game.practice.get("id","")).begins_with("free_"):
			result={"title":"FREE PLAY","text":"EXPLORE THE TOWN","detail":"JUMP OR CLIMB ON FOOT" if cargo.on_foot else "STOP AND EXIT TO EXPLORE","urgent":false}
		if cycle.police_time>0:
			result.title="POLICE / "+time
			result.urgent=true
			result.text="GET AWAY FROM THE PATROL"
			result.detail="Turn a corner or outrun the car."
		elif cycle.alert>0:
			var energy:float=cargo.actor.energy if cargo.on_foot else 100-cargo.damage
			result.title="SHADOWS / %s" % time
			result.urgent=true
			result.text="SHAKE OR RUN / %d%%" % ceili(energy) if cycle.crowd else "SHADOWS / KEEP MOVING"
			result.detail=("SHAKE %d/4 OR FIND A STEADY STREETLIGHT" if cargo.on_foot else "CHANGE DIRECTION FAST / %d OF 4") % cycle.shakes
			if cargo.game.career.night_lead() and cargo.game.career.scan_count()==4:
				result.detail="STAY WITH THE CYAN ECHO / 5 OF 6"
		elif cycle.grace>3 and not cycle.notice.is_empty():
			result.text=cycle.notice
		else:
			result.title=time+" / "+str(result.title)
	return result

func base_objective() -> Dictionary:
	var info:Dictionary={"title":"NEXT ACTION","text":status_message() if cargo and vehicle else "","urgent":false}
	if not cargo:return info
	if cargo.hunt and cargo.hunt.visible:
		var job:Dictionary=cargo.hunt.guidance()
		info.title=cargo.hunt.title()
		if cargo.ledger.unsecured_count()>0:info.title="%d / %d FOUND" % [cargo.recovered,cargo.quota]
		info.text=job.text;info.detail=job.label
		if job.navigate:info.detail+=" / %d m" % roundi(cargo.player_position().distance_to(job.target))
		return info
	if cargo.arcade_run:
		var step:Dictionary=preload("res://scripts/player_guidance.gd").step(cargo)
		info.text=preload("res://scripts/guidance_copy.gd").objective(str(step.text))
		info.title="YOUR TASK"
		info.detail=preload("res://scripts/guidance_copy.gd").destination(str(step.label))
		if step.get("navigate",true):info.detail+=" / %d m" % roundi(cargo.player_position().distance_to(step.target))
		var farm:Node=cargo.game.seasonal
		if farm and farm.borrowed() and not farm.completed() and farm.route>=farm.points().size() and not cargo.on_foot:info.text="PARK AT THE HARVEST DESK"
		if farm and farm.exploring():
			if cargo.game.recovery_mode:info.title="SIGNAL SURVEY / $%d" % cargo.game.career.ledger.money
			else:
				info.title="TURKEY TRAIL COMPLETE"
				info.detail=cargo.game.inventory_hint()
		if info.text=="TRY YOUR POWER ORB":info.detail=cargo.game.inventory_hint()+" > EQUIP"
		if info.text=="RETURN TO FARM TO RETRY":info.detail="PAUSE > RETURN TO FARM"
		if vehicle.wrecked and not cargo.on_foot and not vehicle.stunts.active and (not vehicle.overturned or vehicle.roll_settled) and not (farm and farm.borrowed()):info.text="EXIT & REPAIR VEHICLE" if cargo.load_restored else "EXIT & COLLECT BOXES"
		var arrival:Dictionary=preload("res://scripts/delivery_instructions.gd").arrival(cargo)
		if not arrival.is_empty():info.merge(arrival,true)
		if str(step.label).begins_with("PURPLE"):info.title="ROUTE CHECKPOINT %d/%d" % [cargo.arcade_run.route_index+1,cargo.game.highway.route_points.size()]
		if farm and farm.borrowed():
			if cargo.can_enter_truck() and not farm.nearby():info.text="ENTER YOUR TURKEY";info.detail=preload("res://scripts/vehicle_access.gd").instruction(cargo.game,"ENTER TURKEY")
			elif not cargo.on_foot and farm.route>=farm.points().size() and preload("res://scripts/vehicle_access.gd").can_exit(cargo.game):info.text="EXIT YOUR TURKEY";info.detail=preload("res://scripts/vehicle_access.gd").instruction(cargo.game,"EXIT TURKEY")
	var story:Node=cargo.game.incident
	if story and story.state in ["call","disciplinary","assignment_failed"]:
		info.title="URGENT / FEDUP DISPATCH";info.urgent=true
		if story.state=="call":
			info.text="ANSWER DISPATCH"
			if story.answered:info.text="ACCEPT THE RECALL" if story.line==story.conversation().size()-1 else "CONTINUE THE CALL"
		elif story.state=="disciplinary":info.text="REVIEW YOUR EMPLOYMENT"
		else:info.text="RETRY THE ASSIGNMENT"
		info.detail="CHOOSE BELOW"
	elif story and story.state=="recall":
		info.title="DISPATCH / RECALL";info.urgent=true
		info.text="DRIVE TO THE GOLD MARKER"
		if cargo.hunt:info.title="H-17 / "+story.SIGNAL_ROADS[mini(story.investigation(),2)]
	elif zen_mode():info.title="ZEN DRIVE / AT YOUR PACE"
	return info

func touch_input() -> bool:
	return touch_preview or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()

func compact_layout() -> bool:
	return touch_preview or size.x/maxf(1,size.y)<1.6 or DisplayServer.is_touchscreen_available()

func desktop_arcade() -> bool:
	return not compact_layout() and not inside and cargo and cargo.arcade_run!=null

func compact_map_rect() -> Rect2:
	return preload("res://scripts/hud_layout.gd").map_rect(size.y/(size.x/720),expanded_map)

func zen_mode() -> bool:
	return cargo and cargo.game.get("zen")==true

func location_name() -> String:
	if zen_mode():return "ZEN / OPEN ROAD" if cargo.game.outerbelt else "ZEN / CITY STREETS"
	if vehicle.location_world:
		if vehicle.location_world.get("is_arcade"):return "CLEVELAND / DELIVERY MAYHEM"
		return "CLEVELAND / PUBLIC SQUARE" if vehicle.location_world.get("is_downtown") else "INDEPENDENCE, OH"
	return "TRAINING LOOP"

func draw_packages(rect:Rect2) -> void:
	if not cargo or not vehicle.location_world:return
	if cargo.game.career and cargo.game.career.relay_unlocked():
		var relay:Vector2=vehicle.location_world.map_point(cargo.game.career.relay_target(),rect)
		draw_circle(relay,6,INK)
		draw_circle(relay,4,CYAN)
	if cargo.hunt and cargo.hunt.visible and not cargo.on_foot:
		for area in cargo.hunt.areas():
			var center:Vector2=vehicle.location_world.map_point(area,rect)
			draw_circle(center,clampf(rect.size.x*.04,3,15),Color(1,.74,.1,.48))
		var bay:Vector2=vehicle.location_world.map_point(cargo.checkpoint_position,rect)
		draw_rect(Rect2(bay-Vector2(4,4),Vector2(8,8)),GOLD if cargo.ledger.ready() else CREAM,false,2)
		if not cargo.hunt.stronger() and not cargo.ledger.ready():return
	if zen_mode():
		var connections:Node=cargo.game.zen_connections
		if connections:
			var point:Vector2=vehicle.location_world.map_point(connections.exit_position,rect)
			draw_circle(point,6,CYAN);draw_circle(point,3,INK)
		return
	if cargo.game.highway.get("manual_arcade")==true:
		var step:Dictionary=preload("res://scripts/player_guidance.gd").step(cargo)
		if not step.get("navigate",true):return
		var next:Vector2=vehicle.location_world.map_point(step.target,rect)
		draw_circle(next,7,CYAN if cargo.game.career and cargo.game.career.survey() else Color("c995ff") if str(step.label).begins_with("PURPLE") else GOLD);draw_circle(next,3,INK)
		if route_hint_active():
			var checkpoint:Vector2=vehicle.location_world.map_point(cargo.arcade_run.target(),rect)
			draw_circle(checkpoint,5,Color("c995ff"));draw_circle(checkpoint,2,INK)
		return
	if vehicle.location_world.has_method("map_point"):
		if cargo.game.incident and cargo.game.incident.recalling():
			var recall_at:Vector2=vehicle.location_world.map_point(cargo.game.incident.target,rect)
			draw_circle(recall_at,7,GOLD);draw_circle(recall_at,3,INK);return
		if cargo.arcade_run and not cargo.arcade_run.route_finished():
			var next:Vector2=vehicle.location_world.map_point(cargo.arcade_run.target(),rect)
			draw_circle(next,6,Color("c995ff"));draw_circle(next,3,INK)
		for item in cargo.packages:
			if item.state=="loose" and is_instance_valid(item.body):draw_circle(vehicle.location_world.map_point(item.body.position,rect),3.5,GOLD)
		if cargo.game.package_launch:
			var launch:Node3D=cargo.game.package_launch
			if cargo.ledger.manifest.get(launch.package_id)=="missed":draw_circle(vehicle.location_world.map_point(launch.parcel.global_position,rect),4,GOLD)
			elif not launch.target.confirmed:draw_circle(vehicle.location_world.map_point(launch.target.global_position,rect),4,Color("f78c2f"))
		var stop:Vector2=vehicle.location_world.map_point(cargo.game.career.guidance_target() if cargo.game.career and cargo.game.career.active() else cargo.checkpoint_position,rect)
		draw_rect(Rect2(stop-Vector2.ONE*5,Vector2.ONE*10),CYAN)
		draw_rect(Rect2(stop-Vector2.ONE*5,Vector2.ONE*10),INK,false,1)

func draw_compact() -> void:
	compact_art.draw(self)

func energy_fraction() -> float:
	return clampf(1.0-cargo.damage/100.0,0,1) if cargo else clampf(1.0-vehicle.flip_count/3.0,0,1)

func draw_energy(rect:Rect2) -> void:
	var energy:float=clampf(cargo.actor.energy/100.0,0,1) if cargo and cargo.on_foot and cargo.actor else energy_fraction()
	var low:=energy>0 and energy<.35
	var tone:=Color("69df93") if energy>.68 else (GOLD if energy>.35 else Color("ff654d"))
	if low:tone=tone.lerp(Color("ffe3a4"),.35+.35*sin(Time.get_ticks_msec()*.012))
	draw_rect(rect.grow(3),INK)
	draw_rect(rect.grow(1),CREAM,false,1)
	draw_rect(rect,Color("493348"))
	if energy>0:
		var filled:=Rect2(rect.position,Vector2(rect.size.x*energy,rect.size.y))
		draw_rect(filled,tone)
		draw_rect(Rect2(filled.position,Vector2(filled.size.x,filled.size.y*.28)),tone.lightened(.3))
		for i in range(1,12):
			var x:=rect.position.x+rect.size.x*i/12.0
			if x<filled.end.x:draw_line(Vector2(x,rect.position.y+2),Vector2(x,rect.end.y-2),tone.darkened(.25),1)
	else:
		caption(rect.position+Vector2(5,rect.size.y-2),"DISABLED",maxi(9,roundi(rect.size.y*.75)),Color("ff8e6c"),true)

func draw_brand() -> void:
	shape([Vector2(26,17),Vector2(340,17),Vector2(323,59),Vector2(13,59)],INK,5)
	draw_polyline(PackedVector2Array([Vector2(27,20),Vector2(337,20),Vector2(321,56),Vector2(15,56),Vector2(27,20)]),GOLD,2,true)
	shape([Vector2(25,63),Vector2(258,63),Vector2(250,96),Vector2(16,96)],PURPLE,3)
	draw_string(LOGO_FACE,Vector2(38,48),"FedUp",HORIZONTAL_ALIGNMENT_LEFT,-1,30,INK)
	draw_string(LOGO_FACE,Vector2(37,46),"FedUp",HORIZONTAL_ALIGNMENT_LEFT,-1,30,CREAM)
	var mayhem:bool=cargo and cargo.arcade_run!=null
	caption(Vector2(130,45),"ZEN DRIVE" if zen_mode() else ("DELIVERY MAYHEM" if mayhem else "DRIVING SIMULATOR"),19,GOLD,true)
	caption(Vector2(36,85),location_name() if zen_mode() else ("MISPLACED MANIFEST" if cargo and cargo.hunt else "DRIVE / TOSS / DELIVER" if mayhem else "DOWNTOWN / CLEVELAND" if vehicle.location_world and vehicle.location_world.get("is_downtown") else ("I-480 / I-77 / OHIO" if vehicle.location_world else "TRAINING / CITY EXIT AHEAD")),15,GOLD,true)
	panel(Rect2(1100,20,153,34),PANEL,GOLD,2)
	var view_label:="C  SWITCH VIEW"
	if cargo and cargo.arcade_run and is_instance_valid(cargo.game.fixed_camera):view_label="C  CLOSER VIEW" if cargo.game.fixed_camera.preset==1 else "C  OVERVIEW"
	caption(Vector2(1112,43),view_label,14,CREAM,true)

func draw_route() -> void:
	var rect := Rect2(23,521,220,165) if not expanded_map else Rect2(305,125,670,365)
	if desktop_arcade() and expanded_map:rect=Rect2(305,164,670,360)
	if desktop_arcade():
		preload("res://scripts/dashboard_ink.gd").plate(self,rect,false,true)
		draw_rect(rect.grow(-5),Color("202f36"))
	else:panel(rect,Color("202f36"))
	if vehicle.location_world:
		if navigation and not navigation.enabled:
			caption(rect.position+Vector2(12,22),"GPS OFF / G TO ENABLE",11,GOLD,true)
			return
		vehicle.location_world.draw_map(self,rect,cargo.player_position() if cargo else vehicle.position)
		draw_packages(rect)
		caption(rect.position+Vector2(12,20),"GPS / NEXT ACTION" if desktop_arcade() else location_name(),14 if desktop_arcade() else 11,GOLD,true)
		caption(rect.position+Vector2(12,rect.size.y-10),"GOLD AREAS / WHITE BAY" if cargo and cargo.hunt and cargo.hunt.visible else "FREE ROAM" if cargo and cargo.game.seasonal and cargo.game.seasonal.exploring() else "FOLLOW HIGHLIGHTED DOT" if desktop_arcade() else ("PURPLE: ROUTE / BLUE: STOP" if cargo and cargo.arcade_run else "© OpenStreetMap contributors"),12 if desktop_arcade() else 10,CREAM)
		return
	if traffic and traffic.in_city(vehicle.position):
		caption(rect.position+Vector2(12,22),"LIVE CITY / FREE ROAM",12,GOLD,true)
		var origin := rect.position+Vector2(18,35)
		var scale_xy := (rect.size-Vector2(36,68))/Vector2(194,240)
		for x in [280,330,430]:
			draw_line(origin+Vector2(x-262,95 if x==280 else 20)*scale_xy,origin+Vector2(x-262,150 if x==280 else 210)*scale_xy,Color("71848a"),5)
		for z in [-145,-75,-20,45]:
			draw_line(origin+Vector2(18,z+170)*scale_xy,origin+Vector2(168,z+170)*scale_xy,Color("71848a"),5)
		for car in traffic.cars:
			draw_circle(origin+Vector2(car.position.x-262,car.position.z+170)*scale_xy,2,CREAM)
		var player := origin+Vector2(vehicle.position.x-262,vehicle.position.z+170)*scale_xy
		draw_circle(player,5,CYAN)
		caption(rect.position+Vector2(12,rect.size.y-10),"CROSS ST: "+traffic.ew_light+" / NS: "+traffic.ns_light,10,GOLD)
		return
	var center := rect.position+rect.size*Vector2(0.5,0.48)
	var radii := rect.size*Vector2(0.32,0.27)
	draw_ellipse(center,radii,Color("83958c"),14)
	draw_ellipse(center,radii,Color("141b25"),8)
	draw_ellipse(center,radii,GOLD,2)
	var exit_point := center+Vector2(cos(-0.29)*radii.x,sin(-0.29)*radii.y)
	draw_circle(exit_point,4,Color("f08c35"))
	if expanded_map:
		caption(exit_point+Vector2(8,12),"CITY EXIT / BARRELS",12,Color("f4af57"))
	for marker in 4:
		var angle := -(marker+1)*PI/2
		var point := center+Vector2(cos(angle)*radii.x,sin(angle)*radii.y)
		draw_circle(point,4,CREAM)
		if expanded_map and navigation:
			caption(point+Vector2(8,-8),navigation.DESTINATIONS[marker],13)
	var dot := center+Vector2(cos(phase)*radii.x,sin(phase)*radii.y)
	draw_circle(dot,8,INK)
	draw_circle(dot,5,CYAN)
	if navigation and navigation.enabled:
		var dest := center+Vector2(cos(-navigation.target_progress)*radii.x,sin(-navigation.target_progress)*radii.y)
		draw_circle(dest,8,GOLD)
		caption(rect.position+Vector2(12,22),"GPS  /  "+navigation.DESTINATIONS[navigation.target_index].to_upper(),12,GOLD,true)
		var remaining: float = navigation.remaining_m/1609.344
		var eta := "--" if navigation.eta_seconds < 0 else "%d:%02d" % [int(navigation.eta_seconds)/60,int(navigation.eta_seconds)%60]
		caption(rect.position+Vector2(12,rect.size.y-31),"ARRIVED" if navigation.arrived else "%.2f mi  /  ETA %s" % [remaining,eta],12,CREAM,true)
		caption(rect.position+Vector2(12,rect.size.y-12),"N NEXT STOP  /  M MAP",10,CREAM)
	else:
		caption(rect.position+Vector2(12,22),"GPS OFF  /  METRO LOOP",12,GOLD,true)

func draw_ellipse(center: Vector2, radii: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 81:
		var angle := TAU*i/80.0
		pts.append(center+Vector2(cos(angle)*radii.x,sin(angle)*radii.y))
	draw_polyline(pts,color,width,true)

func draw_cab() -> void:
	if illustration:
		draw_illustrated_cab()
		return
	shape([Vector2(0,0),Vector2(70,0),Vector2(134,505),Vector2(73,550),Vector2(0,510)],Color("74665f"),7)
	shape([Vector2(15,0),Vector2(39,0),Vector2(112,506),Vector2(89,514)],Color("bc9c7d"),3)
	shape([Vector2(0,0),Vector2(1280,0),Vector2(1280,17),Vector2(99,27)],Color("3d3444"),5)
	shape([Vector2(1235,0),Vector2(1280,0),Vector2(1280,537),Vector2(1205,503)],Color("655969"),6)
	draw_line(Vector2(1251,25),Vector2(1224,501),Color("b89d87"),7,true)
	panel(Rect2(13,275,98,175),INK,Color("a7a1a0"),3)
	if mirror_texture:
		draw_texture_rect(mirror_texture,Rect2(20,283,84,157),false)
	caption(Vector2(28,463),"REAR VIEW",10,CREAM,true)
	shape([Vector2(0,550),Vector2(190,520),Vector2(460,495),Vector2(810,495),Vector2(1095,521),Vector2(1280,547),Vector2(1280,720),Vector2(0,720)],Color("353044"),6)
	shape([Vector2(0,548),Vector2(190,516),Vector2(460,490),Vector2(810,490),Vector2(1095,516),Vector2(1280,545),Vector2(1280,562),Vector2(1095,532),Vector2(810,507),Vector2(460,507),Vector2(190,532),Vector2(0,566)],Color("ceaa84"),4)
	shape([Vector2(240,700),Vector2(272,571),Vector2(398,528),Vector2(897,528),Vector2(1014,574),Vector2(1044,720)],Color("171923"),5)
	draw_polyline(PackedVector2Array([Vector2(267,690),Vector2(294,578),Vector2(408,544),Vector2(885,544),Vector2(992,583)]),Color("797080"),5,true)
	dial(Vector2(526,617),70,speed,100,"mph")
	dial(Vector2(803,617),70,clampf(0.8+speed*0.029,0.8,4.6),5,"RPM x1000 / EST.")
	panel(Rect2(619,568,96,79),Color("2c3949"),Color("7c8993"),2)
	caption(Vector2(630,609),"%03d" % roundi(speed),35,CREAM,true)
	caption(Vector2(641,632),"mph",15,CYAN,true)
	caption(Vector2(657,670),gear,24,CREAM,true)
	var wheel := Vector2(405,743)
	draw_arc(wheel,140,0,TAU,100,INK,28,true)
	draw_arc(wheel,140,PI,TAU,60,Color("ad9b87"),14,true)
	draw_arc(wheel,148,PI+0.1,TAU-0.1,60,Color("efd3a8"),3,true)
	for spoke in 3:
		var angle := steering*1.8+spoke*TAU/3.0
		draw_line(wheel,wheel+Vector2(cos(angle),sin(angle))*127,INK,22,true)
		draw_line(wheel,wheel+Vector2(cos(angle),sin(angle))*120,Color("574c58"),10,true)
	panel(Rect2(1067,565,178,109),Color("26232f"),GOLD,2)
	caption(Vector2(1081,596),"Fed",28,CREAM,true)
	caption(Vector2(1135,596),"Up",28,Color("f79338"),true)
	caption(Vector2(1080,621),"FUEL / RANGE",11,Color("a9a3aa"))
	caption(Vector2(1080,641),"DEMO SYSTEM",12,CREAM,true)
	for vent in 5:
		draw_line(Vector2(919,610+vent*8),Vector2(978,622+vent*8),Color("61566b"),3,true)

func draw_illustrated_cab() -> void:
	# Glass and instruments remain live beneath/above the authored illustration.
	if mirror_texture and show_mirror:
		draw_texture_rect(mirror_texture,Rect2(27,259,86,254),false)
	else:
		draw_rect(Rect2(27,259,86,254),INK)
	draw_texture_rect(illustration,Rect2(0,0,1280,720),false)
	dial(Vector2(513,620),62,vehicle.rpm/1000.0 if vehicle else 0.8,5,"EST. RPM x1000")
	dial(Vector2(817,620),62,speed,100,"mph")
	panel(Rect2(617,581,102,66),Color("233446"),Color("7c8993"),2)
	caption(Vector2(631,619),"%03d" % roundi(speed),36,CREAM,true)
	caption(Vector2(645,638),"mph",14,CYAN,true)
	caption(Vector2(656,672),gear,22,CREAM,true)
	if vehicle:
		small_gauge(Vector2(403,583),vehicle.fuel_gallons/vehicle.TANK_GALLONS,"FUEL","E","F")
		small_gauge(Vector2(923,623),clampf((vehicle.temperature_f-100)/140,0,1),"TEMP","C","H")
		caption(Vector2(378,624),"%.1f gal" % vehicle.fuel_gallons,10,GOLD)
		caption(Vector2(891,674),"%d F" % roundi(vehicle.temperature_f),10,CREAM)
		caption(Vector2(1020,710),"EST. RANGE %d MI" % roundi(vehicle.fuel_gallons*18),10,CREAM)
		draw_status()
	# Detailed leather rim, colored bevels, stitching and real steering spokes.
	var wheel := Vector2(362,804)
	draw_arc(wheel,178,0,TAU,120,INK,31,true)
	draw_arc(wheel,178,PI,TAU,70,Color("554450"),23,true)
	draw_arc(wheel,182,PI,TAU,70,Color("bc9981"),13,true)
	draw_arc(wheel,189,PI+0.05,TAU-0.05,70,Color("f3d0a0"),3,true)
	draw_arc(wheel,168,PI+0.05,TAU-0.05,70,Color("231f2e"),3,true)
	for stitch in 48:
		var angle := PI+stitch*PI/48.0+steering*0.04
		var direction := Vector2(cos(angle),sin(angle))
		draw_line(wheel+direction*174,wheel+direction*179,Color("dbb99a"),1,true)
	for spoke in 3:
		var angle := steering*1.8+spoke*TAU/3.0
		var end := wheel+Vector2(cos(angle),sin(angle))*160
		draw_line(wheel,end,INK,25,true)
		draw_line(wheel,end,Color("6a5863"),14,true)
		draw_line(wheel+Vector2(0,3),end+Vector2(0,3),Color("99818b"),2,true)

func small_gauge(center: Vector2, amount: float, label: String, low: String, high: String) -> void:
	draw_circle(center,31,INK)
	draw_circle(center,29,Color("b5aaa1"))
	draw_circle(center,27,Color("17212b"))
	for i in 5:
		var angle := deg_to_rad(150+i*60)
		var direction := Vector2(cos(angle),sin(angle))
		draw_line(center+direction*20,center+direction*25,CREAM,1,true)
	var angle := deg_to_rad(150+clampf(amount,0,1)*240)
	draw_line(center,center+Vector2(cos(angle),sin(angle))*21,Color("ff825b"),2,true)
	caption(center+Vector2(-19,18),low,8)
	caption(center+Vector2(14,18),high,8)
	caption(center+Vector2(-14,-36),label,9,GOLD,true)

func draw_status() -> void:
	var flash: bool = fmod(vehicle.blink_time,1.0) < 0.5
	var green := Color("7ee875")
	var origin := Vector2(587,569) if inside else Vector2(1030,517)
	shape([origin+Vector2(0,-10),origin+Vector2(19,-22),origin+Vector2(19,2)],green if flash and (vehicle.indicator == -1 or vehicle.hazards) else Color("364339"),2)
	shape([origin+Vector2(158,-10),origin+Vector2(139,-22),origin+Vector2(139,2)],green if flash and (vehicle.indicator == 1 or vehicle.hazards) else Color("364339"),2)
	var status: Array[String] = []
	if vehicle.hazards:
		status.append("HAZARDS")
	if vehicle.headlights:
		status.append("HIGH BEAM" if vehicle.high_beam else "LIGHTS ON")
	if vehicle.parking_brake:
		status.append("PARK BRAKE")
	if vehicle.cruise:
		status.append("CRUISE %d MPH" % roundi(vehicle.cruise_speed*2.2369363))
	if not vehicle.engine_on:
		status.append("ENGINE OFF")
	if vehicle.fuel_gallons < 3:
		status.append("LOW FUEL")
	caption(Vector2(1000,688),"  /  ".join(status),10,GOLD)

