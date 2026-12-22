extends VBoxContainer
const JOBS=preload("res://scripts/lost_package_recovery.gd").JOBS
var game:Node
var opener:Button
var tough:=false
var busy:=false
const Save=preload("res://scripts/campaign_save.gd")
const Career=preload("res://scripts/career_state.gd")
var winter_save_failed:=false
var winter_paid:=false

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
	add_child(game.text_label("Your story and cash stay unchanged.\nReplays can improve times and medals.",21))
	var close:=option("BACK TO MAIN MENU",back)
	var winter_best:Dictionary=game.fleet.recovery_records.get("WINTER WONDERLAND",{})
	var winter_text:="WINTER WONDERLAND / SLEIGH"
	if not winter_best.is_empty():
		var seconds:=floori(winter_best.get("fastest",0))
		winter_text+="\n%s   %d:%02d" % [winter_best.get("best",""),seconds/60,seconds%60]
	if game.career.ledger.seasonal_receipts.has(Career.WINTER_JOB):winter_text+=" / PAID"
	else:winter_text+=("\n" if winter_best.is_empty() else " / ")+"EARN $%d AT GATE" % Career.WINTER_PAY
	var winter_row:=option(winter_text,begin.bind("winter"))
	winter_row.add_theme_font_size_override("font_size",20)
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

func enter_winter() -> void:
	# Free Play and the Archive are always score-only, even before a paid run.
	begin("winter",game.practice.is_empty() and game.career.ledger.persistent)

func begin(id:String,career_gate:=false) -> void:
	if busy:return
	busy=true
	var state:=preload("res://scripts/career_state.gd").new()
	state.persistent=false
	if career_gate:state.money=game.career.ledger.money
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
	get_tree().set_meta("practice",{"id":id,"hard":tough and id.is_valid_int(),"career_gate":career_gate and id=="winter"})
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

func finish_winter(receipt:Dictionary) -> bool:
	winter_save_failed=not save_winter(receipt)
	return not winter_save_failed

func save_winter(receipt:Dictionary) -> bool:
	if not game.winter or receipt.get("mission")!="WINTER WONDERLAND" or receipt.get("packages")!=8 or not game.cargo.complete:return false
	if not record(receipt):return false
	if game.automated_run or not game.practice.get("career_gate",false):return true
	# The active ledger is a sandbox. Patch only the career's cash and
	# permanent receipt together, never copy replay state into the story.
	var ledger:RefCounted=game.career.ledger
	var file:=ConfigFile.new()
	if Save.read(file,ledger.path)!=OK:return false
	var paid:Dictionary=file.get_value("orbs","seasonal_receipts",{})
	if paid.has(Career.WINTER_JOB):return true
	var balance:int=file.get_value("profile","money",0)
	paid[Career.WINTER_JOB]=receipt.duplicate(true)
	paid[Career.WINTER_JOB]["payment"]=Career.WINTER_PAY
	file.set_value("orbs","seasonal_receipts",paid)
	file.set_value("profile","money",balance+Career.WINTER_PAY)
	if Save.write(file,ledger.path)!=OK:return false
	winter_paid=true
	ledger.money=balance+Career.WINTER_PAY
	return true

func record(receipt:Dictionary) -> bool:
	# Never copy the replay's receipts, money, deliveries or quest flags.
	if game.automated_run:return true
	var cfg:=ConfigFile.new()
	var loaded:=Save.read(cfg,game.fleet.path)
	if loaded!=OK and loaded!=ERR_FILE_NOT_FOUND:return false
	var records:Dictionary=cfg.get_value("progress","recovery_records",{})
	var best:Dictionary=records.get(receipt.mission,{})
	var medals:=["BRONZE","SILVER","GOLD"]
	if medals.find(receipt.medal)>medals.find(best.get("best","")):best.best=receipt.medal
	best.fastest=minf(best.get("fastest",receipt.seconds),receipt.seconds)
	records[receipt.mission]=best
	cfg.set_value("progress","recovery_records",records)
	if Save.write(cfg,game.fleet.path)!=OK:return false
	game.fleet.recovery_records[receipt.mission]=best
	return true
