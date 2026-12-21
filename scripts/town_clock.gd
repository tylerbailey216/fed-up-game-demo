extends Node
## Shared daylight and ambient traffic. Only Mayhem runs pursuit logic.
var game:Node
var lighting:=preload("res://scripts/town_lighting.gd").new()
var sun:DirectionalLight3D
var sky:ShaderMaterial
var tint:=ColorRect.new()
var hour:=8.0
var night:=false
var alert:=0.0
var grace:=0.0
var crowd:=0
var mobility:=1.0
var previous_input:=Vector2.ZERO
var shakes:=0
var shake_window:=0.0
var notice:=""
var patrols:Array=[]
var police_time:=0.0
var escape_time:=0.0
var siren_time:=0.0

func mark_patrol(car:Node3D) -> void:
	var height:float=car.definition.get("height",1.5)
	var lamps:Array=[]
	for side in [-1,1]:
		var lamp:MeshInstance3D=game.traffic.mesh_box(car,Vector3(side*.33,height+.12,0),Vector3(.62,.24,.34),Color.WHITE)
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("ff2641") if side<0 else Color("459eff")
		lamp.material_override=mat
		lamps.append(lamp)
	var sign:=Label3D.new()
	sign.text="POLICE"
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.position.y=height+.65
	sign.font=preload("res://assets/fonts/Bangers-Regular.ttf")
	sign.font_size=32
	sign.pixel_size=.013
	car.add_child(sign)
	patrols.append({"car":car,"lamps":lamps})

func witness(actor:CharacterBody3D) -> void:
	if game.caught or not playable():return
	for unit in patrols:
		var car:Node=unit.car
		if not is_instance_valid(car) or not car.visible or car.position.distance_to(actor.position)>23:continue
		var ray:=PhysicsRayQueryParameters3D.create(car.position+Vector3.UP*1.7,actor.position+Vector3.UP*1.4,1)
		ray.exclude=[car.get_rid()]
		if not car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		if police_time<=0:escape_time=1.6
		car.pursuing_player=true
		police_time=10

func patrol(delta:float) -> void:
	if police_time<=0:return
	police_time=maxf(0,police_time-delta)
	escape_time-=delta
	siren_time+=delta
	var at:Vector3=game.cargo.player_position()
	for unit in patrols:
		var car:Node=unit.car
		if not is_instance_valid(car) or not car.pursuing_player:continue
		var gap:float=car.position.distance_to(at)
		if gap<16 and can_see_player(car,at):police_time=10
		if gap>40 or police_time<=0:
			car.pursuing_player=false
			car.waypoint=car.route.find(car.route.reduce(func(a,b):return a if car.position.distance_squared_to(a)<car.position.distance_squared_to(b) else b))
			for lamp in unit.lamps:lamp.visible=true
			continue
		for i in 2:unit.lamps[i].visible=int(siren_time*8)%2==i
		if escape_time<=0 and can_see_player(car,at) and gap<(3.3 if game.cargo.on_foot else 6.2) and absf(car.position.y-at.y)<2.1:
			caught()
			return
	if not patrols.any(func(unit):return is_instance_valid(unit.car) and unit.car.pursuing_player):police_time=0

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	if not game.zen:hour=float(game.career.ledger.contracts.get("town_hour",8.0))
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.hud.add_child(tint)
	game.hud.move_child(tint,0)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lighting.setup(game)
	set_hour(hour)
	if game.zen:return
	for car in game.traffic.cars:
		if car.model_kind=="police":mark_patrol(car)

func set_hour(value:float) -> void:
	hour=fposmod(value,24)
	if not game.zen:game.career.ledger.contracts["town_hour"]=hour
	night=hour>=19.5 or hour<5.5
	var daylight:=smoothstep(5.0,8.0,hour)*(1.0-smoothstep(17.0,20.5,hour))
	var gold:=4*daylight*(1-daylight)
	# Cooler early light warms through the afternoon, even with an unshaded town.
	var afternoon:=smoothstep(8.0,17.0,hour)
	sun.rotation_degrees=Vector3(-12-48*maxf(0,sin((hour-6)*PI/13)),-85+hour*6,0)
	sun.light_energy=.22+.58*daylight
	sun.light_color=Color("a1b9ff").lerp(Color("fff0da").lerp(Color.WHITE,sin(afternoon*PI)),daylight).lerp(Color("ffb76f"),gold*.8)
	var darkness:=1.0-daylight
	lighting.update(darkness,night)
	var grade:Material=lighting.grade if darkness>.45 else null
	if tint.material!=grade:tint.material=grade
	tint.color=Color(.012,.035,.16,.54*darkness).lerp(Color(.92,.32,.08,.12),gold*daylight)
	tint.color=tint.color.lerp(Color(.98,.55,.16,.095*absf(2*afternoon-1)),smoothstep(.85,1.0,daylight))
	sky.set_shader_parameter("daylight",daylight)
	sky.set_shader_parameter("dusk",gold)
	if not night and (alert>0 or crowd>0):release(0)

