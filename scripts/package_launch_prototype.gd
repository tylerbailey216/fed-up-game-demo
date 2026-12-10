extends Node3D
## Isolated first playable slice; enabled only with --package-prototype.
var game:Node
var aiming:=false
var launcher:=preload("res://scripts/package_launcher.gd").new()
var target:Node3D
var parcel:Node3D
var arc:MeshInstance3D
var panel:PanelContainer
var title:Label
var aim_button:Button
var launch_button:Button
var cancel_button:Button
var yaw_slider:HSlider
var power_slider:HSlider
var origin:=Vector3.ZERO
var velocity:=Vector3.ZERO
var elapsed:=0.0
var safe_drop:=Vector3.ZERO
var recovery_armed:=false
var last_pickup:=Vector3.ZERO
var touch_control:Control
var touch_id:=-1
var misses:=0
var package_id:=0
var district_mode:=false
var targets:Array[Node3D]=[]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	district_mode=game.highway.get("manual_arcade")==true
	target=preload("res://scripts/delivery_target.gd").new();add_child(target)
	target.position=Vector3(100,0,96) if district_mode else Vector3(11,0,43.3);target.build(game.highway);targets.append(target)
	if district_mode:
		var second:=preload("res://scripts/delivery_target.gd").new();second.package_number=2;second.destination_id="market-202";second.address="202 MARKET ROW";add_child(second);second.position=Vector3(160,0,35);second.build(game.highway);targets.append(second)
	parcel=Node3D.new();add_child(parcel)
	preload("res://scripts/package_visual.gd").build(parcel,.6,game.highway.art)
	arc=MeshInstance3D.new();add_child(arc)
	var layer:=CanvasLayer.new();layer.layer=30;add_child(layer)
	panel=PanelContainer.new();panel.theme=game.menu.theme;layer.add_child(panel)
	panel.add_theme_font_size_override("font_size",16)
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("211d30");skin.border_color=Color("ffcf48");skin.set_border_width_all(3);skin.set_corner_radius_all(12)
	skin.content_margin_left=12;skin.content_margin_right=12;skin.content_margin_top=8;skin.content_margin_bottom=8;panel.add_theme_stylebox_override("panel",skin)
	var column:=VBoxContainer.new();panel.add_child(column)
	title=Label.new();title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;title.custom_minimum_size.x=280;title.add_theme_color_override("font_color",Color("ffcf48"));column.add_child(title)
	aim_button=Button.new();aim_button.custom_minimum_size.y=48;aim_button.text="PACKAGE 01 / TAKE & AIM [F]";column.add_child(aim_button);aim_button.pressed.connect(begin_aim)
	var row:=HBoxContainer.new();column.add_child(row)
	var direction_column:=VBoxContainer.new();row.add_child(direction_column)
	var direction_label:=Label.new();direction_label.text="DIRECTION";direction_column.add_child(direction_label)
	yaw_slider=HSlider.new();yaw_slider.min_value=-50;yaw_slider.max_value=50;yaw_slider.custom_minimum_size=Vector2(135,48);direction_column.add_child(yaw_slider)
	var power_column:=VBoxContainer.new();row.add_child(power_column)
	var power_label:=Label.new();power_label.text="POWER";power_column.add_child(power_label)
	power_slider=HSlider.new();power_slider.min_value=.45;power_slider.max_value=1.4;power_slider.step=.01;power_slider.custom_minimum_size=Vector2(135,48);power_column.add_child(power_slider)
	var actions:=HBoxContainer.new();column.add_child(actions)
	launch_button=Button.new();launch_button.text="THROW [ENTER]";launch_button.custom_minimum_size.y=48;actions.add_child(launch_button);launch_button.pressed.connect(launch)
	cancel_button=Button.new();cancel_button.text="CANCEL [ESC]";cancel_button.custom_minimum_size.y=48;actions.add_child(cancel_button);cancel_button.pressed.connect(cancel)
	preload("res://scripts/action_marquee.gd").decorate(aim_button)
	preload("res://scripts/action_marquee.gd").decorate(launch_button)
	reset()

