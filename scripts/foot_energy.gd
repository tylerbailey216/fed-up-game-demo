extends Control
## Small shared on-foot energy meter, independent of the truck's damage bar.
var game:Node
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(_delta:float) -> void:
	visible=game.driving and game.cargo.on_foot and not game.paused and not game.options.visible
	if visible:queue_redraw()
func _draw() -> void:
	var css_height:=float(get_window().size.y)
	if OS.has_feature("web"):css_height=float(JavaScriptBridge.eval("document.getElementById('canvas').getBoundingClientRect().height"))
	var ratio:=size.y/maxf(1,css_height)
	var width:=minf(210*ratio,size.x*.4)
	var at:=Vector2((size.x-width)*.5,size.y*.29)
	var camera:=get_viewport().get_camera_3d()
	if camera:
		var feet:Vector2=camera.unproject_position(game.cargo.actor.global_position)
		var head:=camera.unproject_position(game.cargo.actor.global_position+Vector3.UP*2.7)
		if Rect2(at,Vector2(width,35*ratio)).grow(22*ratio).intersects(Rect2(head,feet-head).abs().grow(1)):
			at.x=size.x-width-10*ratio if feet.x<size.x*.5 else 10*ratio
	var plate:=StyleBoxFlat.new();plate.bg_color=Color("201b30");plate.border_color=Color("ffd044");plate.set_border_width_all(2);plate.set_corner_radius_all(7)
	draw_style_box(plate,Rect2(at,Vector2(width,35*ratio)))
	var font:=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	draw_string(font,at+Vector2(8,14)*ratio,"DRIVER ENERGY",HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(13*ratio),Color("f3ebd8"))
	draw_rect(Rect2(at+Vector2(8,21)*ratio,Vector2(width-16*ratio,7*ratio)),Color("383044"))
	draw_rect(Rect2(at+Vector2(8,21)*ratio,Vector2((width-16*ratio)*game.cargo.actor.energy/100,7*ratio)),Color("61d990") if game.cargo.actor.energy>30 else Color("ff8951"))
