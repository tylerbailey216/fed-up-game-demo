extends Node3D
## Nonhumanoid crawling monster: a new silhouette, not a scaled-up civilian.
var gem:Node3D
var tendrils:Array[Node3D]=[]
var clock:=0.0
var contained:=false
func _ready() -> void:
	var m:=preload("res://scripts/fleet_models.gd").new();m.art=preload("res://scripts/fleet_art_style.gd").new();m.root=self
	var purple:=Color("9553b8");var pink:=Color("ec70c3");var cream:=Color("f4d78e")
	m.ball(Vector3(0,2.4,.3),Vector3(4.5,4.3,3.7),purple)
	m.ball(Vector3(0,1.05,-1.05),Vector3(5.3,1.5,3.5),purple)
	m.ball(Vector3(0,2.05,-1.75),Vector3(3.5,2.25,.5),Color("321331"))
	for side in [-1,1]:
		m.ball(Vector3(side*1.3,3.7,-1.3),Vector3(1.25,1.45,.65),Color("ffdb29"))
		m.ball(Vector3(side*1.3,3.75,-1.66),Vector3(.5,.85,.12),Color("171127"))
		m.ball(Vector3(side*1.2,3.97,-1.74),Vector3(.17,.24,.06),Color.WHITE)
		m.rod(Vector3(side*.9,4.2,0),Vector3(side*1.55,5.25,.15),.18,purple)
		m.ball(Vector3(side*1.55,5.25,.15),Vector3(.65,.65,.65),pink)
		for i in 4:
			var at:=Vector3(side*(1.2+i*.27),2.6-i*.35,.4+i*.25)
			m.ball(at,Vector3(.5,.45,.35),pink)
	for i in 6:
		var tooth:=CylinderMesh.new();tooth.top_radius=.22;tooth.bottom_radius=0;tooth.height=.7;tooth.radial_segments=6
		m.shape(tooth,Vector3(-1.35+i*.54,2.55,-2.0),cream)
		var lower:=CylinderMesh.new();lower.top_radius=0;lower.bottom_radius=.19;lower.height=.55;lower.radial_segments=6
		m.shape(lower,Vector3(-1.35+i*.54,1.25,-2.0),cream)
	for i in 5:m.ball(Vector3(0,4.15+i*.18,.25),Vector3(.45-i*.05,.32,.42-i*.045),pink)
	m.batch()
	for i in 6:
		var side:float=-1 if i%2==0 else 1
		var joint:=Node3D.new();add_child(joint);joint.position=Vector3(side*1.5,.7,(i/2.0-1)*1.1);tendrils.append(joint);m.root=joint
		m.rod(Vector3.ZERO,Vector3(side*1.6,.15,-.25),.3,purple)
		m.rod(Vector3(side*1.6,.15,-.25),Vector3(side*2.1,-.45,-1.0),.17,purple)
		m.ball(Vector3(side*2.1,-.45,-1.0),Vector3(.35,.35,.65),cream);m.batch()
	gem=Node3D.new();add_child(gem);gem.position=Vector3(-2.15,3.0,-.8);m.root=gem
	var stone:=SphereMesh.new();stone.radius=.48;stone.height=1.15;stone.radial_segments=5;stone.rings=2
	m.shape(stone,Vector3.ZERO,Color("ffdf53"));m.batch()
func _process(delta:float) -> void:
	clock+=delta
	for i in tendrils.size():tendrils[i].rotation.y=sin(clock*1.4+i)*(.04 if contained else .15)
	rotation.z=lerpf(rotation.z,.16 if contained else 0,1-exp(-3*delta))
