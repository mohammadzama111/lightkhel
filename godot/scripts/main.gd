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

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--arena":
			get_tree().call_deferred("change_scene_to_file", "res://scenes/arena.tscn")
			return
	_build()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# soft top glow so the screen does not read as a flat black rectangle
	var glow := ColorRect.new()
	glow.color = Color(C_MINT.r, C_MINT.g, C_MINT.b, 0.05)
	glow.position = Vector2(0, 0)
	glow.size = Vector2(1280, 220)
	add_child(glow)

	_build_topbar()
	_build_hero()
	_build_modes()
	_build_footer()
	_apply_shot_arg()

func _build_topbar() -> void:
	var bar := Panel.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, 72)
	bar.add_theme_stylebox_override("panel", _box(C_SURFACE2, 0, C_LINE, 1))
	add_child(bar)

	var logo := Label.new()
	logo.text = "LIGHTKHEL"
	logo.position = Vector2(28, 18)
	logo.add_theme_font_size_override("font_size", 26)
	logo.add_theme_color_override("font_color", C_TEXT)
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
	card.add_theme_stylebox_override("panel", _box(C_SURFACE, 18, C_LINE, 1))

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
