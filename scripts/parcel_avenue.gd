extends Node3D
## Road-facing shops with short paved thresholds and no grass forecourts.
const Kit=preload("res://scripts/environment_kit.gd")
const Frontage=preload("res://scripts/urban_frontage.gd")
var world:Node3D
var shops:Array[Node3D]=[]
var sites:Array[Dictionary]=[]
var assets:Dictionary={}
func _ready() -> void:
	name="ParcelAvenueVisuals"
	var first_box:int=world.boxes.size()
	var identities:Array=[
		{"name":"CORNER MARKET","accent":Color("ae543b"),"body":Color("bba88c")},
		{"name":"SPIN CYCLE","accent":Color("3d817d"),"body":Color("ab7863")},
		{"name":"STAR BARBER","accent":Color("6a39a0"),"body":Color("c4b48d")},
		{"name":"PAWS & PARCELS","accent":Color("b58b35"),"body":Color("8b9d9a")},
		{"name":"NORTH SIDE DELI","accent":Color("3d817d"),"body":Color("c4ad85")},
		{"name":"LOST & FOUND","accent":Color("6a39a0"),"body":Color("b66b54")},
		{"name":"PARCEL NEWS","accent":Color("b58b35"),"body":Color("8b9d9a")}]
	var anchors:Array[Vector3]=[Vector3(108,0,82),Vector3(125,0,72),Vector3(135,0,59),Vector3(128,0,9),Vector3(93,0,77),Vector3(138,0,25),Vector3(107,0,-4)]
	var kit:=Kit.new();kit.begin()
	for i in 7:
		var info:Dictionary=identities[i];info.front_only=true
		var dimensions:Vector3=Vector3(11,8+i*2,13) if i<4 else (Vector3(13,5+i-4,10) if i<6 else Vector3(6,3.8,5))
		var site:Dictionary=Frontage.place(world,anchors[i],-1 if i in [4,5] else 1,dimensions,info.body,info)
		sites.append(site)
		var root:Node3D=site.root;shops.append(root)
		var facade:=Kit.new();facade.begin()
		for child in root.get_children():
			if child is MeshInstance3D and child.material_override==world.facade_material:
				facade.append(child.mesh,child.position,Color.WHITE,child.rotation,true);child.queue_free()
		decorate(facade,i,dimensions,info.accent)
		facade.finish(root,world.facade_material)
		site.cover.high.y=maxf(site.cover.high.y,dimensions.y+2.2)
		site.cover.bounds=AABB(site.cover.low,site.cover.high-site.cover.low)
		var slab:MeshInstance3D=world.block(world,root.position-Vector3.UP*.094,Vector3(dimensions.x+1,.212,dimensions.z+.5),Color("ad9f8b"),true)
		slab.rotation=root.rotation;slab.get_child(0).set_meta("terrain_kind","sidewalk")
		var tangent:Vector3=site.basis.x
		var door:Vector3=site.front
		kit.planter(door+tangent*(dimensions.x*.5+.65)+Vector3.UP*.16,Color("b66b54"),true)
		if i in [0,4]:kit.mailbox(door-tangent*(dimensions.x*.5+.7)+Vector3.UP*.16)
		if i in [1,5]:kit.vending(door-tangent*(dimensions.x*.5+.7)+Vector3.UP*.16,info.accent)
		if i in [2,6]:kit.lamp(door-tangent*(dimensions.x*.5+.7)+Vector3.UP*.16)
		if i==0:
			for n in 3:
				var p:Vector3=root.to_global(Vector3(-3+n*.8,.45,dimensions.z*.5+.12))
				kit.box(p,Vector3(.65,.6,.4),Color("936341"),root.rotation)
	# Keep the orange receiving platform, with a connected paved delivery pocket.
	world.streets.raised(Vector3(97,0,94.8),Vector3(103,0,94.8),6.2)
	world.streets.finish()
	for index in range(first_box,world.boxes.size()):
		var box:MeshInstance3D=world.boxes[index]
		kit.append(box.mesh,box.position,box.material_override.get_shader_parameter("base_color"),box.rotation)
		for child in box.get_children():
			if child is StaticBody3D:child.reparent(world,true)
		box.queue_free()
	world.boxes.resize(first_box)
	kit.finish(self,world.facade_material)
	assets={"road_facing_shops":7,"short_paved_thresholds":7,"street_planters":7,"mailboxes":2,"vending_machines":2,"lamps":2,"delivery_pocket":1}
func decorate(kit:RefCounted,index:int,dimensions:Vector3,accent:Color) -> void:
	var face:float=dimensions.z*.5+.23
	for side in [-1,1]:kit.box(Vector3(side*(dimensions.x*.5-.25),2,face),Vector3(.16,3.9,.18),Kit.INK)
	if index==0:
		for n in 5:kit.box(Vector3(-3.8+n*.6,1.12,face+.03),Vector3(.45,.45,.2),Color("8ca451") if n%2 else Color("d98b4b"))
	elif index==1:
		for x in [-3.5,2.7]:
			kit.cylinder(Vector3(x,1.55,face+.03),.66,.12,Kit.CREAM,-1,Vector3(PI/2,0,0))
			kit.cylinder(Vector3(x,1.55,face+.12),.48,.08,Kit.INK,-1,Vector3(PI/2,0,0))
			kit.cylinder(Vector3(x,1.55,face+.18),.34,.04,Color("78adb4"),-1,Vector3(PI/2,0,0))
	elif index==2:
		for n in 8:kit.cylinder(Vector3(-4.4,.8+n*.25,face+.1),.18,.25,Kit.CREAM if n%2 else Color("ae543b"))
	elif index==3:
		kit.cylinder(Vector3(-3,1.5,face+.1),.36,.07,Kit.GOLD,-1,Vector3(PI/2,0,0))
		for n in 3:kit.cylinder(Vector3(-3.5+n*.48,2,face+.1),.16,.07,Kit.GOLD,-1,Vector3(PI/2,0,0))
	var roof:float=dimensions.y+.6
	if index%2==0:
		for x in [-2,2]:
			kit.box(Vector3(x,roof,-1),Vector3(2.8,.18,3),Kit.INK)
			kit.box(Vector3(x,roof+.13,-1),Vector3(2.5,.08,2.7),Color("456d7b"))
	else:
		kit.cylinder(Vector3(2,roof+.7,1),.9,1.5,Kit.INK)
		kit.cylinder(Vector3(2,roof+.72,1),.82,1.35,accent)
func render_stats() -> Dictionary:
	var result:Dictionary={"meshes":0,"source_vertices":0,"stored_vertices":0}
	for root in [self]+shops:
		for child in root.get_children():
			if child is MeshInstance3D and child.has_meta("stored_vertices"):
				result.meshes+=1;result.source_vertices+=int(child.get_meta("source_vertices"));result.stored_vertices+=int(child.get_meta("stored_vertices"))
	return result


