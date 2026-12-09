extends Node3D
## Phase 1 scenery only: existing road, target, camera and vehicle systems.
var world:Node3D
var assets:Dictionary={}
var visual_triangles:=0
var shops:Array[Node3D]=[]
const Kit=preload("res://scripts/environment_kit.gd")
func render_stats() -> Dictionary:
	var result:Dictionary={"meshes":0,"source_vertices":0,"stored_vertices":0}
	for root in [self]+shops:
		for child in root.get_children():
			if child is MeshInstance3D and child.has_meta("stored_vertices"):
				result.meshes+=1;result.source_vertices+=int(child.get_meta("source_vertices"));result.stored_vertices+=int(child.get_meta("stored_vertices"))
	return result
func paved_patch(at:Vector3,size:Vector3,tone:Color) -> void:
	# A 12 mm flush apron, outside the existing road deck. Explicit terrain
	# metadata keeps tire effects consistent with the visible paved surface.
	var slab:MeshInstance3D=world.block(world,at-Vector3.UP*.094,Vector3(size.x,.212,size.z),tone,true)
	slab.get_child(0).set_meta("terrain_kind","sidewalk")
func label(parent:Node3D,at:Vector3,value:String,px:=40) -> void:
	var text:=Label3D.new();text.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf");text.text=value;text.font_size=px;text.pixel_size=.01;text.position=at;text.modulate=Kit.CREAM;text.outline_modulate=Kit.INK;text.outline_size=8;parent.add_child(text)
