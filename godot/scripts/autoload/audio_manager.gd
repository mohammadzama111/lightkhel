extends Node
## Music and SFX through named buses; one place that knows how to play UI sounds.

const CLICK := preload("res://assets/sfx/click.wav")
const TOGGLE := preload("res://assets/sfx/ui_toggle.wav")
const AMBIENT := preload("res://assets/sfx/ambient_loop.wav")

var _ui: AudioStreamPlayer
var _music: AudioStreamPlayer

func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ui = AudioStreamPlayer.new()
	_ui.bus = "SFX"
	add_child(_ui)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = -6.0
	add_child(_music)
	apply_volumes()

# background loop; menus and matches share one player so the loop never stacks
func play_music(stream: AudioStream = null, loop: bool = true) -> void:
	if _music == null:
		return
	var s: AudioStream = stream if stream != null else AMBIENT
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	if _music.stream == s and _music.playing:
		return
	_music.stream = s
	_music.play()

func stop_music() -> void:
	if _music != null:
		_music.stop()

func play_toggle() -> void:
	play_ui(TOGGLE)

func selftest() -> void:
	play_music()
	var loop_ok := false
	if _music != null and _music.stream is AudioStreamWAV:
		loop_ok = (_music.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	print("AUDIO_TEST buses=%s music_playing=%s music_loop=%s music_len=%.2f click_len=%.2f toggle_len=%.2f master_db=%.2f music_db=%.2f sfx_db=%.2f" % [
		str([AudioServer.get_bus_name(0), AudioServer.get_bus_name(AudioServer.get_bus_index("Music")), AudioServer.get_bus_name(AudioServer.get_bus_index("SFX"))]),
		str(is_music_playing()), str(loop_ok),
		float(_music.stream.get_length()) if _music.stream != null else 0.0,
		CLICK.get_length(), TOGGLE.get_length(),
		AudioServer.get_bus_volume_db(0), AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))])

func is_music_playing() -> bool:
	return _music != null and _music.playing

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func apply_volumes() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	var master := float(sm.get_value("master", 1.0)) if sm != null else 1.0
	var muted := bool(sm.get_value("mute", false)) if sm != null else false
	AudioServer.set_bus_mute(0, muted)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master, 0.0001)))
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi != -1:
		var mv: float = float(sm.get_value("music", 0.7)) if sm != null else 0.7
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(mv, 0.0001)))
	if si != -1:
		var sv: float = float(sm.get_value("sfx", 0.9)) if sm != null else 0.9
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(sv, 0.0001)))

func play_ui(stream: AudioStream = null) -> void:
	if _ui == null:
		return
	_ui.stream = stream if stream != null else CLICK
	_ui.play()

func play_sfx(path: String) -> void:
	var s: Resource = load(path)
	if s is AudioStream:
		play_ui(s)
