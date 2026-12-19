extends PanelContainer
var game: Node
var checks: Dictionary = {}
var tabs: TabContainer
var master_slider: HSlider
var mute_toggle: CheckButton
var last_volume := 0.7
var vehicle_toggles:Dictionary={}
var blocker:ColorRect

func _ready() -> void:
	theme = game.menu.theme
	blocker=ColorRect.new();blocker.color=Color(0.04,0.02,0.07,.65)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter=Control.MOUSE_FILTER_STOP
	get_parent().add_child.call_deferred(blocker)
	# The backdrop must sit below this panel, above the menu and gameplay HUD.
	call_deferred("place_blocker")
	visibility_changed.connect(func():
		if is_instance_valid(blocker):blocker.visible=visible)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -325
	offset_right = 325
	offset_top = -310
	offset_bottom = 310
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	margin.add_child(column)
	column.add_child(game.text_label("DASHBOARD / AUDIO",28))
	column.add_child(game.text_label("Paused - settings save locally when you close",14))
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	var gps := add_tab("HUD / GPS")
	for item in [["GPS navigation","show_gps"],["Live rear-view mirror","show_mirror"],["Show extended controls","show_controls"]]:
		var check := CheckButton.new()
		check.text = item[0]
		var field: String = item[1]
		check.button_pressed = game.dashboard.get(field)
		check.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
		check.toggled.connect(func(value: bool): game.dashboard.set(field,value))
		checks[field] = check
		gps.add_child(check)
	if not game.arcade and not game.zen:
		gps.add_child(game.text_label("Local loop destinations",18))
		for target in 4:
			game.button(game.navigation.DESTINATIONS[target],game.navigation.select_target.bind(target),gps)
	if game.get("recovery_mode")==true:
		gps.add_child(game.text_label("MISPLACED MANIFEST / NO TIMER\nSearch gold areas in any order. Drive close to collect.\nWASD or stick to steer. Space for gas, Shift to brake.\nDrag to orbit. G or hold VIEW to reset.\nAfter a wreck walk over spilled cargo. Return to the van.\nDock full for Bronze. Silver costs up to 45 energy.\nGold costs up to 10 energy and two impacts. No deadline.",14))
	elif game.arcade:
		gps.add_child(game.text_label("POINT TO DRIVE / RELEASE TO STOP\nWASD, arrow keys or the MOVE thumbstick.\nThe truck turns toward your screen direction.\nC / VIEW changes distance; the streets stay aligned.\nX / WALK exits; X / ENTER re-enters beside the truck.\nWalk over every loose box to repair an empty life bar.\nFollow purple markers, then stop at the gold bay.",14))
	elif game.zen:
		gps.add_child(game.text_label("ZEN DRIVE / CITY STREETS + OPEN ROAD\nFollow cyan GPS markers and roadside signs to drive between areas.\nNo timed delivery, cargo quota or permanent damage.\nWASD: gas/brake and steering. S holds brake, then reverse.\nTouch: select D/R or pull the stick down, then hold GAS.\nX exits / re-enters beside the truck; C cycles cameras.\nDrag the road to look around; G / hold VIEW recenters.",14))
	else:
		gps.add_child(game.text_label("M map · N next destination · G recenter · V mirror\nX exits / re-enters the truck when beside it.\nCollect all lost boxes before entering a disabled truck.\nDrag the world to orbit/tilt; wheel zooms.\nF refuels the demo van anywhere while stopped.",14))
	var vehicle := add_tab("Vehicle")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	vehicle.add_child(grid)
	for item in [["Ignition [I]",KEY_I],["Headlights [L]",KEY_L],["High beam [K]",KEY_K],["Hazards [H]",KEY_H],["Left signal [Q]",KEY_Q],["Right signal [E]",KEY_E],["Parking brake [P]",KEY_P],["Cruise [T]",KEY_T],["Demo refuel [F]",KEY_F],["Horn [B]",KEY_B]]:
		if game.arcade and item[1] in [KEY_I,KEY_P,KEY_T]:continue
		var control: Button = game.button(item[0],game.dashboard_key.bind(item[1]),grid)
		control.custom_minimum_size = Vector2(270,80)
		var fields:Dictionary={KEY_I:"engine_on",KEY_L:"headlights",KEY_K:"high_beam",KEY_H:"hazards",KEY_P:"parking_brake",KEY_T:"cruise"}
		if item[1] in fields:
			control.toggle_mode=true;vehicle_toggles[control]=fields[item[1]]
			control.pressed.connect(sync_vehicle)
		elif item[1] in [KEY_Q,KEY_E]:
			control.toggle_mode=true;vehicle_toggles[control]=int(item[1])
			control.pressed.connect(sync_vehicle)
	if game.arcade:
		vehicle.add_child(game.text_label("Automatic acceleration, turning and braking.\nDown means travel down the screen, not reverse gear.\nRelease movement to stop; no separate pedals needed.\nB horn / F refuel while stopped / U recover rollover.",15))
	else:
		vehicle.add_child(game.text_label("B holds horn · Space handbrake/drift · R resets\nC switches to the turning chase camera.\nCruise requires 12 mph; brakes cancel cruise.\nRefuel only while stopped; use I to restart if empty.",15))
	if game.zen:
		game.button("Zen roadside service",func(): game.cargo.zen_drive.service(),vehicle)
	var audio := add_tab("Audio")
	for channel in ["Master volume","City ambience"]:
		audio.add_child(game.text_label(channel,18))
		var slider := HSlider.new()
		slider.name = "Master" if channel == "Master volume" else "Nature"
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.01
		slider.value = game.master_volume if channel == "Master volume" else game.nature_volume
		slider.custom_minimum_size = Vector2(500,40)
		slider.value_changed.connect(set_volume.bind(channel == "Master volume"))
		if channel == "Master volume":
			master_slider = slider
		audio.add_child(slider)
	var mute := CheckButton.new()
	mute_toggle = mute
	mute.text = "Mute all sound"
	mute.button_pressed = game.master_volume == 0
	mute.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
	mute.toggled.connect(func(value: bool):
		if value and game.master_volume > 0:
			last_volume = game.master_volume
		master_slider.value = 0.0 if value else last_volume
	)
	audio.add_child(mute)
	audio.add_child(game.text_label("City traffic ambience\nEngine / tires / signals / horn / collisions\nDelivery-zone and package-pickup sounds",15))
	game.button("Return to main menu",func(): game.toggle_options();game.return_to_menu(),column)
	game.button("Close / Resume [Tab or Esc]",game.toggle_options,column)
	hide()

