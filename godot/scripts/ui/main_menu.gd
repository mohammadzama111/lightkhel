extends Control
## LightKhel native menu, rebuilt to match the reference layout: navy-blue stage with
## light streaks and a dusk city silhouette, a title band, and three tall illustrated
## mode cards. All art here is drawn in code - no image from the other game is used.

const C_STAGE_TOP := Color("#0e2140")
const C_STAGE_BOT := Color("#081428")
const C_BAND := Color("#12294c")
const C_CARD := Color("#0f1f3a")
const C_TEXT := Color("#eaf1fb")
const C_MUTED := Color("#9db0cc")
const C_MINT := Color("#2fe3b6")
const C_GOLD := Color("#f0b429")
const C_SOLO := Color("#ff8a3d")
const C_FFA := Color("#ff4d8d")
const C_TEAMS := Color("#8b5cf6")

var _tabs: Array = ["HOME", "BLASTERS", "STANDINGS", "STORE"]
var _active_tab := 0
var _tab_buttons: Array[Button] = []
var _underlines: Array[Panel] = []
var _cards: Array[Control] = []

func _ready() -> void:
	_enforce_touch_menu.call_deferred()
	if OS.get_cmdline_user_args().has("--buttons-test"):
		_menu_buttons_test.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a == "--arena":
			get_tree().call_deferred("change_scene_to_file", "res://scenes/gameplay/classic_arena.tscn")
			return
	_build()

func _build() -> void:
	_stage()
	var first_ui_child := get_child_count()
	_build_topbar()
	_build_titleband()
	_build_cards()
	_build_bottombar()
	_center_content(first_ui_child)
	_stagger()
	_apply_shot_arg()

func _center_content(from_index: int) -> void:
	# The design canvas is 1280 wide; on a wider phone (e.g. 844x390 landscape) the
	# stretch mode expands the canvas, so keep the UI block centred instead of
	# leaving all the extra room on the right.
	var vw := get_viewport_rect().size.x
	var dx := maxf(0.0, (vw - 1280.0) * 0.5)
	if dx <= 0.0:
		return
	for i in range(from_index, get_child_count()):
		var c := get_child(i)
		if c is Control:
			(c as Control).position.x += dx

# ---------------------------------------------------------------- background

