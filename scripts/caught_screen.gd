extends Control
const GLYPHS:={
	"Y":[17,17,10,4,4,4,4],"O":[14,17,17,17,17,17,14],"U":[17,17,17,17,17,17,14],
	"G":[14,17,16,23,17,17,14],"T":[31,4,4,4,4,4,4],"C":[14,17,16,16,16,17,14],
	"A":[14,17,17,31,17,17,17],"H":[17,17,17,31,17,17,17]," ":[0,0,0,0,0,0,0]}
var elapsed:=0.0
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(delta:float) -> void:
	elapsed+=delta
	queue_redraw()
	if elapsed>=2.65:
		set_process(false)
		get_tree().paused=false
		for key in ["practice","seasonal_snapshot","farm_return","start_selected_location","farm_test_phase"]:
			get_tree().remove_meta(key)
		get_tree().reload_current_scene()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,minf(1,elapsed/.68)))
	if elapsed<.7:return
	var text:="YOU GOT CAUGHT"
	var px:=maxi(1,floori(minf(size.x/(text.length()*6+8),size.y/18)))
	var origin:=((size-Vector2(text.length()*6-1,7)*px)*.5).floor()
	for i in text.length():
		for row in 7:
			for col in 5:
				if int(GLYPHS[text[i]][row]) & (16>>col):
					draw_rect(Rect2(origin+Vector2(i*6+col,row)*px,Vector2.ONE*px),Color("ff293e"))
