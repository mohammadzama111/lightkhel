extends Node
## Settings with defaults, validation, persistence and immediate application.

signal changed(key: String, value: Variant)

const DEFAULTS := {
	"graphics_preset": "low",
	"fps_limit": 30,
	"render_scale": 0.7,
	"camera_quality": "low",
	"touch_sensitivity": 1.0,
	"gyro_enabled": false,
	"gyro_sensitivity": 1.0,
	"invert_gyro": false,
	"button_scale": 1.0,
	"master": 1.0,
	"music": 0.7,
	"sfx": 0.9,
	"mute": false,
	"vibrate": true,
	"language": "en",
}

var values: Dictionary = {}

func _ready() -> void:
	reload()
	apply()

func reload() -> void:
	values = DEFAULTS.duplicate(true)
	var stored: Variant = SaveManager.data.get("settings", {})
	if stored is Dictionary:
		for k in DEFAULTS.keys():
			if stored.has(k):
				values[k] = stored[k]
	validate()

func validate() -> void:
	values["graphics_preset"] = _one_of(values["graphics_preset"], ["low", "medium", "high"], "low")
	values["camera_quality"] = _one_of(values["camera_quality"], ["low", "medium", "high"], "low")
	values["fps_limit"] = _one_of(int(values["fps_limit"]), [30, 60, 0], 30)
	values["render_scale"] = clampf(float(values["render_scale"]), 0.5, 1.0)
	values["touch_sensitivity"] = clampf(float(values["touch_sensitivity"]), 0.3, 3.0)
	values["gyro_sensitivity"] = clampf(float(values["gyro_sensitivity"]), 0.2, 3.0)
	values["button_scale"] = clampf(float(values["button_scale"]), 0.8, 1.4)
	for k in ["master", "music", "sfx"]:
		values[k] = clampf(float(values[k]), 0.0, 1.0)
	for k in ["gyro_enabled", "invert_gyro", "mute", "vibrate"]:
		values[k] = bool(values[k])

func _one_of(v: Variant, allowed: Array, fallback: Variant) -> Variant:
	return v if allowed.has(v) else fallback

func get_value(key: String, fallback: Variant = null) -> Variant:
	return values.get(key, fallback)

func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("settings: unknown key %s" % key)
		return
	values[key] = value
	validate()
	apply()
	SaveManager.data["settings"] = values.duplicate(true)
	SaveManager.save_game()
	changed.emit(key, values[key])

func apply() -> void:
	Engine.max_fps = int(values["fps_limit"])
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.apply_volumes()
	var perf := get_node_or_null("/root/PerformanceManager")
	if perf != null and perf.has_method("apply_preset"):
		perf.apply_preset(String(values["graphics_preset"]), float(values["render_scale"]))

func reset_defaults() -> void:
	values = DEFAULTS.duplicate(true)
	validate()
	apply()
	SaveManager.data["settings"] = values.duplicate(true)
	SaveManager.save_game()
	changed.emit("all", null)
