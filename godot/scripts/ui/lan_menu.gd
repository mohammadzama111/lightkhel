extends LKScreen
## LAN menu. Phase 5 is not implemented; this screen says so plainly and still
## shows what the lobby will contain.

var _ip_field: LineEdit
var _code_field: LineEdit
var _status: Label

func _ready() -> void:
	setup("LAN MULTIPLAYER", "main_menu")
	heading("NOT AVAILABLE YET")
	line(NetworkManager.note(), C_MUTED, 16)
	# host side
	var host_btn := LKUI.button("HOST A ROOM", C_MINT, true)
	host_btn.position = Vector2(40, 300)
	host_btn.pressed.connect(func() -> void:
		if NetworkManager.host_room(ProfileManager.player_name()):
			_status.text = "ROOM CODE %s   ·   port %d" % [NetworkManager.room_code, NetworkManager.port_for(NetworkManager.room_code)]
			AudioManager.play_ui())
	add_child(host_btn)
	# guest side: discovered rooms, then manual IP + code
	var join_btn := LKUI.button("JOIN BY IP", C_MINT, true)
	join_btn.position = Vector2(40, 380)
	join_btn.pressed.connect(func() -> void:
		var ip := _ip_field.text.strip_edges()
		var code := _code_field.text.strip_edges()
		if NetworkManager.join_ip(ip, code):
			_status.text = "Connecting to %s room %s ..." % [ip, code]
		else:
			_status.text = "Enter the host's IP and the 4-digit room code."
		AudioManager.play_ui())
	add_child(join_btn)
	_ip_field = LineEdit.new()
	_ip_field.placeholder_text = "host IP, e.g. 192.168.43.1"
	_ip_field.position = Vector2(300, 386)
	_ip_field.size = Vector2(360, 46)
	add_child(_ip_field)
	_code_field = LineEdit.new()
	_code_field.placeholder_text = "code"
	_code_field.position = Vector2(680, 386)
	_code_field.size = Vector2(140, 46)
	_code_field.max_length = 4
	add_child(_code_field)
	_status = Label.new()
	_status.position = Vector2(40, 450)
	_status.size = Vector2(1100, 40)
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", C_MINT)
	add_child(_status)
	NetworkManager.room_found.connect(func(code: String, ip: String, nm: String) -> void:
		_status.text = "Found %s at %s - tap JOIN BY IP to use it" % [nm, ip]
		_ip_field.text = ip
		_code_field.text = code)
	NetworkManager.start_discovery()
	line("Hotspot blocks broadcast? Type the host's IP and code by hand - same room, no internet needed.", C_MUTED, 14)
	# headless checks
	for a in OS.get_cmdline_user_args():
		if a == "--lan-host":
			print("LAN_TEST host=%s code=%s" % [str(NetworkManager.host_room("test")), NetworkManager.room_code])
		elif a.begins_with("--lan-join="):
			var spec := a.substr(11).split(":")
			print("LAN_TEST join=%s" % str(NetworkManager.join_ip(spec[0], spec[1])))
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
