extends Node3D
## Black hex-shell egg matched to the December 6 hand drawing and family sheet.
var carton:Node3D
var shell:Node3D
var hatchling:Node3D
var crack_lines:Node3D
var stage:=0
var glow_color:=Color("cf65fa")
var fragments:Node3D
var open_carton:Node3D
func _ready() -> void:
	var m:=preload("res://scripts/fleet_models.gd").new();m.art=preload("res://scripts/fleet_art_style.gd").new()
	carton=Node3D.new();add_child(carton);m.root=carton
	m.box(Vector3(0,.48,0),Vector3(1.05,.95,.95),Color("d9a25b"))
	m.box(Vector3(0,.97,0),Vector3(.18,.025,.98),Color("f3d391"))
	for side in [-1,1]:
		m.box(Vector3(side*.54,.50,0),Vector3(.025,.55,.62),Color("ffd044"))
		m.ball(Vector3(side*.56,.52,0),Vector3(.02,.35,.31),Color("161127"))
		for z in [-.08,.08]:m.ball(Vector3(side*.58,.56,z),Vector3(.015,.09,.07),Color("ffd044"))
	m.brand(Vector3(0,.58,-.49),PI,.57);m.batch()
	var stamp:=Label3D.new();stamp.text="H-17 / TRANSIT";stamp.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf");stamp.font_size=24;stamp.pixel_size=.003;stamp.modulate=Color("23152f");stamp.position=Vector3(0,.19,-.51);stamp.rotation.y=PI;carton.add_child(stamp)
	open_carton=Node3D.new();add_child(open_carton);m.root=open_carton
	m.box(Vector3(0,.04,.6),Vector3(1.1,.07,1.0),Color("d9a25b"))
	for side in [-1,1]:
		m.box(Vector3(side*.53,.3,.6),Vector3(.04,.55,1.0),Color("d9a25b"))
		var flap:MeshInstance3D=m.box(Vector3(side*.77,.58,.6),Vector3(.5,.035,.95),Color("e6b975"));flap.rotation.z=side*.4
	m.box(Vector3(0,.3,1.08),Vector3(1.05,.55,.04),Color("d9a25b"));m.brand(Vector3(0,.25,.08),PI,.45);m.batch()
	shell=Node3D.new();add_child(shell);m.root=shell
	var core:=SphereMesh.new();core.radius=.58;core.height=1.16;core.radial_segments=12;core.rings=6
	m.shape(core,Vector3(0,.65,0),Color("171423"))
	for row in [-1,0,1]:
		for i in 6:
			var angle:float=i*TAU/6+(PI/6 if row!=0 else 0)
			var normal:=Vector3(cos(angle),row*.85,sin(angle)).normalized()
			hex_plate(m,Vector3(0,.65,0)+normal*.565,normal,.18,Color("352d47"))
			hex_plate(m,Vector3(0,.65,0)+normal*.582,normal,.135,glow_color)
	m.batch();crack_lines=Node3D.new();shell.add_child(crack_lines);m.root=crack_lines
	for side in [-1,1]:
		for i in 4:m.rod(Vector3(side*.10 if i%2==0 else side*.21,.44+i*.14,-.43),Vector3(side*.21 if i%2==0 else side*.10,.58+i*.14,-.42),.021,Color("23152f"))
	m.batch()
	fragments=Node3D.new();add_child(fragments);m.root=fragments
	for i in 7:
		var angle:float=i*TAU/7;var at:=Vector3(cos(angle)*1.15,.06,sin(angle))
		hex_plate(m,at,Vector3(.15,.9,.2).normalized(),.25,Color("171423"))
		hex_plate(m,at+Vector3.UP*.025,Vector3.UP,.12,glow_color)
	m.batch()
	hatchling=preload("res://scripts/alien_creature.gd").new();add_child(hatchling);set_stage(0)

func set_stage(value:int) -> void:
	stage=clampi(value,0,3)
	if not carton:return
	carton.visible=stage==0;shell.visible=stage>0;crack_lines.visible=false;hatchling.visible=false;fragments.visible=false
	open_carton.visible=stage>0

func hex_plate(m:RefCounted,at:Vector3,normal:Vector3,radius:float,tone:Color) -> void:
	var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=.025;mesh.radial_segments=6
	var part:MeshInstance3D=m.shape(mesh,at,tone);part.basis=Basis(Quaternion(Vector3.UP,normal))

func animate_reveal(seconds:float) -> void:
	shell.position.y=sin(minf(1,maxf(0,seconds-1.3))*PI*.5)*.3 if stage==1 else 0.0
	if stage==3:shell.position.y=.25+sin(seconds*2)*.04
	shell.rotation.z=sin(seconds*23)*.07 if stage==2 else 0.0
