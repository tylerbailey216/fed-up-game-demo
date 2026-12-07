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
	if failures.is_empty():print("MARKET ROW ACCESS PASS / "+game.vehicle_id)
	for failure in failures:push_error("MARKET ROW TEST FAIL: "+failure)
	return failures
