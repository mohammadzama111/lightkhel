extends Control
## MOD LAB: the blaster on a turntable, its eight build stats, the nine attachment
## slots and the item row. Layout follows the reference screen; all art is ours.

const C_TEXT := Color("#eaf1fb")
const C_MUTED := Color("#9db0cc")
const C_MINT := Color("#2fe3b6")
const C_GOLD := Color("#f0b429")
const C_PANEL := Color(0.06, 0.12, 0.22, 0.96)
const C_LINE := Color(0.22, 0.38, 0.60, 0.6)
const BLASTER := preload("res://assets/models/blaster.glb")

const SLOTS := ["OPTIC", "EMITTER", "LENS", "HOUSING", "FRONT GRIP", "DEVICE", "CELL", "REST", "SWITCH"]
const STATS := [
	["POWER", "100"],
	["PULSE RATE", "896 /MIN"],
	["CAPACITY", "46"],
	["RECHARGE", "4.39S"],
	["AIM TIME", "310 MS"],
	["HANDLING", "100.0%"],
	["CLIMB", "0.259°"],
	["STABILITY", "0.207"],
]
const ITEMS := [
	["VECTOR OPTIC", "1,200", true],
	["PULSE EMITTER", "2,400", false],
	["CRYO LENS", "1,800", false],
	["ALLOY HOUSING", "3,100", false],
	["GRIP TAPE", "900", false],
]

var _slot_tabs: Array[Button] = []
var _active_slot := 0
var _gun: Node3D
var _spin := 0.0
var _vp: SubViewport

func _ready() -> void:
	_stage()
	_topbar()
	_preview()
	_stats_table()
	_slots()
	_items()
	_apply_shot_arg()

func _process(delta: float) -> void:
	_spin += delta
	if _gun != null:
		_gun.rotation.y = _spin * 0.5
		_gun.position.y = 0.05 * sin(_spin * 0.9)

func _stage() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0a1526")
	add_child(bg)
	var grad := TextureRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color("#122c46")); g.set_color(1, Color("#07101f"))
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(grad)
	# forest silhouette behind the weapon bay
	var forest := Node2D.new()
	add_child(forest)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var x := -10.0
	while x < 780.0:
		var w := rng.randf_range(16.0, 40.0)
		var h := rng.randf_range(90.0, 240.0)
		var t := Polygon2D.new()
		t.color = Color(0.02, 0.06, 0.11, 0.95)
		t.polygon = PackedVector2Array([
			Vector2(x, 660), Vector2(x + w * 0.5, 660 - h), Vector2(x + w, 660)
		])
		forest.add_child(t)
		x += w * 0.7

func _topbar() -> void:
	var bar := Panel.new()
	bar.size = Vector2(1280, 64)
	bar.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.92), 0))
	add_child(bar)

	var back := LKUI.square("<", C_MINT, 44)
	back.position = Vector2(20, 10)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"))
	bar.add_child(back)

	var title := Label.new()
	title.text = "MOD LAB"
	title.position = Vector2(78, 14)
	title.add_theme_font_override("font", LKUI.DISPLAY)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", C_TEXT)
	bar.add_child(title)

	var wt := Label.new()
	wt.text = "9.06 KG"
	wt.position = Vector2(700, 24)
	wt.add_theme_font_size_override("font_size", 14)
	wt.add_theme_color_override("font_color", C_MUTED)
	bar.add_child(wt)

	var coin := Panel.new()
	coin.position = Vector2(880, 16)
	coin.size = Vector2(132, 32)
	coin.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.95), 16, C_LINE, 1))
	bar.add_child(coin)
	var orb := Panel.new()
	orb.position = Vector2(8, 6)
	orb.size = Vector2(20, 20)
	orb.add_theme_stylebox_override("panel", LKUI.box(Color(0.28, 0.62, 0.95, 1.0), 10))
	coin.add_child(orb)
	var cl := Label.new()
	cl.text = "1,250"
	cl.position = Vector2(34, 6)
	cl.add_theme_font_size_override("font_size", 14)
	cl.add_theme_color_override("font_color", C_TEXT)
	coin.add_child(cl)

	var looks := LKUI.button("LOOKS", C_MINT)
	looks.position = Vector2(1040, 14)
	looks.custom_minimum_size = Vector2(110, 36)
	looks.add_theme_stylebox_override("normal", LKUI.box(Color(0.10, 0.42, 0.34, 0.95), 10, C_MINT, 1))
	bar.add_child(looks)

