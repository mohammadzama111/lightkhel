extends Control
## MOD LAB: blaster turntable, eight build stats (BUILD vs CURRENT), nine
## attachment slots and the item row. Picking a slot re-aims the preview,
## re-lists its parts and moves the level arrows.

const C_TEXT := Color("#eaf1fb")
const C_MUTED := Color("#9db0cc")
const C_MINT := Color("#2fe3b6")
const C_GOLD := Color("#f0b429")
const C_PANEL := Color(0.06, 0.12, 0.22, 0.96)
const C_LINE := Color(0.22, 0.38, 0.60, 0.6)
const BLASTER := preload("res://assets/models/emitter.glb")

const SLOTS := ["OPTIC", "EMITTER", "LENS", "HOUSING", "FRONT GRIP", "DEVICE", "CELL", "REST", "SWITCH"]
const STATS := [
	["POWER", "104", "100"],
	["PULSE RATE", "912 /MIN", "896 /MIN"],
	["CAPACITY", "48", "46"],
	["RECHARGE", "4.12S", "4.39S"],
	["AIM TIME", "286 MS", "310 MS"],
	["HANDLING", "104.0%", "100.0%"],
	["CLIMB", "0.241°", "0.259°"],
	["STABILITY", "0.224", "0.207"],
]
const PARTS := {
	"OPTIC": [["VECTOR OPTIC", "1,200"], ["HOLO SIGHT", "2,050"], ["IRON POST", "600"]],
	"EMITTER": [["PULSE EMITTER", "2,400"], ["BURST COIL", "3,150"], ["STOCK COIL", "800"]],
	"LENS": [["CRYO LENS", "1,800"], ["FOCUS LENS", "2,600"], ["GLASS LENS", "700"]],
	"HOUSING": [["ALLOY HOUSING", "3,100"], ["LIGHT SHELL", "2,200"], ["PLAIN SHELL", "900"]],
	"FRONT GRIP": [["GRIP TAPE", "900"], ["ANGLE GRIP", "1,450"], ["FOLD GRIP", "1,100"]],
	"DEVICE": [["TAG BEACON", "2,750"], ["SCAN POD", "1,900"], ["DUMMY POD", "500"]],
	"CELL": [["ION CELL", "3,400"], ["LIGHT CELL", "2,300"], ["SPARE CELL", "1,000"]],
	"REST": [["CHEEK REST", "1,050"], ["SOFT REST", "750"], ["NO REST", "0"]],
	"SWITCH": [["HAIR TRIGGER", "2,900"], ["TWO STAGE", "2,100"], ["STOCK SWITCH", "650"]],
}
const SLOT_STAT := [4, 0, 6, 7, 5, 3, 2, 1, 1]
const SLOT_ANGLE := [Vector3(8, 26, -10), Vector3(2, 40, -4), Vector3(0, 52, 0), Vector3(-4, 34, 6),
	Vector3(6, 18, -14), Vector3(-6, 44, 8), Vector3(2, 30, 0), Vector3(-2, 22, 4), Vector3(10, 38, -6)]

var _slot_tabs: Array[Button] = []
var _slot_marks: Array[Panel] = []
var _active := 0
var _gun: Node3D
var _spin := 0.0
var _vp: SubViewport
var _table: VBoxContainer
var _item_row: HBoxContainer
var _level := 1
var _level_max := 10
const SLOT_ICONS := ["looks", "tag", "camera", "settings", "loadout", "classic", "upgrade", "pause", "select"]

var _title: Label
var _level_lbl: Label

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--upg-test":
			_upgrade_selftest()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot="):
			_active = clampi(int(a.substr(7)), 0, SLOTS.size() - 1)
	_stage()
	_topbar()
	_preview()
	_table_build()
	_slots()
	_items_build()
	_refresh()
	_shot_arg()

func _process(delta: float) -> void:
	_spin += delta
	if _gun != null:
		_gun.rotation.y = _spin * 0.35
		_gun.position.y = 0.04 * sin(_spin * 0.9)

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
		t.polygon = PackedVector2Array([Vector2(x, 660), Vector2(x + w * 0.5, 660 - h), Vector2(x + w, 660)])
		forest.add_child(t)
		x += w * 0.7

