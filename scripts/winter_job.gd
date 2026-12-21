extends Node3D
## Shared recovery ledger owns the boxes. Only the six animals live here.
var game:Node
var loose:Array[Node3D]=[]
var harness:Node3D
var elapsed:=0.0
var cottage:Node3D
const STOPS:=[Vector3(-28,.25,44),Vector3(24,.25,59),Vector3(38,.25,-20),Vector3(-20,.25,-44),Vector3(46,.15,31),Vector3(100,.15,83)]

func model(owner:Node3D) -> RefCounted:
	var kit:=preload("res://scripts/fleet_models.gd").new()
	kit.root=owner
	kit.art=preload("res://scripts/fleet_art_style.gd").new()
	return kit

func plan(sites:Array[Vector3]) -> void:
	# A snow-capped rooftop home above Market Row. Keep the street and doors clear.
	if not cottage:
		cottage=Node3D.new();add_child(cottage)
		cottage.position=Vector3(164,7.5,18.9)
		var kit:=model(cottage)
		kit.box(Vector3(0,1.45,0),Vector3(6,2.9,5),Color("a84644"))
		for side in [-1,1]:
			var roof:Node3D=kit.box(Vector3(side*1.65,3.6,0),Vector3(3.95,.36,5.8),Color("d9f6ff"))
			roof.rotation.z=-side*.45
			kit.box(Vector3(side*1.9,1.5,2.55),Vector3(1.1,1.2,.15),kit.GOLD)
			kit.box(Vector3(side*1.9,1.5,2.65),Vector3(.1,1.2,.08),kit.INK)
		kit.box(Vector3(0,1.1,2.55),Vector3(1.2,2.2,.15),kit.INK)
		kit.box(Vector3(2,4,-1),Vector3(.72,2,.72),Color("83454c"))
		kit.batch()
		var body:=StaticBody3D.new();cottage.add_child(body)
		var shape:=CollisionShape3D.new();body.add_child(shape)
		var solid:=BoxShape3D.new();solid.size=Vector3(6,4.4,5)
		shape.shape=solid;shape.position.y=2.2
	sites[0]=Vector3(153,7.28,18.9)
	sites[1]=Vector3(164,12.68,18.9)
	var shops:Array=game.highway.parcel_avenue.shops
	var shop:Node3D=shops.pick_random()
	var dimensions:Vector3=shop.get_meta("building_dimensions")
	sites[2]=shop.to_global(Vector3(-2,dimensions.y+1.5,1.5))

func clear_team() -> void:
	for deer in loose:deer.queue_free()
	loose.clear()
	if is_instance_valid(harness):harness.show()

func scatter() -> void:
	clear_team()
	harness=game.van.body.find_child("Harness",true,false)
	harness.hide()
	elapsed=0
	var destinations:=STOPS.duplicate()
	destinations.shuffle()
	for i in 6:
		var deer:=Node3D.new();add_child(deer)
		var kit:=model(deer)
		kit.build_deer(Vector3.ZERO,i)
		kit.batch()
		var pair:Node3D=harness.get_node("Pair%d" % floori(i/2.0))
		var origin:=pair.to_global(Vector3(-.62 if i%2==0 else .62,0,0))
		deer.global_position=origin
		deer.set_meta("origin",origin)
		deer.set_meta("stop",destinations[i])
		var label:=Label3D.new()
		label.text=["DASHER","DANCER","PRANCER","VIXEN","COMET","CUPID"][i]
		label.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
		label.modulate=Color("a8f6ff");label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y=2.65;label.no_depth_test=true
		deer.add_child(label)
		loose.append(deer)

func tick(delta:float) -> void:
	if loose.is_empty():return
	elapsed+=delta
	var at:Vector3=game.cargo.player_position()
	for deer in loose.duplicate():
		var origin:Vector3=deer.get_meta("origin")
		var stop:Vector3=deer.get_meta("stop")
		var progress:=minf(elapsed/2.5,1)
		var running:=progress<1
		var direction:Vector3=(stop-origin)*Vector3(1,0,1)
		if running:
			deer.rotation.y=atan2(-direction.x,-direction.z)
			# Bound up over the rooftops, then settle at the marked street.
			deer.global_position=origin.lerp(stop,progress)
			deer.position.y+=sin(progress*PI)*minf(38,5+direction.length()*.36)
		else:deer.global_position=stop
		for leg in deer.get_children():
			if leg.has_meta("gait_phase"):
				leg.rotation.x=sin(elapsed*13+float(leg.get_meta("gait_phase")))*.55 if running else 0
		var label:Label3D=deer.get_child(-1)
		label.visible=not running and at.distance_to(stop)<22
		if label.visible:preload("res://scripts/light_beacon.gd").fit_label(label,21)
		if not running and game.cargo.on_foot and at.distance_to(stop)<2.5:
			loose.erase(deer);deer.queue_free()
			game.cargo.show_popup(label.text+" IS SAFE / %d OF 6" % (6-loose.size()))
			if loose.is_empty():harness.show()

func guide(step:Dictionary,at:Vector3) -> void:
	if not loose.is_empty():
		var best:=INF
		for deer in loose:
			var stop:Vector3=deer.get_meta("stop")
			if at.distance_to(stop)<best:
				best=at.distance_to(stop);step.target=stop;step.label=deer.get_child(-1).text
		step.text="FIND REINDEER / %d OF 6 SAFE" % (6-loose.size())
		step.navigate=true
		return
	if game.cargo.on_foot:return
	if game.cargo.ledger.ready():
		if game.flight.enabled:
			step.text="LAND ON A CLEAR STREET"
			step.label="THEN RETURN TO THE BAY"
			step.navigate=false
		return
	var hunt:Node=game.cargo.hunt
	var best:=INF
	var air:bool=game.flight.enabled or game.flight.landing
	for id in hunt.parcels:
		var site:Vector3=hunt.sites[id]
		if air!=(site.y>5):continue
		if site.distance_to(at)<best:
			best=site.distance_to(at);step.target=site
	if best<INF:
		step.text="FLY OVER THE ROOF" if air else "DRIVE TO THE PACKAGE"
		step.label="ROOF PACKAGE" if air else "STREET PACKAGE"
	elif air:
		step.text="LAND ON A CLEAR STREET"
		step.label="STREET PACKAGES REMAIN"
	else:
		for ramp in game.highway.ramps:
			var start:Vector3=ramp.to_global(Vector3(0,0,-12))
			if at.distance_to(start)<best:best=at.distance_to(start);step.target=start
		step.text="LINE UP WITH THE RAMP"
		step.label="FOLLOW ARROWS / HOLD GAS"
	step.navigate=best<INF
	step.text="%d/8 / " % game.cargo.recovered + step.text
