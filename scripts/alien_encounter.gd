extends Node3D
## First containment encounter: existing hand-toss ballistics and three real gem hits.
var game:Node
var monster:Node3D
var weak:=preload("res://scripts/alien_weak_point.gd").new()
var progress:=preload("res://scripts/prestige_progress.gd").new()
var launcher:=preload("res://scripts/package_launcher.gd").new()
var active:=false
var growing:=false
var age:=0.0
var shot_serial:=0
var shots:Array[Dictionary]=[]
var panel:PanelContainer
var caption:Label
var leave:Button
var reticle:Button
var reward_added:=false
var misses:=0
const ENCOUNTER_ID:="neutral-first-containment"
func _ready() -> void:
	progress.persistent=not game.automated_run and not "--boss-qa" in OS.get_cmdline_user_args()
	progress.load_progress()
	monster=preload("res://scripts/alien_towering_neutral.gd").new();add_child(monster);monster.scale=Vector3.ONE*1.25;monster.hide()
	panel=PanelContainer.new();panel.theme=game.menu.theme;game.hud.add_child(panel)
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("201b30");skin.border_color=Color("ffd044");skin.set_border_width_all(3);skin.set_corner_radius_all(14);skin.set_content_margin_all(12);panel.add_theme_stylebox_override("panel",skin)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",8);panel.add_child(column)
	caption=Label.new();caption.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"));caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.modulate=Color("f3ebd8");column.add_child(caption)
	leave=Button.new();leave.text="WITHDRAW / RETURN TO DISPATCH";leave.pressed.connect(finish);column.add_child(leave)
	reticle=Button.new();reticle.theme=game.menu.theme;reticle.focus_mode=Control.FOCUS_NONE;reticle.pressed.connect(func():throw_at(monster.gem.global_position));game.hud.add_child(reticle)
	reticle.add_theme_stylebox_override("normal",skin);reticle.modulate=Color("ffe16a")
	preload("res://scripts/action_marquee.gd").decorate(reticle)
	panel.hide();reticle.hide()
func begin() -> void:
	if active or game.incident.state!="revealed":return
	active=true;growing=true;age=0;weak=preload("res://scripts/alien_weak_point.gd").new();misses=0;reward_added=false
	monster.position=game.incident.parcel.global_position;monster.rotation.y=PI;monster.contained=false;monster.show()
	game.incident.parcel.hatchling.hide();game.incident.state="containment";game.incident.panel.hide();game.incident.lock_driver(true)
	panel.show();update_ui()
func throw_at(landing:Vector3) -> void:
	if not active or growing or weak.defeated() or not shots.is_empty() or game.paused or game.options.visible:return
	shot_serial+=1
	var origin:Vector3=game.incident.reveal_driver.global_position+Vector3.UP*1.4
	var parcel:=Node3D.new();add_child(parcel);preload("res://scripts/package_visual.gd").build(parcel,.5,game.highway.art)
	var velocity:Vector3=launcher.velocity_for(origin,landing,0,1)
	parcel.global_position=origin
	shots.append({"id":shot_serial,"node":parcel,"origin":origin,"velocity":velocity,"time":0.0,"last":origin})
	update_ui()
func _process(delta:float) -> void:
	if OS.has_feature("web") and "--boss-qa" in OS.get_cmdline_user_args():publish_qa()
	if not active:return
	if not game.driving or game.paused or game.options.visible:panel.hide();reticle.hide();return
	panel.show();game.incident.lock_driver(true);age+=delta
	if growing:
		# A new articulated monster silhouette emerges; the small alien is not stretched.
		monster.position.y=game.incident.parcel.position.y-7*(1-clampf(age/2.0,0,1))
		if age>=2:growing=false
	for shot in shots.duplicate():
		shot.time+=delta
		var point:Vector3=launcher.point(shot.origin,shot.velocity,shot.time)
		shot.node.global_position=point;shot.node.rotation+=Vector3(1.4,2.1,.8)*delta
		var closest:Vector3=Geometry3D.get_closest_point_to_segment(monster.gem.global_position,shot.last,point)
		if closest.distance_to(monster.gem.global_position)<.65:
			weak.strike("gem",shot.id);shot.node.queue_free();shots.erase(shot)
			if weak.defeated():monster.contained=true;reward_added=progress.award(ENCOUNTER_ID)
		elif point.y<.1 or shot.time>3:
			# Practice rounds are independent of delivery cargo and replenish on a miss.
			misses+=1;shot.node.queue_free();shots.erase(shot)
		else:shot.last=point
	update_ui()
