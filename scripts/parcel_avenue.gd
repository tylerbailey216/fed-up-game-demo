extends Node3D
## One adjacent block, using existing building footprints and shared scenery kit.
const Kit=preload("res://scripts/environment_kit.gd")
var world:Node3D
var shops:Array[Node3D]=[]
var assets:Dictionary={}
func _ready() -> void:
	name="ParcelAvenueVisuals"
	var first_box:int=world.boxes.size()
	# Flush pavement begins beyond the road edge. The receiving platform at
	# (100,96) and the road, ramps and existing building footprints stay intact.
	var apron:MeshInstance3D=world.block(world,Vector3(133,-.094,106.5),Vector3(74,.212,29),Color("ad9f8b"),true)
	apron.get_child(0).set_meta("terrain_kind","sidewalk")
	var identities:Array=[
		{"name":"CORNER MARKET","accent":Color("ae543b"),"body":Color("bba88c")},
		{"name":"SPIN CYCLE","accent":Color("3d817d"),"body":Color("ab7863")},
		{"name":"STAR BARBER","accent":Color("6a39a0"),"body":Color("c4b48d")},
		{"name":"PAWS & PARCELS","accent":Color("b58b35"),"body":Color("8b9d9a")}]
	for i in 4:
		var info:Dictionary=identities[i]
		world.building(Vector3(110+i*16,0,109),Vector3(11,8+i*2,13),info.body,info)
		var root:Node3D=world.cutaway_buildings.back().root;shops.append(root)
		var kit:=Kit.new();kit.begin()
		# Index the existing facade and its new decorations together; cutaways
		# retain their own root, and their solid collider remains independent.
		for child in root.get_children():
			if child is MeshInstance3D and child.material_override==world.facade_material:
				kit.append(child.mesh,child.position,Color.WHITE,child.rotation,true);child.queue_free()
		for side in [-1,1]:
			kit.box(Vector3(side*5.25,2,-6.62),Vector3(.16,3.9,.18),Kit.INK)
			kit.box(Vector3(side*5.1,2,-6.64),Vector3(.12,3.7,.18),Kit.CREAM)
		# Window displays communicate each shop without new interactions.
		if i==0:
			for n in 5:
				kit.box(Vector3(-3.8+n*.6,1.12,-6.72),Vector3(.45,.45,.2),Color("8ca451") if n%2 else Color("d98b4b"))
		elif i==1:
			for x in [-3.5,2.7]:
				kit.cylinder(Vector3(x,1.55,-6.76),.66,.12,Kit.CREAM,-1,Vector3(PI/2,0,0))
				kit.cylinder(Vector3(x,1.55,-6.85),.48,.08,Kit.INK,-1,Vector3(PI/2,0,0))
				kit.cylinder(Vector3(x,1.55,-6.91),.34,.04,Color("78adb4"),-1,Vector3(PI/2,0,0))
		elif i==2:
			for n in 8:kit.cylinder(Vector3(-4.4,.8+n*.25,-6.8),.18,.25,Kit.CREAM if n%2 else Color("ae543b"))
		else:
			kit.cylinder(Vector3(-3,1.5,-6.82),.36,.07,Kit.GOLD,-1,Vector3(PI/2,0,0))
			for n in 3:kit.cylinder(Vector3(-3.5+n*.48,2,-6.82),.16,.07,Kit.GOLD,-1,Vector3(PI/2,0,0))
		# Restrained roof detail breaks repetition without increasing world bounds.
		var roof_height:float=8+i*2+.6
		if i%2==0:
			for x in [-2,2]:
				kit.box(Vector3(x,roof_height,-1),Vector3(2.8,.18,3),Kit.INK)
				kit.box(Vector3(x,roof_height+.13,-1),Vector3(2.5,.08,2.7),Color("456d7b"))
		else:
			kit.cylinder(Vector3(2,roof_height+.7,1),.9,1.5,Kit.INK)
			kit.cylinder(Vector3(2,roof_height+.72,1),.82,1.35,info.accent)
		kit.finish(root,world.facade_material)
	# Low opposite frontage is visible ahead of the production camera. It sits
	# inside the road loop, north of the optional ramp lane and its bypass.
	var north_apron:MeshInstance3D=world.block(world,Vector3(97,-.094,62.5),Vector3(39,.212,19),Color("b6a78d"),true)
	north_apron.get_child(0).set_meta("terrain_kind","sidewalk")
	for i in 2:
		var identity:Dictionary={"name":"NORTH SIDE DELI" if i==0 else "LOST & FOUND","accent":Color("3d817d") if i==0 else Color("6a39a0"),"front_only":true}
		world.building(Vector3(87+i*17,0,61),Vector3(13,5+i,10),Color("c4ad85") if i==0 else Color("b66b54"),identity)
		var root:Node3D=world.cutaway_buildings.back().root;shops.append(root)
		var facade:=Kit.new();facade.begin()
		for child in root.get_children():
			if child is MeshInstance3D and child.material_override==world.facade_material:
				facade.append(child.mesh,child.position,Color.WHITE,child.rotation,true);child.queue_free()
		for x in [-4,4]:facade.planter(Vector3(x,5.7+i,0),identity.accent,i==0)
		facade.finish(root,world.facade_material)
	# Small corner newsstand closes the empty roadside gap; its low roof keeps
	# the bend readable and its frontage stays outside the 14 m road corridor.
	var corner:MeshInstance3D=world.block(world,Vector3(139,-.094,88),Vector3(22,.212,8),Color("ad9f8b"),true)
	corner.get_child(0).set_meta("terrain_kind","sidewalk")
	world.building(Vector3(139,0,88),Vector3(6,3.8,5),Color("8b9d9a"),{"name":"PARCEL NEWS","accent":Color("b58b35"),"front_only":true})
	var corner_root:Node3D=world.cutaway_buildings.back().root;shops.append(corner_root)
	var corner_kit:=Kit.new();corner_kit.begin()
	for child in corner_root.get_children():
		if child is MeshInstance3D and child.material_override==world.facade_material:
			corner_kit.append(child.mesh,child.position,Color.WHITE,child.rotation,true);child.queue_free()
	corner_kit.finish(corner_root,world.facade_material)
	# The shared bevel solver makes the frontage a real walkable surface.
	world.streets.walkway(Vector3(103,0,100),Vector3(165,0,100),2.4,"winding")
	world.streets.walkway(Vector3(79,0,68),Vector3(115,0,68),2.4,"winding");world.streets.finish()
	var kit:=Kit.new();kit.begin()
	for index in range(first_box,world.boxes.size()):
		var box:MeshInstance3D=world.boxes[index]
		kit.append(box.mesh,box.position,box.material_override.get_shader_parameter("base_color"),box.rotation)
		for child in box.get_children():
			if child is StaticBody3D:child.reparent(world,true)
		box.queue_free()
	world.boxes.resize(first_box)
	# Shop gaps and pavement edges, outside the delivery and walking corridors.
	for x in [117.8,133.8,149.8,165.8]:kit.planter(Vector3(x,.012,101.7),Color("b66b54"),true)
	for x in [119,151]:kit.lamp(Vector3(x,.012,96))
	kit.bench(Vector3(135,.012,96));kit.mailbox(Vector3(163,.012,96))
	kit.vending(Vector3(120,.012,101.7),Color("3d817d"))
	for x in [79,96,114]:kit.planter(Vector3(x,.012,66.8),Color("b66b54"),true)
	kit.bench(Vector3(98,.16,68));kit.mailbox(Vector3(112,.16,68))
	kit.planter(Vector3(133,.012,90.5),Color("b66b54"),true)
	kit.vending(Vector3(145,.012,90),Color("6a39a0"))
	for n in 3:
		kit.box(Vector3(107+n*.85,.4,101.7),Vector3(.7,.75,.7),Color("936341"))
		kit.box(Vector3(107+n*.85,.8,101.7),Vector3(.64,.08,.64),Color("8ca451"))
	for x in range(98,170,3):kit.box(Vector3(x,.017,117.5),Vector3(.025,.008,6),Color("958976"))
	for x in range(104,166,2):kit.box(Vector3(x,.164,100),Vector3(.025,.008,1.7),Color("a99b87"))
	# A service court replaces leftover lawn with useful-looking urban space.
	for x in [119,135,151]:
		kit.box(Vector3(x,.017,117.4),Vector3(3.5,.008,.1),Kit.CREAM)
		kit.box(Vector3(x-1.75,.017,119),Vector3(.1,.008,3.2),Kit.CREAM)
	kit.finish(self,world.facade_material)
	assets={"existing_buildings_dressed":4,"low_opposite_shops":2,"corner_newsstand":1,"street_planters":8,"roof_planters":4,"lamps":2,"benches":2,"mailboxes":2,"vending_machines":2,"produce_crates":3,"flush_aprons":3,"frontage_walks":2}
func render_stats() -> Dictionary:
	var result:Dictionary={"meshes":0,"source_vertices":0,"stored_vertices":0}
	for root in [self]+shops:
		for child in root.get_children():
			if child is MeshInstance3D and child.has_meta("stored_vertices"):
				result.meshes+=1;result.source_vertices+=int(child.get_meta("source_vertices"));result.stored_vertices+=int(child.get_meta("stored_vertices"))
	return result
