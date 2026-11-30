extends SceneTree
## Contact sheet of every winner close-up (bug.gd GLOATS) at a few moments:
##   xvfb-run -a godot --path . -s tools/gloat_sheet.gd -- OUT.png [STYLE...]
const Bug = preload("res://src/bug.gd")
const TIMES := [.4,1.3,2.9]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "gloats.png"
	var view := SubViewport.new(); view.size = Vector2i(400,300); view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_2X; root.add_child(view)
	var world := Node3D.new(); view.add_child(world)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("6f8f4a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("c8c0a8"); env.environment.ambient_light_energy = .6
	world.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-55,25,0); world.add_child(sun)
	var cam := Camera3D.new(); world.add_child(cam); cam.fov = 31
	var head := Vector3(0,.5,.3)
	cam.position = head+Vector3(0,1.25,2.9); cam.look_at(head+Vector3(0,.05,0)); cam.current = true
	var size := Vector2(view.size)
	var sheet := Image.create(int(size.x)*TIMES.size(),int(size.y)*Bug.GLOATS.size(),false,Image.FORMAT_RGB8)
	var only: Array = []
	for a in OS.get_cmdline_user_args().slice(1): only.append(int(a))
	if not only.is_empty(): sheet = Image.create(int(size.x)*TIMES.size(),int(size.y)*only.size(),false,Image.FORMAT_RGB8)
	var row := 0
	for style in Bug.GLOATS.size():
		if not only.is_empty() and style not in only: continue
		var bug: Node3D = Bug.new(); world.add_child(bug); bug.build(style % 4,Color.WHITE)
		bug.gloating = true; bug.gloat_style = style
		var t := 0.0
		for col in TIMES.size():
			while t < TIMES[col]: bug.animate(1.0/30,false,0.0,true); t += 1.0/30
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i(col*int(size.x),row*int(size.y)))
		print("gloat ",style," ",Bug.GLOATS[style])
		bug.free(); row += 1
	sheet.save_png(out)
	quit()