func _preview() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(720, 430)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#cfe6f5")
	e.ambient_light_energy = 1.8
	env.environment = e
	_vp.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 35, 0)
	key.light_energy = 1.6
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 0.5, -0.8)
	rim.light_color = C_MINT
	rim.light_energy = 2.6
	rim.omni_range = 3.0
	_vp.add_child(rim)

	_gun = BLASTER.instantiate()
	_gun.scale = Vector3(2.4, 2.4, 2.4)
	_gun.position = Vector3(0, 0, 0)
	_gun.rotation_degrees = Vector3(0, -30, 0)
	_vp.add_child(_gun)

	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0.0, 0.34, 1.35)
	cam.rotation_degrees = Vector3(-13.0, 0.0, 0.0)
	_vp.add_child(cam)

	var view := SubViewportContainer.new()
	view.position = Vector2(20, 96)
	view.size = Vector2(720, 430)
	view.stretch = true
	view.add_child(_vp)
	add_child(view)

	var name_lbl := Label.new()
	name_lbl.text = "MAMMOTH MK-I"
	name_lbl.position = Vector2(40, 540)
	name_lbl.add_theme_font_override("font", LKUI.DISPLAY)
	name_lbl.add_theme_font_size_override("font_size", 30)
	name_lbl.add_theme_color_override("font_color", C_TEXT)
	add_child(name_lbl)

	var mode := Label.new()
	mode.text = "FACTORY ACTION  /  SWITCH"
	mode.position = Vector2(40, 574)
	mode.add_theme_font_size_override("font_size", 13)
	mode.add_theme_color_override("font_color", C_MUTED)
	add_child(mode)

	var fitted := Panel.new()
	fitted.position = Vector2(330, 560)
	fitted.size = Vector2(88, 26)
	fitted.add_theme_stylebox_override("panel", LKUI.box(Color(0.10, 0.42, 0.34, 0.9), 6, C_MINT, 1))
	add_child(fitted)
	var fl := Label.new()
	fl.text = "FITTED"
	fl.position = Vector2(0, 5)
	fl.size = Vector2(88, 18)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fl.add_theme_font_size_override("font_size", 11)
	fl.add_theme_color_override("font_color", C_MINT)
	fitted.add_child(fl)

func _stats_table() -> void:
	var panel := Panel.new()
	panel.position = Vector2(760, 96)
	panel.size = Vector2(490, 430)
	panel.add_theme_stylebox_override("panel", LKUI.box(C_PANEL, 14, C_LINE, 1))
	add_child(panel)

	var hdr := Label.new()
	hdr.text = "BUILD      |      CURRENT"
	hdr.position = Vector2(20, 14)
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", C_MUTED)
	panel.add_child(hdr)

	for i in STATS.size():
		var y := 48.0 + float(i) * 45.0
		var icon := Panel.new()
		icon.position = Vector2(20, y + 4)
		icon.size = Vector2(24, 24)
		icon.add_theme_stylebox_override("panel", LKUI.box(Color(0.12, 0.24, 0.38, 1.0), 6))
		panel.add_child(icon)
		var nm := Label.new()
		nm.text = String(STATS[i][0])
		nm.position = Vector2(58, y + 6)
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", C_MUTED)
		panel.add_child(nm)
		var val := Label.new()
		val.text = String(STATS[i][1])
		val.position = Vector2(300, y + 4)
		val.size = Vector2(170, 22)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.add_theme_font_override("font", LKUI.MEDIUM)
		val.add_theme_font_size_override("font_size", 19)
		val.add_theme_color_override("font_color", C_TEXT)
		panel.add_child(val)
		if i < STATS.size() - 1:
			var sep := Panel.new()
			sep.position = Vector2(20, y + 36)
			sep.size = Vector2(450, 1)
			sep.add_theme_stylebox_override("panel", LKUI.box(Color(1, 1, 1, 0.06), 0))
			panel.add_child(sep)

func _slots() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(40, 600)
	row.size = Vector2(1200, 34)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for i in SLOTS.size():
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(126, 34)
		row.add_child(holder)
		var b := Button.new()
		b.text = String(SLOTS[i])
		b.flat = true
		b.custom_minimum_size = Vector2(126, 26)
		b.size = Vector2(126, 26)
		b.add_theme_font_override("font", LKUI.MEDIUM)
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_color", C_TEXT if i == 0 else C_MUTED)
		b.pressed.connect(_on_slot.bind(i))
		holder.add_child(b)
		var ul := Panel.new()
		ul.position = Vector2(30, 28)
		ul.size = Vector2(62, 3)
		ul.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 2))
		ul.visible = i == 0
		holder.add_child(ul)
		_slot_tabs.append(b)
		holder.set_meta("ul", ul)

func _items() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(40, 638)
	row.size = Vector2(1120, 74)
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for it in ITEMS:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(196, 74)
		var fitted: bool = it[2]
		card.add_theme_stylebox_override("panel", LKUI.box(C_PANEL, 10, C_MINT if fitted else C_LINE, 2 if fitted else 1))
		row.add_child(card)
		var thumb := Panel.new()
		thumb.position = Vector2(10, 10)
		thumb.size = Vector2(44, 44)
		thumb.add_theme_stylebox_override("panel", LKUI.box(Color(0.10, 0.20, 0.32, 1.0), 8))
		card.add_child(thumb)
		var nm := Label.new()
		nm.text = String(it[0])
		nm.position = Vector2(70, 14)
		nm.add_theme_font_size_override("font_size", 13)
		nm.add_theme_color_override("font_color", C_TEXT)
		card.add_child(nm)
		var price := Label.new()
		price.text = ("FITTED" if fitted else "L " + String(it[1]))
		price.position = Vector2(70, 38)
		price.add_theme_font_size_override("font_size", 12)
		price.add_theme_color_override("font_color", C_MINT if fitted else C_GOLD)
		card.add_child(price)

func _on_slot(i: int) -> void:
	_active_slot = i
	var row := get_child(get_child_count() - 2)
	for k in _slot_tabs.size():
		_slot_tabs[k].add_theme_color_override("font_color", C_TEXT if k == i else C_MUTED)

func _apply_shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			get_tree().quit()
