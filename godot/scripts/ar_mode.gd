extends Control
## AR mode: the phone's camera fills the screen, the 3D layer (drones, blaster)
## rides on top of it, and the gyroscope aims. No ARCore anywhere - camera + gyro only.

const DRONE := preload("res://assets/models/drone.glb")
const BLASTER := preload("res://assets/models/blaster.glb")

const C_MINT := Color("#2fe3b6")
const C_TEXT := Color("#eaf1fb")
const C_DIM := Color(0.04, 0.07, 0.12, 0.62)

var _feed_rect: TextureRect
var _feed_ok := false
var _world: SubViewport
var _cam: Camera3D
var _yaw := 0.0
var _pitch := 0.0
var _drag := false
var _drones: Array[Node3D] = []
var _t := 0.0
var _ammo := 30
var _ammo_max := 45
var _wave := 6
var _inventory := 2
var _gauge: Panel

func _ready() -> void:
	_camera_feed()
	_overlay_3d()
	_hud()
	_shot_arg()

# ------------------------------------------------------------------ camera feed
func _camera_feed() -> void:
	_feed_rect = TextureRect.new()
	_feed_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_feed_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feed_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_feed_rect)

	# fallback backdrop so the mode is readable before a feed exists
	var fb := ColorRect.new()
	fb.set_anchors_preset(Control.PRESET_FULL_RECT)
	fb.color = Color("#2a2f36")
	add_child(fb)
	move_child(fb, 0)

	if OS.get_name() == "Android":
		OS.request_permissions()

	if CameraServer.get_feed_count() > 0:
		var feed := CameraServer.get_feed(0)
		feed.feed_is_active = true
		var ct := CameraTexture.new()
		ct.camera_feed_id = 0
		ct.which_feed = CameraServer.FEED_RGBA_IMAGE
		_feed_rect.texture = ct
		_feed_ok = true
		fb.visible = false
	else:
		var note := Label.new()
		note.text = "CAMERA FEED - phone only"
		note.add_theme_font_override("font", LKUI.MEDIUM)
		note.add_theme_font_size_override("font_size", 18)
		note.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
		note.set_anchors_preset(Control.PRESET_CENTER)
		note.position -= Vector2(150, 10)
		fb.add_child(note)

# ------------------------------------------------------------------ 3D overlay
func _overlay_3d() -> void:
	_world = SubViewport.new()
	_world.size = Vector2i(1280, 720)
	_world.transparent_bg = true
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_2X
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#e8f1f8")
	e.ambient_light_energy = 2.2
	env.environment = e
	_world.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 28, 0)
	key.light_energy = 1.5
	_world.add_child(key)

	_cam = Camera3D.new()
	_cam.fov = 62
	_cam.position = Vector3(0, 1.55, 0)
	_world.add_child(_cam)

	# first-person blaster, held low-right
	var gun := BLASTER.instantiate() as Node3D
	gun.scale = Vector3(0.55, 0.55, 0.55)
	gun.position = Vector3(0.30, -0.26, -0.55)
	gun.rotation_degrees = Vector3(-4, 190, 0)
	_cam.add_child(gun)

	var spots := [Vector3(-0.9, 1.1, -2.6), Vector3(0.9, 1.35, -3.2), Vector3(0.1, 0.95, -4.1)]
	for p in spots:
		var d := DRONE.instantiate() as Node3D
		d.scale = Vector3(1.15, 1.15, 1.15)
		d.position = p
		_world.add_child(d)
		_drones.append(d)
		_shadow_ring(_world, p)

	var view := SubViewportContainer.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(_world)
	add_child(view)

func _shadow_ring(parent: Node, p: Vector3) -> void:
	# soft ground ring under each drone so it reads as standing in the room
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.42
	torus.rings = 28
	torus.ring_segments = 8
	mi.mesh = torus
	mi.position = Vector3(p.x, p.y - 0.62, p.z)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.18, 0.89, 0.72, 0.30)
	mi.material_override = mat
	parent.add_child(mi)
	var pool := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(0.8, 0.8)
	pool.mesh = disc
	pool.position = Vector3(p.x, p.y - 0.635, p.z)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0, 0, 0, 0.16)
	pool.material_override = pm
	parent.add_child(pool)

func _process(delta: float) -> void:
	_t += delta
	if _feed_ok or OS.get_name() == "Android":
		var g := Input.get_gyroscope()
		_yaw -= g.y * delta * 1.6
		_pitch = clamp(_pitch - g.x * delta * 1.6, -1.1, 1.1)
	if _cam != null:
		_cam.rotation = Vector3(_pitch, _yaw, 0)
	for i in _drones.size():
		var d := _drones[i]
		d.position.y += sin(_t * 1.4 + float(i)) * 0.0016
		d.rotate_y(delta * 0.5)

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		_drag = ev.pressed
	elif ev is InputEventMouseMotion and _drag:
		_yaw -= ev.relative.x * 0.004
		_pitch = clamp(_pitch - ev.relative.y * 0.004, -1.1, 1.1)

