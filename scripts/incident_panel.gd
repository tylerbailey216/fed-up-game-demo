extends Control
## Branded radio-call panels. Hidden entirely during the drive-back objective.
const FACE=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const LOGO=preload("res://assets/fonts/Bangers-Regular.ttf")
const INK=preload("res://scripts/dashboard_ink.gd")
var story:Node
var card:PanelContainer
var portrait:=preload("res://scripts/speaker_portrait.gd").new()
var heading:Label
var message:Label
var next:Button
var skip_button:Button
var ignore_button:Button
var growth_button:Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	card=PanelContainer.new();add_child(card);card.add_child(portrait)
	var style:=StyleBoxFlat.new();style.bg_color=Color("201b30");style.border_color=Color("ffd044");style.set_border_width_all(3);style.set_corner_radius_all(16);style.set_content_margin_all(14);card.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);card.add_child(column)
	heading=Label.new();heading.add_theme_font_override("font",LOGO);heading.modulate=Color("ffd044");column.add_child(heading)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message=Label.new();message.add_theme_font_override("font",FACE);message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.modulate=Color("f3ebd8");column.add_child(message)
	var row:BoxContainer=VBoxContainer.new() if story.game.dispatch_prototype else HBoxContainer.new();row.add_theme_constant_override("separation",6);column.add_child(row)
	next=Button.new();next.size_flags_horizontal=Control.SIZE_EXPAND_FILL;next.text="NEXT";next.pressed.connect(story.advance);row.add_child(next)
	ignore_button=Button.new();ignore_button.text="IGNORE / NEXT SEARCH";ignore_button.pressed.connect(story.ignore_call);row.add_child(ignore_button)
	skip_button=Button.new();skip_button.text="FAST-FORWARD / ACCEPT RECALL";skip_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;skip_button.pressed.connect(story.skip);row.add_child(skip_button)
	for button in [next,skip_button,ignore_button]:button.theme=story.game.menu.theme;button.add_theme_font_override("font",LOGO);button.focus_mode=Control.FOCUS_NONE
	growth_button=Button.new();growth_button.text="INVESTIGATE GROWTH / GEM ENCOUNTER";growth_button.theme=story.game.menu.theme;growth_button.add_theme_font_override("font",LOGO);growth_button.focus_mode=Control.FOCUS_NONE;row.add_child(growth_button)
	growth_button.pressed.connect(func():
		if story.game.alien_encounter:story.game.alien_encounter.begin())
	preload("res://scripts/action_marquee.gd").decorate(next)
	preload("res://scripts/action_marquee.gd").decorate(growth_button)
	hide()

func _process(_delta:float) -> void:
	if not visible:return
	var who:="DISPATCH"
	var viewport_size:=get_viewport_rect().size;size=viewport_size
	var css_height:=float(get_window().size.y)
	if OS.has_feature("web"):css_height=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
	var ratio:=viewport_size.y/maxf(1,css_height)
	var width:=minf(800,viewport_size.x-32)
	card.size.x=width;message.custom_minimum_size.x=width-32
	heading.add_theme_font_size_override("font_size",roundi(23*ratio));message.add_theme_font_size_override("font_size",roundi(18*ratio))
	for button in [next,skip_button,ignore_button,growth_button]:button.custom_minimum_size.y=maxf(44,44*ratio);button.add_theme_font_size_override("font_size",roundi(18*ratio))
	growth_button.visible=false # Legacy boss fixture is not part of the orb story.
	if story.state=="call":
		var lines:Array=story.conversation()
		heading.text="H-17 / "+lines[story.line][0]+" / %d OF %d" % [story.line+1,lines.size()]
		who=lines[story.line][0]
		message.text=lines[story.line][1];next.text="ACCEPT RECALL" if story.line==lines.size()-1 else "NEXT"
		if story.dispatch and not story.answered:
			heading.text="INCOMING CALL / FEDUP DISPATCH";next.text="ANSWER DISPATCH"
			if story.game.cargo.hunt:
				heading.text="H-17 / LEAD %d OF 3" % (story.investigation()+1)
				next.text="ANSWER / INVESTIGATE"
			message.text=story.dispatch.call_message()
	elif story.state=="disciplinary":
		var last:bool=story.line==story.review_length()-1
		if story.audit_due():
			who=story.AUDIT[story.line][0]
			heading.text="H-17 REVIEW / "+story.AUDIT[story.line][0]
			message.text=story.AUDIT[story.line][1]
		else:
			heading.text="MANDATORY DISPATCH / FINAL EMPLOYMENT REVIEW"
			message.text=story.DISCIPLINARY_LINES[story.line]
			if story.game.career and last:
				message.text="We need the van back. Take the uniform to the marked dumpster. If the bin starts humming, that is officially outside your job description."
		next.text=("CONTINUE ON FOOT" if story.game.career else "FINISH REVIEW PREVIEW") if last else "NEXT"
		if story.save_failed:message.text="Could not save your career. Check storage and retry.";next.text="RETRY SAVE"
	elif story.state=="assignment_failed":
		heading.text="PERFORMANCE REVIEW / RETRY ASSIGNMENT";message.text=story.dispatch.summary()+"\nNo delivery credit awarded. Retry keeps the same ignored call.";next.text="RETRY THIS ASSIGNMENT"
	elif story.state=="harvest_orb":
		who="POWER ORB"
		heading.text="TURKEY TRAIL / YOUR BONUS"
		message.text="The farm's bonus crate opens. A second orb floats up, vibrating in the same rhythm as the first. Its label has the same H-17 stamp."
		next.text="CONTINUE"
	else:
		who="POWER ORB" if story.state=="hatching" else "DRIVER"
		heading.text="H-17 / ORB ACTIVATION" if story.state=="hatching" else "THE SIGNAL ANSWERS"
		message.text=story.reveal_caption() if story.state=="hatching" else story.activation_message()
		next.text=["STORE ORB / LOG SIGNAL","SAVE BOTH SCANS","FILE EVIDENCE"][mini(story.investigation(),2)]
		if story.tracking_signal():heading.text="H-17 / "+("DUPLICATE SCAN" if story.investigation()==1 else "THE SIGNATURE")
		if story.save_failed:next.text="RETRY SAVE"
	if story.state=="hatching":
		heading.text+=" / %d OF %d" % [story.reveal_page+1,story.page_count()]
		next.text="NEXT"
	next.visible=true;skip_button.visible=story.state=="call" or (story.state=="disciplinary" and not story.audit_due() and story.line<story.DISCIPLINARY_LINES.size()-1)
	skip_button.text="FAST-FORWARD / FINAL REVIEW" if story.state=="disciplinary" else "FAST-FORWARD / ACCEPT RECALL"
	ignore_button.visible=story.state=="call" and story.dispatch!=null and not story.answered and story.dispatch.ignores<3 and not story.dispatch.review_pending
	if story.save_failed and story.state=="call":
		message.text="Save failed. Check storage and choose again. Your decision has not been recorded."
	card.size.y=0;card.position=Vector2((viewport_size.x-width)*.5,viewport_size.y-card.get_combined_minimum_size().y-20)
	portrait.present(card,who,ratio,story.state=="revealed")

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or story.game.paused or story.game.options.visible:return
	if story.state not in ["hatching","revealed","harvest_orb"]:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		story.advance()
