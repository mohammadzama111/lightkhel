extends LKScreen
## Results: what the round produced, saved through ProfileManager by GameManager.
## Everything fits one phone screen: score and the two actions share one row, then
## eight stat tiles in two columns. No scrolling.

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

	# one row: the score on the left, the two actions on the right
	var head := Panel.new()
	head.custom_minimum_size = Vector2(1200, 124)
	head.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	content.add_child(head)

	var cap := Label.new()
	cap.text = "SCORE"
	cap.position = Vector2(20, 12)
	cap.add_theme_font_override("font", LKUI.SEMI)
	cap.add_theme_font_size_override("font_size", 16)
	cap.add_theme_color_override("font_color", C_MINT)
	head.add_child(cap)

	var big := Label.new()
	big.text = str(int(r.get("score", 0)))
	big.position = Vector2(20, 34)
	big.add_theme_font_override("font", LKUI.DISPLAY)
	big.add_theme_font_size_override("font_size", 54)
	big.add_theme_color_override("font_color", C_TEXT)
	head.add_child(big)

	var back_to := _route_for(String(r.get("mode", "solo")))
	var again := LKUI.button("PLAY AGAIN", C_MINT, true, "replay")
	again.position = Vector2(560, 14)
	again.custom_minimum_size = Vector2(300, 64)
	again.size = Vector2(300, 64)
	again.pressed.connect(func() -> void: SceneRouter.go(back_to))
	head.add_child(again)

	var menu := LKUI.button("MAIN MENU", LKUI.C_MUTED, true, "home")
	menu.position = Vector2(876, 14)
	menu.custom_minimum_size = Vector2(300, 64)
	menu.size = Vector2(300, 64)
	menu.pressed.connect(func() -> void: SceneRouter.go("main_menu"))
	head.add_child(menu)

	# eight stat tiles, two columns, sized so the whole set lands above the fold
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	_stat(grid, "Mode", GameManager.mode_label(String(r.get("mode", ""))))
	_stat(grid, "Targets tagged", str(int(r.get("tags", 0))))
	_stat(grid, "Shots fired", str(int(r.get("shots", 0))))
	_stat(grid, "Accuracy", "%d%%" % int(round(float(r.get("accuracy", 0.0)) * 100.0)))
	_stat(grid, "Best combo", str(int(r.get("best_combo", 0))))
	_stat(grid, "XP earned", str(int(r.get("xp", 0))))
	_stat(grid, "Coins earned", str(int(r.get("coins", 0))))
	_stat(grid, "Best score", str(ProfileManager.best_score(String(r.get("mode", "solo")))))
	_mission_strip()

# Mission progress for the round, straight from data/missions.json and the save file.
# Kept to one strip so the results screen still fits without scrolling.
func _mission_strip() -> void:
	var data := _load_json("res://data/missions.json")
	var missions: Array = data.get("missions", [])
	var progress: Dictionary = SaveManager.section("missions")
	var tags_total := int(ProfileManager.profile.get("tags", 0))
	var best_solo := ProfileManager.best_score("solo")
	var parts: Array[String] = []
	var ready := 0
	for m in missions:
		var id := String(m.get("id", ""))
		var goal := int(m.get("goal", 1))
		var have := int(progress.get(id, 0))
		match String(m.get("metric", "")):
			"tags": have = maxi(have, tags_total)
			"best_score": have = maxi(have, best_solo)
		if bool(progress.get(id + "_claimed", false)):
			continue
		if have >= goal:
			ready += 1
			parts.push_front("%s DONE" % String(m.get("title", id)))
		elif have > 0 and parts.size() < 3:
			parts.append("%s %d/%d" % [String(m.get("title", id)), mini(have, goal), goal])
	if parts.is_empty():
		return
	var strip := Panel.new()
	strip.custom_minimum_size = Vector2(1200, 96)
	strip.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	content.add_child(strip)
	var cap := Label.new()
	cap.text = "MISSIONS"
	cap.position = Vector2(20, 14)
	cap.add_theme_font_override("font", LKUI.SEMI)
	cap.add_theme_font_size_override("font_size", 14)
	cap.add_theme_color_override("font_color", C_MINT)
	strip.add_child(cap)
	var txt := Label.new()
	txt.text = "   ·   ".join(parts.slice(0, 3))
	txt.position = Vector2(20, 38)
	txt.add_theme_font_size_override("font_size", 15)
	txt.add_theme_color_override("font_color", C_TEXT)
	strip.add_child(txt)
	var go := LKUI.button("OPEN" if ready == 0 else "CLAIM %d" % ready, C_MINT, false, "missions")
	go.position = Vector2(1010, 4)
	go.custom_minimum_size = Vector2(170, 52)
	go.size = Vector2(170, 52)
	go.pressed.connect(func() -> void: SceneRouter.go("missions"))
	strip.add_child(go)

func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

# each mode replays through its own route; only solo/practice/classic share the arena
func _route_for(mode: String) -> String:
	match mode:
		"practice": return "practice"
		"camera": return "camera_mode"
		"classic", "time_challenge", "team": return "classic_arena"
		_: return "solo_match"

func _stat(grid: GridContainer, label: String, value: String) -> void:
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(595, 78)
	tile.add_theme_stylebox_override("panel", LKUI.box(Color(0.07, 0.14, 0.26, 0.92), 12, Color(0.22, 0.38, 0.60, 0.45), 1))
	grid.add_child(tile)
	var l := Label.new()
	l.text = label
	l.position = Vector2(18, 8)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", LKUI.C_MUTED)
	tile.add_child(l)
	var v := Label.new()
	v.text = value
	v.position = Vector2(18, 26)
	v.add_theme_font_override("font", LKUI.DISPLAY)
	v.add_theme_font_size_override("font_size", 24)
	v.add_theme_color_override("font_color", LKUI.C_TEXT)
	tile.add_child(v)
