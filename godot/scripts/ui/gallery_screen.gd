extends LKScreen
## Robot Gallery: every target type from data/targets.json with its points and note.

func _ready() -> void:
	setup("ROBOT GALLERY", "main_menu")
	line("Fictional training targets. Tag them to score; none of them is a real object.", C_MUTED, 15)
	var f := FileAccess.open("res://data/targets.json", FileAccess.READ)
	var data: Dictionary = {}
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			data = parsed
	for t in data.get("targets", []):
		var row := panel_row()
		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(28, 28)
		swatch.add_theme_stylebox_override("panel", LKUI.box(Color(String(t.get("colour", "#2fe3b6"))), 14))
		row.add_child(swatch)
		row_label(row, String(t.get("name", "")), LKUI.C_TEXT, 17, 300.0)
		row_label(row, "%d pts" % int(t.get("points", 0)), LKUI.C_MINT, 15, 110.0)
		row_label(row, String(t.get("note", "")), LKUI.C_MUTED, 14, 620.0)
