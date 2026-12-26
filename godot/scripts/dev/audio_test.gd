extends SceneTree
func _init():
	await process_frame
	var am = root.get_node_or_null("AudioManager")
	if am == null:
		print("AUDIO_TEST no AudioManager")
	else:
		am.selftest()
	quit()
