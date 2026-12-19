extends Node3D
## One world bearing for truck and worker. Following never changes the angle.
const BEARING:=0.0 # Streets and directional controls share the screen axes.
const ELEVATION:=PI/3
const Layout=preload("res://scripts/hud_layout.gd")
var game:Node
var preset:=0
var bearing:=BEARING
var requested:=BEARING
var zoom_factor:=1.0
var displayed_offset:=Vector3.ZERO

func smooth_view() -> bool:
	return game.get("recovery_mode")==true

func orbit(amount:float) -> void:
	if game.highway.get("manual_arcade")!=true:return
	if smooth_view():
		requested=wrapf(requested+amount,-PI,PI)
		return
	bearing=wrapf(bearing+amount,-PI,PI);update_camera(0)
var focus_position:=Vector3.ZERO
var initialized:=false
var followed:Node3D
var obstruction_rig:=preload("res://scripts/camera_rig.gd").new()
var obstruction_adjusted:=false
var truck_outline:MeshInstance3D

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	# A low illustrated footprint keeps the parked truck legible during cutaway.
	truck_outline=MeshInstance3D.new();var shape:=BoxMesh.new();shape.size=Vector3(game.van.vehicle_bounds.x+.15,.18,game.van.vehicle_bounds.z+.7);truck_outline.mesh=shape
	truck_outline.material_override=game.highway.art.material(Color("9470af"),true)
	game.van.add_child(truck_outline);truck_outline.position=game.van.vehicle_center+Vector3.UP*.22;truck_outline.hide()

func cycle_view() -> void:
	preset=(preset+1)%2
	if not smooth_view():update_camera(0)
	game.van.notify_driver(("OVERVIEW" if preset==1 else "PLAY VIEW")+" / DRAG SCENE TO ROTATE")

func recenter() -> void:
	preset=0;requested=BEARING
	if not smooth_view():bearing=BEARING;update_camera(0)
	game.van.notify_driver("CAMERA RESET / DRAG SCENE TO LOOK AROUND")

func _process(delta:float) -> void:
	if game.driving:update_camera(delta)

