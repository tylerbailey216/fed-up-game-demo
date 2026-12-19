extends "res://scripts/arcade_world.gd"
## First connected winding district; the original block remains accessible.
var manual_arcade:=true
var winding_points:Array[Vector3]=[]
var ramps:Array[Node3D]=[]
var game:Node
var curb_builder:SurfaceTool
var curb_solids:Array[PackedVector3Array]=[]
var market_row:Node3D
var parcel_avenue:Node3D
func _ready() -> void:
	super._ready()
	streets.queue_free();streets=preload("res://scripts/street_surfaces.gd").new();streets.world=self;add_child(streets)
	for path in street_paths:streets.index_road(path[0],path[1],14,str(street_paths.find(path)))
	var curve:=Curve3D.new()
	var points:Array[Vector3]=[Vector3(46,0,51.5),Vector3(46,0,83),Vector3(100,0,83),Vector3(134,0,62),Vector3(140,0,35),Vector3(128,0,9),Vector3(100,0,-8),Vector3(46,0,-8)]
	for i in points.size():
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()*minf(10,points[i].distance_to(points[mini(i+1,points.size()-1)])*.25)
		curve.add_point(points[i],-tangent,tangent)
	var count:=ceili(curve.get_baked_length()/6.0)
	for i in count+1:winding_points.append(curve.sample_baked(curve.get_baked_length()*i/count))
	for i in range(winding_points.size()-1):
		street_paths.append([winding_points[i],winding_points[i+1],"WINDING DELIVERY DISTRICT"]);streets.index_road(winding_points[i],winding_points[i+1],14,"winding")
	strip(winding_points,[-7.0,7.0],[0.0,0.0],Color("51515c"),"asphalt")
	for side in [-1,1]:strip(winding_points,[side*6.65,side*6.78],[.025,.025],Color("eed083"),"")
	for i in int(curve.get_baked_length()/9):
		var at:=curve.sample_baked(i*9+4);var direction:=curve.sample_baked(minf(curve.get_baked_length(),i*9+6))-at
		var dash:=block(self,at+Vector3.UP*.026,Vector3(.13,.025,3),Color("f3ebd8"));dash.rotation.y=atan2(-direction.x,-direction.z)
	# Raised walks use the same chamfered surface solver as the original block.
	road(Vector3(140,0,35),Vector3(165,0,35),"MARKET DELIVERY PULLOUT")
	road(Vector3(60,0,77),Vector3(94,0,77),"OPTIONAL OUTBOUND JUMP LANE")
	road(Vector3(62,0,-14),Vector3(100,0,-14),"OPTIONAL RETURN JUMP LANE")
	for path in street_paths:
		if path[2]=="WINDING DELIVERY DISTRICT":continue
		var a:Vector3=path[0];var b:Vector3=path[1];var side:=Vector3(-(b-a).z,0,(b-a).x).normalized()*8.5
		for sign_value in [-1,1]:
			var offset:Vector3=side*sign_value
			var wide:bool=path[2]=="MARKET DELIVERY PULLOUT" and offset.z<0
			if wide:offset.z-=.5
			streets.walkway(a+offset,b+offset,3.4 if wide else 2.4,"winding")
	for sign_value in [-1,1]:
		for i in range(2,winding_points.size()-3):
			var a:=winding_points[i];var b:=winding_points[i+1];var side:Vector3=Vector3(-(b-a).z,0,(b-a).x).normalized()*sign_value
			if streets.on_road((a+b)*.5+side*8.5,"winding"):continue
			var section:Array[Vector3]=[a,b]
			strip(section,[sign_value*7.0,sign_value*7.3,sign_value*9.6,sign_value*9.9],[-.02,.16,.16,-.02],Color("bdb198"),"sidewalk",[winding_points[i-1],winding_points[i+2]])
	finish_curbs();streets.finish()
	# Pullouts are staging guidance; orange receiving targets require a real toss.
	for at in [Vector3(100,0,88),Vector3(145,0,35)]:
		for sign_value in [-1,1]:block(self,at+Vector3(sign_value*3,.025,0),Vector3(.22,.025,6),Color("ffd044"))
	for at in [Vector3(110,0,52),Vector3(162,0,65),Vector3(158,0,10),Vector3(109,0,-23),Vector3(64,0,96)]:tree(at)
	# The construction stack occupies a shoulder, leaving a full truck-width bypass.
	block(self,Vector3(143,.6,12),Vector3(3,1.2,5),Color("d5a359"),true)
	sign_at(Vector3(153,4,-2),"ROAD WORK / KEEP LEFT",0)
	sign_at(Vector3(101,4,98),"101 PARCEL AVE / LOADING" if recovery_fade else "101 PARCEL AVE / DELIVERY 01",0)
	make_ramp(Vector3(76,0,77),PI/2)
	make_ramp(Vector3(82,0,-14),-PI/2)
	randomize_route()
	if not "--market-baseline" in OS.get_cmdline_user_args() and not get_tree().get_meta("market_baseline",false):
		market_row=preload("res://scripts/market_row.gd").new();market_row.world=self;add_child(market_row)
	if "--market-baseline" in OS.get_cmdline_user_args() or get_tree().get_meta("market_baseline",false):
		for i in 4:building(Vector3(110+i*16,0,109),Vector3(11,8+i*2,13),Color("bba88c") if i%2 else Color("ab7863"))
	else:
		parcel_avenue=preload("res://scripts/parcel_avenue.gd").new();parcel_avenue.world=self;add_child(parcel_avenue)
	preload("res://scripts/urban_frontage.gd").connect_grid(self)
	consolidate_boxes()
	call_deferred("populate")