func place_blocker() -> void:
	get_parent().move_child(blocker,get_index())
	blocker.visible=visible

func fit(ratio:float) -> void:
	fit_controls(self,ratio)
	var bar:=tabs.get_tab_bar()
	bar.add_theme_font_size_override("font_size",roundi(maxf(21,16*ratio)))
	tabs.add_theme_font_size_override("font_size",roundi(maxf(21,16*ratio)))
	bar.add_theme_constant_override("side_margin",roundi(12*ratio))
	for state in ["tab_selected","tab_unselected","tab_hovered"]:
		var style:=StyleBoxFlat.new();style.bg_color=Color("48265f") if state=="tab_selected" else Color("23172f")
		style.border_color=Color("ffd044") if state=="tab_selected" else Color("9371a5");style.set_border_width_all(2)
		style.content_margin_top=15*ratio;style.content_margin_bottom=15*ratio
		style.content_margin_left=12*ratio;style.content_margin_right=12*ratio
		bar.add_theme_stylebox_override(state,style)
		tabs.add_theme_stylebox_override(state,style)

func fit_controls(node:Node,ratio:float) -> void:
	if node is Label:
		if not node.has_meta("menu_font_size"):node.set_meta("menu_font_size",node.get_theme_font_size("font_size"))
		node.add_theme_font_size_override("font_size",maxi(int(node.get_meta("menu_font_size")),roundi(14*ratio)))
	if node is BaseButton or node is Slider:
		node.custom_minimum_size.y=maxf(48,48*ratio)
		if node is BaseButton:node.add_theme_font_size_override("font_size",roundi(maxf(21,16*ratio)))
	if node is ScrollContainer:node.scroll_deadzone=roundi(12*ratio)
	if node is GridContainer:node.columns=1 if size.x<800 else 2
	for child in node.get_children():fit_controls(child,ratio)

func sync_vehicle() -> void:
	for control in vehicle_toggles:
		var field:Variant=vehicle_toggles[control]
		var active:bool=game.van.get(field) if field is String else game.van.indicator==(-1 if field==KEY_Q else 1)
		control.set_pressed_no_signal(active)
		var base:String=control.text.trim_suffix(" / ON").trim_suffix(" / OFF")
		control.text=base+(" / ON" if active else " / OFF")

func add_tab(title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = title.replace("/","-")
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,12)
	var scroll:=ScrollContainer.new()
	scroll.name=margin.name
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	scroll.add_child(margin)
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",8)
	margin.add_child(list)
	return list

func sync_checks() -> void:
	sync_vehicle()
	for field in checks:
		checks[field].set_pressed_no_signal(game.dashboard.get(field))

func set_volume(value: float, master: bool) -> void:
	if master:
		game.master_volume = value
		if mute_toggle:
			mute_toggle.set_pressed_no_signal(value == 0)
	else:
		game.nature_volume = value
	if game.audio_manager:
		game.audio_manager.master_volume = game.master_volume
		game.audio_manager.nature_volume = game.nature_volume
