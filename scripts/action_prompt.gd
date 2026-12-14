extends Control
## A small actionable proximity badge. Only its own rectangle accepts input.
var game:Node
var action:Dictionary={}
var skin:=StyleBoxFlat.new()
var hit:Button
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	skin.bg_color=Color("201b30");skin.set_corner_radius_all(8)
	hit=Button.new();hit.focus_mode=Control.FOCUS_NONE;hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;add_child(hit)
	for state in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hit.pressed.connect(activate)
func _process(_delta:float) -> void:
	action=preload("res://scripts/context_action.gd").current(game)
	visible=not action.is_empty()
	if visible:queue_redraw()
func activate() -> void:
	var current:Dictionary=preload("res://scripts/context_action.gd").current(game)
	match current.get("button",""):
		"exit":game.cargo.interact()
		"aim":game.package_launch.begin_aim()
		"upright":game.van.recover_upright()

func _draw() -> void:
	if action.is_empty():return
	var css_width:float=game.get_window().size.x
	if OS.has_feature("web"):css_width=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().width"))
	var scale_factor:float=size.x/maxf(320,css_width)
	var touch:bool=game.touch_controls.enabled
	var line:String=preload("res://scripts/guidance_copy.gd").action(str(action.text),str(action.key),touch)
	if action.get("button","")=="upright":line="TAP OR CLICK TO RIGHT TRUCK"
	elif not touch and not Input.get_connected_joypads().is_empty():line=preload("res://scripts/vehicle_access.gd").instruction(game,str(action.text),str(action.key))
	var font:Font=preload("res://assets/fonts/Bangers-Regular.ttf")
	var px:=roundi(16*scale_factor);var width:=minf(size.x-24*scale_factor,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+26*scale_factor)
	var camera:Camera3D=game.cargo.actor.camera if game.cargo and game.cargo.on_foot else game.van.camera
	var at:Vector2=camera.unproject_position(action.target+Vector3.UP*4.2)
	# Place a compact badge beside the player, keeping it within clear gameplay.
	var factor:float=size.x/720;var h:float=size.y/factor
	var top:float=(100 if preload("res://scripts/hud_layout.gd").wide(h) else 240)*factor
	var bottom:float=size.y-(preload("res://scripts/hud_layout.gd").deck_height(h)+50)*factor
	at.x=clampf(at.x-width*.5,12*scale_factor,size.x-width-12*scale_factor)
	at.y=clampf(at.y,top,maxf(top,bottom))
	var rect:=Rect2(at,Vector2(width,34*scale_factor))
	hit.position=rect.position;hit.size=rect.size
	draw_style_box(skin,rect)
	preload("res://scripts/action_marquee.gd").paint(self,rect,Time.get_ticks_msec()/1000.0)
	draw_string(font,rect.position+Vector2(13,23)*scale_factor,line,HORIZONTAL_ALIGNMENT_LEFT,width-26*scale_factor,px,Color("fff1c7"))
