extends Control
class_name LKScreen
## Shared frame for every menu screen: navy stage, title band with a back button,
## and a content column. Screens fill `content` and nothing else.

const C_TEXT := Color("#eaf1fb")
const C_MUTED := Color("#9db0cc")
const C_MINT := Color("#2fe3b6")

var content: VBoxContainer
var title_label: Label

func setup(title: String, back_route: String = "main_menu") -> void:
	AudioManager.play_music()
	_enforce_touch.call_deferred()
	if OS.get_cmdline_user_args().has("--buttons-test"):
		_buttons_test.call_deferred()
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0b1a33")
	add_child(bg)

	var band := Panel.new()
	band.position = Vector2(24, 14)
	band.size = Vector2(1232, 104)
	band.add_theme_stylebox_override("panel", LKUI.box(Color(0.06, 0.13, 0.24, 0.95), 16, Color(0.22, 0.38, 0.60, 0.5), 1))
	add_child(band)

	var back := LKUI.square("", C_MINT, 60)
	back.icon = LKUI.icon("back")
	back.add_theme_constant_override("icon_max_width", 28)
	back.custom_minimum_size = Vector2(60, 60)
	back.size = Vector2(60, 60)
	back.position = Vector2(14, 8)
	# flat: only the arrow shows, so the box can never sit on the title
	back.add_theme_stylebox_override("normal", LKUI.box(Color(0, 0, 0, 0), 14))
	back.add_theme_stylebox_override("hover", LKUI.box(Color(1, 1, 1, 0.10), 14))
	back.add_theme_stylebox_override("pressed", LKUI.box(Color(1, 1, 1, 0.16), 14))
	back.pressed.connect(func() -> void: SceneRouter.go(back_route))
	band.add_child(back)

	title_label = Label.new()
	title_label.text = title
	title_label.position = Vector2(126, 30)
	title_label.add_theme_font_override("font", LKUI.DISPLAY)
	title_label.add_theme_font_size_override("font_size", 34)
	band.add_child(title_label)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 120)
	scroll.size = Vector2(1232, 576)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_shot_arg()

	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(1200, 0)
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

func heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", LKUI.SEMI)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", C_MINT)
	content.add_child(l)
	return l

func line(text: String, colour: Color = C_TEXT, size := 16) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1180, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	content.add_child(l)
	return l

func panel_row() -> HBoxContainer:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(1200, 104)
	p.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	content.add_child(p)
	var row := HBoxContainer.new()
	row.position = Vector2(16, 8)
	row.size = Vector2(1168, 88)
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	return row

func row_label(row: HBoxContainer, text: String, colour: Color = C_TEXT, size := 16, width := 420.0) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(width, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	row.add_child(l)
	return l

func row_button(row: HBoxContainer, text: String, accent: Color = C_MINT, width := 150.0) -> Button:
	var b := LKUI.button(text, accent)
	b.custom_minimum_size = Vector2(maxf(width, 150.0), 88)
	b.size = Vector2(maxf(width, 150.0), 88)
	row.add_child(b)
	return b

func action_button(text: String, accent: Color = C_MINT, width := 260.0) -> Button:
	var b := LKUI.button(text, accent, true)
	b.custom_minimum_size = Vector2(width, 56)
	b.size = Vector2(width, 56)
	content.add_child(b)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.back()


func _shot_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var path: String = a.substr(7)
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			get_tree().quit()

func _buttons_test() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var list: Array[Button] = []
	for n in find_children("*", "Button", true, false):
		list.append(n as Button)
	var small := 0
	var unwired := 0
	for b in list:
		var conns := b.pressed.get_connections().size()
		if conns == 0:
			unwired += 1
		var sz := b.size if b.size.length() > 0.0 else b.custom_minimum_size
		var ok := sz.x >= 96.0 and sz.y >= 88.0
		if not ok:
			small += 1
		print("BUTTON screen=%s label=%s size=%dx%d wired=%d touch_ok=%s" % [
			SceneRouter.current_key, b.text, int(sz.x), int(sz.y), conns, str(ok)])
	print("BUTTONS_TEST screen=%s total=%d too_small=%d unwired=%d" % [str(get_script().resource_path), list.size(), small, unwired])

# nothing smaller than a thumb: bump every button up to the 48dp floor after layout
func _enforce_touch() -> void:
	await get_tree().process_frame
	for n in find_children("*", "Button", true, false):
		var b := n as Button
		if b == null:
			continue
		var bs := float(SettingsManager.get_value("button_scale", 1.0))
		var min := Vector2(96, 88) * bs
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, min.x), maxf(b.custom_minimum_size.y, min.y))
		if b.size.x < min.x or b.size.y < min.y:
			b.size = Vector2(maxf(b.size.x, min.x), maxf(b.size.y, min.y))