func _stage() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = C_STAGE_BOT
	add_child(bg)

	var grad := TextureRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, C_STAGE_TOP)
	g.set_color(1, C_STAGE_BOT)
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.35, 1)
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(grad)

	# diagonal light streaks
	for i in 7:
		var s := ColorRect.new()
		s.color = Color(0.55, 0.75, 1.0, 0.045)
		s.size = Vector2(1600, 26 + i * 7)
		s.position = Vector2(-160 + i * 150, -60 + i * 96)
		s.rotation = deg_to_rad(-18)
		s.pivot_offset = s.size * 0.5
		add_child(s)

	# dusk city silhouette along the bottom
	var city := Node2D.new()
	add_child(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -20.0
	while x < 1300.0:
		var w := rng.randf_range(26.0, 62.0)
		var h := rng.randf_range(60.0, 190.0)
		var b := Polygon2D.new()
		b.color = Color(0.03, 0.07, 0.14, 0.92)
		b.polygon = PackedVector2Array([
			Vector2(x, 720), Vector2(x, 720 - h), Vector2(x + w, 720 - h), Vector2(x + w, 720)
		])
		city.add_child(b)
		# a few lit windows
		for wy in range(3):
			if rng.randf() < 0.6:
				var win := ColorRect.new()
				win.color = Color(1.0, 0.85, 0.55, 0.10)
				win.size = Vector2(4, 6)
				win.position = Vector2(x + 8 + rng.randf() * (w - 16), 720 - h + 14 + wy * 22)
				city.add_child(win)
		x += w + rng.randf_range(4.0, 14.0)

# ---------------------------------------------------------------- top bar

func _build_topbar() -> void:
	var bar := Panel.new()
	bar.size = Vector2(1280, 104)
	bar.add_theme_stylebox_override("panel", _flat(Color(0.04, 0.09, 0.18, 0.85), 0))
	add_child(bar)

	# hexagon emblem
	var hex := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i - 30.0)
		pts.append(Vector2(28 + cos(a) * 17, 31 + sin(a) * 17))
	hex.polygon = pts
	hex.color = C_MINT
	bar.add_child(hex)
	var hex_in := Polygon2D.new()
	var pts2 := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i - 30.0)
		pts2.append(Vector2(28 + cos(a) * 11, 31 + sin(a) * 11))
	hex_in.polygon = pts2
	hex_in.color = Color(0.04, 0.09, 0.18, 1.0)
	bar.add_child(hex_in)
	var lk := Label.new()
	lk.text = "L"
	lk.position = Vector2(20, 20)
	lk.add_theme_font_size_override("font_size", 15)
	lk.add_theme_color_override("font_color", C_MINT)
	bar.add_child(lk)

	var tabs := HBoxContainer.new()
	tabs.position = Vector2(120, 8)
	tabs.add_theme_constant_override("separation", 10)
	bar.add_child(tabs)
	for i in _tabs.size():
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(140, 96)
		tabs.add_child(holder)
		var b := Button.new()
		b.text = String(_tabs[i])
		b.icon = LKUI.icon(["home", "loadout", "leaderboard", "rewards"][i])
		b.add_theme_constant_override("icon_max_width", 30)
		b.add_theme_constant_override("h_separation", 8)
		b.flat = true
		b.position = Vector2(0, 4)
		b.custom_minimum_size = Vector2(140, 88)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", C_TEXT if i == 0 else C_MUTED)
		b.add_theme_color_override("font_hover_color", C_TEXT)
		b.pressed.connect(_on_tab.bind(i))
		holder.add_child(b)
		var ul := Panel.new()
		ul.position = Vector2(18, 94)
		ul.size = Vector2(104, 4)
		ul.add_theme_stylebox_override("panel", _flat(C_MINT, 2))
		ul.visible = i == 0
		holder.add_child(ul)
		_tab_buttons.append(b)
		_underlines.append(ul)

	var coin := Panel.new()
	coin.position = Vector2(888, 30)
	coin.size = Vector2(136, 56)
	coin.add_theme_stylebox_override("panel", _flat(Color(0.07, 0.14, 0.26, 0.95), 17, Color(0.25, 0.42, 0.66, 0.6), 1))
	bar.add_child(coin)
	var orb := Panel.new()
	orb.position = Vector2(12, 16)
	orb.size = Vector2(24, 24)
	orb.add_theme_stylebox_override("panel", _flat(Color(0.28, 0.62, 0.95, 1.0), 10))
	coin.add_child(orb)
	var cl := Label.new()
	cl.text = "1,250"
	cl.position = Vector2(44, 16)
	cl.add_theme_font_size_override("font_size", 18)
	cl.add_theme_color_override("font_color", C_TEXT)
	coin.add_child(cl)
	var plus := LKUI.square("", C_MINT, 96)
	plus.icon = LKUI.icon("plus")
	plus.add_theme_constant_override("icon_max_width", 34)
	plus.position = Vector2(1044, 8)
	plus.custom_minimum_size = Vector2(96, 96)
	plus.size = Vector2(96, 96)
	plus.set_meta("no_enforce", true)
	bar.add_child(plus)

	var gear := LKUI.square("", C_MINT, 96)
	gear.position = Vector2(1160, 8)
	gear.custom_minimum_size = Vector2(96, 96)
	gear.size = Vector2(96, 96)
	gear.set_meta("no_enforce", true)
	bar.add_child(gear)
	var gtex := TextureRect.new()
	gtex.texture = LKUI.icon("settings")
	gtex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gtex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gtex.set_anchors_preset(Control.PRESET_FULL_RECT)
	gtex.offset_left = 26
	gtex.offset_top = 26
	gtex.offset_right = -26
	gtex.offset_bottom = -26
	gtex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.add_child(gtex)

# ---------------------------------------------------------------- title band