# ------------------------------------------------------------------ HUD
func _hud() -> void:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)

	# pause, top-left
	var pause := LKUI.square("II", C_MINT, 56)
	pause.position = Vector2(22, 18)
	pause.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"))
	layer.add_child(pause)

	# score under pause
	var score := Label.new()
	score.text = "170"
	score.position = Vector2(28, 84)
	score.add_theme_font_override("font", LKUI.DISPLAY)
	score.add_theme_font_size_override("font_size", 30)
	layer.add_child(score)

	# WAVE pill, top centre
	var pill := Panel.new()
	pill.position = Vector2(560, 18)
	pill.size = Vector2(160, 40)
	pill.add_theme_stylebox_override("panel", LKUI.box(C_DIM, 20, Color(1, 1, 1, 0.10), 1))
	layer.add_child(pill)
	var dot := Panel.new()
	dot.position = Vector2(14, 15)
	dot.size = Vector2(10, 10)
	dot.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 5))
	pill.add_child(dot)
	var wl := Label.new()
	wl.text = "WAVE %d" % _wave
	wl.position = Vector2(34, 9)
	wl.add_theme_font_override("font", LKUI.MEDIUM)
	wl.add_theme_font_size_override("font_size", 17)
	pill.add_child(wl)

	# inventory badge, left
	var badge := Panel.new()
	badge.position = Vector2(34, 430)
	badge.size = Vector2(76, 76)
	badge.add_theme_stylebox_override("panel", LKUI.box(C_DIM, 38, Color(1, 1, 1, 0.12), 1))
	layer.add_child(badge)
	var ring := Panel.new()
	ring.position = Vector2(22, 22)
	ring.size = Vector2(32, 32)
	ring.add_theme_stylebox_override("panel", LKUI.box(Color(0, 0, 0, 0), 16, C_MINT, 3))
	badge.add_child(ring)
	var core := Panel.new()
	core.position = Vector2(32, 32)
	core.size = Vector2(12, 12)
	core.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 6))
	badge.add_child(core)
	var cnt := Panel.new()
	cnt.position = Vector2(48, 4)
	cnt.size = Vector2(24, 24)
	cnt.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 12))
	badge.add_child(cnt)
	var cnl := Label.new()
	cnl.text = str(_inventory)
	cnl.position = Vector2(0, 3)
	cnl.size = Vector2(24, 18)
	cnl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cnl.add_theme_font_override("font", LKUI.MEDIUM)
	cnl.add_theme_font_size_override("font_size", 13)
	cnl.add_theme_color_override("font_color", Color("#06202a"))
	cnt.add_child(cnl)

	# ammo gauge, right edge
	var track := Panel.new()
	track.position = Vector2(1200, 110)
	track.size = Vector2(16, 190)
	track.add_theme_stylebox_override("panel", LKUI.box(Color(1, 1, 1, 0.16), 8))
	layer.add_child(track)
	_gauge = Panel.new()
	_gauge.position = Vector2(0, 60)
	_gauge.size = Vector2(16, 130)
	_gauge.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 8))
	track.add_child(_gauge)
	var ammo := Label.new()
	ammo.text = "%d/%d" % [_ammo, _ammo_max]
	ammo.position = Vector2(1120, 92)
	ammo.size = Vector2(72, 26)
	ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo.add_theme_font_override("font", LKUI.MEDIUM)
	ammo.add_theme_font_size_override("font_size", 20)
	layer.add_child(ammo)

	# AIM bottom-left, TAG bottom-right
	var aim := LKUI.button("AIM", C_MINT, true)
	aim.position = Vector2(48, 560)
	aim.custom_minimum_size = Vector2(124, 124)
	aim.size = Vector2(124, 124)
	aim.add_theme_stylebox_override("normal", LKUI.box(C_DIM, 62, Color(1, 1, 1, 0.18), 2))
	aim.add_theme_stylebox_override("hover", LKUI.box(Color(0.10, 0.42, 0.34, 0.85), 62, C_MINT, 2))
	aim.pivot_offset = Vector2(62, 62)
	layer.add_child(aim)

	var tag := LKUI.button("TAG", Color("#ff8a3d"), true)
	tag.position = Vector2(1092, 560)
	tag.custom_minimum_size = Vector2(124, 124)
	tag.size = Vector2(124, 124)
	tag.add_theme_stylebox_override("normal", LKUI.box(C_DIM, 62, Color(1, 1, 1, 0.18), 2))
	tag.add_theme_stylebox_override("hover", LKUI.box(Color(0.42, 0.22, 0.10, 0.85), 62, Color("#ff8a3d"), 2))
	tag.pivot_offset = Vector2(62, 62)
	layer.add_child(tag)

	# crosshair
	var ch := Panel.new()
	ch.position = Vector2(632, 352)
	ch.size = Vector2(16, 16)
	ch.add_theme_stylebox_override("panel", LKUI.box(Color(1, 1, 1, 0.85), 8))
	ch.modulate = Color(1, 1, 1, 0.55)
	layer.add_child(ch)
	var ch2 := Panel.new()
	ch2.position = Vector2(638, 358)
	ch2.size = Vector2(4, 4)
	ch2.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 2))
	layer.add_child(ch2)

func _shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			get_tree().quit()
