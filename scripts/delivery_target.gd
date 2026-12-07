extends Node3D
## Receiving address: only a descending, assigned in-flight parcel can score.
var destination_id:="parcel-101"
var address:="101 PARCEL AVE"
var surface:StaticBody3D
var plate:MeshInstance3D
var confirmed:=false
var package_number:=1
func build(art:Node) -> void:
	plate=art.block(self,Vector3(0,.4,0),Vector3(4,.8,2.4),Color("f78c2f"),true)
	surface=plate.get_child(0) as StaticBody3D
	for side in [-1,1]:
		art.block(self,Vector3(side*1.85,.83,0),Vector3(.12,.05,2.2),Color("fff1d2"))
		art.block(self,Vector3(0,.83,side*1.05),Vector3(3.8,.05,.12),Color("fff1d2"))
	var label:=Label3D.new();label.text=address+"\nPACKAGE %02d / LAND HERE" % package_number;label.font=preload("res://assets/fonts/Bangers-Regular.ttf");label.font_size=44;label.pixel_size=.010;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.position.y=1.5;label.modulate=Color("ffb35b");label.outline_size=9;add_child(label)
func accepts(ledger:RefCounted,id:int,collider:Object,vertical_speed:float) -> bool:
	return not confirmed and collider==surface and vertical_speed<=0 and ledger.deliver(id,destination_id)
func confirm(art:Node) -> void:
	confirmed=true;plate.material_override=art.art.material(Color("67db93"),true)