func _build_titleband() -> void:
	var band := Panel.new()
	band.position = Vector2(40, 116)
	band.size = Vector2(1200, 118)
	band.add_theme_stylebox_override("panel", _band_style())
	add_child(band)

	var back := LKUI.square("", C_MINT, 60)
	back.icon = LKUI.icon("back")
	back.add_theme_constant_override("icon_max_width", 28)
	back.add_theme_stylebox_override("normal", LKUI.box(Color(0, 0, 0, 0), 14))
	back.add_theme_stylebox_override("hover", LKUI.box(Color(1, 1, 1, 0.10), 14))
	back.add_theme_stylebox_override("pressed", LKUI.box(Color(1, 1, 1, 0.16), 14))
	back.custom_minimum_size = Vector2(96, 88)
	back.size = Vector2(96, 88)
	back.set_meta("no_enforce", true)
	back.position = Vector2(2, 14)
	band.add_child(back)

	var title := Label.new()
	title.text = "LASER TAG"
	title.position = Vector2(112, 24)
	title.add_theme_font_override("font", LKUI.DISPLAY)
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", C_TEXT)
	band.add_child(title)

	var rule := Panel.new()
	rule.position = Vector2(88, 96)
	rule.size = Vector2(76, 4)
	rule.add_theme_stylebox_override("panel", _flat(C_MINT, 2))
	band.add_child(rule)

	var sub := Label.new()
	sub.text = "SOLO  •  FREE FOR ALL  •  TEAMS        Aapka kamra, aapka arena"
	sub.position = Vector2(180, 88)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", C_MUTED)
	band.add_child(sub)

# ---------------------------------------------------------------- mode cards

func _build_cards() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(42, 236)
	row.size = Vector2(1196, 352)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	# every playable mode from the brief, each one a real route
	var modes := [
		{"name": "SOLO", "sub": "Waves, offline", "accent": C_SOLO, "scene": "sunset", "route": "solo_match", "mode": "solo", "badge": "S"},
		{"name": "PRACTICE", "sub": "Guided tutorial", "accent": C_MINT, "scene": "classic", "route": "practice", "mode": "practice", "badge": "P"},
		{"name": "CLASSIC 3D", "sub": "No camera needed", "accent": C_FFA, "scene": "classic", "route": "classic_arena", "mode": "classic", "badge": "3D"},
		{"name": "CAMERA", "sub": "Targets in your room", "accent": C_TEAMS, "scene": "camera", "route": "camera_mode", "mode": "camera", "badge": "@"},
		{"name": "TIME ATTACK", "sub": "60s, best score", "accent": C_GOLD, "scene": "sunset", "route": "classic_arena", "mode": "time_challenge", "badge": "60"},
		{"name": "TEAM", "sub": "You + ally vs rivals", "accent": C_FFA, "scene": "team", "route": "classic_arena", "mode": "team", "badge": "T"},
	]
	for i in modes.size():
		row.add_child(_card(modes[i], i))

func _card(m: Dictionary, index: int) -> Control:
	var a: Color = m["accent"]
	var card := Panel.new()
	card.custom_minimum_size = Vector2(186, 340)
	card.add_theme_stylebox_override("panel", _flat(C_CARD, 16, Color(0.22, 0.38, 0.60, 0.55), 1))
	card.pivot_offset = Vector2(93, 170)
	card.rotation = deg_to_rad(-1.6 + 1.6 * float(index))

	var art := Panel.new()
	art.position = Vector2(12, 12)
	art.size = Vector2(162, 228)
	art.clip_contents = true
	art.add_theme_stylebox_override("panel", _flat(a.darkened(0.55), 12))
	card.add_child(art)

	# sky gradient, own palette per mode
	var sky := TextureRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	match String(m["scene"]):
		"sunset":
			g.set_color(0, Color("#ffb347")); g.set_color(1, Color("#7a2d18"))
		"classic":
			g.set_color(0, Color("#6fa8ff")); g.set_color(1, Color("#12203a"))
		"camera":
			g.set_color(0, Color("#b98cff")); g.set_color(1, Color("#1a1030"))
		"team":
			g.set_color(0, Color("#5b7cff")); g.set_color(1, Color("#150c33"))
		"dusk":
			g.set_color(0, Color("#ff6fa5")); g.set_color(1, Color("#3a1140"))
		_:
			g.set_color(0, Color("#5b7cff")); g.set_color(1, Color("#150c33"))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	sky.texture = gt
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	art.add_child(sky)
	var stage := _card_stage(String(m["scene"]))
	var view := SubViewportContainer.new()
	view.position = Vector2.ZERO
	view.size = Vector2(162, 228)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(stage)
	art.add_child(view)

	# mode mark in the scene
	var mark := Label.new()
	mark.text = String(m.get("badge", String(m["name"]).substr(0, 1)))
	mark.position = Vector2(16, 14)
	mark.add_theme_font_size_override("font_size", 26)
	mark.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	art.add_child(mark)

	var name_lbl := Label.new()
	name_lbl.text = String(m["name"])
	name_lbl.position = Vector2(12, 246)
	name_lbl.size = Vector2(162, 50)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 21)
	name_lbl.add_theme_color_override("font_color", C_TEXT)
	card.add_child(name_lbl)

	var sub := Label.new()
	sub.text = String(m["sub"])
	sub.position = Vector2(12, 298)
	sub.size = Vector2(162, 18)
	sub.clip_text = true
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", C_MUTED)
	card.add_child(sub)

	var bar := Panel.new()
	bar.position = Vector2(12, 322)
	bar.size = Vector2(162, 5)
	bar.add_theme_stylebox_override("panel", _flat(a, 3))
	card.add_child(bar)

	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_entered.connect(func() -> void:
		var tw := card.create_tween()
		tw.set_parallel(true)
		tw.tween_property(card, "position:y", -8.0, 0.14)
		tw.tween_property(card, "scale", Vector2(1.02, 1.02), 0.14)
	)
	card.mouse_exited.connect(func() -> void:
		var tw := card.create_tween()
		tw.set_parallel(true)
		tw.tween_property(card, "position:y", 0.0, 0.14)
		tw.tween_property(card, "scale", Vector2.ONE, 0.14)
	)
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var tw := card.create_tween()
			tw.tween_property(card, "scale", Vector2(0.97, 0.97), 0.06)
			tw.tween_property(card, "scale", Vector2.ONE, 0.10)
			await get_tree().create_timer(0.10).timeout
			if m.has("mode"):
				GameManager.current_mode = String(m["mode"])
			else:
				GameManager.current_mode = ""
			SceneRouter.go(String(m.get("route", "classic_arena")))
	)
	_cards.append(card)
	return card

