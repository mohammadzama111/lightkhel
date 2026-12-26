extends Control
## LightKhel native menu. Every colour and size comes from the design tokens below,
## ported from the web prototype's theme/tokens.ts so both builds look the same.

const C_BG := Color("#070a14")
const C_SURFACE := Color("#0e1730")
const C_SURFACE2 := Color("#0b1226")
const C_LINE := Color("#22304d")
const C_TEXT := Color("#e8eefb")
const C_MUTED := Color("#93a4c2")
const C_MINT := Color("#2fe3b6")
const C_GOLD := Color("#f0b429")
const C_DANGER := Color("#ff5c5c")
const C_SOLO := Color("#ff8a3d")
const C_FFA := Color("#ff4d8d")
const C_TEAMS := Color("#8b5cf6")

var _tabs: Array = ["HOME", "BLASTERS", "STANDINGS", "STORE"]
var _active_tab := 0
var _tab_buttons: Array[Button] = []
var _bg_cam: Camera3D
var _bg_spin := 0.0
var _bg_drones: Array[Node3D] = []

const DRONE_MODEL := preload("res://assets/models/drone.glb")

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--arena":
			get_tree().call_deferred("change_scene_to_file", "res://scenes/arena.tscn")
			return
	_build()

func _build() -> void:
	_build_backdrop()

	# dark scrim so text stays readable over the live 3D arena behind it
	var scrim := ColorRect.new()
	scrim.color = Color(C_BG.r, C_BG.g, C_BG.b, 0.50)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	# vignette at the edges, mint haze at the top
	var top := ColorRect.new()
	top.color = Color(C_MINT.r, C_MINT.g, C_MINT.b, 0.06)
	top.size = Vector2(1280, 240)
	add_child(top)

	_build_topbar()
	_build_hero()
	_build_modes()
	_build_footer()
	_apply_shot_arg()

func _build_backdrop() -> void:
	# A live arena turning slowly behind the menu, so the home screen reads as a game
	# and not as a flat panel. Same palette as the arena scene.
	var world := Node3D.new()
	world.name = "Backdrop"
	add_child(world)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#05070f")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#25344f")
	e.ambient_light_energy = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color("#0a1226")
	e.fog_density = 0.02
	env.environment = e
	world.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.0
	sun.light_color = Color("#bcd8ff")
	world.add_child(sun)

	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mesh.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#0a1020")
	fmat.roughness = 0.85
	fmat.metallic = 0.1
	floor_mesh.material_override = fmat
	world.add_child(floor_mesh)

	# emissive grid lines, same trick the arena uses
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = C_MINT
	gmat.emission_enabled = true
	gmat.emission = C_MINT
	gmat.emission_energy_multiplier = 1.1
	var line := BoxMesh.new()
	line.size = Vector3(40, 0.012, 0.035)
	for i in range(-10, 11):
		for axis in 2:
			var li := MeshInstance3D.new()
			li.mesh = line
			li.material_override = gmat
			if axis == 0:
				li.position = Vector3(0, 0.01, float(i) * 2.0)
			else:
				li.position = Vector3(float(i) * 2.0, 0.01, 0)
				li.rotation_degrees = Vector3(0, 90, 0)
			world.add_child(li)

	# crates for depth
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#111b2e")
	cmat.roughness = 0.7
	for spot in [Vector3(-4.5, 0.6, -3.0), Vector3(3.8, 0.9, -4.2), Vector3(1.2, 0.5, -6.0), Vector3(-2.2, 0.7, -5.4)]:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 1.2, 1.2)
		box.mesh = bm
		box.material_override = cmat
		box.position = spot
		box.rotation_degrees = Vector3(0, float(randi() % 40), 0)
		world.add_child(box)

	# three drones drifting in a slow circle
	for i in 3:
		var d: Node3D = DRONE_MODEL.instantiate()
		d.scale = Vector3(1.15, 1.15, 1.15)
		world.add_child(d)
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ff4d8d")
		glow.light_energy = 1.1
		glow.omni_range = 3.0
		d.add_child(glow)
		d.position = _bg_spot(i)
		_bg_drones.append(d)

	_bg_cam = Camera3D.new()
	_bg_cam.fov = 62.0
	world.add_child(_bg_cam)
	_bg_cam.position = Vector3(0, 2.4, 8.5)
	_bg_cam.look_at(Vector3(0, 1.0, -6.0), Vector3.UP)