func stamp() -> String:
	return preload("res://scripts/display_format.gd").clock(hour)

func release(seconds:float) -> void:
	grace=seconds
	alert=0
	crowd=0
	mobility=1
	shakes=0
	previous_input=Vector2.ZERO
	for p in game.city_life.citizens:
		p.pursuing=false

func playable() -> bool:
	return not game.caught and game.driving and not game.paused and not game.options.visible and not game.van.dock_locked and not game.career.panel.visible and not game.seasonal.panel.visible and not game.incident.panel.visible and game.incident.state not in ["report","harvest_report","disciplinary","hatching","revealed","call"]

func can_see_player(person:Node3D,at:Vector3) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(person.position+Vector3.UP,at+Vector3.UP,1)
	ray.exclude=[game.van.get_rid(),person.get_rid()]
	return person.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(delta:float) -> void:
	tint.visible=game.driving
	if not game.driving or game.paused or game.options.visible or game.switching_location or game.caught:return
	set_hour(hour+delta/30.0)
	var at:Vector3=game.cargo.player_position()
	var index:=0
	for car in game.traffic.cars:
		var away:bool=car.position.distance_squared_to(at)>(10000 if game.zen else 400)
		if away and car.get_meta("off_shift",false)!=(night and index%2==0):car.set_meta("off_shift",night and index%2==0)
		index+=1
	index=0
	var aliens:Array=[]
	if not game.city_life:return
	for p in game.city_life.citizens:
		var alien:bool=not game.zen and p.design_id.begins_with("alien")
		if alien:
			p.sprite.modulate=Color("09061a") if night else Color.WHITE
			if night and p.simulation_active:aliens.append(p)
		elif p.position.distance_squared_to(at)>18*18 and p.get_meta("off_shift",false)!=(night and index%2==0):
			p.set_meta("off_shift",night and index%2==0)
		index+=1
	if game.zen:return
	if not playable():
		if alert>0:release(3)
		return
	patrol(delta)
	if game.caught:return
	grace=maxf(0,grace-delta)
	if not night or grace>0:return
	if game.cargo.on_foot and lighting.in_light(at):
		if alert>0 or crowd>0:
			for shadow in aliens:
				if shadow.pursuing:shadow.turn_away(at)
			notice="SHADOWS LOST / SAFE IN THE LIGHT"
			release(4)
		return
	if not game.cargo.on_foot and absf(game.van.speed)>11:
		if alert>0:notice="SHADOWS LOST";release(4)
		return
	if game.van.stunts.active or (not game.cargo.on_foot and game.van.wrecked):
		release(2)
		return
	alert=maxf(0,alert-delta)
	for p in aliens:
		var gap:float=p.position.distance_to(at)
		if (gap<8 or (alert>0 and gap<13)) and can_see_player(p,at):
			alert=5
			break
	crowd=0
	for p in aliens:
		var gap:float=p.position.distance_to(at)
		p.pursuing=alert>0 and gap<48
		if p.pursuing and p.state=="walk":
			var local:Vector3=game.van.to_local(p.position)
			var close:bool=gap<1.25 if game.cargo.on_foot else absf(local.x)<1.95 and absf(local.z)<3.45 and absf(local.y)<1.4
			if close:crowd+=1
	mobility=maxf(.48,1-.15*crowd)
	if alert<=0:
		previous_input=Vector2.ZERO
		shakes=0
		return
	var stick:=Input.get_vector("steer_left","steer_right","accelerate","brake_reverse")
	var pad:=Input.get_vector("controller_left","controller_right","controller_up","controller_down")
	shake(pad if pad.length()>stick.length() else stick,delta)
	if crowd>0:drain(delta)

func shake(stick:Vector2,delta:float) -> void:
	shake_window-=delta
	if shake_window<=0:shakes=0
	if stick.length()<.55:return
	if previous_input!=Vector2.ZERO and previous_input.dot(stick.normalized())<.25:
		shakes+=1
		shake_window=.85
		if shakes>=4:
			notice="SHADOWS LOST"
			release(6)
			return
	previous_input=stick.normalized()

func caught() -> void:
	if game.caught:return
	game.caught=true
	game.touch_controls.release_inputs()
	if game.seasonal.borrowed() and game.practice.is_empty():game.get_tree().set_meta("caught_return",true)
	game.career.ledger.save_progress()
	var screen:=CanvasLayer.new()
	screen.layer=200
	game.add_child(screen)
	screen.add_child(preload("res://scripts/caught_screen.gd").new())
	game.get_tree().paused=true

func drain(delta:float) -> void:
	var c:Node=game.cargo
	var loss:=minf(10,2.5*crowd)*delta
	if c.on_foot:
		c.actor.energy=maxf(0,c.actor.energy-loss)
		if c.actor.energy>0:return
	else:
		c.damage=minf(100,c.damage+loss)
		c.peak_damage=maxf(c.peak_damage,c.damage)
		if c.damage<100:return
	caught()