func _topbar() -> void:
	var bar := Panel.new()
	bar.size = Vector2(1280, 104)
	bar.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.92), 0))
	add_child(bar)
	var back := LKUI.square("", C_MINT, 96)
	back.icon = LKUI.icon("back")
	back.add_theme_constant_override("icon_max_width", 30)
	back.add_theme_stylebox_override("normal", LKUI.box(Color(0, 0, 0, 0), 14))
	back.add_theme_stylebox_override("hover", LKUI.box(Color(1, 1, 1, 0.10), 14))
	back.add_theme_stylebox_override("pressed", LKUI.box(Color(1, 1, 1, 0.16), 14))
	back.custom_minimum_size = Vector2(96, 88)
	back.size = Vector2(96, 88)
	back.position = Vector2(8, 8)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn"))
	bar.add_child(back)
	_title = Label.new()
	_title.text = "MOD LAB"
	_title.position = Vector2(124, 30)
	_title.add_theme_font_override("font", LKUI.DISPLAY)
	_title.add_theme_font_size_override("font_size", 34)
	bar.add_child(_title)
	var wt := Label.new()
	wt.text = "9.06 KG"
	wt.position = Vector2(700, 40)
	wt.add_theme_font_size_override("font_size", 14)
	wt.add_theme_color_override("font_color", C_MUTED)
	bar.add_child(wt)
	var coin := Panel.new()
	coin.position = Vector2(880, 36)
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
	coin.add_child(cl)
	var looks := LKUI.button("LOOKS", C_MINT)
	looks.position = Vector2(1040, 8)
	looks.custom_minimum_size = Vector2(110, 36)
	looks.size = Vector2(110, 36)
	looks.add_theme_stylebox_override("normal", LKUI.box(Color(0.10, 0.42, 0.34, 0.95), 10, C_MINT, 1))
	bar.add_child(looks)

func _preview() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(720, 430)
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.own_world_3d = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#dbe9f6")
	e.ambient_light_energy = 2.2
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 35, 0)
	key.light_energy = 1.7
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 0.5, -0.8)
	rim.light_color = C_MINT
	rim.light_energy = 3.0
	rim.omni_range = 3.0
	_vp.add_child(rim)
	_gun = BLASTER.instantiate() as Node3D
	_gun.scale = Vector3(2.4, 2.4, 2.4)
	_gun.rotation_degrees = SLOT_ANGLE[0]
	_vp.add_child(_gun)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0.0, 0.34, 1.35)
	cam.rotation_degrees = Vector3(-13.0, 0.0, 0.0)
	_vp.add_child(cam)
	var view := SubViewportContainer.new()
	view.position = Vector2(20, 208)
	view.size = Vector2(720, 352)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(_vp)
	add_child(view)
	var name_lbl := Label.new()
	name_lbl.text = "MAMMOTH MK-I"
	name_lbl.position = Vector2(40, 568)
	name_lbl.add_theme_font_override("font", LKUI.DISPLAY)
	name_lbl.add_theme_font_size_override("font_size", 30)
	add_child(name_lbl)
	var mode := Label.new()
	mode.text = "FACTORY ACTION  /  SWITCH"
	mode.position = Vector2(40, 604)
	mode.add_theme_font_size_override("font_size", 13)
	mode.add_theme_color_override("font_color", C_MUTED)
	add_child(mode)
	var fitted := Panel.new()
	fitted.position = Vector2(340, 586)
	fitted.size = Vector2(88, 26)
	fitted.add_theme_stylebox_override("panel", LKUI.box(Color(0.10, 0.42, 0.34, 0.9), 6, C_MINT, 1))
	add_child(fitted)
	var fl := Label.new()
	fl.text = "FITTED"
	fl.position = Vector2(0, 4)
	fl.size = Vector2(88, 18)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fl.add_theme_font_size_override("font_size", 11)
	fl.add_theme_color_override("font_color", C_MINT)
	fitted.add_child(fl)

