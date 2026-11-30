extends SceneTree
## Actual geometry turnarounds and phase poses, rendered with the game materials.
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	root.size=Vector2i(960,800)
	var studio:=Node3D.new();root.add_child(studio)
	var environment:=WorldEnvironment.new();var settings:=Environment.new();settings.background_mode=Environment.BG_COLOR;settings.background_color=Color("242538");environment.environment=settings;studio.add_child(environment)
	var creature:=preload("res://scripts/alien_creature.gd").new();studio.add_child(creature)
	var camera:=Camera3D.new();camera.fov=36;studio.add_child(camera);camera.make_current()
	await process_frame;creature.set_process(false)
	var views={"front":Vector3(0,2,-5),"three-quarter":Vector3(3,2,-4),"side":Vector3(5,2,0),"rear":Vector3(0,2,5),"elevated":Vector3(2,5,-3),"underside":Vector3(1,-3,-4)}
	for key in views:
		camera.position=views[key];camera.look_at(Vector3(0,1,0));await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/alien-mesh-"+key+".png")
	creature.queue_free();creature=preload("res://scripts/alien_creature.gd").new();creature.juvenile=false;studio.add_child(creature);await process_frame;creature.set_process(false)
	for phase in 3:
		creature.set_phase(phase);creature._process(0);camera.position=Vector3(3,2,-4);camera.look_at(Vector3(0,1,0));await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/alien-mesh-phase-%d.png" % phase)
	creature.hide()
	var parcel:=preload("res://scripts/alien_parcel.gd").new();studio.add_child(parcel)
	for stage in 4:
		parcel.set_stage(stage);camera.position=Vector3(2,1.8,-3);camera.look_at(Vector3(0,.8,0));await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/alien-parcel-stage-%d.png" % stage)
	print("ALIEN ART REVIEW CAPTURED");quit()
