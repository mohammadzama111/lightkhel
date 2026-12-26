extends LKScreen

func _ready() -> void:
	setup("HOW TO PLAY", "main_menu")
	heading("THE LOOP")
	line("1. Pick a mode. 2. Point the reticle at a floating target or training drone. 3. Tap TAG. 4. Clear the wave, score points, earn coins and XP.", C_TEXT, 16)
	heading("CONTROLS")
	line("Drag on the right side of the screen to look around. Tap anywhere away from the buttons to tag. Pause is top-left. In Camera Mode you can turn on gyroscope look in Settings.", C_TEXT, 16)
	heading("SCORING")
	line("Energy Orb 10, Drifting Orb 15, Shielded Target 20, Bonus Orb 25, Training Drone 30, Fast Drone 40, Boss Drone 120. A miss costs nothing but the energy you spent.", C_TEXT, 16)
	heading("CAMERA MODE")
	line("Camera Mode draws targets over the live rear-camera picture. It is camera-assisted play, not room-tracking AR: targets sit in screen space. If the camera is unavailable or permission is denied, Classic 3D Mode plays the same game without it.", C_TEXT, 16)
	heading("FAIR PLAY")
	line("This is a friendly light-tag game. Targets are fictional devices and drones. There is no depiction of harm to people.", C_MUTED, 15)
