extends LKScreen
## Loadout: pick the tag device skin, reticle and colour theme. Cosmetic only.

func _ready() -> void:
	setup("LOADOUT", "main_menu")
	var f := FileAccess.open("res://data/cosmetics.json", FileAccess.READ)
	var data: Dictionary = {}
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			data = parsed
	var current := ProfileManager.loadout()
	_section("TAG DEVICE", "devices", "device", data.get("devices", []), current)
	_section("RETICLE", "reticles", "reticle", data.get("reticles", []), current)
	_section("COLOUR THEME", "themes", "theme", data.get("themes", []), current)
	if OS.get_cmdline_user_args().has("--lo-test"):
		_lo_selftest()
	line("Loadout is cosmetic: it changes how the tag device, reticle and HUD look, never how far or how fast you tag.", C_MUTED, 15)

func _lo_selftest() -> void:
	await get_tree().process_frame
	ProfileManager.set_loadout("device", "device_sun")
	ProfileManager.set_loadout("theme", "amber")
	ProfileManager.set_loadout("reticle", "brackets")
	var disk: Dictionary = {}
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			disk = parsed
	var lo: Dictionary = disk.get("profile", {}).get("loadout", {})
	var ok := String(lo.get("device", "")) == "device_sun" and String(lo.get("theme", "")) == "amber" and String(lo.get("reticle", "")) == "brackets"
	print("LOADOUT_TEST disk=%s pass=%s" % [str(lo), str(ok)])
	get_tree().quit()

func _section(title: String, _key: String, field: String, items: Array, current: Dictionary) -> void:
	heading(title)
	for it in items:
		var row := panel_row()
		var id := String(it.get("id", ""))
		var cost := int(it.get("cost", 0))
		var selected := String(current.get(field, "")) == id
		var owned_ids: Array = ProfileManager.profile.get("unlocks", [])
		var owned: bool = cost == 0 or owned_ids.has(id)
		var label := row_label(row, String(it.get("name", id)), LKUI.C_TEXT, 16, 280.0)
		if selected:
			label.add_theme_color_override("font_color", LKUI.C_MINT)
		row_label(row, String(it.get("detail", "")), LKUI.C_MUTED, 14, 520.0)
		if selected:
			row_label(row, "SELECTED", LKUI.C_MINT, 14, 120.0)
		elif owned:
			var b := row_button(row, "Select", LKUI.C_MINT, 120.0)
			b.pressed.connect(func() -> void:
				ProfileManager.set_loadout(field, id)
				AudioManager.play_ui()
				SceneRouter.go("loadout", false)
			)
		else:
			var buy := row_button(row, "Unlock %d" % cost, Color("#f0b429"), 150.0)
			buy.disabled = ProfileManager.coins() < cost
			buy.pressed.connect(func() -> void:
				if ProfileManager.coins() < cost:
					return
				ProfileManager.add_coins(-cost)
				var unlocks: Array = ProfileManager.profile.get("unlocks", [])
				unlocks.append(id)
				ProfileManager.profile["unlocks"] = unlocks
				ProfileManager.set_loadout(field, id)
				AudioManager.play_ui()
				SceneRouter.go("loadout", false)
			)
