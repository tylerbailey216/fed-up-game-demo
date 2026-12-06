extends Node3D
## Editable 360-degree mesh interpretation of the supplied Alien Egg Incident sheet.
var head:Node3D
var jaw:Node3D
var arms:Array[Node3D]=[]
var feet:Array[Node3D]=[]
var clock:=0.0
var phase:=0
var weak_point:Node3D
var maker:RefCounted
var juvenile:=true
var look_up:=0.0
const Surface=preload("res://scripts/alien_surface.gd")
const PURPLE=Color("9553b8")
const SPOT=Color("ec70c3")
const CREAM=Color("f4d78e")
const INK=Color("171127")

func _ready() -> void:
	maker=preload("res://scripts/fleet_models.gd").new();maker.art=preload("res://scripts/fleet_art_style.gd").new();maker.root=self
	var body_center:=Vector3(0,.71 if juvenile else .83,.12)
	var body_size:=Vector3(1.42,1.12,1.20) if juvenile else Vector3(1.58,1.55,1.30)
	maker.ball(body_center,body_size,PURPLE)
	for i in 5:maker.ball(Vector3(0,.33+i*(.135 if juvenile else .17),-.48),Vector3(.76-i*.065,.22,.19),CREAM)
	# A tapered, spotted tail with rounded dorsal knobs reads from rear/elevated views.
	maker.shape(tail_mesh(),Vector3.ZERO,PURPLE)
	for i in 6:
		maker.ball(Vector3(0,.80-i*.085,.53+i*.19),Vector3(.14,.17,.15),SPOT)
	for side in [-1,1]:
		for i in 9:
			Surface.spot(maker,body_center,body_size*.5,Vector3(side*.8,(i%3-1)*.38,sin(i*2.4)*.70),Vector2(.13,.18),SPOT if i%3 else Color("ef9868"))
		for i in 3:maker.ball(Vector3(side*.43,1.22+i*.14,.42),Vector3(.19,.22,.22),SPOT)
	maker.batch()
	weak_point=joint("ShoulderGem",Vector3(.78,1.05,-.02));maker.root=weak_point
	var gem:=SphereMesh.new();gem.radius=.23;gem.height=.52;gem.radial_segments=5;gem.rings=2
	maker.shape(gem,Vector3.ZERO,Color("ffd84b"));maker.batch();maker.root=self
	for side in [-1,1]:
		var arm:=joint("Arm",Vector3(side*.58,1.07,-.05));arms.append(arm);maker.root=arm
		maker.ball(Vector3(side*.13,-.24,-.13),Vector3(.48,.60,.49),PURPLE)
		maker.ball(Vector3(side*.21,-.48,-.23),Vector3(.55,.40,.48),PURPLE)
		for finger in 3:claw(Vector3(side*(.07+finger*.15),-.51,-.46))
		Surface.spot(maker,Vector3(side*.13,-.24,-.13),Vector3(.24,.30,.245),Vector3(side,.1,-.4),Vector2(.28,.23),SPOT);maker.batch()
		var foot:=joint("Foot",Vector3(side*.40,.30,.13));feet.append(foot);maker.root=foot
		maker.ball(Vector3(0,0,-.15),Vector3(.55,.51,.68),PURPLE)
		for toe in 3:claw(Vector3((toe-1)*.17,-.15,-.47))
		maker.batch()
	head=joint("Head",Vector3(0,1.18 if juvenile else 1.48,-.20));maker.root=head
	maker.ball(Vector3(0,.12,-.03),Vector3(1.45,.95,1.12),PURPLE)
	maker.ball(Vector3(0,-.10,-.55),Vector3(1.14,.58,.19),Color("321331"))
	maker.ball(Vector3(0,.10,-.56),Vector3(.86,.32,.24),PURPLE)
	for i in 4:maker.ball(Vector3(0,.59+i*.105,.11),Vector3(.19-i*.025,.17,.18-i*.02),SPOT)
	for side in [-1,1]:
		maker.ball(Vector3(side*.49,.36,-.46),Vector3(.57,.64,.29),Color("ffdb29"))
		maker.ball(Vector3(side*.49,.37,-.625),Vector3(.25,.39,.07),INK)
		maker.ball(Vector3(side*.46,.45,-.65),Vector3(.075,.10,.03),Color.WHITE)
		maker.rod(Vector3(side*.25,.57,.03),Vector3(side*.33,.78,.01),.065,PURPLE)
		maker.rod(Vector3(side*.33,.78,.01),Vector3(side*.49,.82,-.03),.060,PURPLE)
		maker.ball(Vector3(side*.52,.83,-.03),Vector3(.31,.31,.31),SPOT)
		maker.rod(Vector3(side*.50,.45,.28),Vector3(side*.73,.63,.33),.055,PURPLE)
		maker.ball(Vector3(side*.76,.65,.34),Vector3(.20,.20,.20),SPOT)
		maker.ball(Vector3(side*.23,.17,-.69),Vector3(.085,.07,.04),INK)
	for x in [-.39,-.13,.13,.39]:tooth(Vector3(x,.02,-.60),false)
	for direction in [Vector3(-.3,.9,-.5),Vector3(.2,1,.1),Vector3(.8,.4,.5)]:Surface.spot(maker,Vector3(0,.12,-.03),Vector3(.725,.475,.56),direction,Vector2(.17,.24),SPOT)
	maker.batch()
	jaw=Node3D.new();jaw.name="Jaw";head.add_child(jaw);jaw.position=Vector3(0,-.31,-.24);maker.root=jaw
	maker.ball(Vector3(0,0,-.17),Vector3(.93,.27,.64),PURPLE)
	maker.ball(Vector3(0,.09,-.26),Vector3(.47,.11,.36),Color("f27982"))
	for x in [-.32,0,.32]:tooth(Vector3(x,.14,-.47),true)
	maker.batch();maker=null