func _process(delta: float) -> void:
	if _bg_cam == null:
		return
	_bg_spin += delta
	var r := 9.0
	var ang := _bg_spin * 0.06
	_bg_cam.position = Vector3(sin(ang) * r, 2.4 + 0.2 * sin(_bg_spin * 0.4), cos(ang) * r)
	_bg_cam.look_at(Vector3(0, 1.0, -6.0), Vector3.UP)
	for i in _bg_drones.size():
		var d := _bg_drones[i]
		var base := _bg_spot(i)
		d.position = base + Vector3(0, 0.18 * sin(_bg_spin * 0.9 + float(i)), 0)
		d.rotation.y = _bg_spin * 0.5 + float(i)

func _bg_spot(i: int) -> Vector3:
	# two drones in the side margins, one further back over the floor
	match i:
		0: return Vector3(-7.0, 2.5, 0.5)
		1: return Vector3(7.0, 2.5, 0.5)
		_: return Vector3(0.0, 3.4, -9.0)

func _build_topbar() -> void:
	var bar := Panel.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, 72)
	bar.add_theme_stylebox_override("panel", _glass(C_SURFACE2, 0, C_LINE))
	add_child(bar)

	var logo := Label.new()
	logo.text = "LIGHTKHEL"
	logo.position = Vector2(28, 18)
	logo.add_theme_font_size_override("font_size", 26)
	logo.add_theme_color_override("font_color", C_TEXT)
	logo.pivot_offset = Vector2(0, 18)
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.86, 0.86)
	var intro := create_tween()
	intro.set_parallel(true)
	intro.tween_property(logo, "modulate:a", 1.0, 0.35)
	intro.tween_property(logo, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bar.add_child(logo)

	var ldot := Panel.new()
	ldot.position = Vector2(196, 22)
	ldot.size = Vector2(26, 26)
	ldot.add_theme_stylebox_override("panel", _box(C_MINT, 13))
	bar.add_child(ldot)

	var tabs := HBoxContainer.new()
	tabs.position = Vector2(250, 20)
	tabs.add_theme_constant_override("separation", 6)
	bar.add_child(tabs)
	for i in _tabs.size():
		var b := Button.new()
		b.text = _tabs[i]
		b.flat = true
		b.custom_minimum_size = Vector2(132, 34)
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", C_TEXT if i == _active_tab else C_MUTED)
		b.add_theme_color_override("font_hover_color", C_TEXT)
		if i == _active_tab:
			b.add_theme_stylebox_override("normal", _box(C_MINT.darkened(0.72), 8))
		b.pressed.connect(_on_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)

	var coin := Panel.new()
	coin.position = Vector2(1024, 18)
	coin.size = Vector2(148, 36)
	coin.add_theme_stylebox_override("panel", _box(C_SURFACE, 18, C_LINE, 1))
	bar.add_child(coin)
	var coin_lbl := Label.new()
	coin_lbl.text = "L  1,250"
	coin_lbl.position = Vector2(16, 8)
	coin_lbl.add_theme_font_size_override("font_size", 15)
	coin_lbl.add_theme_color_override("font_color", C_GOLD)
	coin.add_child(coin_lbl)

	var gear := Button.new()
	gear.text = "SETTINGS"
	gear.flat = true
	gear.position = Vector2(1186, 18)
	gear.custom_minimum_size = Vector2(78, 36)
	gear.add_theme_font_size_override("font_size", 12)
	gear.add_theme_color_override("font_color", C_MUTED)
	bar.add_child(gear)

func _build_hero() -> void:
	var t := Label.new()
	t.text = "LASER TAG"
	t.position = Vector2(0, 104)
	t.size = Vector2(1280, 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 34)
	t.add_theme_color_override("font_color", C_TEXT)
	add_child(t)

	var sub := Label.new()
	sub.text = "Aapka kamra, aapka arena."
	sub.position = Vector2(0, 150)
	sub.size = Vector2(1280, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", C_MUTED)
	add_child(sub)

func _build_modes() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(140, 206)
	row.size = Vector2(1000, 340)
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	var modes := [
		{"name": "SOLO", "sub": "Drone waves", "tag": "WAVE 1-20", "accent": C_SOLO},
		{"name": "FREE FOR ALL", "sub": "Up to 4 players", "tag": "ROOM CODE", "accent": C_FFA},
		{"name": "TEAMS", "sub": "Up to 6, 2 squads", "tag": "SQUAD", "accent": C_TEAMS},
	]
	for m in modes:
		row.add_child(_mode_card(m))

func _mode_card(m: Dictionary) -> Control:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(317, 340)
	card.add_theme_stylebox_override("panel", _glass(C_SURFACE, 18, C_LINE))

	var art := Panel.new()
	art.position = Vector2(14, 14)
	art.size = Vector2(289, 196)
	var a: Color = m["accent"]
	art.add_theme_stylebox_override("panel", _box(a.darkened(0.62), 14, a.darkened(0.25), 1))
	card.add_child(art)

	var tag := Label.new()
	tag.text = String(m["tag"])
	tag.position = Vector2(18, 16)
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", a.lightened(0.35))
	art.add_child(tag)

	var ring := Panel.new()
	ring.position = Vector2(196, 44)
	ring.size = Vector2(74, 74)
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(a.r, a.g, a.b, 0.16)
	rs.set_corner_radius_all(37)
	rs.border_color = Color(a.r, a.g, a.b, 0.75)
	rs.set_border_width_all(3)
	ring.add_theme_stylebox_override("panel", rs)
	art.add_child(ring)

	var dot := Panel.new()
	dot.position = Vector2(223, 71)
	dot.size = Vector2(20, 20)
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(a.r, a.g, a.b, 0.95)
	ds.set_corner_radius_all(10)
	dot.add_theme_stylebox_override("panel", ds)
	art.add_child(dot)

	var name_lbl := Label.new()
	name_lbl.text = String(m["name"])
	name_lbl.position = Vector2(14, 222)
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", C_TEXT)
	card.add_child(name_lbl)

	var sub := Label.new()
	sub.text = String(m["sub"])
	sub.position = Vector2(14, 254)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", C_MUTED)
	card.add_child(sub)

	var play := Button.new()
	play.text = "PLAY"
	play.position = Vector2(14, 288)
	play.custom_minimum_size = Vector2(289, 40)
	play.add_theme_font_size_override("font_size", 15)
	play.add_theme_stylebox_override("normal", _box(a.darkened(0.35), 12))
	play.add_theme_stylebox_override("hover", _box(a.darkened(0.2), 12))
	play.pivot_offset = Vector2(144, 20)
	play.button_down.connect(func() -> void:
		play.create_tween().tween_property(play, "scale", Vector2(0.97, 0.94), 0.06)
	)
	play.button_up.connect(func() -> void:
		play.create_tween().tween_property(play, "scale", Vector2.ONE, 0.10)
	)
	play.mouse_entered.connect(func() -> void:
		play.create_tween().tween_property(play, "modulate", Color(1.12, 1.12, 1.12), 0.08)
	)
	play.mouse_exited.connect(func() -> void:
		play.create_tween().tween_property(play, "modulate", Color.WHITE, 0.08)
	)
	play.pressed.connect(func() -> void:
		if String(m["name"]) == "SOLO":
			get_tree().change_scene_to_file("res://scenes/arena.tscn")
	)
	card.add_child(play)
	return card

func _build_footer() -> void:
	var f := Label.new()
	f.text = "Offline  •  armv7 + arm64  •  no ARCore needed"
	f.position = Vector2(0, 660)
	f.size = Vector2(1280, 22)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.add_theme_font_size_override("font_size", 12)
	f.add_theme_color_override("font_color", C_MUTED)
	add_child(f)

func _on_tab(i: int) -> void:
	_active_tab = i
	for k in _tab_buttons.size():
		var b := _tab_buttons[k]
		b.add_theme_color_override("font_color", C_TEXT if k == i else C_MUTED)
		if k == i:
			b.add_theme_stylebox_override("normal", _box(C_MINT.darkened(0.72), 8))
		else:
			b.remove_theme_stylebox_override("normal")

func _glass(col: Color, radius: int, border: Color) -> StyleBoxFlat:
	# translucent panel with a hairline edge and a soft drop shadow: the "glass" the
	# reference menu uses over its 3D background.
	var s := StyleBoxFlat.new()
	s.bg_color = Color(col.r, col.g, col.b, 0.72)
	s.set_corner_radius_all(radius)
	s.border_color = Color(border.r, border.g, border.b, 0.9)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 6)
	return s

func _box(col: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s

func _apply_shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(path)
			print("SHOT ", path)
			get_tree().quit()
