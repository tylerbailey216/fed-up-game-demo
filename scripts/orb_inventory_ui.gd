extends RefCounted
## Presentation over the existing career ledger; no inventory or reward storage here.
var story:Node
var root:VBoxContainer
var cards:HBoxContainer
var detail:Label
var active_effect:Label
var warning:Label
var card_buttons:Array[Button]=[]
var confirming:=false
var stick_held:=false
var icon:SubViewport
var built_ids:Array=[]
var actions:HBoxContainer
var column:VBoxContainer
var backdrop:ColorRect
var trim:Control
var empty_panel:PanelContainer
var empty_art:Control
var empty_title:Label
var empty_copy:Label
var detail_panel:PanelContainer
var original_style:StyleBox
var inventory_style:StyleBoxFlat

func build(owner:Node,column:VBoxContainer) -> void:
	story=owner
	self.column=column
	backdrop=ColorRect.new();backdrop.color=Color(0,0,0,.48);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.game.hud.add_child(backdrop);story.game.hud.move_child(backdrop,story.panel.get_index());backdrop.hide()
	original_style=story.panel.get_theme_stylebox("panel")
	inventory_style=StyleBoxFlat.new();inventory_style.bg_color=Color.TRANSPARENT;inventory_style.set_content_margin_all(14)
	trim=preload("res://scripts/inventory_art.gd").new();story.panel.add_child(trim);story.panel.move_child(trim,0);trim.hide()
	root=VBoxContainer.new();root.add_theme_constant_override("separation",8)
	column.add_child(root);column.move_child(root,2);root.hide()
	var category:=Label.new();category.text="POWER ORBS / 1 ACTIVE SLOT";root.add_child(category)
	category.add_theme_color_override("font_color",Color("cf65fa"))
	cards=HBoxContainer.new();cards.add_theme_constant_override("separation",8);root.add_child(cards)
	empty_panel=PanelContainer.new();root.add_child(empty_panel)
	var inset:=StyleBoxFlat.new();inset.bg_color=Color("242031");inset.border_color=Color("786384");inset.set_border_width_all(1);inset.set_corner_radius_all(6);inset.set_content_margin_all(12);empty_panel.add_theme_stylebox_override("panel",inset)
	var empty_row:=HBoxContainer.new();empty_row.add_theme_constant_override("separation",14);empty_panel.add_child(empty_row)
	empty_art=preload("res://scripts/inventory_art.gd").new();empty_art.bag=true;empty_row.add_child(empty_art)
	var empty_text:=VBoxContainer.new();empty_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;empty_text.alignment=BoxContainer.ALIGNMENT_CENTER;empty_row.add_child(empty_text)
	empty_title=Label.new();empty_title.text="YOUR BAG IS READY!";empty_title.modulate=Color("ffd044");empty_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;empty_text.add_child(empty_title)
	empty_copy=Label.new();empty_copy.text="Discover or earn power orbs.\nSee their powers and equip them here.";empty_copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;empty_text.add_child(empty_copy)
	detail_panel=PanelContainer.new();root.add_child(detail_panel);detail_panel.add_theme_stylebox_override("panel",inset)
	detail=Label.new();detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail_panel.add_child(detail)
	active_effect=Label.new();active_effect.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;active_effect.modulate=Color("89e3cf");root.add_child(active_effect)
	warning=Label.new();warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;warning.modulate=Color("ffd044");root.add_child(warning)
	# Render the approved in-world shell once and share its texture across cards.
	icon=SubViewport.new();icon.size=Vector2i(192,192);icon.transparent_bg=true;icon.own_world_3d=true;icon.render_target_update_mode=SubViewport.UPDATE_ONCE;root.add_child(icon)
	var orb:=preload("res://scripts/alien_parcel.gd").new();icon.add_child(orb);orb.set_stage(1);orb.open_carton.hide()
	var camera:=Camera3D.new();icon.add_child(camera);camera.position=Vector3(1.7,1.7,2.5);camera.look_at(Vector3(0,.65,0));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=1.65
	var light:=DirectionalLight3D.new();icon.add_child(light);light.rotation_degrees=Vector3(-35,-30,0)
	actions=HBoxContainer.new();column.add_child(actions);actions.hide()
	for label in [category,detail,active_effect,warning,empty_title,empty_copy]:label.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"))

func owned_ids() -> Array:
	var ids:Array=[]
	for id in story.ledger.orbs:
		if story.ledger.orbs[id].state in ["stored","equipped"]:ids.append(id)
	return ids

