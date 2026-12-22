extends Node3D

const Highway = preload("res://scripts/highway.gd")
const Van = preload("res://scripts/van.gd")
const Cockpit = preload("res://scripts/cockpit.gd")
const DrivingTests = preload("res://scripts/driving_tests.gd")
var highway: Node3D
var van: CharacterBody3D
var menu: PanelContainer
var hud: Control
var report:Control
var menu_title: Label
var start_button: Button
var new_game_button:Button
var menu_choices:VBoxContainer
var restart_choices:VBoxContainer
var restart_message:Label
var keep_story:Button
var replace_story:Button
var garage_button:Button
var driving := false
var paused := false
var dashboard: Control
var menu_art: Control
var navigation: Node
var audio_manager: Node
var options: PanelContainer
var options_was_paused := false
var master_volume := 0.7
var nature_volume := 0.5
var vehicle_visuals: Node
var local_options := ConfigFile.new()
var shutting_down := false
var hud_shortcuts: HBoxContainer
var camera_shortcut: Button
var recovery_panel: Control
var recovery_back:Panel
var recovery_status: Label
var upright_button: Button
var new_truck_button: Button
var traffic: Node3D
var tire_marks: Node3D
var terrain_particles:Node3D
var gameplay_feedback:Node3D
var outerbelt := false
var arcade:=false
var zen:=false
var zen_connections:Node3D
var fixed_camera:Node3D
var map_button: Button
var arcade_button:Button
var switching_location := false
var cargo: Node3D
var touch_controls: Node
var legacy_test := false
var city_life:Node3D
var archive:Node
var practice:Dictionary={}
var winter:=false
var town_clock:Node
var zen_clock:Node
var caught:=false
var camera_drag_button:=0
var fleet:=preload("res://scripts/fleet_progress.gd").new()
var vehicle_id:="truck"
var garage:Control
var flight:=preload("res://scripts/sleigh_flight.gd").new()
var flight_button:Button
var sleigh_snow:MultiMeshInstance3D
var automated_run:=false
var recovery_mode:=false
var assignment_active:=false
var case_progress:=0
var case_briefing:Label
var has_started:=false
var incident:Node3D
var package_launch:Node3D
var package_prototype:=false
var progression_prototype:=false
var dispatch_prototype:=false
var dispatch_review:=false
var career_prototype:=false
var seasonal:Node3D
var seasonal_enabled:=false
var farm_return_button:Button
var action_prompt:Control
var career:Node3D
var alien_encounter:Node3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_demo)
	get_window().size_changed.connect(responsive_layout)
	responsive_layout()
	configure_input()
	var gamepad:=preload("res://scripts/gamepad_input.gd").new()
	gamepad.game=self
	add_child(gamepad)
	var args := OS.get_cmdline_user_args()
	package_prototype="--package-prototype" in args or "--package-test" in args
	progression_prototype="--progression-prototype" in args or "--progression-test" in args
	dispatch_prototype="--dispatch-prototype" in args or "--dispatch-test" in args
	dispatch_review=dispatch_prototype
	career_prototype="--career-prototype" in args or "--career-test" in args
	if "--seasonal-test" in args or "--seasonal-qa" in args:career_prototype=true
	if career_prototype:dispatch_prototype=true;dispatch_review=true
	for flag in ["--driving-test","--crash-test","--traffic-test","--traffic-capture","--offroad-test","--offroad-capture","--handling-test","--handling-capture","--smoke-test"]:
		if flag in args: legacy_test = true
	outerbelt = bool(get_tree().get_meta("outerbelt")) if get_tree().has_meta("outerbelt") else ("--outerbelt" in args or "--outerbelt-test" in args or "--outerbelt-capture" in args)
	var validation_run:=false
	for flag in args:
		if flag.ends_with("-test") or flag.ends_with("-capture") or flag in ["--capture","--presentation-check","--startup-check","--browser-controls-qa"]:validation_run=true
	automated_run=validation_run or "--art-review" in args
	var qa_run:=false
	for flag in args:
		if flag.ends_with("-qa"):qa_run=true
	# Approved dispatch flow is ordinary Mayhem; historical QA fixtures retain
	# their original story expectations unless explicitly testing dispatch.
	if not automated_run and not qa_run and not progression_prototype and not package_prototype:dispatch_prototype=true;career_prototype=true
	practice=get_tree().get_meta("practice",{})
	if "--winter-test" in args:practice={"id":"winter"}
	winter=practice.get("id")=="winter"
	fleet.persistent=not automated_run and not "--fleet-qa" in args and not package_prototype
	if dispatch_review:fleet.path="user://fedup_dispatch_fleet_preview.cfg";fleet.legacy_import_path="user://fedup_fleet.cfg"
	if career_prototype and dispatch_review:fleet.path="user://fedup_career_fleet_preview.cfg"
	if progression_prototype:
		fleet.opportunities_enabled=true;fleet.path="user://fedup_progression_preview.cfg";fleet.legacy_import_path="user://fedup_fleet.cfg"
		if "--progression-qa" in args:fleet.persistent=false
	if get_tree().has_meta("fleet_fixture"):
		var fixture:Dictionary=get_tree().get_meta("fleet_fixture")
		fleet.deliveries=fixture.deliveries;fleet.selected=fixture.selected
	else:fleet.load_progress()
	if progression_prototype and get_tree().has_meta("progression_snapshot"):fleet.restore_snapshot(get_tree().get_meta("progression_snapshot"));get_tree().remove_meta("progression_snapshot")
	if not practice.is_empty():fleet.persistent=false
	if package_prototype:fleet.selected="truck"
	vehicle_id=fleet.selected;flight.game=self
	if progression_prototype and get_tree().get_meta("freight_trial",false) and fleet.start_trial("semi","freight_orientation"):vehicle_id="semi"
	var location:String=str(get_tree().get_meta("location","motorway" if outerbelt else ("city" if validation_run or legacy_test or "--city" in args or "--zen" in args else "arcade")))
	if not get_tree().has_meta("location") and ("--arcade-test" in args or "--arcade-capture" in args or "--arcade-qa" in args or "--arcade-switch-test" in args or "--curb-return-test" in args or "--curb-return-capture" in args or "--feedback-test" in args or "--feedback-capture" in args):location="arcade"
	if "--city-curb-return-test" in args or "--city-curb-return-capture" in args:location="city"
	if "--scenery-test" in args:location="motorway"
	if "--fleet-test" in args:location="arcade"
	if "--incident-test" in args:location="arcade"
	if "--boss-test" in args:location="arcade"
	if "--recovery-test" in args:location="arcade"
	if "--winding-test" in args:location="arcade"
	if "--winding" in args:location="arcade"
	if "--package-test" in args:location="arcade"
	if "--progression-test" in args:location="arcade"
	if winter or "--manifest-career-test" in args:dispatch_prototype=true;career_prototype=true
	if dispatch_prototype and validation_run:location="arcade"
	outerbelt=location=="motorway";arcade=location=="arcade" and not legacy_test
	var regular:bool=not automated_run and not qa_run and not package_prototype and not progression_prototype and not dispatch_review and not "--incident" in args
	recovery_mode=arcade and (winter or "--recovery-test" in args or "--manifest-career-test" in args or regular)
	if recovery_mode:
		vehicle_id="truck"
		# Do not grant saved deliveries from the local screenshot fixture.
		if OS.has_feature("web") and bool(JavaScriptBridge.eval("location.hostname==='127.0.0.1' && new URLSearchParams(location.search).has('capture')")):
			fleet.persistent=false
			automated_run=true
	seasonal_enabled=arcade and career_prototype and (recovery_mode or (not automated_run and not qa_run) or "--seasonal-test" in args or "--seasonal-qa" in args)
	if seasonal_enabled:
		var assignment:=preload("res://scripts/career_state.gd").new();assignment.path="user://fedup_career.cfg" if not dispatch_review else "user://fedup_career_preview.cfg"
		assignment.persistent=not automated_run and not qa_run
		if get_tree().has_meta("seasonal_snapshot"):assignment.restore(get_tree().get_meta("seasonal_snapshot"))
		else:assignment.load_progress()
		assignment_active=assignment.employment=="terminated"
		if not assignment_active:case_progress=assignment.h17_logs
		vehicle_id="turkey" if assignment.vehicle_loans.has("turkey") or practice.get("id")=="free_turkey" else "truck"
	if winter:vehicle_id="sleigh"
	if progression_prototype and arcade and not fleet.active_contract.is_empty():package_prototype=true;fleet.selected="truck";vehicle_id="truck"
	zen=not arcade and not legacy_test and (str(get_tree().get_meta("game_mode",""))=="zen" or not validation_run or "--zen" in args or "--zen-test" in args or "--zen-switch-test" in args or "--location-switch-test" in args)
	if "--city-curb-return-test" in args or "--city-curb-return-capture" in args:zen=true
	if "--scenery-test" in args:zen=true
	highway = preload("res://scripts/arcade_world.gd").new() if arcade else (preload("res://scripts/independence.gd").new() if outerbelt else (Highway.new() if legacy_test else preload("res://scripts/downtown.gd").new()))
	if arcade and (recovery_mode or (not automated_run and not qa_run and not package_prototype and not progression_prototype) or "--winding-test" in args or "--winding" in args):
		highway.free()
		highway=preload("res://scripts/winding_world.gd").new();highway.game=self
		highway.recovery_fade=recovery_mode
	if outerbelt:highway.zen_expanded=zen
	add_child(highway)
	if outerbelt:preload("res://scripts/terrain_surface.gd").motorway_index(highway)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://assets/shaders/sky.gdshader")
	sky.sky_material = sky_material
	settings.sky = sky
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("dce8f3")
	settings.ambient_light_energy = 0.3
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-35,0)
	sun.light_energy = 0.8
	add_child(sun)
	van = Van.new()
	van.fleet_flight=flight
	van.allow_cockpit=vehicle_id in ["truck","semi"]
	van.location_world = null if legacy_test else highway
	van.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(van)
	build_van()
	vehicle_visuals = preload("res://scripts/vehicle_visuals.gd").new()
	vehicle_visuals.van = van
	vehicle_visuals.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vehicle_visuals)
	if vehicle_id=="sleigh":
		sleigh_snow=preload("res://scripts/sleigh_snow.gd").new();sleigh_snow.game=self;add_child(sleigh_snow)
	tire_marks = preload("res://scripts/tire_marks.gd").new()
	tire_marks.van = van
	add_child(tire_marks)
	terrain_particles=preload("res://scripts/terrain_particles.gd").new()
	terrain_particles.van=van;add_child(terrain_particles)
	var shadow := MeshInstance3D.new()
	var shadow_mesh := PlaneMesh.new()
	shadow_mesh.size = Vector2(4.7,7.6) if vehicle_id=="tank" else (Vector2(4.6,6.5) if vehicle_id=="turkey" else Vector2(3.1,6.0))
	shadow.mesh = shadow_mesh
	shadow.position.y = 0.025
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = preload("res://assets/shaders/contact_shadow.gdshader")
	shadow.material_override = shadow_material
	van.add_child(shadow)
	van.contact_shadow=shadow
	van.reset_vehicle()
	traffic = preload("res://scripts/arcade_traffic.gd").new() if arcade else (preload("res://scripts/downtown_traffic.gd").new() if not outerbelt and not legacy_test else (preload("res://scripts/zen_motorway_traffic.gd").new() if zen else preload("res://scripts/traffic_district.gd").new()))
	traffic.game = self
	traffic.highway = highway
	traffic.disabled_world = outerbelt and not zen
	add_child(traffic)
	if not outerbelt and not legacy_test:
		city_life=preload("res://scripts/arcade_life.gd").new() if arcade else preload("res://scripts/city_life.gd").new();city_life.game=self;add_child(city_life)
	van.telemetry.connect(update_hud)
	navigation = preload("res://scripts/navigation.gd").new()
	navigation.location_world = null if legacy_test else highway
	add_child(navigation)
	local_options.load("user://driver_options.cfg")
	master_volume = clampf(float(local_options.get_value("audio","master",0.7)),0,1)
	nature_volume = clampf(float(local_options.get_value("audio","nature",0.5)),0,1)
	if not legacy_test and not "--outerbelt-test" in args:
		cargo = preload("res://scripts/cargo_gameplay.gd").new()
		cargo.game = self
		add_child(cargo)
	if zen:
		zen_connections=preload("res://scripts/zen_connections.gd").new();zen_connections.game=self;add_child(zen_connections)
	build_ui()
	garage=preload("res://scripts/fleet_garage.gd").new();garage.game=self;garage.theme=menu.theme
	menu.get_parent().add_child(garage);garage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	garage.visible=qa_run and not automated_run and not seasonal_enabled and not bool(get_tree().get_meta("start_selected_location",false))
	# The garage's ready handler takes focus while its controls are built.
	if not garage.visible:start_button.grab_focus()
	if "--fleet-qa" in args and OS.has_feature("web"):
		var fixture:=preload("res://scripts/fleet_browser_qa.gd").new();fixture.game=self;add_child(fixture)
	responsive_layout()
	if arcade:
		fixed_camera=preload("res://scripts/fixed_arcade_camera.gd").new();fixed_camera.game=self;add_child(fixed_camera)
	audio_manager = preload("res://scripts/game_audio.gd").new()
	audio_manager.van = van
	audio_manager.master_volume = master_volume
	audio_manager.nature_volume = nature_volume
	audio_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(audio_manager)
	if arcade:
		gameplay_feedback=preload("res://scripts/gameplay_feedback.gd").new();gameplay_feedback.game=self;add_child(gameplay_feedback)
	# The incident continues ordinary Mayhem. Legacy regression fixtures remain
	# isolated; the incident QA fixture exercises the default player path.
	var incident_enabled:bool=dispatch_prototype or (not automated_run and (not "--fleet-qa" in args or "--incident-qa" in args)) or "--incident" in args or "--incident-test" in args or "--package-test" in args or "--boss-test" in args
	if progression_prototype and fleet.current_mission=="freight_orientation":incident_enabled=false
	if arcade and incident_enabled:
		incident=preload("res://scripts/alien_incident.gd").new();incident.game=self;add_child(incident)
	if arcade and not recovery_mode and (package_prototype or highway.get("manual_arcade")==true):
		package_launch=preload("res://scripts/package_launch_prototype.gd").new();package_launch.game=self;add_child(package_launch)
	if arcade and career_prototype:
		career=preload("res://scripts/career_story.gd").new();career.game=self;add_child(career)
	if seasonal_enabled:
		seasonal=preload("res://scripts/turkey_trail.gd").new();seasonal.game=self;add_child(seasonal)
	if zen:
		zen_clock=preload("res://scripts/town_clock.gd").new()
		zen_clock.game=self;zen_clock.sun=sun;zen_clock.sky=sky_material
		add_child(zen_clock)
	elif recovery_mode and city_life and career and seasonal and incident:
		town_clock=preload("res://scripts/town_clock.gd").new()
		town_clock.game=self;town_clock.sun=sun;town_clock.sky=sky_material
		add_child(town_clock)
		update_case_briefing()
	if arcade and incident and ((not automated_run and not qa_run) or "--boss-test" in args or "--boss-qa" in args):
		alien_encounter=preload("res://scripts/alien_encounter.gd").new();alien_encounter.game=self;add_child(alien_encounter)
	action_prompt=preload("res://scripts/action_prompt.gd").new();action_prompt.game=self;hud.add_child(action_prompt)
	if "--winter-test" in args:
		var winter_test:=preload("res://scripts/winter_tests.gd").new()
		add_child(winter_test);await winter_test.run(self);return
	if "--seasonal-test" in args:
		var tests:=preload("res://scripts/seasonal_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--boss-test" in args:
		var tests:=preload("res://scripts/alien_encounter_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--manifest-career-test" in args and not get_tree().has_meta("manifest_testing"):
		get_tree().set_meta("manifest_testing",true)
		var integration:=preload("res://scripts/manifest_career_tests.gd").new()
		get_tree().root.add_child.call_deferred(integration)
		integration.run.call_deferred(self)
		return
	if "--recovery-test" in args:
		var test:=preload("res://scripts/recovery_tests.gd").new()
		add_child(test);await test.run(self);return
	if "--winding-test" in args:
		var tests:=preload("res://scripts/winding_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--winding-qa" in args:
		var qa:=preload("res://scripts/winding_qa.gd").new();qa.game=self;add_child(qa)
	if "--career-test" in args:
		var tests:=preload("res://scripts/career_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--package-test" in args:
		var tests:=preload("res://scripts/package_launch_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--progression-test" in args:
		var tests:=preload("res://scripts/progression_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--dispatch-test" in args:
		var tests:=preload("res://scripts/dispatch_tests.gd").new();add_child(tests);await tests.run(self);return
	if "--incident-test" in args:
		var tests:=preload("res://scripts/incident_tests.gd").new();add_child(tests)
		await tests.run(self);return
	if "--browser-controls-qa" in args and OS.has_feature("web"):
		var fixture:Node=preload("res://scripts/arcade_browser_qa.gd").new() if arcade else (preload("res://scripts/zen_browser_qa.gd").new() if zen else preload("res://scripts/browser_controls_qa.gd").new());fixture.game=self;add_child(fixture)
	if "--feedback-test" in args or "--feedback-capture" in args:
		var tests:=preload("res://scripts/feedback_tests.gd").new();add_child(tests)
		var failed:Array[String]=await tests.run(self,"--feedback-capture" in args)
		print("FEEDBACK TEST PASS" if failed.is_empty() else "FEEDBACK TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--curb-return-test" in args or "--curb-return-capture" in args:
		var tests:=preload("res://scripts/curb_return_tests.gd").new();add_child(tests)
		var failed:Array[String]=await tests.run(self,"--curb-return-capture" in args)
		print("CURB RETURN TEST PASS" if failed.is_empty() else "CURB RETURN TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--city-curb-return-test" in args or "--city-curb-return-capture" in args:
		var tests:=preload("res://scripts/curb_return_tests.gd").new();add_child(tests)
		var failed:Array[String]=await tests.run_city(self,"--city-curb-return-capture" in args)
		print("CITY CURB RETURN TEST PASS" if failed.is_empty() else "CITY CURB RETURN TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--zen-roads-test" in args:
		var tests:=preload("res://scripts/zen_road_tests.gd").new();add_child(tests)
		var failed:Array[String]=await tests.run(self)
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--zen-test" in args:
		var tests:=preload("res://scripts/zen_tests.gd").new();add_child(tests)
		var failed:Array[String]=await tests.run(self,"--zen-capture" in args)
		print("ZEN TEST PASS" if failed.is_empty() else "ZEN TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--scenery-test" in args:
		var checks:=preload("res://scripts/scenery_checks.gd").new();add_child(checks)
		var failed:Array[String]=checks.run(self)
		print("SCENERY TEST PASS" if failed.is_empty() else "SCENERY TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--presentation-check" in args:
		var review:=preload("res://scripts/presentation_checks.gd").new()
		add_child(review)
		await review.run(self)
		return
	if "--art-review" in args:
		var review:=preload("res://scripts/art_review.gd").new();add_child(review)
		await review.run(self);return
	if "--stunt-test" in args:
		var jump_tests:=preload("res://scripts/stunt_tests.gd").new();add_child(jump_tests)
		var failed:Array[String]=await jump_tests.run(self,"--stunt-capture" in args)
		print("STUNT TEST PASS" if failed.is_empty() else "STUNT TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--arcade-test" in args or "--arcade-capture" in args:
		var tests:=preload("res://scripts/arcade_tests.gd").new();add_child(tests)
		await tests.run(self,"--arcade-capture" in args);return
	if "--terrain-test" in args:
		var terrain_tests:=preload("res://scripts/terrain_tests.gd").new();add_child(terrain_tests)
		var failed:Array[String]=await terrain_tests.run(self,"--terrain-capture" in args)
		print("TERRAIN TEST PASS" if failed.is_empty() else "TERRAIN TEST FAIL: "+str(failed))
		await quit_demo(0 if failed.is_empty() else 1);return
	if "--delivery-test" in args or "--delivery-capture" in args:
		var tests:=preload("res://scripts/delivery_tests.gd").new()
		add_child(tests)
		if outerbelt:await tests.run_motorway(self)
		else:await tests.run(self,"--delivery-capture" in args)
		return
	if bool(get_tree().get_meta("start_selected_location",false)):
		get_tree().remove_meta("start_selected_location")
		start_drive()
		if zen:restore_zen_transfer()
		if str(practice.get("id","")).begins_with("free_"):
			cargo.hunt.suspend()
			cargo.checkpoint.hide()
			cargo.arcade_run.marker.hide()
			incident.state="free_play"
			cargo.complete=false
	if "--fleet-test" in args:
		var tests:=preload("res://scripts/fleet_tests.gd").new();add_child(tests)
		await tests.run(self);return
	if "--arcade-switch-test" in args:
		var step:=int(get_tree().get_meta("arcade_switch_step",0))
		if arcade!=(step!=1) or (step==1 and not zen) or (step>0 and (not driving or menu.visible)):
			push_error("ARCADE SWITCH TEST FAIL: mode or auto-start");await quit_demo(1);return
		if step<2:
			get_tree().set_meta("arcade_switch_step",step+1);map_button.pressed.emit();return
		print("ARCADE SWITCH TEST PASS: Delivery Mayhem -> Zen Drive -> Delivery Mayhem through menu buttons")
		await quit_demo();return
	if "--location-switch-test" in args or "--zen-switch-test" in args:
		var tests:=preload("res://scripts/zen_connection_tests.gd").new();add_child(tests)
		tests.call_deferred("run",self);return
	if "--outerbelt-test" in OS.get_cmdline_user_args() or "--outerbelt-capture" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/independence_tests.gd").new()
		add_child(tests)
		await tests.run(self,"--outerbelt-capture" in OS.get_cmdline_user_args())
	if "--smoke-test" in OS.get_cmdline_user_args():
		await smoke_test()
	if "--driving-test" in OS.get_cmdline_user_args():
		var tests := DrivingTests.new()
		add_child(tests)
		await tests.run(self)
	if "--crash-test" in OS.get_cmdline_user_args():
		var tests := DrivingTests.new()
		add_child(tests)
		await tests.run_crash(self)
		await quit_demo(1 if tests.failed else 0)
	if "--traffic-test" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/traffic_tests.gd").new()
		add_child(tests)
		await tests.run(self)
	if "--offroad-test" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/offroad_tests.gd").new()
		add_child(tests)
		await tests.run(self)
	if "--handling-test" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/handling_tests.gd").new()
		add_child(tests)
		await tests.run(self)
	if "--handling-capture" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/handling_tests.gd").new()
		add_child(tests)
		await tests.capture(self)
	if "--offroad-capture" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/offroad_tests.gd").new()
		add_child(tests)
		await tests.capture(self)
	if "--traffic-capture" in OS.get_cmdline_user_args():
		var tests := preload("res://scripts/traffic_tests.gd").new()
		add_child(tests)
		await tests.capture(self)
	if "--capture" in OS.get_cmdline_user_args():
		start_drive()
		van.camera_manual = true
		van.set_view("--cockpit" in OS.get_cmdline_user_args())
		if "--cockpit" in OS.get_cmdline_user_args():
			van.set_view(true)
		await get_tree().create_timer(2.0).timeout
		var filename := "cockpit.png" if van.cockpit else "first-playable.png"
		get_viewport().get_texture().get_image().save_png("res://docs/"+filename)
		if "--visual-pass" in OS.get_cmdline_user_args():
			van.set_view(true)
			await get_tree().create_timer(0.4).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/cockpit.png")
			van.hazards = true
			van.headlights = true
			van.blink_time = 0.05
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/dashboard-functions.png")
			van.hazards = false
			van.headlights = false
			dashboard.expanded_map = true
			await get_tree().create_timer(0.2).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/gps-map.png")
			dashboard.expanded_map = false
			toggle_options()
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/dashboard-options.png")
			options.tabs.current_tab = 2
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/audio-options.png")
			options.tabs.current_tab = 1
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/vehicle-options.png")
			options.tabs.current_tab = 0
			toggle_options()
			van.set_view(false)
			van.camera.position = Vector3(6,3.7,7)
			van.camera.look_at(van.position+Vector3(0,1.6,0))
			await get_tree().create_timer(0.3).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/van-detail.png")
			van.camera.position = Vector3(6,3.4,-7)
			van.camera.look_at(van.position+Vector3(0,1.6,0))
			await get_tree().create_timer(0.3).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/van-front.png")
			van.set_view(true)
			var angle := TAU*196.0/240.0+0.09
			van.position = Vector3(cos(angle)*260,0.02,sin(angle)*260)
			van.rotation.y = -angle
			await get_tree().create_timer(0.3).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/overpass-cockpit.png")
			await record_render_sample()
			DisplayServer.window_set_size(Vector2i(1920,1080))
			await get_tree().create_timer(0.7).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/polished-1080.png")
			DisplayServer.window_set_size(Vector2i(1280,720))
			van.reset_vehicle()
			van.camera_manual = false
			van.set_view(false)
			van.speed = 20.0
			Input.action_press("accelerate")
			Input.action_press("steer_left",0.9)
			for frame in 45:
				await get_tree().physics_frame
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/drift-turn.png")
			Input.action_release("accelerate")
			Input.action_release("steer_left")
			for crash in 3:
				van.reset_vehicle()
				await get_tree().create_timer(0.1).timeout
				van.rotation.y = -PI/4
				van.speed = 34.0
				await get_tree().create_timer(6.0).timeout
				if crash<2:
					van.recover_upright()
			get_viewport().get_texture().get_image().save_png("res://docs/rollover-totalled.png")
			van.recover_upright()
			await get_tree().create_timer(2.5).timeout
			get_viewport().get_texture().get_image().save_png("res://docs/hood-smoke.png")
			van.new_truck()
			van.set_view(false)
			van.camera_manual = true
			van.camera.position = Vector3(-5,2.2,5)
			van.camera.look_at(van.position+Vector3(0,1.5,0))
			van.speed = 4.0
			Input.action_press("accelerate")
			for frame in 12:
				await get_tree().physics_frame
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/acceleration-exhaust.png")
			Input.action_release("accelerate")
			van.reset_vehicle()
			van.camera_manual = false
			van.set_view(false)
			van.position.x = 264.0
			van.rotation.y = -0.32
			van.speed = 30.0
			for frame in 32:
				await get_tree().physics_frame
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("res://docs/barrier-climb.png")
			van.new_truck()
		return_to_menu()
		await get_tree().create_timer(0.2).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/menu.png")
		await quit_demo()

func record_render_sample() -> void:
	var timings: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		timings.append((now-previous)/1000.0)
		previous = now
	var total := 0.0
	for timing in timings:
		total += timing
	timings.sort()
	var report := "Static cockpit render sample, 1280x720, Intel UHD 620, Compatibility, 2x MSAA, mirror updates every 4 frames.\n120 frame sample, average FPS %.1f, p95 frame time %.2f ms.\nDraw calls in final sampled frame: %d\nThis is a short stationary sample, not a driving or low-end hardware benchmark.\n" % [120000.0/total,timings[113],int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	var file := FileAccess.open("res://docs/RENDER_SAMPLE.txt",FileAccess.WRITE)
	file.store_string(report)
	print(report)

func configure_input() -> void:
	var bindings := {
		"accelerate": [KEY_W,KEY_UP], "brake_reverse": [KEY_S,KEY_DOWN],
		"steer_left": [KEY_A,KEY_LEFT], "steer_right": [KEY_D,KEY_RIGHT],
		"handbrake": [KEY_SPACE], "sprint": [KEY_SHIFT]
		,"arcade_gas":[KEY_SPACE],"arcade_brake":[KEY_SHIFT]
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func build_van() -> void:
	var fleet_style:=preload("res://scripts/fleet_art_style.gd").new()
	var body := Node3D.new()
	van.add_child(body)
	van.body = body
	# The road hull has rounded corners for handling. Pedestrians meet the full
	# illustrated box body, including its rear corners, also when rolled over.
	var pedestrian_hull:=StaticBody3D.new();pedestrian_hull.collision_layer=8;pedestrian_hull.collision_mask=0
	var pedestrian_shape:=CollisionShape3D.new();var pedestrian_box:=BoxShape3D.new()
	pedestrian_box.size=Vector3(2.5,3.15,5.5);pedestrian_shape.shape=pedestrian_box;pedestrian_shape.position.y=1.575
	pedestrian_hull.add_child(pedestrian_shape);body.add_child(pedestrian_hull)
	van.pedestrian_hull=pedestrian_hull
	if vehicle_id!="truck":
		if vehicle_id=="semi":
			pedestrian_box.size.z=6.4;pedestrian_shape.position.z=.2
			for hull in van.get_children():
				if hull is CollisionShape3D:
					if hull.shape is BoxShape3D:hull.shape.size.z=3.8;hull.position.z=.2
					elif hull.shape is CylinderShape3D:hull.position.z=-1.7 if hull.position.z<0 else 2.1
		elif vehicle_id in ["tank","turkey","sleigh"]:
			van.vehicle_bounds=Vector3(2.5,3.5,8.5) if vehicle_id=="sleigh" else (Vector3(4.5,4.2,7.0) if vehicle_id=="tank" else Vector3(4.0,4.65,6.0))
			if vehicle_id=="sleigh":van.vehicle_center.z=-1.25
			pedestrian_box.size=van.vehicle_bounds;pedestrian_shape.position=van.vehicle_center+Vector3.UP*van.vehicle_bounds.y*.5
			for hull in van.get_children():
				if hull is CollisionShape3D:
					hull.position.y=van.vehicle_bounds.y*.5
					if hull.shape is BoxShape3D:hull.shape.size=Vector3(van.vehicle_bounds.x,van.vehicle_bounds.y,van.vehicle_bounds.z-van.vehicle_bounds.x)
					elif hull.shape is CylinderShape3D:
						hull.shape.radius=van.vehicle_bounds.x*.5;hull.shape.height=van.vehicle_bounds.y
						hull.position.z=signf(hull.position.z)*(van.vehicle_bounds.z-van.vehicle_bounds.x)*.5
					hull.position.z+=van.vehicle_center.z
		preload("res://scripts/fleet_models.gd").new().build(body,vehicle_id,fleet_style)
		return
	if ResourceLoader.exists("res://assets/models/fedup_van.glb"):
		var model: PackedScene = load("res://assets/models/fedup_van.glb")
		var visual := model.instantiate()
		body.add_child(visual)
		fleet_style.apply_to_model(visual)
		preload("res://scripts/fleet_models.gd").new().build(body,"truck",fleet_style)
		for side in [-1,1]:
			add_brand(body,Vector3(side*1.18,2.12,0.63),side*PI/2,100,0.009)
		for pivot in visual.find_children("RearDoorPivot_*","Node3D",true,false):
			var rear:=Label3D.new();rear.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf");rear.font_size=84;rear.pixel_size=.009
			rear.text="Fed" if str(pivot.name).ends_with("L") else "Up"
			rear.modulate=Color("60318a") if rear.text=="Fed" else Color("f28c26")
			rear.position=Vector3(.55 if rear.text=="Fed" else -.55,2.27,.08)
			rear.outline_size=1;pivot.add_child(rear)
		return
	highway.block(body,Vector3(0,1.75,0.6),Vector3(2.3,2.7,3.4),Color("f2eee3"))
	highway.block(body,Vector3(0,1.45,-1.65),Vector3(2.3,2.1,1.7),Color("f2eee3"))
	highway.block(body,Vector3(0,2.15,-2.515),Vector3(1.95,0.9,0.03),Color("234c63"))
	highway.block(body,Vector3(0,0.65,-2.6),Vector3(2.45,0.22,0.22),Color("263342"))
	for x in [-0.85,0.85]:
		highway.block(body,Vector3(x,1,-2.53),Vector3(0.38,0.28,0.04),Color("ffdfa0"))
	for x in [-1.17,1.17]:
		for z in [-1.5,1.6]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.48
			cylinder.bottom_radius = 0.48
			cylinder.height = 0.25
			wheel.mesh = cylinder
			wheel.material_override = highway.material(Color("202631"))
			wheel.rotation.z = PI/2
			wheel.position = Vector3(x,0.5,z)
			body.add_child(wheel)
	for side in [-1,1]:
		var brand := Label3D.new()
		brand.text = "FedUp"
		brand.font_size = 100
		brand.modulate = Color("60318a")
		brand.pixel_size = 0.012
		brand.position = Vector3(side*1.16,2,0.5)
		brand.rotation.y = side * PI/2
		body.add_child(brand)
	highway.block(body,Vector3(0,0.5,2.34),Vector3(2.2,0.2,0.05),Color("ec8334"))
	var rear_brand := Label3D.new()
	rear_brand.text = "FedUp"
	rear_brand.font_size = 50
	rear_brand.pixel_size = 0.009
	rear_brand.modulate = Color("60318a")
	rear_brand.position = Vector3(0,2,2.31)
	body.add_child(rear_brand)

func add_brand(parent: Node3D, pos: Vector3, yaw: float, font_size: int, pixel_size: float) -> void:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Arial","Liberation Sans"])
	face.font_weight = 900
	face.font_italic = true
	var fed_width := face.get_string_size("Fed",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*pixel_size
	var up_width := face.get_string_size("Up",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*pixel_size
	var label := Label3D.new()
	label.font = face
	label.text = "Fed"
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = Color("542589")
	label.position = pos+Basis(Vector3.UP,yaw)*Vector3(-up_width/2,0,0)
	label.rotation.y = yaw
	label.outline_size = 2
	parent.add_child(label)
	var up := Label3D.new()
	up.font = face
	up.text = "Up"
	up.font_size = font_size
	up.pixel_size = pixel_size
	up.modulate = Color("ef7c24")
	up.position = pos+Basis(Vector3.UP,yaw)*Vector3(fed_width/2,0,0)
	up.rotation.y = yaw
	up.outline_size = 2
	parent.add_child(up)

func text_label(value: String, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	return label

func button(value: String, action: Callable, parent: Node) -> Button:
	var control := Button.new()
	control.text = value
	control.custom_minimum_size = Vector2(360,36)
	control.pressed.connect(action)
	parent.add_child(control)
	return control

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	dashboard = Cockpit.new()
	dashboard.vehicle = van
	dashboard.navigation = navigation
	dashboard.traffic = traffic
	dashboard.cargo = cargo
	for field in ["show_gps","show_mirror","show_controls"]:
		dashboard.set(field,bool(local_options.get_value("hud",field,dashboard.get(field))))
	hud.add_child(dashboard)
	dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.move_child(dashboard,0)
	menu_art = preload("res://scripts/menu_art.gd").new()
	menu_art.outerbelt = outerbelt
	menu_art.arcade=arcade
	menu_art.recovery=recovery_mode
	menu_art.zen=zen
	layer.add_child(menu_art)
	menu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.offset_left = 180
	menu.offset_right = 600
	menu.offset_top = -330
	menu.offset_bottom = 330
	layer.add_child(menu)
	apply_menu_theme()
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,28)
	var scroll:=ScrollContainer.new()
	scroll.follow_focus=true
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(scroll)
	scroll.add_child(margin)
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var choices := VBoxContainer.new()
	menu_choices=choices
	choices.add_theme_constant_override("separation",8)
	margin.add_child(choices)
	menu_title = text_label("TAKE THE LONG WAY." if zen else ("MISPLACED MANIFEST" if recovery_mode else "LET'S DELIVER."),40)
	menu_title.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"))
	choices.add_child(menu_title)
	choices.add_child(text_label("ZEN DRIVE\nCITY STREETS / OPEN ROAD" if zen else ("DELIVERY MAYHEM / CAREER" if recovery_mode else "DELIVERY MAYHEM\nDRIVE. TOSS. DELIVER."),24))
	start_button = button("Start Zen Drive" if zen else "Start Route",request_start,choices)
	if seasonal_enabled:start_button.text="START ASSIGNED VAN ROUTE"
	if recovery_mode:
		new_game_button=button("NEW GAME",show_restart,choices)
		build_restart(margin)
		archive=preload("res://scripts/mission_archive.gd").new()
		archive.game=self;archive.hide();margin.add_child(archive)
		if practice.is_empty():archive.opener=button("MISSION ARCHIVE",archive.open,choices)
		else:archive.opener=button("EXIT REPLAY",archive.leave,choices)
		case_briefing=text_label("",24)
		choices.add_child(case_briefing)
		update_case_briefing()
	elif arcade:choices.add_child(text_label("Stop at addresses. Exit, take & aim, then throw.\nLand both in orange targets. Finish at gold depot."+("\nDrag scene to look around. G / hold VIEW: reset." if highway.get("manual_arcade")==true else ""),24))
	garage_button=button("Vehicle garage",open_garage,choices)
	if recovery_mode:garage_button.hide()
	var primary:=StyleBoxFlat.new();primary.bg_color=Color("ffcb47");primary.border_color=Color("130d1b");primary.set_border_width_all(3);primary.set_corner_radius_all(3);primary.shadow_color=Color("130d1b");primary.shadow_size=3
	start_button.add_theme_stylebox_override("normal",primary)
	var hover:=primary.duplicate() as StyleBoxFlat
	hover.bg_color=Color("fff2c4")
	start_button.add_theme_stylebox_override("hover",hover)
	var pushed:=primary.duplicate() as StyleBoxFlat
	pushed.bg_color=Color("f99a36")
	start_button.add_theme_stylebox_override("pressed",pushed)
	start_button.add_theme_color_override("font_pressed_color",Color("23152f"))
	start_button.add_theme_color_override("font_color",Color("23152f"));start_button.add_theme_color_override("font_hover_color",Color("23152f"));start_button.add_theme_color_override("font_focus_color",Color("23152f"))
	map_button = button("Delivery Mayhem / Arcade" if zen else "Zen Drive / Explore at your pace",func(): switch_location(true),choices)
	if not practice.is_empty():map_button.hide()
	if zen:arcade_button=map_button
	button("Dashboard / Audio [Tab]",toggle_options,choices)
	button("Fullscreen / windowed",toggle_fullscreen,choices)
	if seasonal_enabled:
		farm_return_button=button("Return to farm / retry borrowed vehicle",func():
			if seasonal:seasonal.return_early(),choices)
	if arcade:
		button("Orb inventory / effects",func():
			if career:career.open_inventory(),choices)
	if not recovery_mode:button("Start over / delete saved progress",confirm_new_game,choices)
	if not legacy_test and not arcade:
		var credit := LinkButton.new()
		credit.text = "Map data: © OpenStreetMap contributors / ODbL"
		credit.uri = "https://www.openstreetmap.org/copyright"
		choices.add_child(credit)
	if not arcade:choices.add_child(text_label("No timer. No delivery quota. Just drive.\nFollow signed connections between city and open road.",20))
	choices.add_child(text_label(("WASD / arrows: direction / SPACE: accelerator / SHIFT: brake\nOn foot: Space to jump or climb. Avoid police.\nTouch: use the stick and JUMP / CLIMB." if highway.get("manual_arcade")==true else "WASD / arrows or thumbstick: point to drive\nRelease to stop / X enter or exit / C or VIEW distance") if arcade else "WASD drive / X exit or re-enter truck / C camera\nTouch: landscape recommended / portrait supported",18))
	if FileAccess.file_exists("res://data/build_version.json"):
		var version:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/build_version.json"))
		choices.add_child(text_label("BUILD "+str(version.state_id),14))
	for group in [menu_choices,restart_choices]:
		if not group:continue
		for item in group.get_children():
			if item is Button:style_menu_button(item)
	hud.hide()
	if DisplayServer.get_name() != "headless":
		var mirror := preload("res://scripts/rear_mirror.gd").new()
		mirror.van = van
		mirror.dashboard = dashboard
		add_child(mirror)
	set_menu_camera()
	options = preload("res://scripts/dashboard_options.gd").new()
	options.game = self
	layer.add_child(options)
	var shortcuts := HBoxContainer.new()
	hud_shortcuts = shortcuts
	shortcuts.theme = menu.theme
	shortcuts.position = Vector2(540,18)
	hud.add_child(shortcuts)
	for entry in ([["I  Inventory",func(): open_inventory()]] if arcade else [])+[["M  GPS",func(): dashboard_key(KEY_M)],["N  Destination",func(): navigation.next_target()],["Tab  Dashboard",toggle_options]]:
		if not legacy_test and entry[0]=="N  Destination": entry[0]="N  Road info"
		var shortcut := Button.new()
		shortcut.text = entry[0]
		shortcut.custom_minimum_size = Vector2(124 if arcade else 130,34)
		shortcut.pressed.connect(entry[1])
		shortcut.focus_mode = Control.FOCUS_NONE
		shortcuts.add_child(shortcut)
	camera_shortcut = Button.new()
	camera_shortcut.position = Vector2(1100,20)
	camera_shortcut.size = Vector2(153,34)
	camera_shortcut.tooltip_text = "Cycle cockpit / chase / raised view [C]. Right-drag to orbit; wheel to zoom."
	if arcade:camera_shortcut.tooltip_text="Drag the clear scene to rotate. C / VIEW: distance. G / hold VIEW: reset. Controller: right stick."
	camera_shortcut.focus_mode = Control.FOCUS_NONE
	for state in ["normal","pressed","focus","hover"]:
		camera_shortcut.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	camera_shortcut.pressed.connect(toggle_camera)
	hud.add_child(camera_shortcut)
	recovery_back=preload("res://scripts/prompt_frame.gd").new();recovery_back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var recovery_style:=StyleBoxFlat.new();recovery_style.bg_color=Color("202332");recovery_style.border_color=Color("ffd044")
	recovery_style.set_border_width_all(3);recovery_style.set_corner_radius_all(14)
	recovery_back.add_theme_stylebox_override("panel",recovery_style);hud.add_child(recovery_back);recovery_back.hide()
	recovery_panel = Control.new()
	recovery_panel.theme = menu.theme
	recovery_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(recovery_panel)
	recovery_status = text_label("",21)
	recovery_status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	recovery_status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	recovery_panel.add_child(recovery_status)
	upright_button = button("RIGHT TRUCK / RECOVER [U]",func(): van.recover_upright(),recovery_panel)
	new_truck_button = button("START WITH A NEW TRUCK",func():
		if cargo and not cargo.complete: return
		if cargo:
			cargo.next_stage()
			return
		van.new_truck(),recovery_panel)
	recovery_panel.hide()
	for action in [upright_button,new_truck_button]:
		action.custom_minimum_size=Vector2.ZERO;action.focus_mode=Control.FOCUS_NONE
		action.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"))
	touch_controls=preload("res://scripts/touch_controls.gd").new()
	touch_controls.game=self
	hud.add_child(touch_controls)
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if arcade:
		report=preload("res://scripts/delivery_report.gd").new();report.name="DeliveryReport";report.game=self;hud.add_child(report)
	get_viewport().disable_3d=true

func responsive_layout() -> void:
	var actual:=get_window().size
	if actual.x<1 or actual.y<1:return
	var aspect:=float(actual.x)/actual.y
	# Bound 3D pixel cost on large/retina windows; 2D artwork and HUD stay native.
	get_viewport().scaling_3d_scale=clampf(sqrt(1280.0*800.0/(float(actual.x)*actual.y)),.65,1.0)
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().content_scale_size=Vector2i(720,roundi(720/aspect)) if aspect<1.6 else Vector2i(roundi(720*aspect),720)
	if not menu:return
	var logical:=Vector2(get_window().content_scale_size)
	var compact:=aspect<1.6
	var screen_height:=float(actual.y)
	if OS.has_feature("web"):screen_height=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
	var touch_ratio:=maxf(1,logical.y/maxf(1,screen_height))
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var hero_width:=minf(656,logical.y*.3*1.5)
	var menu_y:=141+hero_width/1.5+28
	menu.position=Vector2(24,menu_y) if compact else Vector2(logical.x/2+140,30)
	menu.size=Vector2(logical.x-48,logical.y-menu_y-24) if compact else Vector2(460,660)
	resize_menu_buttons(menu,compact)
	fit_menu_scrolling(menu,touch_ratio)
	if options:
		options.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		options.size=Vector2(minf(logical.x-32,maxf(650,560*touch_ratio)),minf(logical.y-32,maxf(620,560*touch_ratio)))
		options.position=(logical-options.size)*.5
		options.fit(touch_ratio)

func fit_menu_scrolling(node:Node,ratio:float) -> void:
	if node is ScrollContainer:node.scroll_deadzone=roundi(12*ratio)
	for child in node.get_children():fit_menu_scrolling(child,ratio)

func resize_menu_buttons(node:Node,compact:bool) -> void:
	if node is Button:
		node.custom_minimum_size.y=80 if compact else 64
		node.add_theme_font_size_override("font_size",27 if compact else 25)
		if OS.has_feature("web") and (node.text.begins_with("Window size") or node.text=="Quit"):node.hide()
	for child in node.get_children():resize_menu_buttons(child,compact)

func toggle_camera() -> void:
	if arcade:fixed_camera.cycle_view();return
	if cargo and cargo.on_foot:
		cargo.actor.cycle_camera()
		return
	van.cycle_camera()

func toggle_options() -> void:
	camera_drag_button=0
	if touch_controls:
		touch_controls.release_inputs()
		touch_controls.enabled=false
	if options.visible:
		options.hide()
		get_tree().paused = options_was_paused
		save_options()
	else:
		options_was_paused = get_tree().paused
		get_tree().paused = true
		options.sync_checks()
		options.show()

func quit_demo(code := 0) -> void:
	if shutting_down:
		return
	shutting_down = true
	get_tree().paused = false
	van.active = false
	if dashboard:
		save_options()
	if audio_manager:
		audio_manager.shutdown()
	if traffic:
		traffic.shutdown()
	# Let the audio mixer retire active WAV voices before renderer/server teardown.
	await get_tree().process_frame
	OS.delay_msec(100)
	await get_tree().process_frame
	get_tree().quit(code)

func save_options() -> void:
	local_options.set_value("audio","master",master_volume)
	local_options.set_value("audio","nature",nature_volume)
	for field in ["show_gps","show_mirror","show_controls"]:
		local_options.set_value("hud",field,dashboard.get(field))
	local_options.save("user://driver_options.cfg")

func dashboard_key(key: int) -> void:
	# Mayhem has automatic drive/stop, without simulator toggles that can lock it.
	if arcade and key in [KEY_I,KEY_P,KEY_T]:return
	match key:
		KEY_Q: van.set_indicator(-1)
		KEY_E: van.set_indicator(1)
		KEY_H:
			van.hazards = not van.hazards
			van.indicator = 0
			van.blink_time = 0
		KEY_L: van.headlights = not van.headlights
		KEY_K:
			van.high_beam = not van.high_beam
			van.headlights = true
		KEY_I: van.toggle_engine()
		KEY_F: van.refuel()
		KEY_P:
			van.parking_brake = not van.parking_brake
			van.cruise = false
		KEY_T: van.toggle_cruise()
		KEY_B:
			if audio_manager:
				audio_manager.horn_time = 0.4
		KEY_N: navigation.next_target()
		KEY_G: dashboard.show_gps = not dashboard.show_gps
		KEY_V: dashboard.show_mirror = not dashboard.show_mirror
		KEY_M:
			dashboard.show_gps = true
			dashboard.expanded_map = not dashboard.expanded_map
	if dashboard:dashboard.queue_redraw()

func style_menu_button(item:Button) -> void:
	item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var focus:=StyleBoxFlat.new()
	focus.draw_center=false
	focus.border_color=Color("86fff1")
	focus.set_border_width_all(3)
	focus.set_expand_margin_all(2)
	focus.set_corner_radius_all(5)
	item.add_theme_stylebox_override("focus",focus)
	# High contrast pointer in the margin stays visible on both button fills.
	item.draw.connect(func():
		if not item.has_focus():return
		var mid:=item.size.y*.5
		item.draw_colored_polygon(PackedVector2Array([Vector2(-22,mid-12),Vector2(-6,mid),Vector2(-22,mid+12)]),Color("86fff1")))

func apply_menu_theme() -> void:
	var theme := Theme.new()
	theme.default_font=preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
	theme.default_font_size=21
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("23172f")
	panel.border_color = Color("ffd044")
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(5)
	panel.shadow_color = Color(0,0,0,0.7)
	panel.shadow_size = 7
	theme.set_stylebox("panel","PanelContainer",panel)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("48265f") if state == "normal" else Color("6b3886")
		style.border_color = Color("9371a5") if state == "normal" else Color("ffd044")
		style.set_border_width_all(2)
		style.set_corner_radius_all(3)
		if state == "focus":
			style.bg_color = Color(0,0,0,0)
		theme.set_stylebox(state,"Button",style)
	theme.set_color("font_color","Button",Color("f3ebd8"))
	theme.set_color("font_hover_color","Button",Color("ffd044"))
	menu.theme = theme

func set_menu_camera() -> void:
	van.set_view(false)
	van.camera.position = Vector3(6,3.7,7)
	van.camera.look_at(van.position+Vector3(0,1.6,0))

func set_resolution(size: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)

func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func switch_location(start_on_load := false,destination:="") -> void:
	if switching_location:
		return
	switching_location = true
	await show_loading("CONFIRMED / LOADING DISTRICT...")
	start_button.disabled = true
	map_button.disabled = true
	var selected:String=destination if not destination.is_empty() else (str(get_tree().get_meta("zen_location","city")) if arcade else "arcade")
	if progression_prototype and selected!="arcade":
		fleet.end_trial()
		if get_tree().has_meta("freight_trial"):get_tree().remove_meta("freight_trial")
	get_tree().set_meta("game_mode","arcade" if selected=="arcade" else "zen")
	if selected!="arcade":get_tree().set_meta("zen_location",selected)
	if selected=="arcade" and get_tree().has_meta("zen_transfer"):get_tree().remove_meta("zen_transfer")
	menu_title.text = "LOADING DISTRICT..."
	get_tree().paused = false
	van.active = false
	van.dispose_roll_body()
	save_options()
	audio_manager.shutdown()
	traffic.shutdown()
	get_tree().set_meta("outerbelt",selected=="motorway")
	get_tree().set_meta("location",selected)
	get_tree().set_meta("start_selected_location",start_on_load)
	await get_tree().process_frame
	get_tree().reload_current_scene()

func travel_zen(destination:String,arrival:Dictionary) -> void:
	if not zen or switching_location or not driving or cargo.on_foot or van.overturned:return
	var state:Dictionary={"arrival":arrival,"speed":clampf(van.speed,0,float(arrival.get("speed_cap",7.0)))}
	for field in ["fuel_gallons","distance","wheel_distance","engine_on","parking_brake","headlights","high_beam","hazards","indicator","temperature_f","cockpit","camera_high","camera_orbit","camera_pitch","camera_zoom"]:
		state[field]=van.get(field)
	state["hour"]=zen_clock.hour
	get_tree().set_meta("zen_transfer",state)
	touch_controls.release_inputs()
	# Give the loading scene a rendered frame before replacing the current zone.
	var layer:=CanvasLayer.new();layer.layer=100;add_child(layer)
	var veil:=ColorRect.new();veil.color=Color("21142e");veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);layer.add_child(veil)
	var title:=text_label("ZEN DRIVE\n"+("OPEN ROAD AHEAD" if destination=="motorway" else "WELCOME TO CITY STREETS"),36)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);veil.add_child(title)
	await switch_location(true,destination)

func restore_zen_transfer() -> void:
	if not get_tree().has_meta("zen_transfer"):return
	var state:Dictionary=get_tree().get_meta("zen_transfer");get_tree().remove_meta("zen_transfer")
	zen_clock.set_hour(state.get("hour",8.0))
	state.erase("hour")
	var arrival:Dictionary=state.arrival
	van.position=arrival.position;van.rotation=Vector3(0,float(arrival.heading),0)
	for field in state:
		if field not in ["arrival","speed"]:van.set(field,state[field])
	van.speed=float(state.speed);van.velocity=-van.basis.z*van.speed;van.planar_velocity=van.velocity
	van.safe_position=van.position;van.safe_heading=van.rotation.y
	van.set_view(bool(state.cockpit))
	van.notify_driver("ZEN DRIVE / "+("OPEN ROAD" if outerbelt else "CITY STREETS"))

func start_drive() -> void:
	has_started=true
	if garage:garage.hide()
	get_viewport().disable_3d=false
	var entering := not driving
	driving = true
	paused = false
	get_tree().paused = false
	van.active = true
	van.pause_crash(false)
	if outerbelt:highway.barriers.pause_debris(false)
	van.camera_manual = false
	menu.hide()
	menu_art.hide()
	if arcade and entering:
		fixed_camera.preset=0;van.set_view(false);fixed_camera.update_camera(0)
	else:van.set_view(true if entering else van.cockpit)
	if cargo:
		if recovery_mode and not incident and cargo.complete and entering:cargo.next_stage()
		elif recovery_mode and van.dock_locked:cargo.hunt.lock_vehicle()
		cargo.pause_packages(false)
		if cargo.on_foot: cargo.actor.camera.make_current()
	hud.show()

var start_pending:=false
func request_start() -> void:
	if start_pending:return
	start_pending=true
	await show_loading("CONFIRMED / GETTING READY...")
	start_drive()
	if is_instance_valid(loading_layer):loading_layer.queue_free()
	start_pending=false

var loading_layer:CanvasLayer
func show_loading(message:String) -> void:
	if is_instance_valid(loading_layer):return
	loading_layer=CanvasLayer.new();loading_layer.layer=120;add_child(loading_layer)
	loading_layer.process_mode=Node.PROCESS_MODE_ALWAYS
	var panel:=PanelContainer.new();loading_layer.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("201b30");skin.border_color=Color("ffd044");skin.set_border_width_all(5);panel.add_theme_stylebox_override("panel",skin)
	var label:=text_label("FEDUP\n"+message,32);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;label.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"));label.modulate=Color("ffd044");panel.add_child(label)
	await get_tree().process_frame
	await get_tree().process_frame

func build_restart(parent:Control) -> void:
	restart_choices=VBoxContainer.new()
	restart_choices.add_theme_constant_override("separation",16)
	parent.add_child(restart_choices)
	restart_choices.hide()
	var heading:=text_label("START A NEW GAME?",36)
	heading.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"))
	restart_choices.add_child(heading)
	restart_message=text_label("",25)
	restart_message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	restart_choices.add_child(restart_message)
	keep_story=button("KEEP MY STORY",cancel_restart,restart_choices)
	replace_story=button("RESET STORY & START",restart_story,restart_choices)

func show_restart() -> void:
	restart_message.text="This replaces your story on this device. You will lose job progress, money, orbs and vehicle loans.\n\nFleet unlocks, driving records and settings stay saved."
	menu_choices.hide()
	restart_choices.show()
	keep_story.grab_focus()

func cancel_restart() -> void:
	restart_choices.hide()
	menu_choices.show()
	new_game_button.grab_focus()

func restart_story() -> void:
	if not restart_choices.is_visible_in_tree() or start_pending:return
	# Capture and test sessions must never touch the player's saves.
	var paths:Array[String]=[]
	if career.ledger.persistent:paths.append(career.ledger.path)
	if incident.dispatch.persistent:paths.append(incident.dispatch.path)
	if archive_story(paths)!=OK:
		restart_message.text="Could not reset this story. Check available storage and try again."
		keep_story.grab_focus()
		return
	start_pending=true
	replace_story.disabled=true
	touch_controls.release_inputs()
	for key in ["seasonal_snapshot","farm_return","farm_test_phase"]:
		get_tree().remove_meta(key)
	get_tree().set_meta("start_selected_location",true)
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func archive_story(paths:Array[String]) -> Error:
	var saved:Array[String]=[]
	var suffix:=".previous-"+str(int(Time.get_unix_time_from_system()*1000000))
	for path in paths:
		if not FileAccess.file_exists(path):continue
		var source:=ProjectSettings.globalize_path(path)
		var error:=DirAccess.rename_absolute(source,source+suffix)
		if error!=OK:
			for original in saved:
				if DirAccess.rename_absolute(original+suffix,original)!=OK:push_error("Story backup retained at "+original+suffix)
			return error
		saved.append(source)
	var cleared:=preload("res://scripts/campaign_save.gd").clear(paths)
	if cleared!=OK:
		for original in saved:
			if DirAccess.rename_absolute(original+suffix,original)!=OK:push_error("Story backup retained at "+original+suffix)
	return cleared

func confirm_new_game() -> void:
	var dialog:=ConfirmationDialog.new();dialog.title="START FROM THE BEGINNING?";dialog.dialog_text="Delete saved career, deliveries, vehicle unlocks and orb progress on THIS device? Audio and display settings stay saved. This cannot be undone.";dialog.ok_button_text="DELETE PROGRESS / NEW GAME";dialog.cancel_button_text="KEEP MY PROGRESS";dialog.theme=menu.theme;add_child(dialog)
	dialog.confirmed.connect(func():
		var paths:Array=[fleet.path,"user://fedup_fleet.cfg","user://fedup_dispatch.cfg","user://fedup_career.cfg","user://fedup_prestige.cfg","user://fedup_dispatch_preview.cfg","user://fedup_progression_preview.cfg","user://fedup_dispatch_fleet_preview.cfg","user://fedup_career_fleet_preview.cfg","user://fedup_career_dispatch_preview.cfg","user://fedup_career_preview.cfg"]
		if career:paths.append(career.ledger.path)
		if incident and incident.dispatch:paths.append(incident.dispatch.path)
		if erase_progress_paths(paths)!=OK:
			menu_title.text="COULD NOT CLEAR SAVED PROGRESS";return
		for key in ["fleet_fixture","progression_snapshot","freight_trial","zen_transfer","start_selected_location","seasonal_snapshot","farm_return","farm_test_phase"]:
			if get_tree().has_meta(key):get_tree().remove_meta(key)
		get_tree().paused=false
		get_tree().reload_current_scene.call_deferred())
	dialog.canceled.connect(dialog.queue_free);dialog.popup_centered(Vector2i( min(540,get_window().size.x-24),240))
	dialog.get_cancel_button().grab_focus()

func erase_progress_paths(paths:Array) -> Error:
	for path in paths:
		if not str(path).begins_with("user://"):return ERR_INVALID_PARAMETER
		if not FileAccess.file_exists(path):continue
		var error:=DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if error!=OK:return error
	return preload("res://scripts/campaign_save.gd").clear(paths)

func open_garage() -> void:
	if recovery_mode or seasonal_enabled:van.notify_driver("WORK VEHICLES ARE ISSUED BY EMPLOYERS / DISCOVER JOBS IN TOWN");return
	if career and career.active():van.notify_driver("COMPANY VEHICLES RECLAIMED / CONTINUE ON FOOT");return
	if incident and (incident.state in ["call","recall","hatching","revealed","containment","disciplinary","assignment_failed"] or (incident.state=="delivery" and cargo.complete)):
		van.notify_driver("FINISH THIS DISPATCH ASSIGNMENT OR REVIEW BEFORE CHANGING VEHICLES");return
	if has_started and cargo and not cargo.complete and not zen:
		van.notify_driver("FINISH THIS DELIVERY BEFORE CHANGING VEHICLES" if arcade else "CHOOSE YOUR NEXT VEHICLE BEFORE STARTING A NEW DRIVE")
		return
	if garage:garage.inspect(fleet.selected);garage.show();garage.confirm.grab_focus()

var runtime_clock:=0.0
func _process(_delta:float) -> void:
	if OS.has_feature("web") and dashboard and cargo:
		runtime_clock+=_delta
		if runtime_clock>=.25:
			runtime_clock=0
			var start:Rect2=start_button.get_global_rect()
			JavaScriptBridge.eval("window.fedupRuntime="+JSON.stringify({"manual":highway.get("manual_arcade")==true,"arcade":arcade,"driving":driving,"menu":menu.visible,"start":[start.position.x,start.position.y,start.size.x,start.size.y],"viewport":[hud.size.x,hud.size.y],"bearing":fixed_camera.bearing if arcade else van.camera_orbit,"controllers":Input.get_connected_joypads().size(),"on_foot":cargo.on_foot,"camera_allowed":not paused and not options.visible,"scene":highway.get_script().resource_path}))
	if garage_button and cargo:
		var recall_busy:bool=incident and (incident.state in ["call","recall","hatching","revealed","containment","disciplinary","assignment_failed"] or (incident.state=="delivery" and cargo.complete))
		var route_busy:bool=has_started and not cargo.complete and not zen
		garage_button.disabled=recall_busy or route_busy
		if career and career.active():garage_button.disabled=true;garage_button.text="Company vehicles reclaimed / on foot"
		garage_button.text="Vehicle garage / finish dispatch first" if recall_busy and dispatch_prototype else ("Vehicle garage / finish recall first" if recall_busy else ("Vehicle garage / finish route first" if route_busy else "Vehicle garage"))
		if career and career.active():garage_button.text="Company vehicles reclaimed / on foot"
		if recovery_mode or seasonal_enabled:garage_button.disabled=true;garage_button.text="Work vehicles / issued by employers"
	if farm_return_button:farm_return_button.visible=seasonal!=null and seasonal.borrowed()
	if not flight_button and hud:
		flight_button=Button.new();flight_button.theme=menu.theme;flight_button.custom_minimum_size=Vector2(150,52)
		style_menu_button(flight_button)
		flight_button.add_theme_font_override("font",preload("res://assets/fonts/Bangers-Regular.ttf"))
		for state in ["normal","hover","pressed"]:
			var plate:=StyleBoxFlat.new()
			plate.bg_color=Color("432357") if state=="normal" else Color("6b3886")
			plate.border_color=Color("ffd044") if state=="normal" else Color("86fff1")
			plate.set_border_width_all(3)
			plate.set_corner_radius_all(6)
			plate.content_margin_left=18
			plate.content_margin_right=18
			plate.shadow_color=Color("120e20")
			plate.shadow_size=4
			plate.shadow_offset=Vector2(0,3)
			flight_button.add_theme_stylebox_override(state,plate)
		flight_button.pressed.connect(func():
			if winter or vehicle_id=="sleigh":flight.toggle()
			elif gate_available():archive.enter_winter())
		hud.add_child(flight_button)
	if flight_button:
		var ratio:=hud.size.y/maxf(1,get_window().size.y)
		flight_button.custom_minimum_size.y=maxf(52,44*ratio)
		flight_button.add_theme_font_size_override("font_size",maxi(21,roundi(16*ratio)))
		# Hiding a pressed Button cancels the pending mouse/touch release.
		if gate_available():
			flight_button.disabled=false
			var replay:bool=not practice.is_empty() or career.ledger.seasonal_receipts.has(career.ledger.WINTER_JOB)
			if incident.state=="delivery" and cargo.recovered>0:
				flight_button.text="REPLAY WINTER / END SHIFT" if replay else "SWITCH TO WINTER / END SHIFT"
			else:
				flight_button.text="REPLAY WINTER JOB" if replay else "START WINTER JOB / EARN $%d" % career.ledger.WINTER_PAY
			flight_button.reset_size()
			flight_button.position=Vector2((hud.size.x-flight_button.size.x)*.5,hud.size.y*.58)
			flight_button.visible=true
			return
		flight_button.visible=vehicle_id=="sleigh" and driving and not paused and not options.visible and not van.driver_on_foot and not van.wrecked and not van.delivery_complete
		if winter:flight_button.visible=flight_button.visible and (flight.enabled or flight.landing)
		flight_button.disabled=flight.landing
		flight_button.text="LANDING" if flight.landing else (("LAND" if flight.enabled else "FLY")+("" if dashboard.touch_input() else " [V]"))
		flight_button.position=Vector2(hud.size.x-flight_button.size.x-16,hud.size.y*.42)


func gate_available() -> bool:
	if not recovery_mode or winter or not career or not seasonal or not incident or not archive:return false
	if not driving or paused or options.visible or van.dock_locked or van.wrecked:return false
	if career.panel.visible or seasonal.panel.visible or incident.panel.visible or seasonal.borrowed():return false
	# Career exploration marks the previous delivery complete, even after the
	# turkey has been returned. Free Play also runs without an active manifest.
	var free_play:bool=incident.state=="free_play"
	var exploring:bool=incident.state=="career_walk" and cargo.on_foot
	var shift:bool=incident.state=="delivery" and not cargo.complete
	if not practice.is_empty() and not free_play:return false
	if not (shift or exploring or free_play):return false
	return (cargo.on_foot or absf(van.speed)<1) and cargo.player_position().distance_to(seasonal.WINTER_GATE)<10

func update_case_briefing() -> void:
	if not case_briefing:return
	if career:
		assignment_active=career.active()
		case_progress=career.ledger.h17_logs
	var continuing:bool=assignment_active or case_progress>0 or has_started or (incident and incident.dispatch and (incident.dispatch.ignores>0 or incident.dispatch.review_pending))
	var pending_call:bool=incident and incident.dispatch and not incident.dispatch.pending.is_empty()
	continuing=continuing or pending_call or (career and career.ledger.seasonal_receipts.has(career.ledger.WINTER_JOB))
	new_game_button.visible=continuing and practice.is_empty()
	start_button.text="CONTINUE STORY" if continuing else "NEW GAME"
	var briefings:=[
		"Dispatch lost eight boxes across town.\nSearch gold areas, then dock at the gold bay.\nDrive close to collect. Drag to rotate.",
		"H-17 / 1 of 3 signals logged.\nRecover eight boxes and check the barcodes.\nAnswer Dispatch to trace the duplicate.",
		"H-17 / 2 of 3 signals logged.\nRecover eight boxes carrying your ID.\nAnswer Dispatch to trace the signature.",
		"H-17 / Evidence filed.\nYour employment review is waiting."]
	var briefing:String=briefings[case_progress]
	if assignment_active:briefing="Look for the gold marker on your map.\nAsk at Corner Market for work.\nOpen Inventory to equip a power orb."
	if incident and incident.dispatch and incident.dispatch.active:
		briefing=cargo.hunt.title()+" / Dispatch assignment.\nFind eight boxes and dock.\nYour saved investigation will wait."
	if continuing and not assignment_active:
		briefing=briefing.get_slice("\n",0)+"\n"+briefing.get_slice("\n",1)+"\nWalk into cyan beams to earn extra cash."
	if pending_call:briefing="Manifest recovered.\\nContinue your pending Dispatch decision."
	if career and career.after_farm():briefing=career.journal()
	if not practice.is_empty():briefing="Replay progress stays separate.\nChoose Exit Replay to return to your story."
	case_briefing.text=briefing

func return_to_menu() -> void:
	if not practice.is_empty():archive.leave();return
	update_case_briefing()
	if progression_prototype:
		fleet.end_trial()
		if get_tree().has_meta("freight_trial"):get_tree().remove_meta("freight_trial")
	get_viewport().disable_3d=true
	get_tree().paused = false
	paused = false
	driving = false
	van.active = false
	van.pause_crash(true)
	if outerbelt:highway.barriers.pause_debris(true)
	if cargo: cargo.pause_packages(true)
	hud.hide()
	menu.show()
	menu_art.show()
	set_menu_camera()
	menu_title.text = "TAKE YOUR TIME." if zen else "LET'S DRIVE."
	start_button.text = "CONTINUE STORY" if recovery_mode else "Resume drive" if has_started else ("Start Zen Drive" if zen else "Start Route")
	start_button.grab_focus()

func reset_van() -> void:
	if van.dock_locked:return
	if alien_encounter and alien_encounter.active:van.notify_driver("WITHDRAW FROM THE ENCOUNTER BEFORE RESETTING");return
	if career and career.active():van.notify_driver("COMPANY VEHICLE RECLAIMED / CONTINUE ON FOOT");return
	if cargo and (cargo.spilled or cargo.on_foot):
		van.notify_driver("Return to the truck before resetting" if zen else "Recover your packages before resetting the route")
		return
	van.reset_vehicle()
	update_hud(0,"N",0)

func inventory_hint() -> String:
	if dashboard and dashboard.touch_input():return "TAP INVENTORY"
	if not Input.get_connected_joypads().is_empty():return "SELECT / INVENTORY"
	return "PRESS I / INVENTORY"

func open_inventory() -> void:
	if recovery_mode and (van.dock_locked or report_open()):return
	if not arcade or not career or (garage and garage.visible) or (options and options.visible):return
	if career.prompt=="orb_inventory":career.inventory_ui.back();return
	if career.panel.visible or (package_launch and package_launch.aiming) or (incident and incident.panel.visible) or (seasonal and seasonal.panel.visible):return
	career.open_inventory()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode==KEY_I and arcade and driving and not options.visible:
		open_inventory();return
	if career and career.panel.visible:return
	if garage and garage.visible:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:garage.back_to_menu()
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_TAB or (event.keycode == KEY_ESCAPE and options.visible):
		toggle_options()
		return
	if options.visible:
		return
	if event.keycode == KEY_ESCAPE and driving:
		paused = not paused
		if paused and town_clock:update_case_briefing()
		get_viewport().disable_3d=paused
		get_tree().paused = paused
		menu.visible = paused
		menu_art.visible = paused
		menu_title.text = "TAKE A BREATHER" if paused else "FedUp / DRIVER"
		start_button.text = "Resume drive"
		if paused:
			if new_game_button and practice.is_empty():new_game_button.show()
			start_button.grab_focus()
	if not driving or paused:
		return
	if van.dock_locked or report_open():return
	if alien_encounter and alien_encounter.active:
		if event.keycode==KEY_C:toggle_camera()
		return
	if event.keycode==KEY_F and cargo and cargo.on_foot:
		return
	if event.keycode==KEY_V and vehicle_id=="sleigh":flight.toggle();return
	if event.keycode!=KEY_G and not (cargo and cargo.on_foot and event.keycode in [KEY_Q,KEY_E]):dashboard_key(event.keycode)
	if event.keycode == KEY_C:
		toggle_camera()
	if event.keycode == KEY_G:
		if cargo and cargo.on_foot:cargo.actor.recenter_camera()
		else:van.recenter_camera()
	if event.keycode == KEY_X and cargo:
		cargo.interact()
	if event.keycode == KEY_R:
		reset_van()
	if event.keycode == KEY_U:
		van.recover_upright()

func _input(event: InputEvent) -> void:
	if caught:get_viewport().set_input_as_handled();return
	if archive and archive.visible and event.is_action_pressed("ui_cancel"):
		archive.back();get_viewport().set_input_as_handled();return
	if restart_choices and restart_choices.is_visible_in_tree():
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE):
			cancel_restart()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.keycode in [KEY_TAB,KEY_I]:
			get_viewport().set_input_as_handled()
		return
	if career and career.prompt=="orb_inventory" and career.panel.visible:
		camera_drag_button=0
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_TAB,KEY_I]:
			career.inventory_ui.back();get_viewport().set_input_as_handled()
		elif career.inventory_ui.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if flight_button and flight_button.visible and gate_available():
		var enter:bool=event is InputEventKey and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.pressed and not event.echo
		var confirm:bool=event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A and event.pressed
		if enter or confirm:
			get_viewport().set_input_as_handled()
			archive.enter_winter()
			return
	if package_launch and package_launch.handle_key(event):
		get_viewport().set_input_as_handled();return
	if garage and garage.visible:return
	if event is InputEventMouseButton and not event.pressed and camera_drag_button==event.button_index:camera_drag_button=0
	if not driving or paused or (options and options.visible):camera_drag_button=0
	if driving and not paused and not options.visible:
		var walking:bool=cargo and cargo.on_foot
		if event is InputEventMouseButton and event.device!=-1 and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed and can_drag_camera(event.position):camera_drag_button=event.button_index
			elif not event.pressed and camera_drag_button==event.button_index:camera_drag_button=0
		if event is InputEventMouseMotion and event.device!=-1 and camera_drag_button!=0:
			if arcade:fixed_camera.orbit(-event.relative.x*.008)
			elif walking:cargo.actor.orbit_camera(-event.relative.x*.008,event.relative.y*.005)
			else:van.orbit_camera(-event.relative.x*.008,event.relative.y*.005)
			get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var amount:float=-.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .1
			if walking:cargo.actor.camera_zoom=clampf(cargo.actor.camera_zoom+amount,.65,1.6)
			elif not van.cockpit:van.camera_zoom=clampf(van.camera_zoom+amount,.65,1.6)
	# Tab is a global dashboard shortcut, even while a GUI slider/button has focus.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or (event.keycode == KEY_ESCAPE and options and options.visible):
			toggle_options()
			get_viewport().set_input_as_handled()

func report_open() -> bool:
	return recovery_mode and report!=null and report.is_visible_in_tree() and driving and not paused and not options.visible

func can_drag_camera(at:Vector2) -> bool:
	if flight_button and flight_button.is_visible_in_tree() and flight_button.get_global_rect().has_point(at):return false
	if report_open():return false
	if arcade and highway.get("manual_arcade")!=true:return false
	if dashboard.compact_layout():return touch_controls.world_point(at/(touch_controls.size.x/720))
	var factor:=minf(hud.size.x/1280,hud.size.y/720)
	var point:Vector2=(at-(hud.size-Vector2(1280,720)*factor)*.5)/factor
	if point.y<145 or point.y>680:return false
	var map_rect:=Rect2(305,125,670,365) if dashboard.expanded_map else Rect2(23,521,220,165)
	if dashboard.show_gps and map_rect.has_point(point):return false
	if point.x>1000 and point.y>530:return false
	var hovered:Control=get_viewport().gui_get_hovered_control()
	return not hovered or hovered.mouse_filter==Control.MOUSE_FILTER_IGNORE or not hovered.get_global_rect().has_point(at)

func update_hud(speed: float, gear: String, distance: float) -> void:
	if dashboard:
		update_recovery_prompt()
		navigation.update_position(van.position,van.speed)
		dashboard.update_state(speed,gear,distance,van.steering,atan2(van.position.z,van.position.x),van.cockpit)
		if hud_shortcuts and camera_shortcut:
			var ui_scale:=minf(hud.size.x/1280,hud.size.y/720)
			var ui_offset:Vector2=(hud.size-Vector2(1280,720)*ui_scale)/2
			hud_shortcuts.visible=not dashboard.compact_layout()
			camera_shortcut.visible=not dashboard.compact_layout()
			hud_shortcuts.scale=Vector2.ONE*ui_scale
			hud_shortcuts.position=ui_offset+Vector2(540,18)*ui_scale
			camera_shortcut.scale=Vector2.ONE*ui_scale
			camera_shortcut.position=ui_offset+Vector2(1100,20)*ui_scale

func update_recovery_prompt() -> void:
	if not recovery_panel:return
	var complete:bool=cargo and cargo.complete and not arcade
	var recovering:bool=van.overturned and not (cargo and cargo.on_foot)
	var disabled:bool=not cargo and van.wrecked
	recovery_panel.visible=complete or recovering or disabled
	recovery_back.visible=recovery_panel.visible
	dashboard.action_prompt_visible=recovery_panel.visible
	if not recovery_panel.visible:
		upright_button.hide();new_truck_button.hide();return
	var compact:bool=dashboard.compact_layout()
	var factor:float=hud.size.x/720 if compact else minf(hud.size.x/1280,hud.size.y/720)
	var design:Vector2=hud.size/factor
	var rect:=Rect2((design.x-500)/2,605,500,64)
	if dashboard.desktop_arcade():rect=Rect2(Vector2(836,590)+(design-Vector2(1280,720))*.5,Vector2(420,80))
	if compact:rect=preload("res://scripts/hud_layout.gd").prompt_rect(design.y)
	var action:bool=complete or disabled or not compact
	var action_width:float=156 if compact and design.y>=600 else (140 if rect.size.x<400 else 180)
	var action_height:float=88 if compact and design.y>=600 else 44
	recovery_panel.position=rect.position*factor;recovery_panel.scale=Vector2.ONE*factor;recovery_panel.size=rect.size
	recovery_back.position=recovery_panel.position;recovery_back.scale=Vector2.ONE*factor;recovery_back.size=rect.size
	recovery_back.set_kind("complete" if complete else ("wait" if not van.roll_settled and recovering else "recover"))
	recovery_status.position=Vector2(50,10)
	recovery_status.size=Vector2(rect.size.x-62-(action_width+10 if action else 0),rect.size.y-20)
	recovery_status.add_theme_font_size_override("font_size",24 if compact and design.y>=600 else (16 if rect.size.x<400 else 22))
	recovery_status.text="ROUTE COMPLETE" if complete else ("TRUCK SETTLING" if recovering and not van.roll_settled else ("RIGHT TRUCK" if recovering else "TRUCK DISABLED"))
	upright_button.visible=recovering and not compact
	upright_button.disabled=not van.roll_settled
	upright_button.text="RECOVER [U]"
	new_truck_button.visible=complete or disabled
	new_truck_button.text="PLAY AGAIN" if complete else "NEW TRUCK"
	for control in [upright_button,new_truck_button]:
		control.position=Vector2(rect.size.x-action_width-10,(rect.size.y-action_height)/2)
		control.size=Vector2(action_width,action_height);control.add_theme_font_size_override("font_size",22 if compact and design.y>=600 else 18)

func smoke_test() -> void:
	assert(FileAccess.file_exists("res://data/empty_day.json"))
	var config = JSON.parse_string(FileAccess.get_file_as_string("res://data/empty_day.json"))
	assert(not config.traffic_enabled and not config.hazards_enabled)
	start_drive()
	for frame in 120:
		await get_tree().physics_frame
	assert(van.is_on_floor(),"Van must settle on road")
	assert(absf(van.position.y) < 0.5,"Spawn must remain on road")
	van.speed = 12.0
	var before: Vector3 = van.position
	for frame in 60:
		await get_tree().physics_frame
	assert(van.position.distance_to(before) > 5.0,"Van must move")
	van.set_view(true)
	assert(van.cockpit and not van.body.visible)
	get_tree().paused = true
	before = van.position
	for frame in 10:
		await get_tree().process_frame
	assert(van.position == before,"Pause must stop physics")
	get_tree().paused = false
	reset_van()
	assert(van.speed == 0.0 and van.position == Vector3(260,0.15,0))
	print("SMOKE PASS: empty config, road contact, movement, cockpit, pause, reset")
	await quit_demo()
