extends Node3D
## Dev view: the tag device alone, three angles, on a neutral backdrop, so the
## silhouette can be judged without the arena behind it.

const MODEL := preload("res://assets/models/emitter.glb")

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0d1626")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#cfe2f0")
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.62
	env.environment = e
	add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 34, 0)
	key.light_energy = 1.15
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -60, 0)
	fill.light_energy = 0.45
	add_child(fill)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 0.4, -0.9)
	rim.light_color = Color("#2fe3b6")
	rim.light_energy = 1.4
	rim.omni_range = 3.0
	add_child(rim)

	for i in 3:
		var holder := Node3D.new()
		holder.position = Vector3(-1.15 + float(i) * 1.15, 0.0, 0.0)
		holder.rotation_degrees = Vector3(0.0, [0.0, 45.0, 90.0][i], 0)
		add_child(holder)
		var m := MODEL.instantiate() as Node3D
		m.scale = Vector3(3.4, 3.4, 3.4)
		m.rotation_degrees = Vector3(-90, 0, 0)
		holder.add_child(m)

	var cam := Camera3D.new()
	cam.fov = 18
	cam.position = Vector3(0, 0.0, 6.50)
	cam.rotation_degrees = Vector3(0, 0, 0)
	add_child(cam)

	var ui := CanvasLayer.new()
	add_child(ui)
	var label := Label.new()
	label.text = "TAG DEVICE  ·  front  /  45 deg  /  side"
	label.position = Vector2(40, 34)
	label.add_theme_font_override("font", LKUI.DISPLAY)
	label.add_theme_font_size_override("font_size", 30)
	ui.add_child(label)

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			get_tree().quit()
