extends Control
## AR mode: the phone's camera fills the screen, the 3D layer (drones, blaster)
## rides on top of it, and the gyroscope aims. No ARCore anywhere - camera + gyro only.

const DRONE := preload("res://assets/models/drone.glb")
const BLASTER := preload("res://assets/models/emitter.glb")

const C_MINT := Color("#2fe3b6")
const C_TEXT := Color("#eaf1fb")
const C_DIM := Color(0.04, 0.07, 0.12, 0.62)

var _feed_rect: TextureRect
var _fb_rect: ColorRect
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
var _ammo_label: Label
var _hp := {}
var _score := 0
var _score_label: Label
var _wave_label: Label
var _laser: AudioStreamPlayer

func _ready() -> void:
	_camera_feed()
	_overlay_3d()
	_hud()
	_shot_arg()
	_selftest_arg()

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

	var forced_off := OS.get_cmdline_user_args().has("--no-camera")
	_fb_rect = fb
	if not forced_off and _attach_feed():
		fb.visible = false
	else:
		_camera_fallback(fb)

# turn the phone's feed into a texture; false when there is no usable camera
func _attach_feed() -> bool:
	CameraServer.set_monitoring_feeds(true)
	if CameraServer.get_feed_count() <= 0:
		return false
	var feed := CameraServer.get_feed(0)
	feed.feed_is_active = true
	var ct := CameraTexture.new()
	ct.camera_feed_id = 0
	ct.which_feed = CameraServer.FEED_RGBA_IMAGE
	_feed_rect.texture = ct
	_feed_ok = true
	return true

# no camera feed (permission refused, or a device without one): say why and give a way out
func _camera_fallback(_fb: ColorRect) -> void:
	# own layer above the 3D overlay, otherwise drones draw on top of the panel
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.04, 0.08, 0.55)
	layer.add_child(shade)
	var box := Panel.new()
	box.size = Vector2(700, 262)
	box.position = Vector2(290, 229)
	box.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.98), 16, Color(1, 1, 1, 0.12), 1))
	layer.add_child(box)

	var title := Label.new()
	title.text = "CAMERA NOT AVAILABLE"
	title.position = Vector2(24, 20)
	title.add_theme_font_override("font", LKUI.DISPLAY)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", C_TEXT)
	box.add_child(title)

	var body := Label.new()
	body.text = "This mode needs the phone's back camera.\nAllow camera access when the phone asks, then tap RETRY CAMERA.\nNo camera? Classic 3D plays the same game without it."
	body.position = Vector2(24, 62)
	body.size = Vector2(572, 90)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color("#b9c7d6"))
	box.add_child(body)

	var retry := LKUI.button("RETRY CAMERA", LKUI.C_MINT, false, "retry")
	retry.position = Vector2(24, 166)
	retry.size = Vector2(300, 72)
	retry.pressed.connect(func() -> void:
		if _attach_feed():
			_fb_rect.visible = false
			layer.queue_free())
	box.add_child(retry)

	var classic := LKUI.button("PLAY CLASSIC 3D", Color("#2a6fb0"), false, "classic")
	classic.position = Vector2(348, 166)
	classic.size = Vector2(320, 72)
	classic.pressed.connect(func() -> void: SceneRouter.go("classic_arena"))
	box.add_child(classic)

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
	e.ambient_light_energy = 1.15
	env.environment = e
	_world.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 28, 0)
	key.light_energy = 1.15
	_world.add_child(key)

	_cam = Camera3D.new()
	_cam.fov = 62
	_cam.position = Vector3(0, 1.55, 0)
	_world.add_child(_cam)

	# first-person blaster, held low-right
	var gun := BLASTER.instantiate() as Node3D
	gun.scale = Vector3(0.40, 0.40, 0.40)
	gun.position = Vector3(0.27, -0.185, -0.62)
	gun.rotation_degrees = Vector3(-94, 180, 0)
	_cam.add_child(gun)

	for p in [Vector3(-0.9, 1.1, -2.6), Vector3(0.9, 1.35, -3.2), Vector3(0.1, 0.95, -4.1)]:
		_add_drone(p)

	var view := SubViewportContainer.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(_world)
	add_child(view)

func _add_drone(p: Vector3) -> void:
	var d := DRONE.instantiate() as Node3D
	d.scale = Vector3(1.15, 1.15, 1.15)
	d.position = p
	_world.add_child(d)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.38
	shape.shape = sphere
	body.add_child(shape)
	d.add_child(body)
	_drones.append(d)
	_shadow_ring(_world, p)

func _spawn_wave() -> void:
	for d in _drones:
		d.queue_free()
	_drones.clear()
	_hp.clear()
	_ammo = _ammo_max
	if _ammo_label != null:
		_ammo_label.text = "%d/%d" % [_ammo, _ammo_max]
	if _gauge != null:
		_gauge.size = Vector2(16, 190)
	if _wave_label != null:
		_wave_label.text = "WAVE %d" % _wave
	for p in [Vector3(-0.9, 1.1, -2.6), Vector3(0.9, 1.35, -3.2), Vector3(0.1, 0.95, -4.1)]:
		_add_drone(p)

