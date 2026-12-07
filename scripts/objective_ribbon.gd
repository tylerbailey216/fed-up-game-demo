extends RefCounted
## Original code-drawn FedUp information hierarchy, shared by every viewport.
const FACE=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const LOGO=preload("res://assets/fonts/Bangers-Regular.ttf")
const Ink=preload("res://scripts/dashboard_ink.gd")
static func lines(message:String,width:float,px:int) -> Array[String]:
	var result:Array[String]=[]
	var line:=""
	for word in message.split(" ",false):
		var candidate:=word if line.is_empty() else line+" "+word
		if not line.is_empty() and FACE.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
			result.append(line);line=word
		else:line=candidate
	if not line.is_empty():result.append(line)
	return result

static func paint(c:Control,rect:Rect2,body_px:int,label_px:int) -> void:
	var info:Dictionary=c.objective_presentation()
	if str(info.text).is_empty():return
	var tone:=Color("ffad53") if info.urgent else Color("ffd044")
	Ink.plate(c,rect,false,true)
	c.draw_rect(Rect2(rect.position+Vector2(5,7),Vector2(4,rect.size.y-14)),tone)
	var center:=rect.position+Vector2(25,rect.size.y*.5)
	c.draw_circle(center,13,Color("6a39a0"))
	c.draw_arc(center,13,0,TAU,32,tone,2,true)
	c.draw_string(LOGO,center+Vector2(-4,7),"!" if info.urgent else ">",HORIZONTAL_ALIGNMENT_LEFT,-1,21,tone)
	var at:=rect.position+Vector2(48,7+label_px if label_px>0 else -1)
	if label_px>0:c.draw_string(LOGO,at,str(info.title),HORIZONTAL_ALIGNMENT_LEFT,-1,label_px,tone)
	var wrapped:=lines(str(info.text),rect.size.x-64,body_px)
	# Existing objective copy is short enough for two readable lines. Never
	# replace the instruction with an ellipsis or a fading timer.
	for i in wrapped.size():
		c.draw_string(FACE,at+Vector2(0,body_px+3+i*(body_px+1)),wrapped[i],HORIZONTAL_ALIGNMENT_LEFT,-1,body_px,Color("f3ebd8"))
	if c.objective_attention>0:
		var alpha:float=clampf(c.objective_attention/3.0,0,1)*(.45+.15*sin(Time.get_ticks_msec()*.005))
		c.draw_rect(rect.grow(1),Color(tone,alpha),false,2,true)
