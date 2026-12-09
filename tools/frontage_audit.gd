extends SceneTree
var failures:Array[String]=[]
func _initialize() -> void:call_deferred("run")
func polygon(root:Node3D) -> PackedVector2Array:
	var dimensions:Vector3=root.get_meta("building_dimensions",Vector3.ZERO)
	var result:=PackedVector2Array()
	for corner in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]:
		var p:Vector3=root.to_global(corner*dimensions*.5);result.append(Vector2(p.x,p.z))
	return result
func run() -> void:
	var world:=preload("res://scripts/winding_world.gd").new();root.add_child(world)
	await physics_frame;await physics_frame
	for shop in world.market_row.shops:
		for z in [25.0,25.6,26.2,26.9]:
			var at:=Vector3(shop.position.x,0,z)
			var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2,at-Vector3.UP,1)
			var hit:Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or absf(hit.position.y-.16)>.025:failures.append("Market Row must meet its widened sidewalk")
	for cover in world.cutaway_buildings:
		if cover.kind!="building" or cover.root.get_meta("setback_exempt",false) or cover.root.has_meta("urban_frontage"):continue
		var links:Array=cover.root.get_meta("frontage_connections",[])
		if links.is_empty():failures.append("Ordinary grid storefront needs a connected footway at "+str(cover.root.position))
		for link in links:
			for fraction in [.15,.5,.85]:
				var at:Vector3=link.front+link.toward*maxf(.1,link.gap)*fraction
				var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2,at-Vector3.UP,1)
				var hit:Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
				if hit.is_empty() or absf(hit.position.y-.16)>.025:failures.append("Grid storefront must have paved threshold at "+str(at))
	for site in world.parcel_avenue.sites:
		print("FRONTAGE SITE ",site.root.position," / front ",site.front," / distance ",site.front_distance)
		if site.front_distance>13:failures.append("Shop setback exceeds compact frontage budget")
		var footprint:=polygon(site.root)
		for cover in world.cutaway_buildings:
			if cover.kind!="building" or cover.root==site.root:continue
			if not Geometry2D.intersect_polygons(footprint,polygon(cover.root)).is_empty():failures.append("Shop overlaps another building at "+str(site.root.position))
		for target in [Vector2(100,96),Vector2(160,35)]:
			var box:=PackedVector2Array([target+Vector2(-2,-1.2),target+Vector2(2,-1.2),target+Vector2(2,1.2),target+Vector2(-2,1.2)])
			if not Geometry2D.intersect_polygons(footprint,box).is_empty():failures.append("Shop blocks delivery target")
		var query:=PhysicsRayQueryParameters3D.create(site.front-site.out+Vector3.UP,site.front+site.out*2+Vector3.UP,1)
		var hit:Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider!=site.collider:failures.append("Oriented shop collider must match its visible front")
		for step in 5:
			var at:Vector3=site.anchor+site.out*lerpf(9.5,site.front_distance-.1,step/4.0)
			query.from=at+Vector3.UP*2;query.to=at-Vector3.UP
			hit=world.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or absf(hit.position.y-.16)>.025:failures.append("Continuous sidewalk-to-door surface required at "+str(at))
	for failure in failures:push_error("FRONTAGE TEST FAIL: "+failure)
	print("FRONTAGE AUDIT ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