func _ready() -> void:
	name="MarketRowVisuals"
	var first_box:int=world.boxes.size()
	# Replace the surplus lawn within this block, not the rest of the map.
	# The pullout deck occupies z=28..42 and ends at x=172; keep it intact.
	paved_patch(Vector3(167.5,0,18),Vector3(39,0,20),Color("b1a38e"))
	paved_patch(Vector3(167.5,0,51),Vector3(39,0,18),Color("a99e8a"))
	paved_patch(Vector3(179.5,0,35),Vector3(15,0,14),Color("999390"))
	var identities:Array=[{"name":"PARCEL & POST","accent":Color("6a39a0"),"body":Color("d2b58e"),"height":6.0,"motto":"NO TELEPORTING"},{"name":"ORBIT COFFEE","accent":Color("3d817d"),"body":Color("b66b54"),"height":7.0,"motto":"HUMAN & OTHERWISE"},{"name":"QUICK FIX","accent":Color("b58b35"),"body":Color("8b9d9a"),"height":5.5,"motto":"MOSTLY REPAIRED"}]
	for i in 3:
		var info:Dictionary=identities[i];var x:float=153+i*11
		info.front_only=true
		world.building(Vector3(x,0,18.9),Vector3(10,info.height,12),info.body,info)
		var root:Node3D=world.cutaway_buildings.back().root;shops.append(root)
		root.set_meta("urban_frontage",Vector3(x,0,24.9))
		var kit:=Kit.new();kit.begin()
		# Keep one render mesh per shop, still under its own cutaway root.
		for child in root.get_children():
			if child is MeshInstance3D and child.material_override==world.facade_material:
				kit.append(child.mesh,child.position,Color.WHITE,child.rotation,true)
				child.queue_free()
		# Window merchandise stays with the facade cutaway; no new collider.
		for j in 5:
			kit.box(Vector3(-3.7+j*.65,1.2,6.28),Vector3(.46,.5+float(j%2)*.25,.3),Kit.GOLD if i==0 else (Kit.CREAM if i==1 else Color("6a39a0")))
		kit.box(Vector3(0,4.6,6.15),Vector3(8,.56,.16),Kit.INK)
		label(root,Vector3(0,4.6,6.26),info.motto,35)
		for j in [-1,1]:
			kit.box(Vector3(j*4.75,2,6.2),Vector3(.16,4,.22),Kit.INK)
			kit.box(Vector3(j*4.6,2,6.22),Vector3(.12,3.8,.22),Kit.CREAM)
		if i==1:
			kit.cylinder(Vector3(0,info.height+.7,0),.9,1.2,Kit.INK)
			kit.cylinder(Vector3(0,info.height+.74,.04),.82,1.1,Kit.CREAM)
			kit.cylinder(Vector3(0,info.height+1.31,.04),.69,.06,Color("65503a"))
			kit.box(Vector3(1,info.height+.8,0),Vector3(.6,.6,.18),Kit.INK)
		else:
			kit.planter(Vector3(-2,info.height+.35,0),info.accent,true)
			kit.planter(Vector3(2,info.height+.35,0),info.accent,false)
		kit.finish(root,world.facade_material);visual_triangles+=kit.triangles
	assets["storefronts"]=3
	# Extend the existing footway using the same raised/beveled surface solver.
	world.streets.walkway(Vector3(165,0,26),Vector3(181,0,26),3.4,"winding");world.streets.finish()
	# A small pavement terrace grounds the cafe/bus pocket. It uses the
	# existing shallow bevel/collision geometry, entirely outside the road.
	world.streets.raised(Vector3(148,0,47.4),Vector3(180,0,47.4),5.4,Color("bba88c"));world.streets.finish()
	var kit:=Kit.new();kit.begin()
	# Batch only this block's static base trim and apron colours. Preserve every
	# collider and its terrain/cutaway metadata independently of the visuals.
	for index in range(first_box,world.boxes.size()):
		var box:MeshInstance3D=world.boxes[index]
		kit.append(box.mesh,box.position,box.material_override.get_shader_parameter("base_color"),box.rotation)
		for child in box.get_children():
			if child is StaticBody3D:child.reparent(world,true)
		box.queue_free()
	world.boxes.resize(first_box)
	for x in [148.8,158.7,169.6,180.5]:kit.planter(Vector3(x,.17,25),Color("b66b54"),true)
	kit.mailbox(Vector3(150,.17,25))
	kit.vending(Vector3(177,.17,24.8),Color("6a39a0"))
	kit.vending(Vector3(178.3,.17,24.8),Color("3d817d"))
	kit.lamp(Vector3(148,.17,25));kit.lamp(Vector3(180,.17,25))
	kit.cart(Vector3(151,.17,46))
	kit.table(Vector3(156,.17,46.8),Color("3d817d"));kit.table(Vector3(160,.17,46.8),Color("b58b35"))
	kit.shelter(Vector3(168,.17,46.5))
	kit.planter(Vector3(164,.17,47.7),Color("6a39a0"),true)
	kit.planter(Vector3(173,.17,47.7),Color("6a39a0"),false)
	kit.bench(Vector3(175,.17,46))
	for x in range(150,179,3):
		kit.planter(Vector3(x,.022,51),Color("b66b54"),x%2==0)
	# Quiet paving joints and a rear service strip give the apron human scale.
	for x in range(149,187,3):
		kit.box(Vector3(x,.017,56),Vector3(.025,.008,7.5),Color("918674"))
	kit.box(Vector3(167.5,.017,59),Vector3(38,.008,.035),Color("918674"))
	for x in range(149,180,2):
		for z in [45.5,47.4,49.3]:
			kit.box(Vector3(x,.166,z),Vector3(1.86,.008,1.76),Color("c8b89d") if x%4==1 else Color("bcae94"))
	# Fine paving accents are purely visual and confined to the existing walk.
	for x in range(148,180,2):kit.box(Vector3(x,.164,26.5),Vector3(.035,.008,1.65),Color("a99b87"))
	kit.finish(self,world.facade_material);visual_triangles+=kit.triangles
	label(self,Vector3(151,2.45,46.9),"ORBIT TO GO",36)
	label(self,Vector3(168,2.96,47.4),"MARKET ROW / BUS",32)
	assets.merge({"planters":20,"benches":2,"vending_machines":2,"mailbox":1,"lamps":2,"coffee_cart":1,"cafe_tables":2,"bus_shelter":1,"paved_terrace":1,"flush_urban_aprons":3})
func arrange_people(game:Node) -> void:
	# Reuse two humans and two aliens already in the population; no new NPCs.
	var routes:Array[Array]=[[Vector3(151,0,26.6),Vector3(155,0,26.6)],[Vector3(161,0,26.6),Vector3(170,0,26.6)],[Vector3(151,0,43.6),Vector3(157,0,43.6)],[Vector3(165,0,43.6),Vector3(169,0,43.6)]]
	var indices:Array[int]=[0,3,game.city_life.citizens.size()-4,game.city_life.citizens.size()-3]
	for i in 4:
		var person:Node3D=game.city_life.citizens[indices[i]]
		person.route.assign(routes[i]);person.waypoint=1;person.position=routes[i][0]+Vector3.UP*.2;person.last_position=person.position