func title(id:String) -> String:
	return "FIRST DISCOVERY" if id==story.ledger.EGG_ID else "HARVEST BONUS"

func select(id:String) -> void:
	confirming=false
	if not story.ledger.select_orb(id):save_warning();return
	refresh()

func save_warning() -> void:
	warning.text="Could not save. Check storage and try again."
	warning.show()

func refresh() -> void:
	var ledger:RefCounted=story.ledger
	trim.show();story.panel.add_theme_stylebox_override("panel",inventory_style)
	backdrop.show();root.show();story.heading.text="INVENTORY / $%d" % ledger.money;story.message.hide()
	var ids:=owned_ids()
	empty_panel.visible=ids.is_empty();cards.visible=not ids.is_empty();detail_panel.visible=not ids.is_empty();active_effect.visible=not ids.is_empty()
	root.get_child(0).text="POWER ORBS / YOUR COLLECTION" if ids.is_empty() else "POWER ORBS / %d COLLECTED / 1 ACTIVE SLOT" % ids.size()
	if ids!=built_ids:
		for button in card_buttons:button.free()
		card_buttons.clear();built_ids=ids.duplicate()
		for id in ids:
			var button:=Button.new();button.theme=story.game.menu.theme;button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.focus_mode=Control.FOCUS_ALL
			button.pressed.connect(select.bind(id));cards.add_child(button);card_buttons.append(button)
			var content:=VBoxContainer.new();content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);content.offset_left=6;content.offset_right=-6;content.offset_top=4;content.offset_bottom=-4;content.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.add_child(content)
			var image:=TextureRect.new();image.texture=icon.get_texture();image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.custom_minimum_size.y=64;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(image)
			var caption:=Label.new();caption.name="Caption";caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.add_theme_font_override("font",preload("res://assets/fonts/BarlowCondensed-Bold.ttf"));content.add_child(caption)
	var selected:String=ledger.available_orb_id()
	for i in card_buttons.size():
		var id:String=ids[i];var button:=card_buttons[i]
		var state:String=ledger.orbs[id].state.to_upper()
		button.get_child(0).get_child(1).text="VIOLET / "+title(id)+"\n"+state
		var plate:=StyleBoxFlat.new();plate.bg_color=Color("432551") if id==selected else Color("242331");plate.border_color=Color("ffd044") if id==selected else Color("786384");plate.set_border_width_all(3);plate.set_corner_radius_all(8)
		button.add_theme_stylebox_override("normal",plate)
	var equipped:String=ledger.equipped_orb_id()
	active_effect.text="ACTIVE: +20% WALK SPEED / ENGINE COOLING" if not equipped.is_empty() else "ACTIVE: NONE / EQUIP AN ORB TO USE ITS EFFECTS"
	if selected.is_empty():detail.text="NO POWER ORBS STORED\nDiscover unusual objects and earn qualifying job rewards."
	else:detail.text=title(selected)+" / "+("Dumpster discovery" if selected==ledger.EGG_ID else "Turkey Trail delivery bonus / Supplier H-17")+"\n+20% walking speed. Cools warm engines while equipped."
	warning.visible=confirming
	warning.text="FORFEIT "+title(selected)+"?\n"+("It goes back to the dumpster. Pick it up there to use the transmitter again." if selected==ledger.EGG_ID else "This unique bonus is lost. Replaying its job will not replace it.")
	story.primary.text="KEEP ORB / CANCEL" if confirming else ("STORE ORB" if selected==equipped and not selected.is_empty() else "EQUIP ORB")
	story.primary.visible=not selected.is_empty();story.primary.disabled=selected.is_empty();story.secondary.visible=not selected.is_empty()
	story.secondary.text="CONFIRM FORFEIT" if confirming else "FORFEIT ORB..."
	story.dismiss.text="BACK TO INVENTORY" if confirming else "CLOSE / BACK TO PLAY"
	story.dismiss.show();story.next_orb.hide()
	for button in [story.primary,story.secondary,story.dismiss]:
		button.focus_mode=Control.FOCUS_ALL
		button.set_meta("inventory_action",true)

func primary_action() -> void:
	if confirming:confirming=false;refresh();return
	var ledger:RefCounted=story.ledger
	if not ledger.set_orb_equipped(ledger.available_orb_id()!=ledger.equipped_orb_id()):save_warning();return
	refresh()

