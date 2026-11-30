extends Node3D
## The supplied tan/purple spotted egg and suspicious FedUp shipping parcel.
var carton:Node3D
var shell:Node3D
var hatchling:Node3D
var crack_lines:Node3D
var stage:=0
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
	shell=Node3D.new();add_child(shell);m.root=shell
	m.ball(Vector3(0,.65,0),Vector3(.91,1.27,.91),Color("f1d89a"))
	for i in 15:
		var angle:float=i*2.399;var y:float=.26+(i%4)*.23;var radius:float=.42*sqrt(maxf(.1,1-pow((y-.65)/.65,2)))
		preload("res://scripts/alien_surface.gd").spot(m,Vector3(0,.65,0),Vector3(.455,.635,.455),Vector3(cos(angle)*radius,(y-.65)*.72,sin(angle)*radius),Vector2(.17,.24),Color("c95ac2"))
	m.batch();crack_lines=Node3D.new();shell.add_child(crack_lines);m.root=crack_lines
	for side in [-1,1]:
		for i in 4:m.rod(Vector3(side*.10 if i%2==0 else side*.21,.44+i*.14,-.43),Vector3(side*.21 if i%2==0 else side*.10,.58+i*.14,-.42),.021,Color("23152f"))
	m.batch()
	hatchling=preload("res://scripts/alien_creature.gd").new();add_child(hatchling);set_stage(0)

func set_stage(value:int) -> void:
	stage=clampi(value,0,3)
	if not carton:return
	carton.visible=stage==0;shell.visible=stage in [1,2];crack_lines.visible=stage==2;hatchling.visible=stage==3
