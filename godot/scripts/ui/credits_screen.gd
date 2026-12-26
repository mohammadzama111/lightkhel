extends LKScreen

func _ready() -> void:
	setup("CREDITS & LICENSES", "main_menu")
	heading("ENGINE")
	line("Godot Engine 4.7.2 — MIT licence — godotengine.org", C_TEXT, 16)
	heading("FONTS")
	line("Barlow and Barlow Condensed — Copyright 2017 The Barlow Project Authors — SIL Open Font License 1.1. Licence text ships at godot/assets/fonts/OFL.txt.", C_TEXT, 16)
	heading("ART AND AUDIO")
	line("Every 3D model (tag device, training drone), every sound effect and every UI element in this game was made for this project: models built in Blender from our own scripts, sounds synthesised for this project. No asset from another game is used or extracted.", C_TEXT, 16)
	heading("ASSET RECORD")
	line("The full record with sources and licence terms is in ASSET_LICENSES.md at the project root.", C_MUTED, 15)