func joint(label:String,at:Vector3) -> Node3D:
	var pivot:=Node3D.new();pivot.name=label;pivot.position=at;add_child(pivot);return pivot

func tooth(at:Vector3,up:bool) -> void:
	var mesh:=CylinderMesh.new();mesh.top_radius=0 if up else .052;mesh.bottom_radius=.052 if up else 0;mesh.height=.13;mesh.radial_segments=8
	maker.shape(mesh,at,CREAM)

func claw(at:Vector3) -> void:
	maker.ball(at,Vector3(.13,.13,.17),CREAM)
	var cone:=CylinderMesh.new();cone.top_radius=0;cone.bottom_radius=.065;cone.height=.19;cone.radial_segments=8
	var tip:MeshInstance3D=maker.shape(cone,at+Vector3(0,-.025,-.12),CREAM);tip.rotation.x=-PI/2-.15

func tail_mesh() -> ArrayMesh:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 12:
		for side in 16:
			for at in [Vector2i(row,side),Vector2i(row+1,side),Vector2i(row+1,side+1),Vector2i(row,side),Vector2i(row+1,side+1),Vector2i(row,side+1)]:
				var t:float=at.x/12.0;var angle:float=at.y*TAU/16
				var center:=Vector3(0,.52-.35*t,.50+1.15*t)
				var radial:=Vector3(cos(angle)*(.33*(1-t)+.015),sin(angle)*(.26*(1-t)+.01),0)
				tool.set_normal(Vector3(cos(angle),sin(angle),.22).normalized());tool.add_vertex(center+radial)
	return tool.commit()

func _process(delta:float) -> void:
	clock+=delta
	# Actual jaw/head/limb joints; the drawn design is never stretched or warped.
	head.rotation=Vector3(look_up+sin(clock*1.5)*.045-.08*phase,sin(clock*.7)*.10,0)
	jaw.rotation.x=.12+sin(clock*2)*.06+.12*phase
	for i in arms.size():arms[i].rotation.z=sin(clock*1.4+i*PI)*.05
	for i in feet.size():feet[i].rotation.x=sin(clock*1.4+i*PI)*.025

func set_phase(value:int) -> void:
	phase=clampi(value,0,2)
	if weak_point:weak_point.visible=phase>0
	# Review poses for the future three-strike encounter; no combat registration.
	if is_instance_valid(head):head.rotation.x=-.10*phase
