extends LKScreen
## LAN lobby: host a room on the same Wi-Fi or hotspot, or join one by IP + code.

var _ip_field: LineEdit
var _code_field: LineEdit
var _status: Label


func _ready() -> void:
	setup("LAN MULTIPLAYER", "main_menu")
	heading("SAME WI-FI OR HOTSPOT")
	line("One phone hosts the room, the others join with its 4-digit code. No internet needed - both phones just have to be on the same network.", C_MUTED, 16)

	heading("HOST A ROOM")
	var host_row := panel_row()
	row_label(host_row, "Start a room and share the code with the others", C_TEXT, 16, 640.0)
	var host_btn := row_button(host_row, "HOST A ROOM", C_MINT, 240.0)
	host_btn.pressed.connect(_on_host)

	heading("JOIN A ROOM")
	var join_row := panel_row()
	row_label(join_row, "Host IP", C_MUTED, 15, 110.0)
	_ip_field = LineEdit.new()
	_ip_field.placeholder_text = "192.168.43.1"
	_ip_field.custom_minimum_size = Vector2(420, 88)
	_ip_field.size = Vector2(420, 88)
	_ip_field.add_theme_font_size_override("font_size", 20)
	join_row.add_child(_ip_field)
	row_label(join_row, "Code", C_MUTED, 15, 70.0)
	_code_field = LineEdit.new()
	_code_field.placeholder_text = "1234"
	_code_field.max_length = 4
	_code_field.custom_minimum_size = Vector2(160, 88)
	_code_field.size = Vector2(160, 88)
	_code_field.add_theme_font_size_override("font_size", 20)
	join_row.add_child(_code_field)
	var join_btn := row_button(join_row, "JOIN BY IP", C_MINT, 220.0)
	join_btn.pressed.connect(_on_join)

	_status = line("Not connected yet.", C_MINT, 17)
	line("Rooms on your network show up here on their own. If the hotspot blocks that, type the host's IP and code by hand.", C_MUTED, 14)

	NetworkManager.room_found.connect(func(code: String, ip: String, nm: String) -> void:
		_status.text = "Found %s at %s - tap JOIN BY IP to use it" % [nm, ip]
		_ip_field.text = ip
		_code_field.text = code)
	NetworkManager.start_discovery()

	for a in OS.get_cmdline_user_args():
		if a == "--lan-host":
			print("LAN_TEST host=%s code=%s" % [str(NetworkManager.host_room("test")), NetworkManager.room_code])
		elif a.begins_with("--lan-join="):
			var spec := a.substr(11).split(":")
			print("LAN_TEST join=%s" % str(NetworkManager.join_ip(spec[0], spec[1])))


func _on_host() -> void:
	if NetworkManager.host_room(ProfileManager.player_name()):
		_status.text = "ROOM CODE %s   ·   port %d   ·   waiting for players" % [
			NetworkManager.room_code, NetworkManager.port_for(NetworkManager.room_code)]
	else:
		_status.text = "Could not open a room on this network."
	AudioManager.play_ui()


func _on_join() -> void:
	var ip := _ip_field.text.strip_edges()
	var code := _code_field.text.strip_edges()
	if NetworkManager.join_ip(ip, code):
		_status.text = "Connecting to %s room %s ..." % [ip, code]
	else:
		_status.text = "Enter the host's IP and the 4-digit room code."
	AudioManager.play_ui()