func _table_build() -> void:
	var panel := Panel.new()
	panel.position = Vector2(760, 208)
	panel.size = Vector2(500, 374)
	panel.add_theme_stylebox_override("panel", LKUI.box(C_PANEL, 14, C_LINE, 1))
	add_child(panel)
	var hdr := Label.new()
	hdr.text = "BUILD                 CURRENT"
	hdr.position = Vector2(70, 12)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", C_MUTED)
	panel.add_child(hdr)
	_table = VBoxContainer.new()
	_table.position = Vector2(14, 40)
	_table.size = Vector2(472, 330)
	_table.add_theme_constant_override("separation", 2)
	panel.add_child(_table)
	var ctl := HBoxContainer.new()
	ctl.position = Vector2(774, 592)
	ctl.size = Vector2(472, 88)
	ctl.add_theme_constant_override("separation", 16)
	add_child(ctl)
	var dn := LKUI.square("", C_MUTED, 96)
	dn.icon = LKUI.icon("minus")
	dn.add_theme_constant_override("icon_max_width", 34)
	dn.custom_minimum_size = Vector2(96, 88)
	dn.size = Vector2(96, 88)
	dn.pressed.connect(_level_up.bind(-1))
	ctl.add_child(dn)
	_level_lbl = Label.new()
	_level_lbl.text = "LEVEL 1 / 5"
	_level_lbl.custom_minimum_size = Vector2(240, 88)
	_level_lbl.size = Vector2(240, 88)
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_lbl.add_theme_font_override("font", LKUI.MEDIUM)
	_level_lbl.add_theme_font_size_override("font_size", 22)
	_level_lbl.add_theme_color_override("font_color", C_MINT)
	ctl.add_child(_level_lbl)
	var up := LKUI.square("", C_MINT, 96)
	up.icon = LKUI.icon("plus")
	up.add_theme_constant_override("icon_max_width", 34)
	up.custom_minimum_size = Vector2(96, 88)
	up.size = Vector2(96, 88)
	up.pressed.connect(_level_up.bind(1))
	ctl.add_child(up)

func _table_fill() -> void:
	for c in _table.get_children():
		c.queue_free()
	for i in STATS.size():
		var row := Panel.new()
		row.custom_minimum_size = Vector2(472, 38)
		var active := i == int(SLOT_STAT[_active])
		row.add_theme_stylebox_override("panel", LKUI.box(Color(0.10, 0.20, 0.33, 0.95) if active else Color(0, 0, 0, 0), 8, C_MINT if active else Color(0, 0, 0, 0), 1))
		_table.add_child(row)
		var icon := Panel.new()
		icon.position = Vector2(8, 12)
		icon.size = Vector2(24, 24)
		icon.add_theme_stylebox_override("panel", LKUI.box(Color(0.12, 0.24, 0.38, 1.0), 6))
		row.add_child(icon)
		_slot_glyph(icon, i, 24.0)
		var nm := Label.new()
		nm.text = String(STATS[i][0])
		nm.position = Vector2(44, 14)
		nm.add_theme_font_size_override("font_size", 13)
		nm.add_theme_color_override("font_color", C_MUTED)
		row.add_child(nm)
		var bv := Label.new()
		bv.text = String(STATS[i][1])
		bv.position = Vector2(200, 11)
		bv.size = Vector2(90, 24)
		bv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bv.add_theme_font_override("font", LKUI.MEDIUM)
		bv.add_theme_font_size_override("font_size", 18)
		bv.add_theme_color_override("font_color", C_MINT)
		row.add_child(bv)
		var cv := Label.new()
		cv.text = String(STATS[i][2])
		cv.position = Vector2(296, 11)
		cv.size = Vector2(90, 24)
		cv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cv.add_theme_font_override("font", LKUI.MEDIUM)
		cv.add_theme_font_size_override("font_size", 18)
		row.add_child(cv)
func _slots() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(40, 112)
	row.size = Vector2(1200, 88)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for i in SLOTS.size():
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(122, 88)
		row.add_child(holder)
		var b := LKUI.tile(String(SLOTS[i]), SLOT_ICONS[i], C_MINT, Vector2(122, 88))
		b.custom_minimum_size = Vector2(122, 88)
		b.size = Vector2(122, 88)
		b.position = Vector2.ZERO
		b.pressed.connect(_on_slot.bind(i))
		holder.add_child(b)
		var ul := Panel.new()
		ul.position = Vector2(30, 78)
		ul.size = Vector2(62, 4)
		ul.add_theme_stylebox_override("panel", LKUI.box(C_MINT, 2))
		ul.visible = false
		holder.add_child(ul)
		_slot_tabs.append(b)
		_slot_marks.append(ul)

func _items_build() -> void:
	_item_row = HBoxContainer.new()
	_item_row.position = Vector2(40, 640)
	_item_row.size = Vector2(1120, 74)
	_item_row.add_theme_constant_override("separation", 12)
	add_child(_item_row)

