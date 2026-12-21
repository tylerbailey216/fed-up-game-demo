extends RefCounted
## Shared additive artwork for the unshaded city. No per-lamp dynamic lights.
var halo:=StandardMaterial3D.new()
var pool:=StandardMaterial3D.new()
var beam:=StandardMaterial3D.new()
class Lantern extends Node3D:
	enum Condition { STEADY, OFF, DAMAGED, BROKEN, FLICKERING }
	var condition:=Condition.STEADY
	var radius:float
	func refresh(night:bool) -> void:
		visible=night and (condition==Condition.STEADY or (condition==Condition.FLICKERING and Time.get_ticks_msec()%700<390))
	func shelters(at:Vector3) -> bool:
		if condition!=Condition.STEADY or not is_visible_in_tree():return false
		var gap:=at-global_position
		return absf(gap.y)<1.6 and Vector2(gap.x,gap.z).length_squared()<=radius*radius

var lamps:Array[Lantern]=[]
var lit:=false
var headlight_sets:Array[Node3D]=[]
var traffic:Node
func in_light(at:Vector3) -> bool:
	if lit:
		for lamp in lamps:
			if is_instance_valid(lamp) and lamp.shelters(at):return true
	return false

var previous:=-1.0
var grade:=ShaderMaterial.new()

func texture(cone:bool) -> ImageTexture:
	var image:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var u:=(x-47.5)/47.5
			var v:=1.0-y/95.0
			var r:=Vector2(u,v*2-1).length()
			var strength:=pow(maxf(0,1-r),2.0)
			if cone:
				strength=(1-smoothstep(.12,1,absf(u)/(.15+.85*v)))*smoothstep(0,.07,v)*(1-smoothstep(.06,1,v))
			image.set_pixel(x,y,Color(1,1,1,strength))
	return ImageTexture.create_from_image(image)

func patch(parent:Node3D,at:Vector3,size:Vector2,material:StandardMaterial3D) -> MeshInstance3D:
	var light:=MeshInstance3D.new()
	var face:=QuadMesh.new()
	face.size=size
	light.mesh=face
	light.material_override=material
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position=at
	if material.billboard_mode==BaseMaterial3D.BILLBOARD_DISABLED:light.rotation.x=-PI/2
	light.visibility_range_end=95
	light.visibility_range_end_margin=10
	parent.add_child(light)
	return light

func lantern(parent:Node3D,at:Vector3,radius:float) -> void:
	var lamp:=Lantern.new()
	lamp.position=Vector3(at.x,.21,at.z)
	lamp.radius=radius*.29 # Diameter of the glow includes the faint outer feather.
	parent.add_child(lamp)
	lamps.append(lamp)
	patch(lamp,at-lamp.position,Vector2.ONE*4.0,halo)
	patch(lamp,Vector3.ZERO,Vector2.ONE*radius,pool)

func headlights(parent:Node3D,front:float,spread:float,height:float,length:float) -> void:
	var pair:=Node3D.new()
	pair.visible=false
	parent.add_child(pair)
	headlight_sets.append(pair)
	for side in [-1,1]:
		var lens:=Vector3(side*spread,height,front-.08)
		patch(pair,lens,Vector2.ONE*2.1,halo)
		patch(pair,Vector3(lens.x,.23,lens.z-length*.5),Vector2(5.0,length),beam)

func setup(game:Node) -> void:
	# Preserve warm highlights in the dark without changing HUD colours.
	var shader:=Shader.new()
	shader.code="""
		shader_type canvas_item;
		render_mode unshaded, blend_disabled;
		uniform float strength;
		uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
		void fragment() {
			vec3 rgb = texture(scene, SCREEN_UV).rgb;
			float bright = smoothstep(0.68, 1.0, max(rgb.r, rgb.g));
			float amount = COLOR.a * (1.0 - bright * 0.63 * strength);
			COLOR = vec4(mix(rgb, COLOR.rgb, amount), 1.0);
		}
	"""
	grade.shader=shader
	var radial:=texture(false)
	for mat:StandardMaterial3D in [halo,pool,beam]:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture=texture(true) if mat==beam else radial
	halo.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	for post in game.get_tree().get_nodes_in_group("road_lantern"):
		if game.is_ancestor_of(post):lantern(post,Vector3(6.25,9.4,0),15)
	# Signal lenses glow locally. They never cast a streetlight pool or shelter walkers.
	traffic=game.traffic
	var colors:={}
	for lamp in traffic.lamps:
		if not colors.has(lamp.state):
			var glow:StandardMaterial3D=halo.duplicate()
			glow.albedo_color=Color(traffic.SIGNAL_COLORS[lamp.state],.78)
			colors[lamp.state]=glow
		lamp.glow=patch(lamp.lens,Vector3(0,0,-.15),Vector2.ONE*1.45,colors[lamp.state])
		lamp.glow.hide()
	for shop in game.get_tree().get_nodes_in_group("shop_lantern"):
		if game.is_ancestor_of(shop):
			for point in shop.get_meta("lanterns"):lantern(shop,point-Vector3.UP*.5,9)
	for car in game.traffic.cars:
		headlights(car,-car.body_length*.5,car.body_width*.36,.77,8)
	if game.vehicle_id not in ["turkey","sleigh"]:
		var front:float={"semi":-2.9,"tank":-2.07}.get(game.vehicle_id,-2.475)
		headlights(game.van.body,front,.87,1.19,11)

func update(darkness:float,night:bool) -> void:
	if night!=lit:
		lit=night
		for pair in headlight_sets:
			if is_instance_valid(pair):pair.visible=night
		traffic.night_signals=night
		traffic.refresh_signal_lenses()
	for lamp in lamps:
		if is_instance_valid(lamp):lamp.refresh(night)
	if absf(previous-darkness)<.004:return
	previous=darkness
	grade.set_shader_parameter("strength",smoothstep(.45,1.0,darkness))
	halo.albedo_color=Color(1,.91,.62,.82+.18*darkness)
	pool.albedo_color=Color(1,.71,.29,.17+.76*darkness)
	beam.albedo_color=Color(1,.94,.71,.22+.62*darkness)
