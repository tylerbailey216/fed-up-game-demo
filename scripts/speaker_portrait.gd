extends Node2D
## Draw outside the dialogue card so the portrait cannot steal taps or button space.
const CAST:={"DISPATCH":"business","SUPERVISOR":"senior","MARKET":"tourist","TURKEY TRAIL":"construction","BEACON":"alien-a","DRIVER":"worker_walk","YOU":"worker_civilian_walk"}
const FACE=preload("res://assets/fonts/Bangers-Regular.ttf")
var speaker:=""
var art:Texture2D
var crop:Rect2
var caption:=""
var ratio:=1.0
var bounds:=Vector2.ZERO
var beat:=0.0

func _process(delta:float) -> void:
	if speaker=="POWER ORB" and is_visible_in_tree():
		beat=fmod(beat+delta,TAU*10)
		queue_redraw()

func hexagon(center:Vector2,radius:float,aspect:Vector2,color:Color) -> void:
	var points:=PackedVector2Array()
	for i in 6:points.append(center+Vector2.from_angle(i*TAU/6+PI/6)*radius*aspect)
	draw_colored_polygon(points,color)

func draw_orb(center:Vector2,r:float) -> void:
	var power:=pow(.5+.5*sin(beat*4.1),2.0)
	var pos:=center+Vector2(sin(beat*51)*power*.026,sin(beat*2.2)*.085)*r
	for i in range(10,0,-1):
		draw_circle(pos,r*(1.0+.048*i),Color(.67,.18,1,.033+power*.052))
	draw_circle(pos,r,Color("090612"),true,-1,true)
	draw_circle(pos,r*.92,Color("221930"),true,-1,true)
	draw_arc(pos,r*.92,3.45,5.75,36,Color("66468c"),r*.045,true)
	var violet:=Color("993fdd").lerp(Color("f9caff"),power)
	for n in 7:
		var normal:=Vector2.ZERO if n==6 else Vector2.from_angle(n*TAU/6)*.66
		var at:=pos+normal*r
		var size:=r*(.265 if n==6 else .205)
		var aspect:=Vector2.ONE-normal.abs()*.42
		hexagon(at,size*1.27,aspect,Color("523469"))
		hexagon(at,size,aspect,violet)
		hexagon(at,size*.7,aspect,Color(.98,.79,1,.38*power))


func present(card:PanelContainer,who:String,scale_factor:float,thought:=false) -> void:
	visible=not who.is_empty()
	if not visible:return
	var next:=who+(" / THINKING" if thought else "")
	var room:=Vector2(card.size.x,card.global_position.y)
	if next==caption and room==bounds and ratio==scale_factor:return
	bounds=room
	ratio=scale_factor
	caption=next
	if speaker!=who:
		speaker=who
		if who=="POWER ORB":
			art=null;queue_redraw();return
		var id:String=CAST[who]
		var clip:Dictionary
		var path:String
		if who in ["DRIVER","YOU"]:
			clip=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json")).directions.front
			path=clip.texture
		else:
			var citizen:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/citizens.json")).citizens[id]
			clip=citizen.clips.walk_front
			path=clip.get("texture",citizen.texture)
		art=load(path)
		var frame:Array=clip.frames[0].region
		crop=Rect2(frame[0],frame[1],frame[2],floorf(frame[3]*.63))
	queue_redraw()

func _draw() -> void:
	var orb:=speaker=="POWER ORB"
	if not art and not orb:return
	var right:=speaker in ["DRIVER","YOU"]
	var h:=minf(bounds.y-8,minf(224*ratio,bounds.x*.46))
	if h<12:return
	var w:=h*.77 if orb else h*crop.size.x/crop.size.y
	var middle:=bounds.x*.79 if right else bounds.x*.21
	var size_px:=maxi(10,roundi(minf(20*ratio,minf(h*.20,bounds.x*.043))))
	var span:=FACE.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x+size_px
	middle=clampf(middle,span*.5+6,bounds.x-span*.5-6)
	var tint:=Color("66e5e9") if right else Color("ffd044")
	if orb:tint=Color("e3afff")
	var radius:=minf(w*.62,h*.46)
	draw_circle(Vector2(middle,-h*.50),radius,Color("191329e8"))
	draw_arc(Vector2(middle,-h*.50),radius,0,TAU,48,tint,3,true)
	if orb:draw_orb(Vector2(middle,-h*.55),h*.326)
	else:draw_texture_rect_region(art,Rect2(middle-w*.5,-h,w,h),crop)
	var plate:=Rect2(middle-span*.5,-size_px*1.44,span,size_px*1.44)
	draw_rect(plate.grow(2),Color("191329"))
	draw_rect(plate,tint)
	draw_string(FACE,Vector2(plate.position.x,-size_px*.32),caption,HORIZONTAL_ALIGNMENT_CENTER,span,size_px,Color("211832"))
