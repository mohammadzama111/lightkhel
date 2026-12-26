extends LKScreen
## Missions read their requirements from data/missions.json and their progress
## from the save file.

func _ready() -> void:
	setup("MISSIONS", "main_menu")
	var data := _load_json("res://data/missions.json")
	var missions: Array = data.get("missions", [])
	var progress: Dictionary = SaveManager.section("missions")
	var tags_total := int(ProfileManager.profile.get("tags", 0))
	var best_solo := ProfileManager.best_score("solo")
	for m in missions:
		var id := String(m.get("id", ""))
		var metric := String(m.get("metric", ""))
		var goal := int(m.get("goal", 1))
		var have := int(progress.get(id, 0))
		match metric:
			"tags":
				have = maxi(have, tags_total)
			"best_score":
				have = maxi(have, best_solo)
		var done := have >= goal
		var row := panel_row()
		var title := row_label(row, "%s — %s" % [String(m.get("title", id)), String(m.get("detail", ""))], LKUI.C_TEXT, 15, 760.0)
		if done:
			title.add_theme_color_override("font_color", LKUI.C_MINT)
		row_label(row, "%d/%d" % [mini(have, goal), goal], LKUI.C_MUTED, 15, 90.0)
		if done and not bool(progress.get(id + "_claimed", false)):
			var claim := row_button(row, "Claim %d" % int(m.get("reward_coins", 0)), LKUI.C_MINT, 150.0)
			claim.pressed.connect(func() -> void:
				var p: Dictionary = SaveManager.section("missions")
				if bool(p.get(id + "_claimed", false)):
					return
				p[id + "_claimed"] = true
				SaveManager.put_section("missions", p)
				ProfileManager.add_coins(int(m.get("reward_coins", 0)))
				ProfileManager.add_xp(int(m.get("reward_xp", 0)))
				AudioManager.play_ui()
				SceneRouter.go("missions", false)
			)
		elif bool(progress.get(id + "_claimed", false)):
			row_label(row, "Claimed", LKUI.C_MINT, 14, 150.0)

func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("missions: cannot open %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}
