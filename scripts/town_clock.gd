extends Node
## Misplaced Manifest only. One game hour every thirty seconds of play.
var game:Node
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

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	hour=float(game.career.ledger.contracts.get("town_hour",8.0))
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.hud.add_child(tint)
	game.hud.move_child(tint,0)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_hour(hour)

func set_hour(value:float) -> void:
	hour=fposmod(value,24)
	game.career.ledger.contracts["town_hour"]=hour
	night=hour>=19.5 or hour<5.5
	var daylight:=smoothstep(5.0,8.0,hour)*(1.0-smoothstep(17.0,20.5,hour))
	var gold:=4*daylight*(1-daylight)
	sun.rotation_degrees=Vector3(-12-48*maxf(0,sin((hour-6)*PI/13)),-85+hour*6,0)
	sun.light_energy=.22+.58*daylight
	sun.light_color=Color("a1b9ff").lerp(Color.WHITE,daylight).lerp(Color("ffb76f"),gold*.8)
	tint.color=Color(.035,.045,.18,.42*(1-daylight)).lerp(Color(.92,.32,.08,.12),gold)
	sky.set_shader_parameter("daylight",daylight)
	sky.set_shader_parameter("dusk",gold)
	if not night and (alert>0 or crowd>0):release(0)

func stamp() -> String:
	var mins:=int(hour*60)
	return "%02d:%02d" % [mins/60,mins%60]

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
	return game.driving and not game.paused and not game.options.visible and not game.van.dock_locked and not game.career.panel.visible and not game.seasonal.panel.visible and not game.incident.panel.visible and game.incident.state not in ["report","harvest_report","disciplinary","hatching","revealed","call"]

func can_see_player(person:Node3D,at:Vector3) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(person.position+Vector3.UP,at+Vector3.UP,1)
	ray.exclude=[game.van.get_rid()]
	return person.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(delta:float) -> void:
	tint.visible=game.driving
	if not playable():
		if alert>0:release(3)
		return
	set_hour(hour+delta/30)
	grace=maxf(0,grace-delta)
	var at:Vector3=game.cargo.player_position()
	var index:=0
	for car in game.traffic.cars:
		var away:bool=car.position.distance_squared_to(at)>20*20
		if away and car.get_meta("off_shift",false)!=(night and index%2==0):car.set_meta("off_shift",night and index%2==0)
		index+=1
	index=0
	var aliens:Array=[]
	for p in game.city_life.citizens:
		var alien:bool=p.design_id.begins_with("alien")
		if alien:
			p.sprite.modulate=Color("09061a") if night else Color.WHITE
			if night and p.simulation_active:aliens.append(p)
		elif p.position.distance_squared_to(at)>18*18 and p.get_meta("off_shift",false)!=(night and index%2==0):
			p.set_meta("off_shift",night and index%2==0)
		index+=1
	if not night or grace>0:return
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

func drain(delta:float) -> void:
	var c:Node=game.cargo
	var loss:=minf(10,2.5*crowd)*delta
	if c.on_foot:
		var actor:Node=c.actor
		actor.energy=maxf(0,actor.energy-loss)
		if actor.energy>0:return
		actor.global_position=actor.checkpoint_position if actor.has_checkpoint else c.safe_foot_position
		actor.velocity=Vector3.ZERO
		actor.knockback=Vector3.ZERO
		actor.energy=100
		actor.hit_cooldown=4
	else:
		c.damage=minf(100,c.damage+loss)
		c.peak_damage=maxf(c.peak_damage,c.damage)
		if c.damage<100:return
		game.van.recover_to_road()
		c.damage=0
	notice="BACK AT CHECKPOINT"
	release(8)
	game.touch_controls.release_inputs()