func _items_fill() -> void:
	for c in _item_row.get_children():
		c.queue_free()
	var parts: Array = PARTS[SLOTS[_active]]
	for k in parts.size():
		var it: Array = parts[k]
		var fitted := k == 0
		var card := Panel.new()
		card.custom_minimum_size = Vector2(196, 74)
		card.add_theme_stylebox_override("panel", LKUI.box(C_PANEL, 10, C_MINT if fitted else C_LINE, 2 if fitted else 1))
		_item_row.add_child(card)
		var thumb := Panel.new()
		thumb.position = Vector2(10, 10)
		thumb.size = Vector2(44, 44)
		thumb.add_theme_stylebox_override("panel", LKUI.box(Color(0.10, 0.20, 0.32, 1.0), 8))
		card.add_child(thumb)
		_slot_glyph(thumb, _active, 44.0)
		var nm := Label.new()
		nm.text = String(it[0])
		nm.position = Vector2(62, 12)
		nm.add_theme_font_size_override("font_size", 13)
		card.add_child(nm)
		var price := Label.new()
		price.text = "FITTED" if fitted else "L " + String(it[1])
		price.position = Vector2(62, 36)
		price.add_theme_font_size_override("font_size", 12)
		price.add_theme_color_override("font_color", C_MINT if fitted else C_GOLD)
		card.add_child(price)

func _slot_glyph(parent: Control, slot: int, size: float) -> void:
	var k := size / 44.0
	var pad := size * 0.22
	var area := size - pad * 2.0
	var col := C_MINT
	match slot:
		0, 6:
			var ring := Panel.new()
			ring.position = Vector2(pad, pad)
			ring.size = Vector2(area, area)
			ring.add_theme_stylebox_override("panel", LKUI.box(Color(0, 0, 0, 0), int(area * 0.5), col, max(2, int(2 * k))))
			parent.add_child(ring)
			var dot := Panel.new()
			dot.position = Vector2(size * 0.5 - 3 * k, size * 0.5 - 3 * k)
			dot.size = Vector2(6 * k, 6 * k)
			dot.add_theme_stylebox_override("panel", LKUI.box(col, int(3 * k)))
			parent.add_child(dot)
		1, 7:
			var tri := Polygon2D.new()
			tri.color = col
			tri.polygon = PackedVector2Array([
				Vector2(size * 0.5, pad), Vector2(size - pad, size - pad), Vector2(pad, size - pad)])
			parent.add_child(tri)
		2, 8:
			var lens := Panel.new()
			lens.position = Vector2(pad, pad)
			lens.size = Vector2(area, area)
			lens.add_theme_stylebox_override("panel", LKUI.box(Color(col.r, col.g, col.b, 0.35), int(area * 0.5)))
			parent.add_child(lens)
			var bar := Panel.new()
			bar.position = Vector2(size * 0.5 - 2 * k, pad)
			bar.size = Vector2(4 * k, area)
			bar.add_theme_stylebox_override("panel", LKUI.box(col, int(2 * k)))
			parent.add_child(bar)
		_:
			for r in 3:
				var line := Panel.new()
				line.position = Vector2(pad, pad + float(r) * area * 0.36)
				line.size = Vector2(area, max(2.0, 4.0 * k))
				line.add_theme_stylebox_override("panel", LKUI.box(col, int(2 * k)))
				parent.add_child(line)

func _refresh() -> void:
	for i in _slot_tabs.size():
		_slot_tabs[i].add_theme_color_override("font_color", C_TEXT if i == _active else C_MUTED)
		_slot_marks[i].visible = i == _active
	_table_fill()
	_items_fill()
	if _gun != null:
		_gun.rotation_degrees = SLOT_ANGLE[_active]
	if _level_lbl != null:
		_level_lbl.text = "LEVEL %d / %d" % [_level, _level_max]

func _on_slot(i: int) -> void:
	_active = i
	_load_levels()
	_refresh()

func _level_up(d: int) -> void:
	_level = clampi(_level + d, 1, _level_max)
	_save_levels()
	_table_fill()

# upgrade levels live in the save file, one per slot, so they survive a restart
func _upgrade_selftest() -> void:
	await get_tree().process_frame
	var slot := 2
	_on_slot(slot)
	var before := _level
	_level_up(1)
	_level_up(1)
	var saved := int(_levels().get("slot_%d" % slot, -1))
	_level = 1
	_on_slot(slot)
	var restored := _level
	print("UPG_TEST slot=%d before=%d saved=%d restored=%d pass=%s" % [slot, before, saved, restored, str(saved == before + 2 and restored == saved)])
	get_tree().quit()

func _levels() -> Dictionary:
	return SaveManager.section("upgrades")

func _save_levels() -> void:
	var lv := _levels()
	lv["slot_%d" % _active] = _level
	SaveManager.put_section("upgrades", lv)
	SaveManager.save_game()

func _load_levels() -> void:
	_level = int(_levels().get("slot_%d" % _active, 1))

func _shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			get_tree().quit()
