extends VBoxContainer
const JOBS=preload("res://scripts/lost_package_recovery.gd").JOBS
var game:Node
var opener:Button
var tough:=false
var busy:=false

func option(label:String,action:Callable=Callable()) -> Button:
	var item:=Button.new()
	item.text=label
	add_child(item)
	if action.is_valid():item.pressed.connect(action)
	game.style_menu_button(item)
	item.custom_minimum_size.y=66
	item.add_theme_font_size_override("font_size",23)
	return item

func back() -> void:
	hide()
	game.menu_choices.show()
	opener.grab_focus()

func open() -> void:
	for item in get_children():
		remove_child(item)
		item.queue_free()
	game.menu_choices.hide()
	show()
	add_child(game.text_label("MISSION ARCHIVE",34))
	add_child(game.text_label("Try a different choice. Only best times and\nmedals carry back to your story.",21))
	var close:=option("BACK TO MAIN MENU",back)
	var winter_best:Dictionary=game.fleet.recovery_records.get("WINTER WONDERLAND",{})
	var winter_text:="WINTER WONDERLAND / SLEIGH"
	if not winter_best.is_empty():winter_text+=" / "+str(winter_best.get("best",""))
	option(winter_text,begin.bind("winter"))
	var harder:=option("RECOVERY / NORMAL")
	harder.text="RECOVERY / HARD" if tough else "RECOVERY / NORMAL"
	harder.pressed.connect(func():
		tough=not tough
		harder.text="RECOVERY / HARD" if tough else "RECOVERY / NORMAL")
	var state:RefCounted=game.career.ledger
	var count:=0
	for i in JOBS.size():
		var title:String=JOBS[i].title
		if not game.fleet.recovery_records.has(title):continue
		count+=1
		var best:Dictionary=game.fleet.recovery_records[title]
		var row:=option(title+"\n%s   %.1f s" % [best.get("best",""),float(best.get("fastest",0))],begin.bind(str(i)))
		row.add_theme_font_size_override("font_size",20)
	if state.employment=="terminated":
		option("EMPLOYMENT REVIEW",begin.bind("audit" if state.dismissal=="h17_audit" else "dismissal"))
	if state.contracts.get("market_recovery")=="completed":
		option("CORNER MARKET / FIRST JOB",begin.bind("market"))
	if state.contracts.get(state.FARM_JOB)=="completed":option("TURKEY TRAIL",begin.bind("farm"))
	if state.contracts.has("relay_decoded"):option("H-17 / THE THIRD NOTE",begin.bind("signals"))
	if game.career.finished():
		option("H-17 / NIGHT SHIFT",begin.bind("night"))
		option("THE FINAL MANIFEST",begin.bind("ending"))
		option("FREE PLAY / VAN",begin.bind("free_van"))
		option("FREE PLAY / TURKEY",begin.bind("free_turkey"))

	elif count==0:add_child(game.text_label("Finish your first shift to unlock replays.",21))
	close.grab_focus()

func begin(id:String) -> void:
	if busy:return
	busy=true
	var state:=preload("res://scripts/career_state.gd").new()
	state.persistent=false
	if id=="4":state.log_signal()
	if id=="5":state.log_signal();state.log_signal()
	if id=="audit":
		for n in 3:state.log_signal()
	if id in ["market","farm","signals","night","ending"]:
		state.log_signal()
		state.terminate()
		state.deposit_uniform()
		if id!="market":
			state.accept_civilian_job();state.collect_civilian_parcel();state.finish_civilian_job()
			state.accept_farm_job()
		if id in ["signals","night","ending"]:
			state.complete_farm_job({"job_id":state.FARM_JOB,"packages":1})
			state.return_farm_vehicle()
			state.contracts["beacon_deferred"]=true
			state.contracts["case_readings"]=3 if id=="signals" else (4 if id=="night" else 6)
			if id!="signals":state.contracts["relay_decoded"]=true
			if id=="night":state.contracts["town_hour"]=20.0
	get_tree().set_meta("practice",{"id":id,"hard":tough and id.is_valid_int()})
	get_tree().set_meta("seasonal_snapshot",state.snapshot())
	get_tree().set_meta("start_selected_location",true)
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func leave() -> void:
	if busy:return
	busy=true
	for key in ["practice","seasonal_snapshot","farm_return","start_selected_location"]:
		get_tree().remove_meta(key)
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func record(receipt:Dictionary) -> void:
	# Never copy the replay's receipts, money, deliveries or quest flags.
	if game.automated_run:return
	var cfg:=ConfigFile.new()
	if preload("res://scripts/campaign_save.gd").read(cfg,game.fleet.path)!=OK:return
	var records:Dictionary=cfg.get_value("progress","recovery_records",{})
	var best:Dictionary=records.get(receipt.mission,{})
	var medals:=["BRONZE","SILVER","GOLD"]
	if medals.find(receipt.medal)>medals.find(best.get("best","")):best.best=receipt.medal
	best.fastest=minf(best.get("fastest",receipt.seconds),receipt.seconds)
	records[receipt.mission]=best
	cfg.set_value("progress","recovery_records",records)
	if preload("res://scripts/campaign_save.gd").write(cfg,game.fleet.path)!=OK:game.van.notify_driver("Could not save this record.")