func reset() -> void:
	if aiming:finish_aim()
	package_id=0;target=targets[0]
	for item in targets:
		item.confirmed=false;item.plate.material_override=game.highway.art.material(Color("f78c2f"),true)
	if district_mode:game.cargo.ledger.assign_destination(1,targets[1].destination_id)
	game.cargo.ledger.assign_destination(package_id,target.destination_id)
	parcel.hide();arc.hide();target.confirmed=false
	target.plate.material_override=game.highway.art.material(Color("f78c2f"),true)
	elapsed=0;recovery_armed=false
	misses=0

func available() -> bool:
	return game.driving and not game.paused and not game.options.visible and not game.garage.visible and not game.cargo.complete

func can_aim() -> bool:
	return available() and game.cargo.on_foot and (district_mode or game.vehicle_id=="truck") and game.cargo.ledger.manifest.get(package_id)=="aboard" and game.cargo.actor.global_position.distance_to(game.van.global_position)<5 and game.cargo.actor.global_position.distance_to(target.global_position)<launcher.RANGE

func begin_aim() -> void:
	if not can_aim() or not game.cargo.ledger.prepare(package_id):return
	aiming=true;yaw_slider.value=0;power_slider.value=1
	game.cargo.actor.held.show();game.cargo.actor.set_physics_process(false)
	safe_drop=game.cargo.actor.global_position+Vector3.UP*.3

func finish_aim() -> void:
	aiming=false;arc.hide();game.cargo.actor.held.hide()
	if game.cargo.actor.enabled:game.cargo.actor.set_physics_process(true)

func cancel() -> void:
	game.cargo.ledger.cancel_launch(package_id);finish_aim()

func shot() -> void:
	origin=game.cargo.actor.global_position+Vector3.UP*1.3
	velocity=launcher.velocity_for(origin,target.global_position+Vector3.UP*.8,deg_to_rad(yaw_slider.value),power_slider.value)

func launch() -> void:
	if not aiming or not available() or not game.cargo.ledger.launch(package_id):return
	shot();finish_aim();elapsed=0;parcel.global_position=origin;parcel.show()