func _build_bottombar() -> void:
	var strip := Panel.new()
	strip.position = Vector2(0, 618)
	strip.size = Vector2(1280, 102)
	strip.add_theme_stylebox_override("panel", _flat(Color(0.04, 0.09, 0.18, 0.88), 0))
	add_child(strip)
	var entries := [
		["PROFILE", "profile", "profile"], ["MISSIONS", "missions", "missions"],
		["REWARDS", "rewards", "rewards"], ["LOADOUT", "loadout", "loadout"],
		["GALLERY", "gallery", "gallery"], ["UPGRADE", "upgrade_lab", "upgrade"],
		["RANKS", "leaderboard", "leaderboard"], ["SETTINGS", "settings", "settings"],
		["HELP", "how_to_play", "howto"], ["CREDITS", "credits", "credits"],
		["LAN", "lan", "lan"], ["EXIT", "quit", "close"],
	]
	# one row of twelve: 100x88 each, icon above the label, thumb-sized on a phone
	var i := 0
	for e in entries:
		var b := LKUI.tile(String(e[0]), String(e[2]), C_MINT, Vector2(96, 88))
		b.custom_minimum_size = Vector2(96, 88)
		b.size = Vector2(96, 88)
		b.position = Vector2(20 + float(i) * 104.0, 6)
		var route := String(e[1])
		if route == "quit":
			b.pressed.connect(_confirm_exit)
		else:
			b.pressed.connect(func() -> void: SceneRouter.go(route))
		strip.add_child(b)
		i += 1

func _confirm_exit() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Leave the game?"
	dlg.dialog_text = "Close LightTag Lite?"
	dlg.ok_button_text = "Exit"
	add_child(dlg)
	dlg.confirmed.connect(func() -> void: get_tree().quit())
	dlg.popup_centered()

