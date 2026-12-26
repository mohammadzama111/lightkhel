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
		# the round's own reward: without this the coins and xp on the results screen were never banked
		ProfileManager.add_coins(int(result.get("coins", 0)))
		ProfileManager.add_xp(int(result.get("xp", 0)))
	_bump_mission_counters(current_mode, result)
	match_ended.emit(result)

# the round counters missions.json asks for, written once per finished round
func _bump_mission_counters(mode: String, result: Dictionary) -> void:
	var counts := SaveManager.section("missions")
	var key := ""
	match mode:
		"practice": key = "practice_rounds"
		"time_challenge": key = "time_rounds"
		"camera": key = "camera_rounds"
		"lan": key = "lan_rounds"
	if key != "":
		counts[key] = int(counts.get(key, 0)) + 1
	# a clean round: at least one tag and every shot found a target
	var tags := int(result.get("tags", 0))
	var shots := int(result.get("shots", 0))
	if tags > 0 and shots > 0 and tags >= shots:
		counts["clean_rounds"] = int(counts.get("clean_rounds", 0)) + 1
	SaveManager.put_section("missions", counts)
	SaveManager.save_game()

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