func secondary_action() -> void:
	if not confirming:
		confirming=true;refresh();story.primary.grab_focus();return
	if not story.ledger.forfeit_orb():save_warning();return
	story.refresh_props();confirming=false;refresh()
	if story.primary.disabled:story.dismiss.grab_focus()
	else:story.primary.grab_focus()

func back() -> void:
	if confirming:confirming=false;refresh()
	else:story.close_panel()

func choices() -> Array[Button]:
	var items:Array[Button]=[]
	for button in [story.primary,story.secondary,story.dismiss]:
		if button.is_visible_in_tree() and not button.disabled:items.append(button)
	return items

func handle_input(event:InputEvent) -> bool:
	var direction:=Vector2i.ZERO
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return false
		var pad:=Vector2(Input.get_joy_axis(event.device,JOY_AXIS_LEFT_X),Input.get_joy_axis(event.device,JOY_AXIS_LEFT_Y))
		if pad.length()<.35:stick_held=false
		if stick_held or absf(event.axis_value)<.6:return true
		stick_held=true
		direction=(Vector2i.RIGHT if event.axis==JOY_AXIS_LEFT_X else Vector2i.DOWN)*signi(roundi(event.axis_value))
	elif event is InputEventKey or event is InputEventJoypadButton:
		if not event.is_pressed() or event.is_echo():return false
		if event.is_action_pressed("ui_left"):direction=Vector2i.LEFT
		elif event.is_action_pressed("ui_right"):direction=Vector2i.RIGHT
		elif event.is_action_pressed("ui_up"):direction=Vector2i.UP
		elif event.is_action_pressed("ui_down"):direction=Vector2i.DOWN
		elif not event.is_action_pressed("ui_accept"):return false
	else:return false
	var row:=choices()
	if row.is_empty():return true
	var focus:Control=story.get_viewport().gui_get_focus_owner()
	var index:=row.find(focus)
	var card:=card_buttons.find(focus)
	if index<0 and card<0:
		row[0].grab_focus()
		return true
	if direction==Vector2i.ZERO:
		# Consume the press before native GUI handling can activate a second time.
		focus.pressed.emit()
	elif card>=0:
		if direction.y!=0:row[0].grab_focus()
		else:card_buttons[posmod(card+direction.x,card_buttons.size())].grab_focus()
	elif direction.y!=0 and not card_buttons.is_empty() and (actions.visible or index+direction.y<0 or index+direction.y>=row.size()):
		card_buttons[maxi(0,built_ids.find(story.ledger.available_orb_id()))].grab_focus()
	else:
		row[posmod(index+direction.x+direction.y,row.size())].grab_focus()
	return true

func layout(ratio:float) -> void:
	var focused:Control=story.get_viewport().gui_get_focus_owner()
	var wide:bool=story.game.hud.size.x>story.game.hud.size.y*1.4
	actions.visible=wide
	for button in [story.primary,story.secondary,story.dismiss]:
		var parent:Node=actions if wide else column
		if button.get_parent()!=parent:button.reparent(parent)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	# Reparenting between the phone column and desktop row drops GUI focus.
	var row:=choices()
	if not row.is_empty() and not card_buttons.has(focused):
		var target:Button=focused if row.has(focused) else row[0]
		if not target.has_focus():target.grab_focus()
	column.add_theme_constant_override("separation",4 if wide else 8)
	for button in card_buttons:
		button.custom_minimum_size.y=(104 if wide else 116)*ratio
		button.get_child(0).get_child(0).custom_minimum_size.y=(48 if wide else 64)*ratio
		button.get_child(0).get_child(1).add_theme_font_size_override("font_size",roundi(15*ratio))
	empty_art.custom_minimum_size=Vector2.ONE*(84 if wide else 94)*ratio
	empty_title.add_theme_font_size_override("font_size",roundi(21*ratio))
	empty_copy.add_theme_font_size_override("font_size",roundi(17*ratio))
	for label in [detail,active_effect,warning]:label.add_theme_font_size_override("font_size",roundi(17*ratio))
	root.get_child(0).add_theme_font_size_override("font_size",roundi(15*ratio))

func restore_actions() -> void:
	stick_held=false
	for button in [story.primary,story.secondary,story.dismiss]:button.remove_meta("inventory_action")
	trim.hide();story.panel.add_theme_stylebox_override("panel",original_style)
	story.primary.show()
	for button in [story.primary,story.secondary,story.dismiss]:
		if button.get_parent()!=column:button.reparent(column)
	actions.hide();column.add_theme_constant_override("separation",10)
