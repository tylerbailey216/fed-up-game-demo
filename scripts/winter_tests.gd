extends Node

func frames(n:int) -> void:
	for i in n:await get_tree().physics_frame

func run(game:Node) -> void:
	game.start_drive()
	await frames(15)
	var cargo:Node=game.cargo
	var hunt:Node=cargo.hunt
	var van:Node=game.van
	var team:Node=hunt.winter_job
	var music:AudioStreamPlayer=game.audio_manager.mount_theme
	assert(music.playing and music.stream.loop and music.stream.resource_path.ends_with("holiday_sprinkle.mp3"))
	cargo.toggle_foot()
	await frames(4)
	assert(cargo.on_foot and not music.playing)
	cargo.toggle_foot()
	await frames(4)
	assert(not cargo.on_foot and music.playing)
	assert(game.vehicle_id=="sleigh" and hunt.sites.size()==8 and game.sleigh_snow.visible)
	game.flight.toggle()
	assert(not game.flight.enabled)
	print("WINTER SITES ",hunt.sites)
	var ramp:Node3D=game.highway.ramps[0]
	# Skewed or off-edge encounters use the stunt body, not controlled flight.
	van.rotation.y=ramp.rotation.y+PI+.6
	van.speed=11;van.planar_velocity=-van.global_basis.z*11
	game.flight.take_ramp(ramp,1.3)
	assert(van.stunts.active and not game.flight.enabled)
	van.reset_vehicle()
	await frames(12)
	van.position=ramp.to_global(Vector3(0,.15,-12))
	van.rotation.y=ramp.rotation.y+PI
	van.speed=12;van.planar_velocity=ramp.global_basis.z*12
	Input.action_press("arcade_gas")
	for i in 150:
		await frames(1)
		if game.flight.enabled:break
	Input.action_release("arcade_gas")
	print("RAMP ",van.position," ",game.flight.enabled," ",van.rotation)
	assert(game.flight.enabled)
	await frames(150)
	assert(van.position.y>13 and music.playing)
	for i in 3:
		van.position=hunt.sites[i];van.position.y=16
		await frames(3)
	assert(cargo.recovered==3)
	van.position=Vector3(46,16,34)
	game.flight.toggle()
	await frames(270)
	assert(not game.flight.landing)
	var job:String=cargo.ledger.job_id
	for attempt in 2:
		cargo.damage=99
		cargo.damage_hit(1.0)
		await frames(175)
		print("TEAM ",team.loose.size()," ",cargo.on_foot," ",cargo.ledger.unsecured_count())
		print("SPILL ",attempt," bodies ",cargo.packages.size()," restored ",cargo.load_restored," safety ",cargo.safety.ready)
		assert(cargo.packages.size()==3 and not cargo.load_restored and cargo.safety.ready)
		assert(cargo.ledger.job_id==job and cargo.recovered==3 and cargo.ledger.aboard()==0)
		assert(not music.playing)
		assert(team.loose.size()==6 and cargo.on_foot and not cargo.can_repair_truck())
		for deer in team.loose.duplicate():
			cargo.actor.position=deer.position
			await frames(3)
		assert(team.loose.is_empty() and van.wrecked)
		for item in cargo.packages:
			if item.state=="loose":
				cargo.actor.position=item.body.position
				await frames(3)
		await frames(90)
		cargo.actor.position=van.position+Vector3.RIGHT*3
		await frames(3)
		assert(cargo.can_repair_truck())
		cargo.interact()
		assert(not van.wrecked and cargo.ledger.aboard()==3)
		cargo.toggle_foot()
		assert(not cargo.on_foot)
	for i in range(3,8):
		assert(is_equal_approx(hunt.sites[i].y,.78))
		van.position=hunt.sites[i]-Vector3.UP*.7
		await frames(4)
		assert(not cargo.on_foot and cargo.recovered==i+1)
	assert(cargo.ledger.ready())
	van.position=cargo.checkpoint_position+Vector3.UP*.1
	for n in 420:
		await frames(1)
		if cargo.complete:break
	assert(cargo.complete and hunt.receipt.mission=="WINTER WONDERLAND")
	await frames(80)
	assert(game.report.visible and game.report.replay.text=="FINISH WINTER JOB")
	print("WINTER PASS")
	await game.quit_demo(0)
