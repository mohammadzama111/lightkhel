extends LKScreen
## Local leaderboard: best score per mode plus the last rounds. Offline by design.

func _ready() -> void:
	setup("LEADERBOARD", "main_menu")
	line("Local only — scores from this phone. Online leaderboards are not part of this release.", C_MUTED, 15)
	heading("BEST SCORE PER MODE")
	for mode in ["solo", "classic", "camera", "time_challenge"]:
		var row := panel_row()
		row_label(row, GameManager.mode_label(mode), LKUI.C_TEXT, 16, 500.0)
		row_label(row, str(ProfileManager.best_score(mode)), LKUI.C_MINT, 18, 200.0)
	heading("LAST ROUNDS")
	var history: Array = SaveManager.data.get("history", [])
	if history.is_empty():
		line("No rounds recorded yet.", C_MUTED, 15)
	else:
		for i in history.size():
			var h: Dictionary = history[i]
			var row := panel_row()
			row_label(row, "%d. %s" % [i + 1, GameManager.mode_label(String(h.get("mode", "")))], LKUI.C_TEXT, 15, 320.0)
			row_label(row, str(int(h.get("score", 0))), LKUI.C_MINT, 16, 160.0)
			row_label(row, "%d%%" % int(round(float(h.get("accuracy", 0.0)) * 100.0)), LKUI.C_MUTED, 14, 120.0)
			row_label(row, String(h.get("at", "")), LKUI.C_MUTED, 13, 480.0)