func update_ui() -> void:
	var size:Vector2=game.hud.size;var css_height:float=get_window().size.y
	if OS.has_feature("web"):css_height=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
	var ratio:float=size.y/maxf(1,css_height);var width:float=minf(760,size.x-24)
	caption.custom_minimum_size.x=width-28;caption.add_theme_font_size_override("font_size",roundi(18*ratio))
	leave.custom_minimum_size.y=44*ratio;leave.add_theme_font_size_override("font_size",roundi(18*ratio))
	caption.text="RAPID GROWTH / Stand back! The neutral form is transforming..." if growing else ("CONTAINED / 3 GEM HITS / "+("PRESTIGE +1" if reward_added else "PRESTIGE ALREADY EARNED")+"\n"+progress.opportunity() if weak.defeated() else "SHOULDER GEM / %d OF 3 HITS\nTap or click the gold GEM marker to hand-toss a practice parcel. Misses replenish; delivery cargo stays intact." % weak.hits)
	leave.text="CONTINUE / RETURN TO DISPATCH" if weak.defeated() else "WITHDRAW / RETURN TO DISPATCH"
	panel.size=Vector2(width,0);panel.position=Vector2((size.x-width)/2,size.y-panel.get_combined_minimum_size().y-16)
	reticle.visible=not growing and not weak.defeated();reticle.disabled=not shots.is_empty()
	reticle.text="TOSS\nGEM";reticle.add_theme_font_size_override("font_size",roundi(15*ratio));reticle.size=Vector2(64,48)*ratio
	var camera:Camera3D=game.van.camera
	var at:Vector2=camera.unproject_position(monster.gem.global_position)+Vector2(60,-40)*ratio
	reticle.position=(at-reticle.size*.5).clamp(Vector2(8,80)*ratio,Vector2(size.x-reticle.size.x-8*ratio,panel.position.y-reticle.size.y-8*ratio))
func finish() -> void:
	if not active:return
	for shot in shots:shot.node.queue_free()
	shots.clear();active=false;growing=false;monster.hide();panel.hide();reticle.hide()
	game.incident.state="revealed";game.incident.advance()
func publish_qa() -> void:
	var command:String=str(JavaScriptBridge.eval("window.fedupBossCommand || ''"));JavaScriptBridge.eval("window.fedupBossCommand=''")
	if command=="reveal":
		game.van.position=game.incident.target+Vector3(0,.1,6);game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
		game.incident.parcel.show();game.incident.begin_hatching();game.incident.clock=8;game.incident.parcel.set_stage(3);game.incident.state="revealed"
	var growth:Vector2=game.incident.panel.growth_button.get_global_rect().get_center()
	JavaScriptBridge.eval("window.fedupBossGrowth="+JSON.stringify([growth.x,growth.y]))
	var center:Vector2=reticle.get_global_rect().get_center();var exit_center:Vector2=leave.get_global_rect().get_center()
	JavaScriptBridge.eval("window.fedupBoss="+JSON.stringify({"active":active,"growing":growing,"hits":weak.hits,"prestige":progress.prestige,"reticle":[center.x,center.y],"leave":[exit_center.x,exit_center.y],"shots":shots.size(),"deliveries":game.fleet.deliveries,"viewport":[game.hud.size.x,game.hud.size.y],"panel":[panel.position.x,panel.position.y,panel.size.x,panel.size.y]}))
