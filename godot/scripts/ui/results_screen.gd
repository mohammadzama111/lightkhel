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
	var back_to := _route_for(String(r.get("mode", "solo")))
	again.pressed.connect(func() -> void: SceneRouter.go(back_to))
	var menu := action_button("Main menu", LKUI.C_MUTED)
	menu.pressed.connect(func() -> void: SceneRouter.go("main_menu"))
	# two columns of compact tiles: the whole round fits on one phone screen
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	_stat(grid, "Mode", GameManager.mode_label(String(r.get("mode", ""))))
	_stat(grid, "Targets tagged", str(int(r.get("tags", 0))))
	_stat(grid, "Shots fired", str(int(r.get("shots", 0))))
	_stat(grid, "Accuracy", "%d%%" % int(round(float(r.get("accuracy", 0.0)) * 100.0)))
	_stat(grid, "Best combo", str(int(r.get("best_combo", 0))))
	_stat(grid, "XP earned", str(int(r.get("xp", 0))))
	_stat(grid, "Coins earned", str(int(r.get("coins", 0))))
	_stat(grid, "Best score", str(ProfileManager.best_score(String(r.get("mode", "solo")))))

# each mode replays through its own route; only solo/practice/classic share the arena
func _route_for(mode: String) -> String:
	match mode:
		"practice": return "practice"
		"camera": return "camera_mode"
		"classic", "time_challenge", "team": return "classic_arena"
		_: return "solo_match"

func _stat(grid: GridContainer, label: String, value: String) -> void:
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(585, 84)
	tile.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	grid.add_child(tile)
	var l := Label.new()
	l.text = label
	l.position = Vector2(18, 10)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", LKUI.C_MUTED)
	tile.add_child(l)
	var v := Label.new()
	v.text = value
	v.position = Vector2(18, 30)
	v.add_theme_font_override("font", LKUI.DISPLAY)
	v.add_theme_font_size_override("font_size", 26)
	v.add_theme_color_override("font_color", LKUI.C_TEXT)
	tile.add_child(v)