func collision(from:Vector3,to:Vector3) -> Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(from,to,1|8,[game.cargo.actor.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func _process(_dt:float) -> void:
	if OS.has_feature("web") and "--package-qa" in OS.get_cmdline_user_args():browser_qa()
	if aiming and (not available() or game.cargo.ledger.manifest.get(package_id)!="ready"):cancel()
	panel.visible=available() and (aiming or can_aim())
	if not panel.visible:return
	var size:=get_viewport().get_visible_rect().size
	var scale_factor:=clampf(size.x/720,.8,1.4)
	if OS.has_feature("web"):
		var css_height:float=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
		scale_factor=maxf(scale_factor,size.y/css_height)
	panel.scale=Vector2.ONE*scale_factor
	aim_button.visible=not aiming
	var touch:bool=game.touch_controls.enabled
	var pad:bool=not Input.get_connected_joypads().is_empty()
	aim_button.text=("" if touch else "TOP FACE: " if pad else "[F] ")+"TAKE PARCEL & AIM"
	launch_button.text=("" if touch else "BOTTOM FACE: " if pad else "[ENTER] ")+"THROW PARCEL"
	yaw_slider.get_parent().get_parent().visible=aiming
	launch_button.get_parent().visible=aiming
	panel.reset_size()
	panel.position=Vector2((size.x-panel.size.x*scale_factor)/2,minf(size.y*.62,size.y-panel.size.y*scale_factor-16))
	title.text=target.address+" / DIRECTION + POWER" if aiming else target.address+" / PARCEL INSIDE YOUR VEHICLE"
	if game.dashboard.desktop_arcade():
		# Keep contextual delivery controls in the instrument column, clear of
		# the keyboard guide and the shot's central world-space trajectory.
		scale_factor=minf(size.x/1280,size.y/720)
		panel.scale=Vector2.ONE*scale_factor
		title.custom_minimum_size.x=360
		if title.get_theme_font_size("font_size")!=20:title.add_theme_font_size_override("font_size",20)
		if not aiming:title.text=target.address+" / PACKAGE %02d" % (package_id+1)
		panel.reset_size();panel.size.x=404
		var offset:Vector2=(size-Vector2(1280,720)*scale_factor)/2
		panel.position=offset+Vector2(844,maxf(170,686-panel.size.y) if aiming else 578)*scale_factor
	else:
		title.custom_minimum_size.x=280
		if title.has_theme_font_size_override("font_size"):title.remove_theme_font_size_override("font_size")
	if aiming:preview()

func preview() -> void:
	shot()
	var mesh:=ImmediateMesh.new();var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("ffcf48")
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	var previous:=origin
	for step in range(1,121):
		var point:Vector3=launcher.point(origin,velocity,step/30.0)
		var hit:=collision(previous,point)
		if not hit.is_empty():point=hit.position
		mesh.surface_add_vertex(previous);mesh.surface_add_vertex(point)
		previous=point
		if not hit.is_empty():
			title.text=target.address+" / "+("ON TARGET" if hit.collider==target.surface and hit.normal.y>.85 else "MISS / ADJUST DIRECTION + POWER")
			break
	for segment in 24:
		var a:float=segment*TAU/24;var b:float=(segment+1)*TAU/24
		mesh.surface_add_vertex(previous+Vector3(cos(a)*.7,.04,sin(a)*.7))
		mesh.surface_add_vertex(previous+Vector3(cos(b)*.7,.04,sin(b)*.7))
	arc.mesh=mesh;mesh.surface_end();arc.show()

func _physics_process(dt:float) -> void:
	if not available():return
	if district_mode and package_id==0 and target.confirmed:package_id=1;target=targets[1]
	var state:String=game.cargo.ledger.manifest.get(package_id,"")
	if state=="in_flight":
		elapsed+=dt
		var next:Vector3=launcher.point(origin,velocity,elapsed)
		var hit:=collision(parcel.global_position,next)
		if not hit.is_empty():
			if hit.normal.y>.85 and target.accepts(game.cargo.ledger,package_id,hit.collider,velocity.y-launcher.GRAVITY*elapsed):
				target.confirm(game.highway);parcel.hide();game.cargo.show_popup("PACKAGE %02d / CORRECT ADDRESS!" % (package_id+1))
				game.gameplay_feedback.delivery_zone()
			else:
				misses+=1
				game.cargo.ledger.miss(package_id)
				parcel.global_position=hit.position+hit.normal*.3
				if not hit.collider is StaticBody3D or hit.normal.y<.85 or absf(parcel.position.y)>1.2:parcel.global_position=safe_drop
				recovery_armed=false;last_pickup=game.cargo.actor.global_position
		elif elapsed>4:
			misses+=1
			game.cargo.ledger.miss(package_id);parcel.global_position=safe_drop;recovery_armed=false;last_pickup=game.cargo.actor.global_position
		else:parcel.global_position=next
	elif state=="missed" and game.cargo.on_foot:
		var pos:Vector3=game.cargo.actor.global_position
		if pos.distance_to(parcel.global_position)>1.5:recovery_armed=true
		var start:Vector3=last_pickup if last_pickup.distance_to(pos)<2 else pos
		var near:=Geometry2D.get_closest_point_to_segment(Vector2(parcel.position.x,parcel.position.z),Vector2(start.x,start.z),Vector2(pos.x,pos.z))
		if recovery_armed and near.distance_to(Vector2(parcel.position.x,parcel.position.z))<1.15 and absf(pos.y-parcel.position.y)<1.8:
			game.cargo.ledger.recover(package_id);parcel.hide();game.cargo.show_popup("PACKAGE RECOVERED / RETURN TO TRUCK TO AIM")
			game.gameplay_feedback.cue("package_pickup",.55)
			game.gameplay_feedback.burst(pos+Vector3.UP*.5,Vector3.UP,8,1.5,Color("ffcf48"))
		last_pickup=pos

func objective() -> String:
	if not district_mode and not game.cargo.arcade_run.route_finished():return ""
	match game.cargo.ledger.manifest.get(package_id,""):
		"aboard","ready":return target.address+" / STOP NEAR ORANGE TARGET / WALK [X] / TAKE & AIM [F]"
		"in_flight":return "PACKAGE %02d / IN FLIGHT" % (package_id+1)
		"missed":return "MISSED PACKAGE / WALK OVER BOX TO RECOVER"
	return ""

func guidance_active() -> bool:
	if game.cargo.spilled and not game.cargo.load_restored and game.cargo.ledger.manifest.get(package_id)!="missed":return false
	return aiming or game.cargo.ledger.manifest.get(package_id) in ["missed","in_flight"] or (district_mode and not target.confirmed and (game.cargo.arcade_run.route_index>=package_id+1 or game.van.position.distance_to(target.position)<20))

func handle_key(event:InputEvent) -> bool:
	if not available() or not event is InputEventKey or not event.pressed or event.echo:return false
	if event.keycode==KEY_F and can_aim():begin_aim();return true
	if aiming and event.keycode==KEY_ENTER:launch();return true
	if aiming and event.keycode==KEY_ESCAPE:cancel();return true
	return false

func _input(event:InputEvent) -> void:
	if not panel.visible:return
	if event is InputEventScreenTouch:
		if event.pressed:
			for control in [aim_button,launch_button,cancel_button,yaw_slider,power_slider]:
				if control.is_visible_in_tree() and control.get_global_rect().has_point(event.position):
					touch_control=control;touch_id=event.index
					if control is HSlider:update_touch_slider(event.position)
					get_viewport().set_input_as_handled();return
		elif event.index==touch_id:
			var control:=touch_control;touch_control=null;touch_id=-1
			if control and control.is_visible_in_tree() and control.get_global_rect().has_point(event.position):
				if control==aim_button:begin_aim()
				elif control==launch_button:launch()
				elif control==cancel_button:cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index==touch_id:
		update_touch_slider(event.position);get_viewport().set_input_as_handled()

func update_touch_slider(at:Vector2) -> void:
	if not touch_control is HSlider:return
	var slider:=touch_control as HSlider
	var rect:=slider.get_global_rect()
	slider.value=lerpf(slider.min_value,slider.max_value,clampf((at.x-rect.position.x)/rect.size.x,0,1))

func browser_qa() -> void:
	var command:String=str(JavaScriptBridge.eval("window.fedupPackageCommand || ''"))
	if not command.is_empty():
		JavaScriptBridge.eval("window.fedupPackageCommand=''")
		if command=="fixture":
			game.start_drive();game.van.position=Vector3(2,.2,51.5);game.van.speed=0;game.van.velocity=Vector3.ZERO
		elif command=="walk":game.cargo.toggle_foot()
		elif command=="recover_setup":game.cargo.actor.global_position=parcel.global_position+Vector3(2,0,0)
		elif command=="recover_cross":game.cargo.actor.global_position=parcel.global_position
		elif command=="truck":game.cargo.actor.global_position=game.van.global_position+Vector3(3.5,0,0)
	var state:Dictionary={"state":game.cargo.ledger.manifest[package_id],"aiming":aiming,"panel":panel.visible,"viewport":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"delivered":target.confirmed,"receipt":game.cargo.ledger.receipt_issued}
	for key in ["aim","launch","cancel","power","yaw"]:
		var control:Control={"aim":aim_button,"launch":launch_button,"cancel":cancel_button,"power":power_slider,"yaw":yaw_slider}[key]
		var rect:=control.get_global_rect();state[key]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	JavaScriptBridge.eval("window.fedupPackage="+JSON.stringify(state))
