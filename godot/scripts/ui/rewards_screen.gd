extends LKScreen
## Daily reward: one claim per calendar day, recorded in the save.

const KEY := "daily_reward"

func _ready() -> void:
	setup("DAILY REWARDS", "main_menu")
	var today := Time.get_date_string_from_system()
	var section: Dictionary = SaveManager.section("rewards")
	var last := String(section.get("last_claim", ""))
	var streak := int(section.get("streak", 0))
	heading("TODAY")
	line("Claim once per day. Streak grows when you claim on back-to-back days.", C_MUTED, 15)
	var row := panel_row()
	row_label(row, "Today: %s" % today, LKUI.C_TEXT, 16, 400.0)
	row_label(row, "Streak %d day(s)" % streak, LKUI.C_MUTED, 15, 300.0)
	var reward := 50 + mini(streak, 6) * 10
	if last == today:
		row_label(row, "Already claimed", LKUI.C_MINT, 15, 200.0)
	else:
		var b := row_button(row, "Claim %d coins" % reward, LKUI.C_MINT, 220.0)
		b.pressed.connect(func() -> void:
			var s: Dictionary = SaveManager.section("rewards")
			var yesterday := Time.get_date_string_from_system(Time.get_unix_time_from_system() - 86400)
			var new_streak := streak + 1 if String(s.get("last_claim", "")) == yesterday else 1
			s["last_claim"] = today
			s["streak"] = new_streak
			SaveManager.put_section("rewards", s)
			ProfileManager.add_coins(reward)
			ProfileManager.add_xp(25)
			AudioManager.play_ui()
			SceneRouter.go("rewards", false)
		)
	heading("BALANCE")
	line("Coins: %d" % ProfileManager.coins(), LKUI.C_MINT, 20)
