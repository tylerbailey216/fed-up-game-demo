extends RefCounted
## Cached road breadcrumbs: use real street intersections instead of pointing across blocks.
static var world_id:=0
static var graph:AStar3D
static var segments:Array=[]
static var last_from:=Vector3.INF
static var last_goal:=Vector3.INF
static var last_path:=PackedVector3Array()

static func point_id(at:Vector3,ids:Dictionary) -> int:
	var key:=Vector2(at.x,at.z).snapped(Vector2.ONE*.01)
	if ids.has(key):return ids[key]
	var id:int=ids.size();ids[key]=id;graph.add_point(id,Vector3(key.x,0,key.y));return id

static func build(world:Node) -> void:
	world_id=world.get_instance_id();graph=AStar3D.new();segments.clear();last_from=Vector3.INF;last_goal=Vector3.INF
	var roads:Array=[];var ids:Dictionary={}
	for path in world.street_paths:
		if str(path[2]).begins_with("OPTIONAL"):continue
		roads.append([path[0],path[1]])
	for road in roads:
		var points:Array[Vector3]=[road[0],road[1]]
		for other in roads:
			var hit:Variant=Geometry2D.segment_intersects_segment(Vector2(road[0].x,road[0].z),Vector2(road[1].x,road[1].z),Vector2(other[0].x,other[0].z),Vector2(other[1].x,other[1].z))
			if hit!=null:points.append(Vector3(hit.x,0,hit.y))
		points.sort_custom(func(a:Vector3,b:Vector3)->bool:return road[0].distance_squared_to(a)<road[0].distance_squared_to(b))
		for i in range(points.size()-1):
			var a:=point_id(points[i],ids);var b:=point_id(points[i+1],ids)
			if a!=b:graph.connect_points(a,b);segments.append([a,b])

static func attach(at:Vector3,id:int) -> Array:
	var best:Array=[];var nearest:=Vector3.ZERO;var distance:=INF
	for segment in segments:
		var point:=Geometry3D.get_closest_point_to_segment(at,graph.get_point_position(segment[0]),graph.get_point_position(segment[1]))
		if point.distance_squared_to(at)<distance:distance=point.distance_squared_to(at);nearest=point;best=segment
	graph.add_point(id,nearest)
	for end in best:graph.connect_points(id,end)
	return best

static func next_point(world:Node,from:Vector3,goal:Vector3) -> Vector3:
	if from.distance_to(goal)<15:return goal
	if world_id!=world.get_instance_id():build(world)
	if from.distance_to(last_from)>4 or goal.distance_to(last_goal)>.5:
		var count:=graph.get_point_count();var start:=attach(from,count);var finish:=attach(goal,count+1)
		if start==finish:graph.connect_points(count,count+1)
		last_path=graph.get_point_path(count,count+1);graph.remove_point(count+1);graph.remove_point(count)
		last_from=from;last_goal=goal
	for point in last_path:
		if from.distance_to(point)>9:return point
	return goal
