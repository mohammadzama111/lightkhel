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
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0b1a33")
	add_child(bg)

	var band := Panel.new()
	band.position = Vector2(24, 20)
	band.size = Vector2(1232, 84)
	band.add_theme_stylebox_override("panel", LKUI.box(Color(0.06, 0.13, 0.24, 0.95), 16, Color(0.22, 0.38, 0.60, 0.5), 1))
	add_child(band)

	var back := LKUI.square("<", C_MINT, 44)
	back.position = Vector2(18, 20)
	back.pressed.connect(func() -> void: SceneRouter.go(back_route))
	band.add_child(back)

	title_label = Label.new()
	title_label.text = title
	title_label.position = Vector2(76, 18)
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
	p.custom_minimum_size = Vector2(1200, 64)
	p.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	content.add_child(p)
	var row := HBoxContainer.new()
	row.position = Vector2(16, 12)
	row.size = Vector2(1168, 40)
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
	b.custom_minimum_size = Vector2(width, 40)
	b.size = Vector2(width, 40)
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
