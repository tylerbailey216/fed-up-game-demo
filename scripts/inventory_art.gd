extends Control
## Original vector satchel and comic trim, using the established dashboard ink system.
var bag:=false
const Ink=preload("res://scripts/dashboard_ink.gd")
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE;resized.connect(queue_redraw)
func _draw() -> void:
	if not bag:
		draw_set_transform(Vector2(-14,-14))
		var frame_size:=size+Vector2(28,28)
		var edge:=PackedVector2Array([Vector2(10,0),Vector2(frame_size.x-4,0),Vector2(frame_size.x,frame_size.y-10),Vector2(frame_size.x-10,frame_size.y),Vector2(0,frame_size.y),Vector2(0,10),Vector2(10,0)])
		draw_colored_polygon(edge,Color("201b30"));draw_polyline(edge,Color("10121e"),7,true);draw_polyline(edge,Color("ffd044"),2,true)
		draw_line(Vector2(12,frame_size.y-6),Vector2(frame_size.x-12,frame_size.y-6),Color("6a39a0"),3)
		draw_rect(Rect2(10,10,frame_size.x-20,39),Color("432551"))
		draw_line(Vector2(14,49),Vector2(frame_size.x-14,49),Color("8d5fb0"),2)
		for i in 3:draw_line(Vector2(frame_size.x-24-i*10,15),Vector2(frame_size.x-34-i*10,33),Color("76518e"),3,true)
		return
	var s:=minf(size.x,size.y)/128
	draw_set_transform((size-Vector2.ONE*128*s)*.5,0,Vector2.ONE*s)
	draw_circle(Vector2(64,64),53,Color("432551"))
	draw_arc(Vector2(64,64),53,0,TAU,64,Color("786384"),2,true)
	var rim:=StyleBoxFlat.new();rim.bg_color=Color("6a39a0");rim.border_color=Color("10121e");rim.set_border_width_all(4);rim.set_corner_radius_all(7)
	draw_style_box(rim,Rect2(25,38,78,61))
	draw_polyline(PackedVector2Array([Vector2(46,39),Vector2(46,26),Vector2(82,26),Vector2(82,39)]),Color("ffd044"),5,true)
	draw_rect(Rect2(27,42,74,18),Color("9256b7"));draw_line(Vector2(28,61),Vector2(100,61),Color("10121e"),4)
	draw_rect(Rect2(55,54,18,17),Color("10121e"));draw_rect(Rect2(59,58,10,9),Color("ffd044"))
	draw_line(Vector2(35,78),Vector2(35,90),Color("c8a3dc"),2);draw_line(Vector2(93,78),Vector2(93,90),Color("c8a3dc"),2)
	for at in [Vector2(18,24),Vector2(109,91)]:
		draw_line(at-Vector2(5,0),at+Vector2(5,0),Color("ffd044"),2,true);draw_line(at-Vector2(0,5),at+Vector2(0,5),Color("ffd044"),2,true)
