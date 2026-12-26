extends LKScreen
## Robot Gallery: the tag device, every training target, and the cosmetics you own.
## Everything here is fictional and drawn from this project's own models and data.

const BLASTER := preload("res://assets/models/emitter.glb")
const DRONE := preload("res://assets/models/drone.glb")

var _spinners: Array[Node3D] = []

func _ready() -> void:
	setup("ROBOT GALLERY", "main_menu")
	line("Fictional training targets and gear, all built for this game. None of them is a real object.", C_MUTED, 15)
	_preview("TAG DEVICE", BLASTER, Vector2(700, 22), Vector2(230, 104), Vector3(-90, 180, 0), 1.9)
	_preview("DRONE", DRONE, Vector2(950, 22), Vector2(230, 104), Vector3(0, 0, 0), 2.1)
	heading("TARGETS")
	var data := _json("res://data/targets.json")
	for t in data.get("targets", []):
		var row := panel_row()
		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.add_theme_stylebox_override("panel", LKUI.box(Color(String(t.get("colour", "#2fe3b6"))), 13))
		row.add_child(swatch)
		row_label(row, String(t.get("name", "")), LKUI.C_TEXT, 16, 280.0)
		row_label(row, "%d pts" % int(t.get("points", 0)), LKUI.C_MINT, 15, 90.0)
		row_label(row, String(t.get("note", "")), LKUI.C_MUTED, 13, 620.0)
	heading("COSMETICS")
	var owned: Array = ProfileManager.profile.get("unlocks", [])
	var current: Dictionary = ProfileManager.loadout()
	var cosmetics := _json("res://data/cosmetics.json")
	if OS.get_cmdline_user_args().has("--gallery-test"):
		print("GALLERY_TEST keys=%s devices=%d reticles=%d themes=%d" % [str(cosmetics.keys()), cosmetics.get("devices", []).size(), cosmetics.get("reticles", []).size(), cosmetics.get("themes", []).size()])
	for key in ["devices", "reticles", "themes"]:
		var field := String({"devices": "device", "reticles": "reticle", "themes": "theme"}[key])
		for it in cosmetics.get(key, []):
			var id := String(it.get("id", ""))
			var cost := int(it.get("cost", 0))
			var have: bool = cost == 0 or owned.has(id)
			var row2 := panel_row()
			row_label(row2, String(it.get("name", id)), LKUI.C_TEXT, 15, 260.0)
			row_label(row2, String(it.get("detail", "")), LKUI.C_MUTED, 13, 620.0)
			var tag := "SELECTED" if String(current.get(field, "")) == id else ("OWNED" if have else "LOCKED · %d coins" % cost)
			row_label(row2, tag, LKUI.C_MINT if have else LKUI.C_MUTED, 13, 200.0)

func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

func _preview(title: String, model: PackedScene, pos: Vector2, box: Vector2, rot: Vector3, zoom: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(box.x), int(box.y))
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#dbe9f6")
	e.ambient_light_energy = 1.5
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 32, 0)
	key.light_energy = 1.5
	vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 0.5, -0.9)
	rim.light_color = C_MINT
	rim.light_energy = 2.2
	rim.omni_range = 3.0
	vp.add_child(rim)
	var node := model.instantiate() as Node3D
	node.rotation_degrees = rot
	node.scale = Vector3.ONE * zoom
	vp.add_child(node)
	_spinners.append(node)
	var cam := Camera3D.new()
	cam.fov = 38
	cam.position = Vector3(0.0, 0.28, 1.5)
	cam.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
	vp.add_child(cam)
	var view := SubViewportContainer.new()
	view.position = pos
	view.size = box
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(vp)
	add_child(view)
	var lbl := Label.new()
	lbl.text = title
	lbl.position = pos + Vector2(0, box.y + 2)
	lbl.add_theme_font_override("font", LKUI.MEDIUM)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", C_MUTED)
	add_child(lbl)

func _process(delta: float) -> void:
	for s in _spinners:
		if is_instance_valid(s):
			s.rotate_y(delta * 0.6)
