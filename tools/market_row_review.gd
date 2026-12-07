extends SceneTree
## Fixed production cameras and frozen simulation isolate the scenery cost.
func _initialize() -> void:call_deferred("run")
func frames(count:int) -> void:
	for i in count:await process_frame
func run() -> void:
	var phase:="before" if "--before" in OS.get_cmdline_user_args() else "after"
	set_meta("market_baseline",phase=="before")
	set_meta("location","arcade");set_meta("fleet_fixture",{"deliveries":0,"selected":"truck"})
	var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	await frames(12);game.start_drive();await frames(8)
	game.van.set_physics_process(false);game.cargo.set_physics_process(false);game.traffic.set_physics_process(false);game.city_life.set_physics_process(false)
	for car in game.traffic.cars:car.freeze=true;car.set_physics_process(false)
	for citizen in game.city_life.citizens:citizen.set_physics_process(false);citizen.set_process(false)
	game.cargo.arcade_run.route_index=2
	game.package_launch.targets[0].confirmed=true;game.cargo.ledger.manifest[0]="delivered"
	game.package_launch.package_id=1;game.package_launch.target=game.package_launch.targets[1]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var reports:Array=[]
	for dimensions in [Vector2i(1280,720),Vector2i(390,680),Vector2i(844,390),Vector2i(768,1024)]:
		root.size=dimensions;game.dashboard.touch_preview=dimensions.x!=1280;game.responsive_layout()
		game.van.position=Vector3(158,.2,35);game.van.rotation.y=-PI/2;game.fixed_camera.initialized=false
		game.fixed_camera.preset=0;game.fixed_camera.update_camera(0);game.update_hud(0,"N",0)
		await frames(35)
		var samples:Array[float]=[];var previous:=Time.get_ticks_usec()
		for frame in 120:
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec();samples.append((now-previous)/1000.0);previous=now
		var total:=0.0
		for value in samples:total+=value
		samples.sort()
		var camera:Camera3D=game.van.camera
		var report:Dictionary={"width":dimensions.x,"height":dimensions.y,"frames":120,"average_ms":total/120,"p95_ms":samples[113],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"static_memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"camera_position":camera.global_position,"camera_rotation":camera.global_rotation,"fov":camera.fov,"vehicle":game.van.position,"bearing":game.fixed_camera.BEARING,"frozen_simulation":true}
		reports.append(report)
		root.get_texture().get_image().save_png("res://docs/market-row-%s-%dx%d.png" % [phase,dimensions.x,dimensions.y])
		print("MARKET REVIEW ",phase," ",dimensions," ",JSON.stringify(report))
	var output:=FileAccess.open("res://docs/market-row-"+phase+".json",FileAccess.WRITE)
	output.store_string(JSON.stringify(reports,"  "));output.close()
	print("MARKET REVIEW COMPLETE ",phase);quit()
