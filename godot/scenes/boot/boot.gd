extends Control
## Boot: load save and settings (autoloads do the work), show the wordmark, then
## hand over to the menu. Nothing here blocks on the network.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0b1a33")
	add_child(bg)

	var title := Label.new()
	title.text = "LIGHTTAG LITE"
	title.add_theme_font_override("font", LKUI.DISPLAY)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("#eaf1fb"))
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.position -= Vector2(300, 40)
	add_child(title)

	var note := Label.new()
	note.text = "loading profile and settings"
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", Color("#9db0cc"))
	note.position = Vector2(520, 420)
	add_child(note)

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--route="):
			await get_tree().create_timer(0.2).timeout
			SceneRouter.go(a.substr(8))
			return
	await get_tree().create_timer(0.35).timeout
	SceneRouter.go("main_menu")