func _stagger() -> void:
	for i in _cards.size():
		var c := _cards[i]
		var start_y := c.position.y
		c.modulate.a = 0.0
		c.position.y = start_y + 26.0
		var tw := c.create_tween()
		tw.set_parallel(true)
		tw.tween_interval(0.06 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.22)
		tw.tween_property(c, "position:y", start_y, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- helpers

func _on_tab(i: int) -> void:
	match i:
		1:
			SceneRouter.go("upgrade_lab")
			return
		2:
			SceneRouter.go("leaderboard")
			return
		3:
			SceneRouter.go("loadout")
			return
	_active_tab = i
	for k in _tab_buttons.size():
		_tab_buttons[k].add_theme_color_override("font_color", C_TEXT if k == i else C_MUTED)
		_underlines[k].visible = k == i

func _band_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = C_BAND
	s.set_corner_radius_all(18)
	s.border_color = Color(0.28, 0.46, 0.72, 0.55)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 16
	s.shadow_offset = Vector2(0, 8)
	return s

func _flat(col: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s

func _apply_shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(0.8).timeout
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(path)
			print("SHOT ", path)
			get_tree().quit()


# ---------------------------------------------------------------- card 3D art
# Each mode card is a live 3D stage rendered into its own SubViewport: our own
# drone / blaster models over hill layers, so the art is ours and it moves.

const DRONE_MODEL := preload("res://assets/models/drone.glb")
const BLASTER_MODEL := preload("res://assets/models/emitter.glb")

func _card_stage(kind: String) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(321, 288)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.own_world_3d = true

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#eaf3fb")
	e.ambient_light_energy = 2.7
	env.environment = e
	vp.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, 34, 0)
	key.light_energy = 1.9
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8, 0, 0)
	fill.light_energy = 1.1
	vp.add_child(fill)

	var cam := Camera3D.new()
	cam.fov = 42
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.35, 3.1), Vector3(0, 0.05, 0), Vector3.UP)

	match kind:
		"sunset":
			_sun(vp, Vector3(-0.62, 0.62, -0.9), 0.34, Color("#ffd58a"))
			_ridge(vp, -0.55, -1.0, [0.30, 0.62, 0.40, 0.78, 0.52, 0.34, 0.66, 0.28], Color("#8a4a3a"))
			_ridge(vp, -0.30, -1.2, [0.20, 0.40, 0.26, 0.50, 0.34, 0.22, 0.44, 0.18], Color("#5c2b26"))
			_ridge(vp, 0.05, -1.4, [0.12, 0.24, 0.16, 0.30, 0.20, 0.13, 0.26, 0.10], Color("#2c1218"))
			var d := _fit(DRONE_MODEL.instantiate(), 1.25, Vector3(0.05, -0.02, 0.45), Vector3(8, 26, -10))
			vp.add_child(d)
			_rim(vp, Vector3(-1.2, 0.6, 1.2), Color("#ffb066"), 3.0)
		"classic":
			_ridge(vp, -0.5, -1.0, [0.26, 0.54, 0.34, 0.68, 0.44, 0.28, 0.58, 0.24], Color("#3f5a8a"))
			_ridge(vp, -0.2, -1.2, [0.16, 0.34, 0.22, 0.44, 0.28, 0.18, 0.38, 0.14], Color("#22314f"))
			var cd := _fit(DRONE_MODEL.instantiate(), 1.35, Vector3(0.0, 0.10, 0.5), Vector3(6, 24, -8))
			vp.add_child(cd)
			for cpos in [Vector3(-0.62, -0.42, 0.15), Vector3(0.55, -0.46, 0.0), Vector3(-0.05, -0.5, -0.35)]:
				var crate := MeshInstance3D.new()
				var cb := BoxMesh.new()
				cb.size = Vector3(0.34, 0.34, 0.34)
				crate.mesh = cb
				crate.position = cpos
				crate.rotation_degrees = Vector3(0, 18, 0)
				var cm := StandardMaterial3D.new()
				cm.albedo_color = Color("#20304f")
				cm.roughness = 0.7
				crate.material_override = cm
				vp.add_child(crate)
			_rim(vp, Vector3(-1.2, 0.5, 1.0), Color("#7fb2ff"), 3.2)
		"camera":
			_ridge(vp, -0.5, -1.1, [0.24, 0.50, 0.32, 0.62, 0.40, 0.26, 0.54, 0.22], Color("#4a3a7a"))
			_ridge(vp, -0.2, -1.3, [0.15, 0.32, 0.21, 0.42, 0.27, 0.17, 0.36, 0.13], Color("#241a45"))
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.42
			tm.outer_radius = 0.50
			tm.rings = 32
			tm.ring_segments = 10
			ring.mesh = tm
			ring.position = Vector3(0.0, 0.05, 0.15)
			var rm := StandardMaterial3D.new()
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rm.albedo_color = Color(0.18, 0.89, 0.72, 0.55)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ring.material_override = rm
			vp.add_child(ring)
			var cam_d := _fit(DRONE_MODEL.instantiate(), 1.05, Vector3(0.0, 0.02, 0.45), Vector3(4, 18, -6))
			vp.add_child(cam_d)
			_rim(vp, Vector3(-1.0, 0.4, 1.0), Color("#b98cff"), 3.0)
		"team":
			# two drones facing off: your ally and a rival
			_ridge(vp, -0.5, -1.1, [0.24, 0.50, 0.32, 0.62, 0.40, 0.26, 0.54, 0.22], Color("#4a3a7a"))
			_ridge(vp, -0.2, -1.3, [0.15, 0.32, 0.21, 0.42, 0.27, 0.17, 0.36, 0.13], Color("#241a45"))
			var t1 := _fit(DRONE_MODEL.instantiate(), 0.85, Vector3(-0.30, 0.02, 0.40), Vector3(6, 40, -12))
			vp.add_child(t1)
			var t2 := _fit(DRONE_MODEL.instantiate(), 0.85, Vector3(0.30, 0.02, 0.40), Vector3(6, -40, 12))
			vp.add_child(t2)
			_rim(vp, Vector3(-1.2, 0.5, 1.0), Color("#2fe3b6"), 3.4)
			_rim(vp, Vector3(1.2, 0.5, 1.0), Color("#ff5fa8"), 3.4)
		"dusk":
			_ridge(vp, -0.5, -1.5, [0.26, 0.54, 0.34, 0.68, 0.44, 0.28, 0.58, 0.24], Color("#7a2b6a"))
			_ridge(vp, -0.2, -1.7, [0.16, 0.34, 0.22, 0.44, 0.28, 0.18, 0.38, 0.14], Color("#40133f"))
			var b1 := _fit(BLASTER_MODEL.instantiate(), 0.92, Vector3(-0.34, 0.02, 0.42), Vector3(8, 62, 74))
			vp.add_child(b1)
			var b2 := _fit(BLASTER_MODEL.instantiate(), 0.92, Vector3(0.34, 0.02, 0.42), Vector3(8, -62, -74))
			vp.add_child(b2)
			_rim(vp, Vector3(-1.3, 0.5, 1.0), Color("#ff5fa8"), 5.0)
			_rim(vp, Vector3(1.3, 0.5, 1.0), Color("#7d5bff"), 4.0)
		_:
			_ridge(vp, -0.5, -1.5, [0.26, 0.56, 0.36, 0.70, 0.46, 0.30, 0.60, 0.26], Color("#3a2f7a"))
			_ridge(vp, -0.2, -1.7, [0.16, 0.36, 0.24, 0.46, 0.30, 0.19, 0.40, 0.15], Color("#1b1444"))
			_mask(vp, Vector3(-0.26, 0.06, 0.45), 1.0)
			_mask(vp, Vector3(0.26, 0.06, 0.45), -1.0)
			_bolt(vp, Vector3(0, 0.02, 0.70))
			_rim(vp, Vector3(-1.3, 0.5, 1.0), Color("#6a5bff"), 3.2)
			_rim(vp, Vector3(1.2, 0.4, 1.0), Color("#e06ad8"), 2.2)
	return vp

