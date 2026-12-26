extends Node
## Device capabilities and the quality presets that follow from them.

var preset := "low"
var render_scale := 0.7
var shadows := false
var particles := 0.4

func _ready() -> void:
	detect()

func detect() -> void:
	var mem := OS.get_static_memory_usage()
	var name := OS.get_name()
	var low := name == "Android"
	if name == "Android":
		# entry-level Android: keep the Low preset until a device proves otherwise
		preset = "low"
	else:
		preset = "medium"
	print("PERF device=%s preset=%s static_mem=%d" % [name, preset, mem])

func apply_preset(new_preset: String, scale: float) -> void:
	preset = new_preset
	render_scale = scale
	match preset:
		"high":
			shadows = true
			particles = 1.0
		"medium":
			shadows = true
			particles = 0.7
		_:
			shadows = false
			particles = 0.4
	var vp := get_viewport()
	if vp != null and scale > 0.0:
		vp.scaling_3d_scale = scale
	print("PERF preset=%s scale=%.2f shadows=%s" % [preset, render_scale, str(shadows)])

func report() -> String:
	return "preset=%s scale=%.2f shadows=%s fps=%d" % [preset, render_scale, str(shadows), Engine.get_frames_per_second()]
