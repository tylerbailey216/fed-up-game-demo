extends RefCounted
## Delivery Mayhem only: screen direction requests travel, not steering lock.
## The CharacterBody still resolves terrain, collisions, jumps and damage.
const MAX_SPEED:=10.0 # About 22 mph, appropriate to a small city block.
const ACCELERATION:=8.0
const BRAKING:=14.0
const TURN_RATE:=3.3
const MOMENTUM_RESPONSE:=16.0
var hold_time:=0.0
var launched:=false
var floating:=false

func turkey_stride(van:CharacterBody3D,delta:float) -> void:
	van.tire_squeal=0
	var held:bool=van.throttle_load>.1
	if van.is_on_floor():floating=false
	if not held:
		hold_time=0
		launched=false
		return
	if not van.is_on_floor():return
	hold_time+=delta
	if not launched and hold_time>=.44 and van.speed>2.5 and not van.stunts.active:
		launched=true
		floating=true
		van.velocity.y=7.5

var digital_steering:=0.0

func update(van:CharacterBody3D,delta:float) -> float:
	var input:=Input.get_vector("steer_left","steer_right","accelerate","brake_reverse",.12)
	var controller:=Input.get_vector("controller_left","controller_right","controller_up","controller_down",.2)
	if controller.length()>input.length():input=controller
	var strength:=input.length()
	var previous_speed:float=van.speed
	var previous_heading:float=van.rotation.y
	var target_speed:=0.0
	var turn_error:=0.0
	var powered:bool=van.engine_on and van.fuel_gallons>0 and not van.parking_brake
	var manual:bool=van.location_world.get("manual_arcade")==true
	var digital:bool=manual and Input.is_action_pressed("controller_dpad_mode")
	var pedal:float=Input.get_action_strength("arcade_gas") if manual else strength
	if manual:pedal=maxf(pedal,Input.get_action_strength("controller_gas"))
	if digital:pedal=maxf(pedal,Input.get_action_strength("controller_dpad_up"))
	var brake:bool=manual and (Input.is_action_pressed("arcade_brake") or Input.is_action_pressed("controller_brake"))
	if digital:brake=brake or Input.is_action_pressed("controller_dpad_down")
	digital_steering=move_toward(digital_steering,Input.get_axis("controller_dpad_left","controller_dpad_right") if digital else 0.0,delta*(4.0 if digital else 6.0))
	if digital:
		strength=0.0
		if powered and (van.speed>.1 or pedal>.1):van.rotation.y-=digital_steering*2.0/(1.0+van.speed*.035)*delta
	van.cruise=false;van.reverse_delay=0
	if strength>.01 and powered:
		# BEARING=0: screen right is world +X, screen up is world -Z.
		var wanted:=Vector3(input.x,0,input.y).normalized()
		if manual:wanted=Basis(Vector3.UP,van.get_parent().fixed_camera.bearing)*wanted
		var heading:=atan2(-wanted.x,-wanted.z)
		turn_error=wrapf(heading-van.rotation.y,-PI,PI)
		# Brake into sharp turns, including a deliberate forward U-turn.
		# Heading response is independent of speed, so walls cannot lock steering.
		target_speed=MAX_SPEED*strength*lerpf(.22,1.0,pow(maxf(0,cos(turn_error)),.65))
		van.rotation.y+=clampf(turn_error,-TURN_RATE*delta,TURN_RATE*delta)
	if manual:
		if strength<=.01:target_speed=MAX_SPEED
		# Experimental unrestricted acceleration; retain sharp-turn braking.
		var turn_factor:=lerpf(1.0,.55,absf(digital_steering)) if digital else lerpf(.22,1.0,pow(maxf(0,cos(turn_error)),.65))
		target_speed=maxf(MAX_SPEED,van.speed+ACCELERATION*delta)*turn_factor
		target_speed=target_speed*pedal if powered and not brake else 0.0
	if van.get_parent().get("town_clock"):target_speed*=van.get_parent().town_clock.mobility
	var slowing:bool=target_speed<van.speed
	var deceleration:float=2.8 if manual and not brake and pedal<=.01 else BRAKING
	van.speed=move_toward(maxf(0,van.speed),target_speed,(deceleration if slowing else ACCELERATION)*delta)
	if van.ground_kind=="grass":van.speed=move_toward(van.speed,0,delta*(.8+van.vegetation_contact*.75))
	var forward:Vector3=-van.global_basis.z
	var target_velocity:Vector3=forward*van.speed
	# Small, bounded momentum gives a truck feel without a highway turning circle.
	van.planar_velocity=van.planar_velocity.move_toward(target_velocity,(MOMENTUM_RESPONSE if strength>.01 or digital else BRAKING+4)*delta)
	if strength<=.01 and van.planar_velocity.length()<.05:
		van.planar_velocity=Vector3.ZERO;van.speed=0
	van.yaw_rate=wrapf(van.rotation.y-previous_heading,-PI,PI)/delta
	van.acceleration=(van.speed-previous_speed)/delta
	van.steering=move_toward(van.steering,-digital_steering if digital else (clampf(turn_error,-1,1) if strength>.01 else 0),delta*8)
	van.lateral_speed=van.planar_velocity.dot(van.global_basis.x)
	van.slip_angle=atan2(van.lateral_speed,maxf(.1,van.planar_velocity.dot(forward)))
	van.brake_load=1.0 if slowing or not powered else 0.0
	van.throttle_load=pedal if powered and not brake else 0.0
	var turn_squeal:=clampf((absf(van.lateral_speed)-1.0)*.5,0,1)
	var stop_squeal:float=van.brake_load*clampf((-van.acceleration-4)/5,0,1)
	var squeal:float=maxf(turn_squeal,stop_squeal)*clampf((van.speed-3)/4,0,1)
	van.tire_squeal=move_toward(van.tire_squeal,squeal,delta*6)
	if manual and van.get_parent().vehicle_id=="turkey":turkey_stride(van,delta)
	return van.throttle_load
