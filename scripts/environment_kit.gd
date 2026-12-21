extends RefCounted
## Reusable original FedUp scenery. One vertex-color mesh per visual group.
const INK=Color("262331")
const CREAM=Color("f3e3bf")
const GOLD=Color("ffd044")
var tool:SurfaceTool
var lights:Array[Vector3]=[]
var pieces:=0
var triangles:=0
func begin() -> void:
	tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
func append(mesh:Mesh,at:Vector3,tone:Color,rotation:=Vector3.ZERO,vertex_colors:=false) -> void:
	var basis:=Basis.from_euler(rotation)
	for surface in mesh.get_surface_count():
		var data:=mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var colors:=PackedColorArray()
		if vertex_colors and data[Mesh.ARRAY_COLOR]!=null:colors=data[Mesh.ARRAY_COLOR]
		var indices:=PackedInt32Array()
		if data[Mesh.ARRAY_INDEX]!=null:indices=data[Mesh.ARRAY_INDEX]
		var count:int=indices.size() if not indices.is_empty() else vertices.size()
		for i in count:
			var index:int=indices[i] if not indices.is_empty() else i
			tool.set_color(colors[index] if not colors.is_empty() else tone);tool.set_normal(basis*normals[index]);tool.add_vertex(at+basis*vertices[index])
		triangles+=count/3
	pieces+=1
func box(at:Vector3,dimensions:Vector3,tone:Color,rotation:=Vector3.ZERO) -> void:
	var mesh:=BoxMesh.new();mesh.size=dimensions;append(mesh,at,tone,rotation)
func cylinder(at:Vector3,radius:float,height:float,tone:Color,top:float=-1,rotation:=Vector3.ZERO) -> void:
	var mesh:=CylinderMesh.new();mesh.bottom_radius=radius;mesh.top_radius=radius if top<0 else top;mesh.height=height;mesh.radial_segments=10;mesh.rings=1
	append(mesh,at,tone,rotation)
func finish(parent:Node3D,material:Material) -> MeshInstance3D:
	# Share identical position/normal/colour vertices without changing triangles.
	tool.index()
	var visual:=MeshInstance3D.new();visual.mesh=tool.commit();visual.material_override=material
	visual.set_meta("source_vertices",triangles*3);visual.set_meta("stored_vertices",visual.mesh.surface_get_array_len(0))
	for point in lights:preload("res://scripts/street_moves.gd").register(parent,point,"lamp")
	if not lights.is_empty():
		visual.set_meta("lanterns",lights.duplicate())
		visual.add_to_group("shop_lantern")
	lights.clear()
	parent.add_child(visual);return visual
func planter(at:Vector3,tone:Color,flowers:=false) -> void:
	box(at+Vector3.UP*.28,Vector3(1.6,.56,.65),INK)
	box(at+Vector3.UP*.32,Vector3(1.48,.43,.58),tone)
	box(at+Vector3.UP*.57,Vector3(1.62,.1,.68),CREAM)
	for i in 4:
		var p:=at+Vector3(-.55+i*.36,.75,0)
		append(preload("res://scripts/foliage_mesh.gd").crown(.27,.52,7,2),p,Color("70884a"))
		if flowers:cylinder(p+Vector3.UP*.2,.13,.08,Color("d38cba") if i%2 else GOLD)
func bench(at:Vector3) -> void:
	for side in [-1,1]:box(at+Vector3(side*.72,.35,0),Vector3(.13,.7,.65),INK)
	for i in 3:box(at+Vector3(0,.7,-.24+i*.23),Vector3(1.9,.12,.17),Color("c59459"))
	for i in 2:box(at+Vector3(0,1.02+i*.22,-.32),Vector3(1.9,.16,.12),Color("c59459"))
func vending(at:Vector3,tone:Color) -> void:
	box(at+Vector3.UP*1.05,Vector3(1.15,2.1,.85),INK)
	box(at+Vector3(0,1.08,.025),Vector3(1.02,1.96,.83),tone)
	box(at+Vector3(-.16,1.38,.46),Vector3(.58,.94,.05),Color("294754"))
	for x in [-.3,0.0]:
		for y in [.12,.4,.68]:cylinder(at+Vector3(x,.96+y,.51),.095,.16,GOLD if x<0 else CREAM)
	box(at+Vector3(.35,1.28,.49),Vector3(.16,.35,.05),CREAM)
	box(at+Vector3(0,.42,.49),Vector3(.66,.22,.05),INK)
func table(at:Vector3,tone:Color) -> void:
	cylinder(at+Vector3.UP*.55,.09,1.1,INK)
	cylinder(at+Vector3.UP*1.13,.7,.14,INK)
	cylinder(at+Vector3.UP*1.22,.64,.06,tone)
	cylinder(at+Vector3(.1,1.36,0),.09,.2,CREAM)
	for x in [-1,1]:
		cylinder(at+Vector3(x*.95,.35,0),.05,.7,INK)
		cylinder(at+Vector3(x*.95,.75,0),.32,.12,tone)
func mailbox(at:Vector3) -> void:
	box(at+Vector3.UP*.5,Vector3(.14,1,.14),INK)
	box(at+Vector3.UP*1.22,Vector3(.8,.72,.65),INK)
	box(at+Vector3(0,1.25,.03),Vector3(.68,.57,.64),Color("6a39a0"))
	box(at+Vector3(0,1.36,.37),Vector3(.44,.08,.03),GOLD)
func shelter(at:Vector3) -> void:
	for x in [-1.7,1.7]:
		for z in [-.55,.55]:box(at+Vector3(x,1.35,z),Vector3(.1,2.7,.1),INK)
	box(at+Vector3(0,1.5,-.6),Vector3(3.5,1.5,.08),Color("6d9695"))
	box(at+Vector3(0,2.8,0),Vector3(4,.2,1.7),INK)
	box(at+Vector3(0,2.94,0),Vector3(3.8,.1,1.6),Color("6a39a0"))
	bench(at+Vector3(0,0,-.1))
func cart(at:Vector3) -> void:
	box(at+Vector3.UP*.7,Vector3(2.4,1.1,1.2),INK)
	box(at+Vector3(0,.8,.03),Vector3(2.25,.85,1.2),Color("3d817d"))
	box(at+Vector3.UP*1.33,Vector3(2.65,.18,1.4),CREAM)
	for x in [-1.1,1.1]:
		box(at+Vector3(x,2.05,-.45),Vector3(.09,1.5,.09),INK)
		cylinder(at+Vector3(x,.28,.25),.28,.16,INK,-1,Vector3(PI/2,0,0))
	for i in 8:box(at+Vector3(-1.22+i*.35,2.85,0),Vector3(.35,.17,1.65),CREAM if i%2 else Color("3d817d"))
	for x in [-.8,-.4,0]:cylinder(at+Vector3(x,1.5,0),.12,.24,CREAM)
func lamp(at:Vector3) -> void:
	lights.append(at+Vector3.UP*4.15)
	cylinder(at+Vector3.UP*.15,.3,.3,INK)
	cylinder(at+Vector3.UP*1.8,.07,3.6,INK)
	box(at+Vector3.UP*3.6,Vector3(.6,.75,.6),INK)
	box(at+Vector3.UP*3.6,Vector3(.44,.5,.44),Color("efd998"))
	cylinder(at+Vector3.UP*4.05,.46,.17,INK,.08)
