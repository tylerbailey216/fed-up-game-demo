extends Node
func run(game:Node) -> void:
	var ledger:=preload("res://scripts/delivery_ledger.gd").new()
	ledger.begin(12,"launch-test")
	assert(ledger.assign_destination(0,"parcel-101"))
	assert(not ledger.ready())
	assert(ledger.prepare(0) and ledger.launch(0))
	assert(not ledger.deliver(0,"wrong-address"))
	assert(ledger.miss(0) and ledger.recover(0))
	assert(ledger.prepare(0) and ledger.launch(0))
	ledger.lose_load()
	assert(ledger.manifest[0]=="in_flight")
	assert(ledger.deliver(0,"parcel-101"))
	assert(not ledger.deliver(0,"parcel-101"))
	for id in range(1,12):assert(ledger.recover(id))
	assert(not ledger.receipt(false,true).size())
	assert(ledger.receipt(true,true).size()>0)
	assert(ledger.receipt(true,true).is_empty())
	assert(game.package_launch!=null)
	game.start_drive()
	game.van.position=Vector3(2,.2,51.5);game.van.speed=0;game.van.velocity=Vector3.ZERO
	for frame in 60:await get_tree().physics_frame
	game.cargo.toggle_foot()
	assert(game.cargo.on_foot)
	var prototype:Node3D=game.package_launch
	assert(not game.cargo.delivery_ready())
	prototype.begin_aim();assert(prototype.aiming)
	prototype.cancel();assert(game.cargo.ledger.manifest[0]=="aboard")
	prototype.begin_aim();prototype.power_slider.value=.45;prototype.launch()
	for frame in 180:await get_tree().physics_frame
	assert(game.cargo.ledger.manifest[0]=="missed")
	assert(not game.cargo.ledger.receipt(true,true).size())
	# Contact fixtures exercise the world pickup collector, not ledger.recover.
	game.cargo.actor.global_position=prototype.parcel.global_position+Vector3(2,0,0)
	await get_tree().physics_frame
	game.cargo.actor.global_position=prototype.parcel.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(game.cargo.ledger.manifest[0]=="aboard")
	game.cargo.actor.global_position=game.van.global_position+Vector3(3.5,0,0)
	prototype.begin_aim();assert(prototype.aiming);prototype.launch()
	for frame in 180:await get_tree().physics_frame
	assert(game.cargo.ledger.manifest[0]=="delivered")
	assert(prototype.target.confirmed)
	assert(not game.cargo.ledger.deliver(0,"parcel-101"))
	assert(not game.cargo.complete)
	game.cargo.toggle_foot()
	assert(not game.cargo.on_foot)
	game.cargo.arcade_run.route_index=game.highway.route_points.size()
	game.van.position=game.cargo.checkpoint_position+Vector3.UP*.1;game.van.speed=0;game.van.velocity=Vector3.ZERO
	for frame in 220:await get_tree().physics_frame
	assert(game.cargo.complete and game.cargo.ledger.receipt_issued)
	assert(game.fleet.deliveries==1)
	assert(game.incident.state=="call")
	print("PACKAGE TEST PASS / destinations, miss recovery, crash coexistence, idempotent receipt")
	game.get_tree().quit()
