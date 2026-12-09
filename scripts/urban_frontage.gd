extends RefCounted
## Ordinary shop placement: face the street and join its sidewalk, not a lawn.
const FRONT_DISTANCE:=10.4 # 7 m road + 2.9 m sidewalk + 0.5 m threshold.
static func nearest(world:Node,requested:Vector3) -> Dictionary:
	var best:=INF;var result:Dictionary={}
	for road in world.streets.roads:
		var p:=Geometry2D.get_closest_point_to_segment(Vector2(requested.x,requested.z),road.a,road.b)
		var distance:=p.distance_squared_to(Vector2(requested.x,requested.z))
		if distance<best:
			best=distance;result={"point":Vector3(p.x,0,p.y),"along":Vector3(road.b.x-road.a.x,0,road.b.y-road.a.y).normalized()}
	return result
static func place(world:Node,requested:Vector3,side:int,dimensions:Vector3,tone:Color,identity:Dictionary) -> Dictionary:
	var road:=nearest(world,requested);var anchor:Vector3=road.point
	var out:=Vector3(-road.along.z,0,road.along.x)*side
	var basis:=Basis(Vector3.UP,atan2(-out.x,-out.z))
	var distance:=FRONT_DISTANCE
	# Curves can bring a corner closer than the center. Retreat only enough
	# to keep the whole footprint outside every road and its sidewalk band.
	for attempt in 25:
		var clear:=true
		for x in [-1,0,1]:
			for z in [-1,0,1]:
				var p:Vector3=anchor+out*(distance+dimensions.z*.5)+basis*Vector3(x*dimensions.x*.5,0,z*dimensions.z*.5)
				if world.streets.on_road(p,"",2.8):clear=false
		if clear:break
		distance+=.25
	var center:Vector3=anchor+out*(distance+dimensions.z*.5)
	var site:=oriented(world,center,dimensions,tone,identity,basis)
	site.merge({"anchor":anchor,"out":out,"front":anchor+out*distance,"front_distance":distance,"dimensions":dimensions})
	# Broadening the footway joins the actual facade to the existing walk.
	# The shared solver supplies beveled edges and consistent terrain metadata.
	var porch:Vector3=anchor+out*((9.5+distance)*.5)
	world.streets.raised(porch-basis.x*(dimensions.x*.5+.25),porch+basis.x*(dimensions.x*.5+.25),distance-9.5+1.0)
	site.root.set_meta("urban_frontage",site.front)
	return site
static func oriented(world:Node,at:Vector3,dimensions:Vector3,tone:Color,identity:Dictionary,basis:Basis) -> Dictionary:
	var previous:Array=world.get_children()
	world.building(Vector3.ZERO,dimensions,tone,identity)
	var transform:=Transform3D(basis,at)
	for child in world.get_children():
		if child is Node3D and not child in previous:child.transform=transform*child.transform
	var cover:Dictionary=world.cutaway_buildings.back()
	var bounds:AABB=transform*cover.bounds
	cover.bounds=bounds;cover.low=bounds.position;cover.high=bounds.end
	return {"root":cover.root,"collider":cover.collider,"basis":basis,"cover":cover}
static func connect_grid(world:Node) -> void:
	# Existing compact grid buildings need a short paved apron, not relocation
	# of story locations or delivery targets. Only street-facing ends qualify.
	for cover in world.cutaway_buildings:
		if cover.kind!="building" or cover.root.has_meta("urban_frontage") or cover.root.get_meta("setback_exempt",false):continue
		var dimensions:Vector3=cover.root.get_meta("building_dimensions",Vector3.ZERO)
		if dimensions==Vector3.ZERO:continue
		for sign_value in [-1,1]:
			var front:Vector3=cover.root.position+cover.root.basis.z*sign_value*(dimensions.z*.5)
			var road:=nearest(world,front)
			if road.is_empty():continue
			var delta:Vector3=road.point-front;var distance:=delta.length()-9.9
			if distance<-.3 or distance>4.5 or delta.normalized().dot(cover.root.basis.z*sign_value)<.9:continue
			var depth:=maxf(.8,distance+.9)
			var center:Vector3=front+delta.normalized()*(distance*.5)
			world.streets.raised(center-cover.root.basis.x*(dimensions.x*.5),center+cover.root.basis.x*(dimensions.x*.5),depth)
			var links:Array=cover.root.get_meta("frontage_connections",[])
			links.append({"front":front,"toward":delta.normalized(),"gap":distance});cover.root.set_meta("frontage_connections",links)
	world.streets.finish()
