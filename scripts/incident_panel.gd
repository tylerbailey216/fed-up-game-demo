extends Control
## Branded radio-call panels. Hidden entirely during the drive-back objective.
const FACE=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const LOGO=preload("res://assets/fonts/Bangers-Regular.ttf")
const INK=preload("res://scripts/dashboard_ink.gd")
var story:Node
var card:PanelContainer
var heading:Label
var message:Label
var next:Button
var skip_button:Button
var ignore_button:Button
var growth_button:Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	card=PanelContainer.new();add_child(card)
	var style:=StyleBoxFlat.new();style.bg_color=Color("201b30");style.border_color=Color("ffd044");style.set_border_width_all(3);style.set_corner_radius_all(16);style.set_content_margin_all(14);card.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);card.add_child(column)
	heading=Label.new();heading.add_theme_font_override("font",LOGO);heading.modulate=Color("ffd044");column.add_child(heading)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message=Label.new();message.add_theme_font_override("font",FACE);message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.modulate=Color("f3ebd8");column.add_child(message)
	var row:BoxContainer=VBoxContainer.new() if story.game.dispatch_prototype else HBoxContainer.new();row.add_theme_constant_override("separation",6);column.add_child(row)
	next=Button.new();next.size_flags_horizontal=Control.SIZE_EXPAND_FILL;next.text="NEXT";next.pressed.connect(story.advance);row.add_child(next)
	ignore_button=Button.new();ignore_button.text="IGNORE CALL / CONTINUE DELIVERING";ignore_button.pressed.connect(story.ignore_call);row.add_child(ignore_button)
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
	var viewport_size:=get_viewport_rect().size;size=viewport_size
	var css_height:=float(get_window().size.y)
	if OS.has_feature("web"):css_height=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
	var ratio:=viewport_size.y/maxf(1,css_height)
	var width:=minf(800,viewport_size.x-32)
	card.size.x=width;message.custom_minimum_size.x=width-32
	heading.add_theme_font_size_override("font_size",roundi(23*ratio));message.add_theme_font_size_override("font_size",roundi(18*ratio))
	for button in [next,skip_button,ignore_button,growth_button]:button.custom_minimum_size.y=maxf(44,44*ratio);button.add_theme_font_size_override("font_size",roundi(18*ratio))
	growth_button.visible=story.state=="revealed" and story.game.alien_encounter!=null
	if story.state=="call":
		heading.text="URGENT CALL / "+story.LINES[story.line][0]+" / %d OF %d" % [story.line+1,story.LINES.size()]
		message.text=story.LINES[story.line][1];next.text="ACCEPT RECALL" if story.line==story.LINES.size()-1 else "NEXT"
		if story.dispatch and not story.answered:
			heading.text="INCOMING CALL / FEDUP DISPATCH";next.text="ANSWER DISPATCH"
			message.text=story.dispatch.call_message()
	elif story.state=="disciplinary":
		heading.text="MANDATORY DISPATCH / FINAL EMPLOYMENT REVIEW"
		message.text=story.DISCIPLINARY_LINES[story.line];next.text="NEXT" if story.line<story.DISCIPLINARY_LINES.size()-1 else "FINISH REVIEW PREVIEW"
		if story.game.career and story.line==story.DISCIPLINARY_LINES.size()-1:
			message.text="Your FedUp employment is terminated. The company vehicle has been reclaimed. Return your uniform at the marked dumpster. Your story continues on foot.";next.text="CONTINUE ON FOOT"
	elif story.state=="assignment_failed":
		heading.text="PERFORMANCE REVIEW / RETRY ASSIGNMENT";message.text=story.dispatch.summary()+"\nNo delivery credit awarded. Retry keeps the same ignored call.";next.text="RETRY THIS ASSIGNMENT"
	else:
		heading.text="SPECIAL DELIVERY / TOO LATE!" if story.state=="hatching" else "ALIEN EGG INCIDENT / REVEAL COMPLETE"
		message.text=story.reveal_caption() if story.state=="hatching" else "The hatchling came from your delivered parcel. Dispatch has its location. Your vehicle is still parked beside you: return to Dispatch to finish this incident."
		next.text="BACK TO DISPATCH"
	next.visible=story.state!="hatching";skip_button.visible=story.state=="call" or (story.state=="disciplinary" and story.line<story.DISCIPLINARY_LINES.size()-1)
	skip_button.text="FAST-FORWARD / FINAL REVIEW" if story.state=="disciplinary" else "FAST-FORWARD / ACCEPT RECALL"
	ignore_button.visible=story.state=="call" and story.dispatch!=null and not story.answered and story.dispatch.ignores<3 and not story.dispatch.review_pending
	card.size.y=0;card.position=Vector2((viewport_size.x-width)*.5,viewport_size.y-card.get_combined_minimum_size().y-20)
