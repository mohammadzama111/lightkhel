extends Node
## Local player profile and progression. Everything lives in the save file.

signal profile_changed

const XP_PER_LEVEL := 500

var profile: Dictionary = {}

func _ready() -> void:
	profile = SaveManager.section("profile")
	if profile.is_empty():
		profile = {
			"name": "Player",
			"xp": 0,
			"level": 1,
			"coins": 0,
			"matches": 0,
			"tags": 0,
			"unlocks": ["device_default"],
			"loadout": {"device": "device_default", "reticle": "ring", "theme": "mint"},
		}
		SaveManager.put_section("profile", profile)
		SaveManager.save_game()

func player_name() -> String:
	return String(profile.get("name", "Player"))

func set_player_name(v: String) -> void:
	profile["name"] = v.strip_edges().substr(0, 18) if v.strip_edges() != "" else "Player"
	_commit()

func level() -> int:
	return int(profile.get("level", 1))

func xp() -> int:
	return int(profile.get("xp", 0))

func coins() -> int:
	return int(profile.get("coins", 0))

func add_xp(amount: int) -> bool:
	profile["xp"] = xp() + maxi(amount, 0)
	var levelled := false
	while int(profile["xp"]) >= XP_PER_LEVEL:
		profile["xp"] = int(profile["xp"]) - XP_PER_LEVEL
		profile["level"] = level() + 1
		levelled = true
	_commit()
	return levelled

func add_coins(amount: int) -> void:
	profile["coins"] = coins() + amount
	_commit()

func record_match(mode: String, score: int, accuracy: float, tags: int) -> void:
	profile["matches"] = int(profile.get("matches", 0)) + 1
	profile["tags"] = int(profile.get("tags", 0)) + tags
	var best: Dictionary = SaveManager.section("best_scores")
	if score > int(best.get(mode, 0)):
		best[mode] = score
	SaveManager.put_section("best_scores", best)
	var history: Array = SaveManager.data.get("history", [])
	history.push_front({"mode": mode, "score": score, "accuracy": accuracy, "at": Time.get_datetime_string_from_system()})
	while history.size() > 20:
		history.pop_back()
	SaveManager.data["history"] = history
	_commit()

func best_score(mode: String) -> int:
	var best: Dictionary = SaveManager.section("best_scores")
	return int(best.get(mode, 0))

func loadout() -> Dictionary:
	var l: Variant = profile.get("loadout", {})
	return l if l is Dictionary else {}

func set_loadout(key: String, value: String) -> void:
	var l := loadout()
	l[key] = value
	profile["loadout"] = l
	_commit()

func _commit() -> void:
	SaveManager.put_section("profile", profile)
	SaveManager.save_game()
	profile_changed.emit()