func _shadow_ring(parent: Node, p: Vector3) -> void:
	# soft ground ring under each drone so it reads as standing in the room
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.20
	torus.outer_radius = 0.26
	torus.rings = 28
	torus.ring_segments = 8
	mi.mesh = torus
	mi.position = Vector3(p.x, p.y - 0.52, p.z)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.18, 0.89, 0.72, 0.26)
	mi.material_override = mat
	parent.add_child(mi)
	var pool := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(0.55, 0.55)
	pool.mesh = disc
	pool.position = Vector3(p.x, p.y - 0.545, p.z)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0, 0, 0, 0.13)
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
	if ev is InputEventScreenTouch and ev.pressed:
		_fire()
		return
	if ev is InputEventMouseButton:
		_drag = ev.pressed
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and ev.position.y > 200.0:
			_fire()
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
	var pause := LKUI.square("", C_MINT, 96)
	pause.icon = LKUI.icon("pause")
	pause.add_theme_constant_override("icon_max_width", 40)
	pause.custom_minimum_size = Vector2(96, 88)
	pause.size = Vector2(96, 88)
	pause.position = Vector2(22, 18)
	pause.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn"))
	layer.add_child(pause)

	# score under pause
	var score := Label.new()
	score.text = str(_score)
	_score_label = score
	score.position = Vector2(132, 44)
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
	_wave_label = wl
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
	_gauge.position = Vector2(0, 0)
	_gauge.size = Vector2(16, 130)
	_gauge.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 8))
	track.add_child(_gauge)
	var ammo := Label.new()
	_ammo_label = ammo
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


# ------------------------------------------------------------------ fire / tag
func _fire() -> void:
	if _ammo <= 0:
		return
	_ammo -= 1
	if _ammo_label != null:
		_ammo_label.text = "%d/%d" % [_ammo, _ammo_max]
	if _gauge != null:
		_gauge.size = Vector2(16, 190.0 * float(_ammo) / float(_ammo_max))
	_play("res://assets/sfx/laser.wav")
	var hit := _raycast()
	if hit.is_empty():
		return
	var drone := hit.get("collider") as Node3D
	if drone == null:
		return
	# the ray hits the drone's collision body, so walk up to the drone itself
	var guard := 0
	while drone != null and not _drones.has(drone) and guard < 6:
		drone = drone.get_parent() as Node3D
		guard += 1
	if drone == null:
		return
	_burst(drone.global_position)
	_hp[drone] = int(_hp.get(drone, 100)) - 100
	if int(_hp[drone]) <= 0:
		_drones.erase(drone)
		drone.visible = false
		_score += 100
		if _score_label != null:
			_score_label.text = str(_score)
		_play("res://assets/sfx/hit.wav")
		if _drones.is_empty():
			_wave += 1
			_spawn_wave()

func _raycast() -> Dictionary:
	if _world == null or _cam == null:
		return {}
	var from := _cam.global_transform.origin
	var to := from + (-_cam.global_transform.basis.z) * 40.0
	var space := _cam.get_world_3d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))

func _burst(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.5
	p.one_shot = true
	p.emitting = true
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.10
	p.gravity = Vector3(0, -2.0, 0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	p.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#8cf9ec")
	p.material_override = m
	p.position = pos
	_world.add_child(p)

func _play(path: String) -> void:
	if _laser == null:
		_laser = AudioStreamPlayer.new()
		add_child(_laser)
	_laser.stream = load(path)
	_laser.play()

func _tag() -> void:
	var best: Node3D = null
	var bestd := 1e9
	for d in _drones:
		var dist: float = _cam.global_position.distance_to(d.global_position)
		if dist < bestd:
			bestd = dist
			best = d
	if best != null:
		_score += 50
		if _score_label != null:
			_score_label.text = str(_score)
		_burst(best.global_position)
		_play("res://assets/sfx/hit.wav")


func _selftest_arg() -> void:
	if not OS.get_cmdline_user_args().has("--selftest"):
		return
	await get_tree().create_timer(0.5).timeout
	var target: Node3D = _drones[0]
	var dir := (target.global_position - _cam.global_position).normalized()
	_yaw = atan2(-dir.x, -dir.z)
	_pitch = asin(clamp(dir.y, -1.0, 1.0))
	_cam.rotation = Vector3(_pitch, _yaw, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	print("SELFTEST aim target=%s cam=%s yaw=%.3f pitch=%.3f" % [target.global_position, _cam.global_position, _yaw, _pitch])
	var before := _drones.size()
	var ammo_before := _ammo
	_fire()
	await get_tree().process_frame
	var score_after_fire := _score
	_tag()
	await get_tree().process_frame
	var line := "SELFTEST drones_before=%d drones_after=%d ammo_before=%d ammo_after=%d score_after_fire=%d score_after_tag=%d" % [before, _drones.size(), ammo_before, _ammo, score_after_fire, _score]
	print(line)
	var wave_before := _wave
	var guard := 0
	while not _drones.is_empty() and guard < 12:
		var tgt: Node3D = _drones[0]
		var dir2 := (tgt.global_position - _cam.global_position).normalized()
		_cam.rotation = Vector3(asin(clamp(dir2.y, -1.0, 1.0)), atan2(-dir2.x, -dir2.z), 0)
		_ammo = max(_ammo, 1)
		_fire()
		await get_tree().process_frame
		guard += 1
	await get_tree().process_frame
	print("SELFTEST wave_before=%d wave_after=%d drones_now=%d ammo_now=%d score_now=%d" % [wave_before, _wave, _drones.size(), _ammo, _score])
	get_tree().quit()
