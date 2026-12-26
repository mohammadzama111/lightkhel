extends Node
## Match-level state: which mode is running, the score of the current round.

signal match_started(mode: String)
signal match_ended(result: Dictionary)

const MODES := ["solo", "practice", "classic", "camera", "time_challenge", "team", "lan"]

var current_mode := ""
var in_match := false
var last_result: Dictionary = {}

func start_match(mode: String) -> void:
	current_mode = mode
	in_match = true
	match_started.emit(mode)

func end_match(result: Dictionary) -> void:
	last_result = result
	in_match = false
	if not current_mode in ["practice"]:
		ProfileManager.record_match(current_mode, int(result.get("score", 0)),
			float(result.get("accuracy", 0.0)), int(result.get("tags", 0)))
	match_ended.emit(result)

func mode_label(mode: String) -> String:
	match mode:
		"solo": return "Solo"
		"practice": return "Practice"
		"classic": return "Classic 3D"
		"camera": return "Camera Mode"
		"time_challenge": return "Time Challenge"
		"team": return "Team"
		"lan": return "LAN"
		_: return "Unknown"
