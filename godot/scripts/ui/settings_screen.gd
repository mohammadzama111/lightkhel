extends LKScreen
## Settings screen. Every control writes through SettingsManager, which validates,
## applies immediately and saves.

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--set-test"):
		_settings_selftest()
	setup("SETTINGS", "main_menu")

	heading("GRAPHICS")
	_choice_row("Quality preset", "graphics_preset", ["low", "medium", "high"])
	_choice_row("Frame limit", "fps_limit", [30, 60, 0], {30: "30 FPS", 60: "60 FPS", 0: "Auto"})
	_slider_row("Render scale", "render_scale", 0.5, 1.0, 0.05)
	_choice_row("Camera preview quality", "camera_quality", ["low", "medium", "high"])

	heading("CONTROLS")
	_slider_row("Touch sensitivity", "touch_sensitivity", 0.3, 3.0, 0.1)
	_toggle_row("Gyroscope look", "gyro_enabled")
	_toggle_row("Invert gyroscope", "invert_gyro")
	_slider_row("Gyro sensitivity", "gyro_sensitivity", 0.2, 3.0, 0.1)
	_slider_row("Button size", "button_scale", 0.8, 1.4, 0.05)

	heading("AUDIO")
	_slider_row("Master volume", "master", 0.0, 1.0, 0.05)
	_slider_row("Music volume", "music", 0.0, 1.0, 0.05)
	_slider_row("Effects volume", "sfx", 0.0, 1.0, 0.05)
	_toggle_row("Mute all sound", "mute")
	_toggle_row("Vibration", "vibrate")

	heading("ABOUT")
	line("Camera Mode uses the rear camera only while you are in that mode. No camera frame is recorded, saved or uploaded.", C_MUTED, 15)
	line("Device: %s   ·   preset %s   ·   %s" % [OS.get_name(), PerformanceManager.preset, PerformanceManager.report()], C_MUTED, 14)

	var reset := action_button("Reset settings to defaults", Color("#ff8a3d"))
	reset.pressed.connect(func() -> void:
		SettingsManager.reset_defaults()
		SceneRouter.go("settings", false)
	)
	var back := action_button("Back to menu")
	back.pressed.connect(func() -> void: SceneRouter.go("main_menu"))

func _settings_selftest() -> void:
	await get_tree().process_frame
	SettingsManager.set_value("master", 0.35)
	SettingsManager.set_value("sfx", 0.5)
	SettingsManager.set_value("mute", true)
	SettingsManager.set_value("render_scale", 0.7)
	SettingsManager.set_value("gyro_enabled", true)
	var muted: bool = AudioServer.is_bus_mute(0)
	var master_db: float = AudioServer.get_bus_volume_db(0)
	# read back from disk, not from the in-memory copy
	SaveManager.reload_from_disk() if SaveManager.has_method("reload_from_disk") else SaveManager._load_from_disk()
	SettingsManager.reload()
	var master := float(SettingsManager.get_value("master", -1.0))
	var rs := float(SettingsManager.get_value("render_scale", -1.0))
	var gyro := bool(SettingsManager.get_value("gyro_enabled", false))
	var muted_saved := bool(SettingsManager.get_value("mute", false))
	print("SETTINGS_TEST bus_muted=%s bus_db=%.2f disk_master=%.2f disk_render_scale=%.2f disk_gyro=%s disk_mute=%s pass=%s" % [
		str(muted), master_db, master, rs, str(gyro), str(muted_saved),
		str(absf(master - 0.35) < 0.001 and absf(rs - 0.7) < 0.001 and gyro and muted_saved)])
	get_tree().quit()

func _choice_row(label: String, key: String, options: Array, labels := {}) -> void:
	var row := panel_row()
	row_label(row, label)
	for opt in options:
		var text: String = String(labels.get(opt, str(opt).capitalize()))
		var b := row_button(row, text, LKUI.C_MINT, 130.0)
		var active: bool = str(SettingsManager.get_value(key, "")) == str(opt) or SettingsManager.get_value(key, null) == opt
		if active:
			b.add_theme_stylebox_override("normal", LKUI.box(Color(0.10, 0.42, 0.34, 0.95), 13, LKUI.C_MINT, 2))
		b.pressed.connect(func() -> void:
			SettingsManager.set_value(key, opt)
			SceneRouter.go("settings", false)
		)

func _toggle_row(label: String, key: String) -> void:
	var row := panel_row()
	row_label(row, label)
	var on := bool(SettingsManager.get_value(key, false))
	var b := row_button(row, "ON" if on else "OFF", LKUI.C_MINT if on else LKUI.C_MUTED, 120.0)
	if on:
		b.add_theme_stylebox_override("normal", LKUI.box(Color(0.10, 0.42, 0.34, 0.95), 13, LKUI.C_MINT, 2))
	b.pressed.connect(func() -> void:
		AudioManager.play_toggle()
		SettingsManager.set_value(key, not on)
		SceneRouter.go("settings", false)
	)

func _slider_row(label: String, key: String, lo: float, hi: float, step: float) -> void:
	var row := panel_row()
	row_label(row, label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(SettingsManager.get_value(key, lo))
	s.custom_minimum_size = Vector2(360, 32)
	row.add_child(s)
	var value_label := row_label(row, _fmt(float(s.value)), C_MUTED, 15, 90.0)
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = _fmt(v)
	)
	s.drag_ended.connect(func(_changed: bool) -> void:
		SettingsManager.set_value(key, s.value)
	)

func _fmt(v: float) -> String:
	return "%.2f" % v
