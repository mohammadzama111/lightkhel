extends LKScreen
## Player profile: name, level, XP, coins and local records, all from the save.

func _ready() -> void:
	setup("PLAYER PROFILE", "main_menu")

	var row := panel_row()
	row_label(row, "Player name")
	var edit := LineEdit.new()
	edit.text = ProfileManager.player_name()
	edit.max_length = 18
	edit.custom_minimum_size = Vector2(320, 36)
	row.add_child(edit)
	var save_btn := row_button(row, "Save name", LKUI.C_MINT, 150.0)
	save_btn.pressed.connect(func() -> void:
		ProfileManager.set_player_name(edit.text)
		AudioManager.play_ui()
		SceneRouter.go("profile", false)
	)

	heading("PROGRESS")
	_stat("Level", str(ProfileManager.level()))
	_stat("XP", "%d / %d" % [ProfileManager.xp(), ProfileManager.XP_PER_LEVEL])
	_stat("Coins", str(ProfileManager.coins()))
	_stat("Matches played", str(int(ProfileManager.profile.get("matches", 0))))
	_stat("Targets tagged", str(int(ProfileManager.profile.get("tags", 0))))

	heading("BEST SCORES")
	for mode in ["solo", "classic", "camera", "time_challenge"]:
		_stat(GameManager.mode_label(mode), str(ProfileManager.best_score(mode)))

	heading("RECENT MATCHES")
	var history: Array = SaveManager.data.get("history", [])
	if history.is_empty():
		line("No matches yet. Play a round and it shows up here.", C_MUTED, 15)
	else:
		for i in mini(history.size(), 8):
			var h: Dictionary = history[i]
			line("%s  ·  %s  ·  score %d  ·  accuracy %d%%" % [
				String(h.get("at", "")), GameManager.mode_label(String(h.get("mode", ""))),
				int(h.get("score", 0)), int(round(float(h.get("accuracy", 0.0)) * 100.0))], C_TEXT, 15)

	var reset := action_button("Reset profile (asks first)", Color("#ff8a3d"))
	reset.pressed.connect(_confirm_reset)

func _stat(label: String, value: String) -> void:
	var row := panel_row()
	row_label(row, label, LKUI.C_MUTED, 16, 600.0)
	row_label(row, value, LKUI.C_TEXT, 18, 400.0)

func _confirm_reset() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Reset profile?"
	dlg.dialog_text = "This clears level, coins, unlocks, missions and scores on this phone. It cannot be undone."
	dlg.ok_button_text = "Reset"
	add_child(dlg)
	dlg.confirmed.connect(func() -> void:
		SaveManager.reset_all()
		SettingsManager.reload()
		SceneRouter.go("main_menu", false)
	)
	dlg.popup_centered()
