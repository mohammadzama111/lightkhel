extends Node
class_name MatchController
## One match: timer, score, accuracy, combo, and the result dictionary every
## screen reads. Data-driven points come from data/targets.json.

signal tick(remaining: float)
signal finished(result: Dictionary)

var mode := "solo"
var duration := 120.0
var remaining := 120.0
var running := false
var score := 0
var shots := 0
var tags := 0
var combo := 0
var best_combo := 0
var points := {}

func _ready() -> void:
	_load_points()

func _load_points() -> void:
	var f := FileAccess.open("res://data/targets.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for t in parsed.get("targets", []):
			points[String(t.get("id", ""))] = int(t.get("points", 10))

func start(new_mode: String, seconds: float) -> void:
	mode = new_mode
	duration = seconds
	remaining = seconds
	score = 0
	shots = 0
	tags = 0
	combo = 0
	best_combo = 0
	running = true
	GameManager.start_match(mode)

func _process(delta: float) -> void:
	if not running:
		return
	remaining = maxf(0.0, remaining - delta)
	tick.emit(remaining)
	if remaining <= 0.0:
		finish()

func register_shot() -> void:
	if running:
		shots += 1

func register_tag(target_id: String, fallback := 10) -> int:
	if not running:
		return 0
	var value: int = int(points.get(target_id, fallback))
	tags += 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	var gained := value
	if combo >= 3:
		gained += 10
	score += gained
	return gained

func register_miss() -> void:
	combo = 0

func accuracy() -> float:
	if shots <= 0:
		return 0.0
	return clampf(float(tags) / float(shots), 0.0, 1.0)

func finish() -> void:
	if not running:
		return
	running = false
	var result := {
		"mode": mode,
		"score": score,
		"tags": tags,
		"shots": shots,
		"accuracy": accuracy(),
		"best_combo": best_combo,
		"xp": int(round(score * 0.25)),
		"coins": int(round(score * 0.05)) + 15,
	}
	GameManager.end_match(result)
	finished.emit(result)