func _sun(parent: Node, pos: Vector3, radius: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = radius
	sp.height = radius * 2.0
	sp.radial_segments = 32
	sp.rings = 16
	mi.mesh = sp
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	parent.add_child(mi)

func _ridge(parent: Node, z: float, base: float, peaks: Array, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := peaks.size()
	for i in n - 1:
		var x0 := -6.0 + 12.0 * float(i) / float(n - 1)
		var x1 := -6.0 + 12.0 * float(i + 1) / float(n - 1)
		var y0 := base + float(peaks[i])
		var y1 := base + float(peaks[i + 1])
		var a := Vector3(x0, y0, z)
		var b := Vector3(x1, y1, z)
		var c := Vector3(x1, base - 4.0, z)
		var d := Vector3(x0, base - 4.0, z)
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	mi.material_override = mat
	parent.add_child(mi)

func _rim(parent: Node, pos: Vector3, col: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = 5.0
	parent.add_child(l)

func _fit(model: Node3D, target: float, pos: Vector3, rot_deg: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = rot_deg
	holder.add_child(model)
	var box := _mesh_aabb(model)
	var big: float = max(box.size.x, max(box.size.y, box.size.z))
	var s: float = target / big if big > 0.0 else 1.0
	model.scale = Vector3.ONE * s
	model.position = -box.get_center() * s
	return holder

func _mesh_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var box: AABB = m.transform * m.get_aabb()
		if first:
			out = box
			first = false
		else:
			out = out.merge(box)
	return out

func _mask(parent: Node, pos: Vector3, flip: float) -> void:
	# angular squad mask: extruded silhouette with a rim wall, glowing eye slits and a crest
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, 16 * flip, 0)
	g.scale = Vector3(1.15 * flip, 1.15, 1.15)
	parent.add_child(g)
	var outline := [
		Vector2(-0.30, 0.34), Vector2(-0.10, 0.44), Vector2(0.10, 0.44), Vector2(0.30, 0.34),
		Vector2(0.35, 0.10), Vector2(0.26, -0.08), Vector2(0.29, -0.28), Vector2(0.10, -0.40),
		Vector2(0.0, -0.47), Vector2(-0.10, -0.40), Vector2(-0.29, -0.28), Vector2(-0.26, -0.08),
		Vector2(-0.35, 0.10),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(0.0, 0.0, 0.12)
	var n := outline.size()
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		st.add_vertex(c)
		st.add_vertex(Vector3(a.x, a.y, 0.02))
		st.add_vertex(Vector3(b.x, b.y, 0.02))
		var ai := a * 0.90
		var bi := b * 0.90
		st.add_vertex(Vector3(a.x, a.y, 0.02))
		st.add_vertex(Vector3(ai.x, ai.y, -0.16))
		st.add_vertex(Vector3(bi.x, bi.y, -0.16))
		st.add_vertex(Vector3(a.x, a.y, 0.02))
		st.add_vertex(Vector3(bi.x, bi.y, -0.16))
		st.add_vertex(Vector3(b.x, b.y, 0.02))
	var shell := MeshInstance3D.new()
	shell.mesh = st.commit()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#7b63e8") if flip > 0 else Color("#5a4bc4")
	sm.metallic = 0.45
	sm.roughness = 0.32
	sm.emission_enabled = true
	sm.emission = Color("#3b2d9c")
	sm.emission_energy_multiplier = 0.45
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.material_override = sm
	g.add_child(shell)
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.17, 0.055, 0.04)
		eye.mesh = bx
		eye.position = Vector3(0.15 * sx, 0.11, 0.10)
		eye.rotation_degrees = Vector3(0, 0, -14 * sx)
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color("#8cf9ec")
		eye.material_override = em
		g.add_child(eye)
	var crest := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.09, 0.22, 0.10)
	crest.mesh = cb
	crest.position = Vector3(0, 0.46, 0.04)
	crest.material_override = sm
	g.add_child(crest)

func _bolt(parent: Node, pos: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector2(-0.05, 0.34), Vector2(0.10, 0.04), Vector2(0.01, 0.02), Vector2(0.13, -0.30),
		Vector2(-0.08, -0.02), Vector2(0.00, 0.00),
	]
	var idx := [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]
	for i in idx:
		var p: Vector2 = pts[i]
		st.add_vertex(Vector3(p.x, p.y + 0.16, 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	mi.scale = Vector3(0.85, 1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("#c8fbff")
	mi.material_override = mat
	parent.add_child(mi)

func _enforce_touch_menu() -> void:
	await get_tree().process_frame
	for n in find_children("*", "Button", true, false):
		var b := n as Button
		if b == null or b.has_meta("no_enforce"):
			continue
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 96.0), maxf(b.custom_minimum_size.y, 88.0))
		if b.size.x < 96.0 or b.size.y < 88.0:
			b.size = Vector2(maxf(b.size.x, 96.0), maxf(b.size.y, 88.0))

func _menu_buttons_test() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var list: Array[Button] = []
	for n in find_children("*", "Button", true, false):
		list.append(n as Button)
	var small := 0
	var unwired := 0
	for b in list:
		var conns := b.pressed.get_connections().size()
		var sz := b.size if b.size.length() > 0.0 else b.custom_minimum_size
		var ok := sz.x >= 96.0 and sz.y >= 88.0
		if not ok:
			small += 1
		if conns == 0:
			unwired += 1
		print("BUTTON screen=main_menu label=%s size=%dx%d wired=%d touch_ok=%s" % [b.text, int(sz.x), int(sz.y), conns, str(ok)])
	print("BUTTONS_TEST screen=main_menu total=%d too_small=%d unwired=%d" % [list.size(), small, unwired])
