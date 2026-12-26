extends LKScreen
## LAN menu. Phase 5 is not implemented; this screen says so plainly and still
## shows what the lobby will contain.

func _ready() -> void:
	setup("LAN MULTIPLAYER", "main_menu")
	heading("NOT AVAILABLE YET")
	line(NetworkManager.note(), Color("#ff8a3d"), 17)
	line("Planned for Phase 5: host a room on the same Wi-Fi or hotspot, discover rooms automatically, fall back to joining by IP, lobby with ready state, host-authoritative scoring, disconnect handling.", C_MUTED, 15)
	heading("PLANNED LOBBY")
	line("Room name · host badge · player list · connection state · ready toggle · mode · team assignment · start match (host) · leave room", C_MUTED, 15)
	var row := panel_row()
	row_label(row, "Join by IP (planned)", LKUI.C_MUTED, 15, 320.0)
	var ip := LineEdit.new()
	ip.placeholder_text = "192.168.1.10"
	ip.custom_minimum_size = Vector2(280, 36)
	ip.editable = false
	row.add_child(ip)
	var b := row_button(row, "Join", LKUI.C_MUTED, 120.0)
	b.disabled = true
	line("The Join button stays disabled until the network layer exists, so nothing here pretends to connect.", C_MUTED, 14)