func randomize_route() -> void:
	# Safe ordered road corridors, away from the congested original grid.
	var rng:=RandomNumberGenerator.new();rng.randomize()
	route_points=[Vector3(rng.randf_range(88,100),0,83),Vector3(rng.randf_range(149,156),0,35),Vector3(rng.randf_range(75,95),0,-8),Vector3(46,0,rng.randf_range(16,32))]

func populate() -> void:
	if not game or not game.city_life or not game.traffic:return
	for i in 4:
		var site:Dictionary=parcel_avenue.sites[i] if parcel_avenue else {}
		var center:Vector3=site.anchor+site.out*8.7 if not site.is_empty() else Vector3(105+i*11,0,98)
		var along:Vector3=site.basis.x if not site.is_empty() else Vector3.RIGHT
		var path:Array[Vector3]=[center-along*2,center+along*2]
		game.city_life.add_citizen(path[0],path,20+i)
	if market_row:market_row.arrange_people(game)
	var traffic_route:Array[Vector3]=[]
	for i in range(0,winding_points.size(),3):
		var tangent:Vector3=winding_points[mini(i+1,winding_points.size()-1)]-winding_points[maxi(0,i-1)]
		traffic_route.append(winding_points[i]+Vector3(-tangent.z,0,tangent.x).normalized()*3.0)
	traffic_route.append(Vector3(46,0,-8));traffic_route.append(Vector3(46,0,51.5))
	game.traffic.spawn_reference_car("sedan",traffic_route,4,.4,5)
	game.traffic.spawn_reference_car("pickup",traffic_route,8,.4,4.7)
func make_ramp(at:Vector3,yaw:float) -> void:
	var root:=Node3D.new();add_child(root);root.position=at;root.rotation.y=yaw;ramps.append(root)
	if recovery_fade:
		# Props stay on the work shoulder opposite the open bypass.
		var edge:=1 if at.z>0 else -1
		for i in 5:
			var base:=Vector3(edge*4.0,0,-6+3*i)
			block(root,base+Vector3.UP*.1,Vector3(.72,.15,.72),Color("231f30"))
			for j in 3:
				var w:=.53-j*.14
				block(root,base+Vector3.UP*(.29+.24*j),Vector3(w,.24,w),Color("fff1d2") if j==1 else Color("ff691b"))
		for j in 3:
			block(root,Vector3(edge*5.8,.15+j*.3,1),Vector3(1.65,.22,3),Color("cc8744"))
		for z in [-2,4]:
			block(root,Vector3(edge*5.8,.58,z),Vector3(.22,1.15,.22),Color("272034"))
		block(root,Vector3(edge*5.8,1.18,1),Vector3(.32,.42,6.4),Color("ff8525"))
		for j in 6:
			var stripe:=block(root,Vector3(edge*5.8,1.18,j-1.5),Vector3(.36,.43,.36),Color("fff1d2"))
			stripe.rotation.x=.35
	var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3(-2.2,-.12,-6);var b:=Vector3(2.2,-.12,-6);var c:=Vector3(2.2,1.2,6);var d:=Vector3(-2.2,1.2,6)
	for p in [a,c,d,a,b,c]:mesh.add_vertex(p)
	mesh.generate_normals();var visual:=MeshInstance3D.new();visual.mesh=mesh.commit();visual.material_override=art.material(Color("b78b56"),true);root.add_child(visual)
	var body:=StaticBody3D.new();root.add_child(body);var shape:=CollisionShape3D.new();var collider:=visual.mesh.create_trimesh_shape();collider.backface_collision=true;shape.shape=collider;body.add_child(shape)
	for side in [-1,1]:
		var rail:=block(root,Vector3(side*2.1,.62,0),Vector3(.12,.08,12),Color("ffd044"));rail.rotation.x=-atan2(1.2,12)
	for n in 5:
		for side in [-1,1]:
			var stripe:=block(root,Vector3(side*.58,.025+(n*1.8+2)*.11,-4+n*1.8),Vector3(.17,.025,1.55),Color("ffd044"))
			stripe.rotation=Vector3(-atan2(1.2,12),-side*.6,0)
	var label:=Label3D.new();label.font=preload("res://assets/fonts/Bangers-Regular.ttf");label.text="FLY / HOLD GAS" if game and game.winter else "EXPRESS RAMP / HOLD GAS\nOPTIONAL / ROAD BYPASS";label.position=Vector3(0,2,-6);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.font_size=35;label.pixel_size=.029 if game and game.winter else .014;label.modulate=Color("ffd044");root.add_child(label)
