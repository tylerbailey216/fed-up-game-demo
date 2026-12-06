extends Node3D
## Opt-in, on-foot continuation after the third ignored-call assignment.
var game:Node
var ledger:=preload("res://scripts/career_state.gd").new()
var target:=Vector3(35,0,40)
var dumpster:Node3D
var uniform_prop:Node3D
var egg_prop:Node3D
var marker:Label3D
var panel:PanelContainer
var heading:Label
var message:Label
var primary:Button
var secondary:Button
var prompt:=""
var activated:=false

func active() -> bool:
	return ledger.employment=="terminated"

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	if not game.dispatch_review:ledger.path="user://fedup_career.cfg"
	ledger.persistent=not game.automated_run and not "--career-qa" in OS.get_cmdline_user_args()
	ledger.load_progress();build_props();build_panel()
	if active():call_deferred("begin_on_foot")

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

func build_panel() -> void:
	panel=PanelContainer.new();game.hud.add_child(panel)
	var style:=StyleBoxFlat.new();style.bg_color=Color("201b30");style.border_color=Color("ffd044");style.set_border_width_all(3);style.set_corner_radius_all(14);style.set_content_margin_all(14);panel.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);panel.add_child(column)
	heading=Label.new();heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;heading.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));heading.modulate=Color("ffd044");column.add_child(heading)
	message=Label.new();message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"));message.modulate=Color("f3ebd8");column.add_child(message)
	primary=Button.new();secondary=Button.new()
	for button in [primary,secondary]:button.theme=game.menu.theme;button.focus_mode=Control.FOCUS_NONE;button.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));column.add_child(button)
	primary.pressed.connect(choose_primary);secondary.pressed.connect(choose_secondary);panel.hide()

func terminate() -> void:
	ledger.terminate();begin_on_foot()

func begin_on_foot() -> void:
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
	marker.text="DUMPSTER / RETURN UNIFORM" if ledger.uniform=="worn" else ("DUMPSTER / UNHATCHED EGG" if ledger.egg=="dumpster" else "DUMPSTER / UNIFORM STORED")

func near_target() -> bool:
	return game.cargo.on_foot and game.cargo.actor.position.distance_to(target)<4.3

func objective() -> String:
	if not active():return ""
	if ledger.uniform=="worn":return "ON FOOT / RETURN UNIFORM / GOLD DUMPSTER / %d m / X OR INSPECT" % roundi(game.cargo.player_position().distance_to(target))
	return "UNHATCHED EGG IN INVENTORY / UNIFORM STORED AT DUMPSTER" if ledger.egg=="inventory" else "FREE TO EXPLORE / EGG AND UNIFORM REMAIN AT THE DUMPSTER"

func interact() -> void:
	if not near_target():game.van.notify_driver("COMPANY TRUCK RECLAIMED / FOLLOW THE GOLD DUMPSTER MARKER");return
	game.touch_controls.release_inputs();game.cargo.actor.velocity=Vector3.ZERO;game.cargo.actor.animation_speed=0;game.cargo.actor.set_physics_process(false)
	prompt="uniform" if ledger.uniform=="worn" else ("egg" if ledger.egg=="dumpster" else "stored")
	refresh_panel();panel.show()

func refresh_panel() -> void:
	heading.text="OUT OF UNIFORM / ANOTHER BEGINNING"
	message.text="Employment terminated. Leave your company uniform here. Something is glowing beneath the cardboard..." if prompt=="uniform" else ("An unhatched alien egg. Take it with you, or leave it here and keep exploring. Your uniform will remain in this dumpster." if prompt=="egg" else "Your uniform is still stored here. The unhatched egg is in your inventory. Neither object has been consumed.")
	primary.text="RETURN UNIFORM" if prompt=="uniform" else ("TAKE THE EGG" if prompt=="egg" else "CONTINUE ON FOOT")
	secondary.text="NOT YET" if prompt=="uniform" else "LEAVE EGG / KEEP EXPLORING";secondary.visible=prompt!="stored"

func choose_primary() -> void:
	if prompt=="uniform":
		ledger.deposit_uniform();game.cargo.actor.set_outfit("civilian");refresh_props();prompt="egg";refresh_panel();return
	if prompt=="egg":ledger.take_egg();refresh_props()
	close_panel()

func choose_secondary() -> void:
	close_panel()

func close_panel() -> void:
	panel.hide();prompt="";game.touch_controls.release_inputs();game.cargo.actor.set_physics_process(true)

func _process(_delta:float) -> void:
	if OS.has_feature("web") and "--career-qa" in OS.get_cmdline_user_args():publish_qa()
	if not active():return
	if not game.driving:game.start_button.text="CONTINUE ON FOOT"
	if not activated and game.driving:begin_on_foot()
	if not game.driving or game.paused or game.options.visible:panel.hide();return
	if not prompt.is_empty():panel.show()
	if not panel.visible:return
	var size:Vector2=game.hud.size;var ratio:float=size.y/maxf(1,game.get_window().size.y)
	if OS.has_feature("web"):ratio=size.y/maxf(1,float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height")))
	var width:=minf(740,size.x-32);panel.size.x=width;message.custom_minimum_size.x=width-32
	heading.add_theme_font_size_override("font_size",roundi(23*ratio));message.add_theme_font_size_override("font_size",roundi(18*ratio))
	for button in [primary,secondary]:button.custom_minimum_size.y=maxf(44,44*ratio);button.add_theme_font_size_override("font_size",roundi(18*ratio))
	panel.size.y=0;panel.position=Vector2((size.x-width)*.5,size.y-panel.get_combined_minimum_size().y-20)

func publish_qa() -> void:
	var command:String=str(JavaScriptBridge.eval("window.fedupCareerCommand || ''"));JavaScriptBridge.eval("window.fedupCareerCommand=''")
	if command=="terminate":
		game.cargo.complete=true;game.incident.dispatch.ignores=3;game.incident.dispatch.review_pending=true;game.incident.state="disciplinary";game.incident.line=2;game.incident.advance()
	if command=="approach" and active():game.cargo.actor.position=target+Vector3(0,.25,3.5);game.cargo.actor.velocity=Vector3.ZERO
	var inspect:=Vector2.ZERO
	if game.touch_controls.regions.has("exit"):inspect=game.touch_controls.regions.exit.get_center()*game.hud.size.x/720
	var a:Vector2=primary.get_global_rect().get_center();var b:Vector2=secondary.get_global_rect().get_center()
	JavaScriptBridge.eval("window.fedupCareer="+JSON.stringify({"active":active(),"on_foot":game.cargo.on_foot,"outfit":game.cargo.actor.outfit,"uniform":ledger.uniform,"egg":ledger.egg,"prompt":prompt,"inspect":[inspect.x,inspect.y],"primary":[a.x,a.y],"secondary":[b.x,b.y],"viewport":[game.hud.size.x,game.hud.size.y],"panel":[panel.position.x,panel.position.y,panel.size.x,panel.size.y],"position":[game.cargo.actor.position.x,game.cargo.actor.position.z],"touch":game.touch_controls.enabled,"deliveries":game.fleet.deliveries}))