func update_camera(delta:=0.0) -> void:
	if not game.cargo:return
	var smooth:=smooth_view()
	if smooth and delta>0:
		var dt:=minf(delta,.05)
		var arc:=angle_difference(bearing,requested)
		bearing=wrapf(bearing+clampf(arc*(1-exp(-22*dt)),-4.8*dt,4.8*dt),-PI,PI)
		zoom_factor=lerpf(zoom_factor,1.28 if preset else 1.0,1-exp(-9*dt))
	var walking:bool=game.cargo.on_foot
	var subject:Node3D=game.cargo.actor if walking else game.van
	var reveal:bool=game.incident and game.incident.state in ["hatching","revealed","containment"]
	if reveal:subject=game.incident.parcel
	var camera:Camera3D=game.cargo.actor.camera if walking else game.van.camera
	game.van.cockpit=false;game.van.camera_high=true
	game.van.camera_orbit=0;game.van.camera_pitch=0;game.van.camera_zoom=1
	game.cargo.actor.camera_angle=bearing;game.cargo.actor.camera_pitch=0;game.cargo.actor.camera_zoom=1
	var focus:Vector3=subject.global_position+Vector3.UP*(1.0 if walking else 1.6)
	if reveal:focus=(game.incident.parcel.global_position+game.van.global_position)*.5+Vector3.UP*1.2
	if game.alien_encounter and game.alien_encounter.active:focus.y+=1.6
	if not walking and not reveal:focus+=game.van.global_basis*game.van.vehicle_center
	# Smooth translation only. Transfers, teleports and preset changes snap once.
	var snap:=not initialized or followed!=subject or delta<=0 or focus.distance_squared_to(focus_position)>400
	if snap:
		focus_position=focus;initialized=true;followed=subject
	else:focus_position=focus_position.lerp(focus,1-exp(-12*delta))
	var viewport_size:=get_viewport().get_visible_rect().size
	var aspect:=viewport_size.x/maxf(1,viewport_size.y)
	camera.fov=64;camera.keep_aspect=Camera3D.KEEP_HEIGHT
	var distance:float=(24.0 if walking else 32.0)*(zoom_factor if smooth else (1.28 if preset==1 else 1.0))
	if reveal:distance=maxf(19.0,game.van.vehicle_bounds.length()*1.5+game.van.global_position.distance_to(subject.global_position)*1.4)
	if game.alien_encounter and game.alien_encounter.active:distance=maxf(distance,26)
	# Preserve useful horizontal room on narrow phones without stretching art.
	if aspect<.8:distance*=1.18
	var offset:=Basis(Vector3.UP,bearing)*Vector3(0,sin(ELEVATION),cos(ELEVATION))*distance
	camera.global_position=focus_position+offset;camera.look_at(focus_position)
	# Keep the subject in the clear gameplay region, above the illustrated deck.
	# A camera-local vertical shift changes framing without tilting or orbiting.
	var center_y:=viewport_size.y*.49
	if game.dashboard and game.dashboard.compact_layout():
		var factor:float=viewport_size.x/720
		center_y=Layout.scene_rect(viewport_size.y/factor).get_center().y*factor
	var visible_height:float=2*distance*tan(deg_to_rad(camera.fov)*.5)
	camera.global_position+=camera.global_basis.y*((center_y/viewport_size.y-.5)*visible_height)
	obstruction_adjusted=false
	if smooth:
		# Smooth the vertical framing independently of orbit so steering and the
		# rendered bearing always agree. Never restart follow on a drag event.
		var local_offset:Vector3=Basis(Vector3.UP,-bearing)*(camera.global_position-focus_position)
		displayed_offset=local_offset if snap else displayed_offset.lerp(local_offset,1-exp(-15*minf(delta,.05)))
		camera.global_position=focus_position+Basis(Vector3.UP,bearing)*displayed_offset
		game.highway.reveal_points=game.cargo.hunt.nearby_points(focus) if game.cargo.hunt and game.cargo.hunt.visible else []
	if walking and not smooth:
		var desired:Vector3=camera.global_position
		var excluded:Array[RID]=[subject.get_rid()]
		var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
		var safe:Vector3=obstruction_rig.resolve(space,focus,desired,excluded)
		if safe.distance_to(desired)>.05 or not worker_clear(space,safe,focus,subject.global_position,excluded):
			obstruction_adjusted=true
			# Near walls and tall trucks, raise the boom instead of drawing the
			# worker over the roof or repeatedly hiding entire scenery groups.
			for elevation in [1.12,1.22,1.40,1.53,.98,.90,.82,.74,.66,.58,.50,.42,.34]:
				if safe.distance_to(focus)>=9.0 and worker_clear(space,safe,focus,subject.global_position,excluded):break
				var candidate:Vector3=focus+Basis(Vector3.UP,bearing)*Vector3(0,sin(elevation),cos(elevation))*distance
				var alternative:Vector3=obstruction_rig.resolve(space,focus,candidate,excluded)
				if worker_clear(space,alternative,focus,subject.global_position,excluded) or alternative.distance_to(focus)>safe.distance_to(focus):safe=alternative
			camera.global_position=safe;camera.look_at(focus)
	if not camera.is_current():camera.make_current()
	game.highway.update_cutaways(camera,focus,walking,delta)
	# Parked vehicle artwork and collision remain intact. Resolve the camera.
	game.van.body.visible=true
	truck_outline.visible=false

func worker_clear(space:PhysicsDirectSpaceState3D,from:Vector3,focus:Vector3,feet:Vector3,excluded:Array[RID]) -> bool:
	if from.distance_to(focus)<.2:return false
	var view:Basis=Basis.looking_at(focus-from)
	for height in [.4,1.0,1.8]:
		var query:=PhysicsRayQueryParameters3D.create(from,feet+view.y*height+Vector3.UP*.025,1);query.exclude=excluded
		if not space.intersect_ray(query).is_empty():return false
	return true
