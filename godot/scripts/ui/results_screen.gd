extends LKScreen
## Results: what the round produced, saved through ProfileManager by GameManager.

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--demo"):
		GameManager.last_result = {"mode": "solo", "score": 340, "tags": 12, "shots": 15,
			"accuracy": 0.8, "best_combo": 5, "xp": 85, "coins": 32}
	var r: Dictionary = GameManager.last_result
	var title := "ROUND COMPLETE" if not r.is_empty() else "NO RESULT YET"
	setup(title, "main_menu")
	if r.is_empty():
		line("Play a round first — the last result shows here.", C_MUTED, 16)
		var go := action_button("Play Solo")
		go.pressed.connect(func() -> void: SceneRouter.go("solo_match"))
		return

	heading("SCORE")
	line(str(int(r.get("score", 0))), C_MINT, 44)
	var again := action_button("Play again")
	again.pressed.connect(func() -> void: SceneRouter.go(String(r.get("mode", "solo")) + "_match"))
	var menu := action_button("Main menu", LKUI.C_MUTED)
	menu.pressed.connect(func() -> void: SceneRouter.go("main_menu"))
	_stat("Mode", GameManager.mode_label(String(r.get("mode", ""))))
	_stat("Targets tagged", str(int(r.get("tags", 0))))
	_stat("Shots fired", str(int(r.get("shots", 0))))
	_stat("Accuracy", "%d%%" % int(round(float(r.get("accuracy", 0.0)) * 100.0)))
	_stat("Best combo", str(int(r.get("best_combo", 0))))
	_stat("XP earned", str(int(r.get("xp", 0))))
	_stat("Coins earned", str(int(r.get("coins", 0))))

func _stat(label: String, value: String) -> void:
	var row := panel_row()
	row_label(row, label, LKUI.C_MUTED, 16, 600.0)
	row_label(row, value, LKUI.C_TEXT, 18, 400.0)
