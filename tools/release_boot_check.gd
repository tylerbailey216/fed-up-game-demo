extends SceneTree
## Launch the ordinary scene without prototype/QA args and verify release wiring.
func _initialize() -> void:
	call_deferred("check_boot")

func check_boot() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await process_frame;await process_frame
	var game:Node=current_scene
	var valid:bool=game.arcade and game.recovery_mode and game.cargo.hunt and game.cargo.quota==8 and game.vehicle_id=="truck" and not game.package_launch and game.fleet.persistent
	valid=valid and game.career_switch!=null and not game.garage.visible
	if not valid:
		push_error("RELEASE BOOT TEST FAIL / default recovery wiring");quit(1);return
	game.career_switch.pressed.emit()
	for i in 180:
		await process_frame
		if current_scene!=null and current_scene!=game:break
	game=current_scene
	if not game or game.recovery_mode:
		push_error("RELEASE BOOT TEST FAIL / career switch");quit(1);return
	valid=valid and game.arcade and game.dispatch_prototype and not game.dispatch_review and game.incident and game.incident.dispatch
	valid=valid and game.fleet.path=="user://fedup_fleet.cfg" and game.incident.dispatch.path=="user://fedup_dispatch.cfg"
	valid=valid and game.career_prototype and game.career and game.career.ledger.path=="user://fedup_career.cfg"
	valid=valid and game.alien_encounter!=null
	valid=valid and game.highway.get("manual_arcade")==true and game.package_launch and game.package_launch.targets.size()==2
	valid=valid and game.seasonal_enabled and game.seasonal!=null and not game.garage.visible
	valid=valid and game.vehicle_id==("turkey" if game.career.ledger.vehicle_loans.has("turkey") else "truck")
	if valid:print("RELEASE BOOT PASS / default recovery and optional career dispatch and preserves stable fleet saves")
	else:push_error("RELEASE BOOT TEST FAIL / default flow or save paths differ")
	quit(0 if valid else 1)
