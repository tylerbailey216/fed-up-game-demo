extends Control
## Decorative only: never consumes mouse, touch, focus or keyboard events.
static var rim:StyleBoxFlat
static func edge(rect:Rect2,fraction:float) -> Vector2:
	var distance:=fposmod(fraction,1.0)*2*(rect.size.x+rect.size.y)
	if distance<rect.size.x:return rect.position+Vector2(distance,0)
	distance-=rect.size.x
	if distance<rect.size.y:return Vector2(rect.end.x,rect.position.y+distance)
	distance-=rect.size.y
	if distance<rect.size.x:return rect.end-Vector2(distance,0)
	return Vector2(rect.position.x,rect.end.y-(distance-rect.size.x))
static func paint(canvas:Control,rect:Rect2,time:float) -> void:
	if not rim:
		rim=StyleBoxFlat.new();rim.bg_color=Color.TRANSPARENT;rim.border_color=Color("ffd044");rim.set_border_width_all(3);rim.set_corner_radius_all(8)
	canvas.draw_style_box(rim,rect.grow(-2))
	var glow:=.23+.10*sin(time*TAU*.75)
	canvas.draw_rect(rect.grow(1),Color(1,.82,.27,glow),false,5,true)
	for i in 4:
		var at:=edge(rect.grow(-3),time*.22+i*.25)
		canvas.draw_line(at-Vector2(5,0),at+Vector2(5,0),Color("fff4c9"),2,true)
		canvas.draw_line(at-Vector2(0,5),at+Vector2(0,5),Color("fff4c9"),2,true)
static func decorate(button:Button) -> void:
	var cue:Control=load("res://scripts/action_marquee.gd").new();button.add_child(cue)
	cue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);cue.mouse_filter=Control.MOUSE_FILTER_IGNORE;cue.focus_mode=Control.FOCUS_NONE
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE;focus_mode=Control.FOCUS_NONE
func _process(_delta:float) -> void:
	if is_visible_in_tree():queue_redraw()
func _draw() -> void:
	if get_parent().get_meta("inventory_action",false) and not get_parent().has_focus():return
	if get_parent() is Button and not get_parent().disabled:paint(self,Rect2(Vector2.ZERO,size),Time.get_ticks_msec()/1000.0)
