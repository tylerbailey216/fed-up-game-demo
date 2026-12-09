extends RefCounted
## Actual fleet approach plus visual/collision separation for the review block.
func run(game:Node,drive:Node) -> Array[String]:
	var failures:Array[String]=[]
	var market:Node=game.highway.market_row
	if not market:return ["Market Row renovation must be present"]
	if market.shops.size()!=3:failures.append("Three storefront identities must exist")
	if not market.find_children("*","CollisionObject3D",true,false).is_empty():failures.append("Decorative street furniture must not add physics bodies")
	await drive.prepare(game,Vector3(142,.15,35),-PI/2)
	var energy:float=game.cargo.damage
	drive.point_stick(Vector2.RIGHT);Input.action_press("arcade_gas")
	for frame in 180:
		await game.get_tree().physics_frame
		if game.van.position.x>=148:break
	if game.van.position.x<148 or absf(game.van.position.z-35)>1:failures.append("Fleet vehicle must physically reach the 202 Market Row launch approach")
	if game.cargo.damage>energy+.1:failures.append("Scenery must not damage vehicles in the delivery approach")
	Input.action_release("arcade_gas");drive.release();Input.action_press("arcade_brake")
	for frame in 60:await game.get_tree().physics_frame
	Input.action_release("arcade_brake")
	var query:=PhysicsRayQueryParameters3D.create(Vector3(153,1,27),Vector3(153,1,18),1)
	var root:Node3D=market.shops[0];root.hide()
	var hit:Dictionary=game.highway.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider.get_meta("camera_cover",null)!=root:failures.append("A cut-away storefront must retain its solid footprint")
	root.show()
	query.from=Vector3(156,2,47);query.to=Vector3(156,-1,47)
	hit=game.highway.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not is_equal_approx(hit.position.y,.16):failures.append("Terrace must use the shared curb height and actual ground collision")
	query.from=Vector3(181,2,55);query.to=Vector3(181,-1,55)
	hit=game.highway.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or absf(hit.position.y-.012)>.002 or hit.collider.get_meta("terrain_kind","")!="sidewalk":failures.append("Urban apron must be flush and classified as pavement")
	var extension:Node=game.highway.parcel_avenue
	if not extension or extension.shops.size()!=7:failures.append("Parcel Avenue needs four dressed buildings, two low opposite shops and a corner newsstand")
	else:
		if not extension.find_children("*","CollisionObject3D",true,false).is_empty():failures.append("Parcel Avenue decorations must not add physics bodies")
		if int(extension.render_stats().meshes)!=8:failures.append("Parcel Avenue must stay within eight batched visual meshes")
		for site in extension.sites:
			if site.front_distance>13:failures.append("Ordinary shops must retain a compact street setback")
			for x in [-1,0,1]:
				for z in [-1,0,1]:
					var point:Vector3=site.root.position+site.basis*Vector3(x*site.dimensions.x*.5,0,z*site.dimensions.z*.5)
					if game.highway.streets.on_road(point,"",2.8):failures.append("Shop footprint must clear road and sidewalk")
			var shop:Node3D=site.root;shop.hide()
			query.from=site.front-site.out+Vector3.UP;query.to=site.front+site.out*2+Vector3.UP
			hit=game.highway.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or hit.collider!=site.collider:failures.append("Hidden angled storefront must retain its actual footprint")
			shop.show()
			for sample in 5:
				var at:Vector3=site.anchor+site.out*lerpf(9.5,site.front_distance-.1,sample/4.0)
				query.from=at+Vector3.UP*2;query.to=at-Vector3.UP
				hit=game.highway.get_world_3d().direct_space_state.intersect_ray(query)
				if hit.is_empty() or absf(hit.position.y-.16)>.025 or hit.collider.get_meta("surface_kind","")!="sidewalk":failures.append("Paved frontage must continuously connect sidewalk and door")
	if failures.is_empty():print("MARKET ROW ACCESS PASS / "+game.vehicle_id)
	for failure in failures:push_error("MARKET ROW TEST FAIL: "+failure)
	return failures
