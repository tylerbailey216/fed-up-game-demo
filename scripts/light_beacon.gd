extends Node3D
## A single reusable beam. Its bright footprint is also the contact area.
var beam:=MeshInstance3D.new()
var halo:=MeshInstance3D.new()
var pulse:=MeshInstance3D.new()
var sign:=Label3D.new()
var phase:=0.0
var radius:=2.35

func _ready() -> void:
	var cylinder:=CylinderMesh.new()
	cylinder.height=10
	cylinder.top_radius=.76
	cylinder.bottom_radius=1
	cylinder.cap_top=false
	cylinder.cap_bottom=false
	beam.mesh=cylinder
	beam.position.y=5
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
	render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
	uniform vec4 tint : source_color;
	void fragment(){
		float ray=pow(max(0.,cos(UV.x*87.9646)),12.);
		ALBEDO=tint.rgb;
		ALPHA=pow(UV.y,.9)*(.33+.36*ray);
	}"""
	var material:=ShaderMaterial.new()
	material.shader=shader
	beam.material_override=material
	add_child(beam)
	for ring in [halo,pulse]:
		var torus:=TorusMesh.new()
		torus.outer_radius=1
		torus.inner_radius=.92 if ring==halo else .79
		ring.mesh=torus
		ring.position.y=.24
		var glow:=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		ring.material_override=glow
		add_child(ring)
	for part in [beam,halo,pulse]:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.font=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	sign.font_size=56
	sign.pixel_size=.014
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.outline_size=14
	sign.outline_modulate=Color("10091d")
	sign.render_priority=90
	sign.position.y=5.2
	add_child(sign)
	set_color(Color("5cffff"))

func set_color(tone:Color) -> void:
	sign.modulate=tone
	beam.material_override.set_shader_parameter("tint",tone)
	halo.material_override.albedo_color=tone

func track(point:Vector3,at:Vector3,walking:bool,upgraded:bool,delta:float) -> bool:
	position=point
	sign.visible=at.distance_to(point)<36
	sign.no_depth_test=sign.visible
	if sign.visible:fit_label(sign,25)
	radius=3.25 if upgraded else 2.35
	var inside:=walking and absf(at.y-point.y)<1.4 and Vector2(at.x-point.x,at.z-point.z).length()<=radius
	if not inside:phase=fmod(phase+delta*.88,1.0)
	beam.scale=Vector3(radius,1,radius)
	halo.scale=beam.scale
	var wave:=.5-.5*cos(TAU*phase)
	pulse.scale=beam.scale*(.95 if inside else .65+.48*wave)
	pulse.material_override.albedo_color=Color(sign.modulate,.9 if inside else 1-.82*wave)
	return inside

static func fit_label(label:Label3D,pixels:float) -> void:
	var camera:=label.get_viewport().get_camera_3d()
	if not camera or camera.is_position_behind(label.global_position):return
	var pos:=label.global_position
	var projected:=camera.unproject_position(pos).distance_to(camera.unproject_position(pos+camera.global_basis.y))
	var scale_factor:=label.get_viewport().get_visible_rect().size.y/720.0
	label.pixel_size=clampf(pixels*clampf(scale_factor,1,1.35)/(maxf(projected,1)*label.font_size),.012,.064)