func _physics_process(delta:float) -> void:
	if not game or not game.driving or not game.van.active:return
	var van:Node=game.van
	for ramp in ramps:
		var at:Vector3=ramp.to_local(van.global_position)
		if absf(at.x)<1.5 and at.z>-4 and at.z<2 and van.is_on_floor() and not van.stunts.active and van.speed>5.5 and van.planar_velocity.dot(ramp.global_basis.z)>5.5 and Input.is_action_pressed("arcade_gas") and not Input.is_action_pressed("arcade_brake"):
			van.speed+=delta*18;van.planar_velocity=ramp.global_basis.z*van.speed
		if absf(at.x)<1.5 and at.z>3 and at.z<6 and at.y>.45 and van.planar_velocity.dot(ramp.global_basis.z)>7 and van.stunts.cooldown<=0:
			if game.winter:game.flight.take_ramp(ramp,at.x)
			else:van.stunts.launch(1.2,van.speed,0,true)
func map_point(at:Vector3,rect:Rect2) -> Vector2:
	if recovery_fade and rect.size.y<84:
		# Preserve vertical separation between streets on short phone screens.
		return rect.position+Vector2(5,11)+(Vector2(at.x,at.z)+Vector2(66,69))/Vector2(246,180)*(rect.size-Vector2(10,20))
	return rect.position+Vector2(12,28)+(Vector2(at.x,at.z)+Vector2(75,75))/Vector2(260,205)*(rect.size-Vector2(24,45))
func strip(points:Array[Vector3],offsets:Array,heights:Array,tone:Color,kind:String,neighbors:Array=[])->void:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="sidewalk":
		if not curb_builder:curb_builder=SurfaceTool.new();curb_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool=curb_builder
	var edges:Array[Array]=[]
	for i in points.size():
		var before:Vector3=points[maxi(0,i-1)] if i>0 or neighbors.is_empty() else neighbors[0]
		var after:Vector3=points[mini(points.size()-1,i+1)] if i<points.size()-1 or neighbors.is_empty() else neighbors[1]
		var direction:Vector3=(after-before).normalized();var side:=Vector3(-direction.z,0,direction.x);var row:Array=[]
		for n in offsets.size():row.append(points[i]+side*float(offsets[n])+Vector3.UP*float(heights[n]))
		edges.append(row)
	for i in range(edges.size()-1):
		if kind=="sidewalk":
			var solid:=PackedVector3Array()
			for point in edges[i]+edges[i+1]:solid.append(point)
			curb_solids.append(solid)
		for j in range(offsets.size()-1):
			var a:Vector3=edges[i][j];var b:Vector3=edges[i+1][j];var c:Vector3=edges[i+1][j+1];var d:Vector3=edges[i][j+1]
			var vertices:Array=[a,b,c,a,c,d] if (b-a).cross(c-a).y<0 else [a,c,b,a,d,c]
			for p in vertices:tool.add_vertex(p)
	if kind=="sidewalk":return
	tool.generate_normals();var visual:=MeshInstance3D.new();visual.mesh=tool.commit();visual.material_override=art.material(tone,false,kind=="asphalt");add_child(visual)
	if not kind.is_empty():
		var body:=StaticBody3D.new();body.set_meta("surface_kind",kind);body.set_meta("terrain_kind",kind);add_child(body)
		if kind=="sidewalk":body.add_to_group("raised_street_surface")
		var shape:=CollisionShape3D.new();var mesh:=visual.mesh.create_trimesh_shape();mesh.backface_collision=true;shape.shape=mesh;body.add_child(shape)
func finish_curbs() -> void:
	if not curb_builder:return
	curb_builder.generate_normals();var visual:=MeshInstance3D.new();visual.mesh=curb_builder.commit();visual.material_override=art.material(Color("bdb198"));add_child(visual)
	var body:=StaticBody3D.new();body.set_meta("surface_kind","sidewalk");body.add_to_group("raised_street_surface");add_child(body)
	for points in curb_solids:
		var shape:=CollisionShape3D.new();var solid:=ConvexPolygonShape3D.new();solid.points=points;shape.shape=solid;body.add_child(shape)
	curb_solids.clear();curb_builder=null
