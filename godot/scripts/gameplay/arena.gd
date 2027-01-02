extends Node3D
## LightKhel arena: first-person blaster, SOLO drone waves, HUD.
## Everything is built in code so the whole slice lives in one reviewable file.

# Light theme: the arena is a bright indoor room, and the HUD text is dark so it
# stays readable against it.
const C_MINT := Color("#0fa88a")
const C_GOLD := Color("#b0730a")
const C_TEXT := Color("#0f1720")
const C_MUTED := Color("#5c6b7a")
const C_DANGER := Color("#d93a3a")

const ROOM := 16.0
const EYE := 1.62
const DRONE_HP := 300.0
const HIT_DAMAGE := 100.0

const MATCH_SCRIPT := preload("res://scripts/gameplay/match_controller.gd")
const BLASTER_MODEL := preload("res://assets/models/emitter.glb")
const DRONE_MODEL := preload("res://assets/models/drone.glb")

const SFX_FIRE := preload("res://assets/sfx/laser.wav")
const SFX_EMPTY := preload("res://assets/sfx/empty.wav")
const SFX_RELOAD := preload("res://assets/sfx/reload.wav")
const SFX_HIT := preload("res://assets/sfx/hit.wav")
const SFX_WAVE := preload("res://assets/sfx/wave_start.wav")
const SFX_TAG := preload("res://assets/sfx/tag_ok.wav")

var cam: Camera3D
var accent := C_MINT
var _reticle_kind := "ring"
var _device_skin := "device_default"
const SKIN_LENS := {
	"device_default": Color(0.85, 0.97, 1.0),
	"device_arc": Color(0.37, 0.88, 1.0),
	"device_sun": Color(1.0, 0.69, 0.33),
}

# what the player picked in the loadout screen, applied to the round
func _apply_loadout() -> void:
	var lo: Dictionary = ProfileManager.loadout()
	match String(lo.get("theme", "mint")):
		"violet": accent = Color("#8f7bff")
		"amber": accent = Color("#ffb054")
		_: accent = accent
	_reticle_kind = String(lo.get("reticle", "ring"))
	_device_skin = String(lo.get("device", "device_default"))
	# dev overrides so a still can show each variant without touching the save
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--theme="):
			match a.substr(8):
				"violet": accent = Color("#8f7bff")
				"amber": accent = Color("#ffb054")
				_: accent = accent
		elif a.begins_with("--reticle="):
			_reticle_kind = a.substr(10)
		elif a.begins_with("--device="):
			_device_skin = a.substr(9)
var yaw := 0.0
var pitch := 0.0
var drones: Array[Node3D] = []
var score := 0
var _energy_fill: Panel
var _ammo_segs: Array[Panel] = []
var match_ctl: Node
var orbs: Array[Node3D] = []
var target_defs: Dictionary = {}
var _orb_time := 0.0
var match_seconds := 120.0
var health := 100.0
var wave := 1
var ammo := 30
var mag := 30
var reloading := false
var sfx_fire: AudioStreamPlayer
var sfx_empty: AudioStreamPlayer
var sfx_reload: AudioStreamPlayer
var sfx_hit: AudioStreamPlayer
var sfx_wave: AudioStreamPlayer
var sfx_tag: AudioStreamPlayer
var _muzzle_node: MeshInstance3D
var firing_cool := 0.0
var wave_pending := 0
var hud_score: Label
var hud_health: Label
var hud_wave: Label
var hud_ammo: Label
var hit_marker: ColorRect
var _practice := false
var _team := false
var team_a := 0
var team_b := 0
var _bot_a_t := 3.5
var _bot_b_t = 4.2
var _shot_path := ""
var _frames := 0
var _time_challenge := false

func _ready() -> void:
	_apply_loadout()
	AudioManager.play_music()
	_build_room()
	_build_player()
	_build_hud()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
		# dev audit hooks: open an overlay so --buttons-test can measure it
		if a == "--audit-open=pause":
			_open_pause.call_deferred()
		elif a == "--audit-open=tutorial":
			_tut_begin.call_deferred()
	_practice = "--practice" in OS.get_cmdline_user_args() or GameManager.current_mode == "practice"
	_team = "--team" in OS.get_cmdline_user_args() or GameManager.current_mode == "team"
	_time_challenge = "--time-challenge" in OS.get_cmdline_user_args() or GameManager.current_mode == "time_challenge"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="):
			wave = maxi(1, int(a.substr(7)))
	_load_targets()
	_start_wave()
	_start_match()
	if "--selftest" in OS.get_cmdline_user_args():
		_selftest()
	if "--pause-shot" in OS.get_cmdline_user_args():
		_open_pause()
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/downloads/lk-pause.png")
		print("SHOT /downloads/lk-pause.png")
		get_tree().quit()
	if "--best-test" in OS.get_cmdline_user_args():
		# the exact chain the results screen reads: end_match -> record_match -> best_score
		await get_tree().process_frame
		GameManager.end_match({"mode": "solo", "score": 340, "tags": 12, "shots": 15,
			"accuracy": 0.8, "best_combo": 5, "xp": 85, "coins": 32})
		print("BEST_TEST saved=%d coins=%d" % [ProfileManager.best_score("solo"), ProfileManager.coins()])
		get_tree().quit()
	if "--drag-test" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		var y0 := yaw
		var ev := InputEventScreenDrag.new()
		ev.relative = Vector2(120, -40)
		ev.position = Vector2(640, 360)
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
		print("DRAG_TEST yaw_before=%.3f yaw_after=%.3f turned=%s pitched=%s" % [
			y0, yaw, str(absf(yaw - y0) > 0.05), str(pitch > 0.0)])
		get_tree().quit()
	if "--pause-test" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		_open_pause()
		var shown := _pause_layer != null and get_tree().paused
		_close_pause()
		var resumed := not get_tree().paused
		print("PAUSE_TEST overlay=%s paused=%s resumed=%s" % [str(shown), str(shown), str(resumed)])
		get_tree().quit()

func _build_room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#dbe6ef")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#dbe7f0")
	e.ambient_light_energy = 0.88
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.48
	e.tonemap_white = 4.0
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.15
	e.fog_enabled = true
	e.fog_light_color = Color("#c3d2de")
	e.fog_density = 0.0035
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.30
	sun.rotation_degrees = Vector3(-58, -40, 0)
	sun.light_color = Color("#ffffff")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	# corner fills so the room reads as a room and not a black box; the mood stays dark
	for spot in [Vector3(-10, 4.5, -10), Vector3(10, 4.5, -10), Vector3(-10, 4.5, 10), Vector3(10, 4.5, 10)]:
		var fill := OmniLight3D.new()
		fill.position = spot
		fill.light_color = Color("#3fd8c0")
		fill.light_energy = 1.6
		fill.omni_range = 16.0
		fill.omni_attenuation = 1.4
		add_child(fill)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(ROOM * 2, ROOM * 2)
	var floor := MeshInstance3D.new()
	floor.mesh = floor_mesh
	var fm := ShaderMaterial.new()
	fm.shader = load("res://assets/shaders/arena_floor.gdshader")
	floor.material_override = fm
	add_child(floor)

	# glowing floor grid lines, cheap and readable at phone size
	for i in 9:
		var x := -ROOM + float(i) * (ROOM * 2.0 / 8.0)
		_grid_line(Vector3(x, 0.01, 0), Vector3(0.06, 0.01, ROOM * 2))
		var z := -ROOM + float(i) * (ROOM * 2.0 / 8.0)
		_grid_line(Vector3(0, 0.01, z), Vector3(ROOM * 2, 0.01, 0.06))

	_wall(Vector3(0, 3, -ROOM), Vector3(ROOM * 2, 6, 0.4))
	_wall(Vector3(0, 3, ROOM), Vector3(ROOM * 2, 6, 0.4))
	_wall(Vector3(-ROOM, 3, 0), Vector3(0.4, 6, ROOM * 2))
	_wall(Vector3(ROOM, 3, 0), Vector3(0.4, 6, ROOM * 2))

	for p in [Vector3(-6, 0.8, -6), Vector3(6, 0.8, -5), Vector3(0, 0.8, -9), Vector3(-8, 0.8, 3)]:
		_crate(p)
	_ceiling()
	_ceiling_strips()
	# one cooler light deep in the room so the far wall is not a flat plane
	var deep := OmniLight3D.new()
	deep.position = Vector3(0, 4.2, -9.5)
	deep.light_color = Color("#9fd8ff")
	deep.light_energy = 2.2
	deep.omni_range = 22.0
	deep.omni_attenuation = 1.2
	add_child(deep)

func _ceiling() -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(ROOM * 2, 0.2, ROOM * 2)
	m.mesh = bm
	m.position = Vector3(0, 6.05, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#aebdca")
	mat.roughness = 0.95
	m.material_override = mat
	add_child(m)

func _ceiling_strips() -> void:
	# thin emissive bars overhead: cheap depth, and they give the floor something to catch
	for z in [-7.5, -2.5, 2.5, 7.5]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(ROOM * 1.6, 0.08, 0.28)
		m.mesh = bm
		m.position = Vector3(0, 5.7, z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 1.0, 0.92)
		mat.emission_enabled = true
		mat.emission = Color(0.45, 0.95, 0.85)
		mat.emission_energy_multiplier = 2.4
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mat
		add_child(m)

func _grid_line(pos: Vector3, size: Vector3) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	var mat := StandardMaterial3D.new()
	var dim := Color(0.18, 0.52, 0.46, 1.0)
	mat.albedo_color = dim
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.55
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)

func _wall(pos: Vector3, size: Vector3) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/arena_wall.gdshader")
	m.material_override = mat
	add_child(m)

func _crate(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 1.6, 1.6)
	m.mesh = bm
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#16233c")
	mat.roughness = 0.75
	mat.metallic = 0.15
	m.material_override = mat
	add_child(m)
	# lid plate, edge trim and a corner brace so a crate reads as a crate
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.66, 0.10, 1.66)
	lid.mesh = lm
	lid.position = pos + Vector3(0, 0.83, 0)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#20304f")
	lmat.roughness = 0.6
	lid.material_override = lmat
	add_child(lid)
	for sx in [-1.0, 1.0]:
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.06, 1.6, 0.06)
		trim.mesh = tm
		trim.position = pos + Vector3(sx * 0.78, 0, 0.78)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.18, 0.52, 0.46, 1.0)
		tmat.roughness = 0.5
		trim.material_override = tmat
		add_child(trim)
	var band := MeshInstance3D.new()
	var bam := BoxMesh.new()
	bam.size = Vector3(1.62, 0.12, 1.62)
	band.mesh = bam
	band.position = pos + Vector3(0, -0.2, 0)
	var bamat := StandardMaterial3D.new()
	bamat.albedo_color = Color(0.12, 0.18, 0.30)
	bamat.roughness = 0.85
	band.material_override = bamat
	add_child(band)

func _build_player() -> void:
	cam = Camera3D.new()
	cam.position = Vector3(0, EYE, 6)
	cam.fov = 78.0
	add_child(cam)
	_build_blaster()

func _build_blaster() -> void:
	# First-person blaster: own model, built in Blender, held right of centre.
	var rig := Node3D.new()
	rig.position = Vector3(0.25, -0.21, -0.62)
	rig.scale = Vector3(0.55, 0.55, 0.55)
	cam.add_child(rig)

	var model: Node3D = BLASTER_MODEL.instantiate()
	model.rotation_degrees = Vector3(-90, 180, 0)
	rig.add_child(model)
	var lens_col: Color = SKIN_LENS.get(_device_skin, SKIN_LENS["device_default"])
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var src: Material = (mi as MeshInstance3D).get_active_material(0)
		if src is StandardMaterial3D:
			var nm := String((src as StandardMaterial3D).resource_name)
			if nm.findn("Lens") >= 0 or nm.findn("Mint") >= 0:
				var dup := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.emission = lens_col
				if nm.findn("Lens") >= 0:
					dup.albedo_color = lens_col.lerp(Color(1, 1, 1), 0.55)
					dup.emission_energy_multiplier = 3.0
				else:
					dup.albedo_color = lens_col.darkened(0.15)
					dup.emission_energy_multiplier = 0.55
				(mi as MeshInstance3D).set_surface_override_material(0, dup)

	var muzzle := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.022
	sm.height = 0.044
	muzzle.mesh = sm
	muzzle.position = Vector3(0, 0.012, -0.37)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = accent
	mm.emission_enabled = true
	mm.emission = accent
	mm.emission_energy_multiplier = 3.0
	muzzle.material_override = mm
	muzzle.visible = false
	rig.add_child(muzzle)
	_muzzle_node = muzzle

	var lamp := OmniLight3D.new()
	lamp.light_color = accent
	lamp.light_energy = 0.5
	lamp.omni_range = 1.6
	lamp.position = Vector3(0, 0.05, -0.2)
	rig.add_child(lamp)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	hud_score = _hud_label(root, Vector2(132, 14), "SCORE  0", 20, C_TEXT)
	hud_health = _hud_label(root, Vector2(132, 50), "ENERGY", 13, C_MUTED)
	# energy meter under the score
	var meter_bg := Panel.new()
	meter_bg.position = Vector2(132, 72)
	meter_bg.size = Vector2(220, 12)
	meter_bg.add_theme_stylebox_override("panel", LKUI.box(Color(1, 1, 1, 0.14), 6))
	root.add_child(meter_bg)
	_energy_fill = Panel.new()
	_energy_fill.position = Vector2(0, 0)
	_energy_fill.size = Vector2(220, 12)
	_energy_fill.add_theme_stylebox_override("panel", LKUI.box(accent, 6))
	meter_bg.add_child(_energy_fill)
	# wave + timer pill, top centre
	var wave_pill := Panel.new()
	wave_pill.position = Vector2(520, 16)
	wave_pill.size = Vector2(240, 40)
	wave_pill.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.75), 20, Color(1, 1, 1, 0.12), 1))
	root.add_child(wave_pill)
	hud_wave = Label.new()
	hud_wave.text = "WAVE 1  ·  120s"
	hud_wave.position = Vector2(0, 8)
	hud_wave.size = Vector2(240, 26)
	hud_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_wave.add_theme_font_override("font", LKUI.MEDIUM)
	hud_wave.add_theme_font_size_override("font_size", 18)
	hud_wave.add_theme_color_override("font_color", Color("#eaf6f4"))
	hud_wave.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	hud_wave.add_theme_constant_override("outline_size", 3)
	wave_pill.add_child(hud_wave)
	hud_ammo = _hud_label(root, Vector2(1090, 22), "30 / 30", 20, C_TEXT)
	hud_ammo.size = Vector2(160, 30)
	hud_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# magazine strip: five segments that empty as ammo drops
	for i in 5:
		var seg := Panel.new()
		seg.position = Vector2(1090 + i * 34, 56)
		seg.size = Vector2(28, 8)
		seg.add_theme_stylebox_override("panel", LKUI.box(accent, 3))
		root.add_child(seg)
		_ammo_segs.append(seg)

	# reticle: mint ring + centre dot
	var ring := Panel.new()
	ring.position = Vector2(622, 342)
	ring.size = Vector2(36, 36)
	ring.add_theme_stylebox_override("panel", LKUI.box(Color(0, 0, 0, 0), 18, Color(1, 1, 1, 0.55), 2))
	root.add_child(ring)
	var dot := Panel.new()
	dot.position = Vector2(636, 356)
	dot.size = Vector2(8, 8)
	dot.add_theme_stylebox_override("panel", LKUI.box(accent, 4))
	root.add_child(dot)
	match _reticle_kind:
		"dot":
			ring.visible = false
			dot.position = Vector2(632, 352)
			dot.size = Vector2(16, 16)
			dot.add_theme_stylebox_override("panel", LKUI.box(accent, 8))
		"brackets":
			ring.visible = false
			dot.position = Vector2(637, 357)
			dot.size = Vector2(6, 6)
			for corner in [Vector2(614, 334), Vector2(648, 334), Vector2(614, 368), Vector2(648, 368)]:
				var arm := Panel.new()
				arm.position = corner
				arm.size = Vector2(14, 3)
				arm.add_theme_stylebox_override("panel", LKUI.box(accent, 2))
				root.add_child(arm)
				var arm2 := Panel.new()
				arm2.position = corner
				arm2.size = Vector2(3, 14)
				arm2.add_theme_stylebox_override("panel", LKUI.box(accent, 2))
				root.add_child(arm2)

	hit_marker = ColorRect.new()
	hit_marker.color = Color(accent.r, accent.g, accent.b, 0.0)
	hit_marker.position = Vector2(626, 346)
	hit_marker.size = Vector2(28, 28)
	root.add_child(hit_marker)

	# pause, top-left corner
	var pause := LKUI.square("", accent, 96)
	pause.icon = LKUI.icon("pause")
	pause.add_theme_constant_override("icon_max_width", 40)
	pause.custom_minimum_size = Vector2(96, 88)
	pause.size = Vector2(96, 88)
	pause.position = Vector2(16, 10)
	pause.pressed.connect(_open_pause)
	root.add_child(pause)

	# TAG is the biggest button on screen
	var fire := LKUI.button("TAG", accent, true, "tag")
	fire.position = Vector2(1108, 592)
	fire.custom_minimum_size = Vector2(140, 100)
	fire.add_theme_font_size_override("font_size", 20)
	fire.add_theme_stylebox_override("normal", LKUI.box(accent, 50, accent, 2))
	fire.add_theme_stylebox_override("hover", LKUI.box(accent.darkened(0.12), 50, accent.lightened(0.2), 3))
	fire.add_theme_stylebox_override("pressed", LKUI.box(accent.darkened(0.25), 50, accent.lightened(0.2), 3))
	fire.button_down.connect(_fire)

	sfx_fire = _sfx_player(SFX_FIRE, -4.0)
	sfx_empty = _sfx_player(SFX_EMPTY, -8.0)
	sfx_reload = _sfx_player(SFX_RELOAD, -6.0)
	sfx_hit = _sfx_player(SFX_HIT, -3.0)
	sfx_wave = _sfx_player(SFX_WAVE, -2.0)
	sfx_tag = _sfx_player(SFX_TAG, -4.0)
	root.add_child(fire)

func _hud_label(parent: Control, pos: Vector2, text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	# a light halo so the numbers stay readable on a small phone screen
	l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.60))
	l.add_theme_constant_override("outline_size", 5)
	parent.add_child(l)
	return l

func _load_targets() -> void:
	var f := FileAccess.open("res://data/targets.json", FileAccess.READ)
	if f == null:
		push_warning("arena: targets.json missing")
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for t in parsed.get("targets", []):
			target_defs[String(t.get("id", ""))] = t

func _start_wave() -> void:
	if sfx_wave != null and wave > 1:
		sfx_wave.play()
	wave_pending = 3 + wave
	for i in wave_pending:
		_spawn_drone(i)
	# a shielded target joins from wave 2; the boss drone shows up every fifth wave
	if wave >= 2:
		_spawn_orb("target_shielded")
	if wave % 5 == 0 and not _practice:
		_spawn_drone(wave_pending + 1, "drone_boss", -PI * 0.5)
	# orbs sit in the room between the drones, straight out of data/targets.json
	var pool := ["orb_basic", "orb_basic", "orb_moving"]
	if wave % 3 == 0:
		pool.append("orb_bonus")
	for i in 2 + wave:
		_spawn_orb(String(pool[i % pool.size()]))
	var ids := []
	for d in drones:
		ids.append(String(d.get_meta("target_id", "?")))
	for o in orbs:
		ids.append(String(o.get_meta("target_id", "?")))
	print("WAVE_START wave=%d targets=%d %s" % [wave, ids.size(), str(ids)])

func _spawn_orb(id: String) -> void:
	if not target_defs.has(id):
		return
	var def: Dictionary = target_defs[id]
	var col := Color(String(def.get("colour", "#7ef7ea")))
	var size := float(def.get("size", 0.45))
	var orb := Node3D.new()
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size * 0.5
	sm.height = size
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	mat.metallic = 0.0
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.85
	orb.add_child(mi)
	mi.material_override = mat
	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = size * 0.62
	tm.outer_radius = size * 0.72
	tm.rings = 20
	tm.ring_segments = 6
	halo.mesh = tm
	halo.rotation_degrees = Vector3(90, 0, 0)
	halo.material_override = mat
	orb.add_child(halo)
	var shp := int(def.get("hp", 1))
	if shp > 1:
		var shield := MeshInstance3D.new()
		var ssm := SphereMesh.new()
		ssm.radius = size * 0.92
		ssm.height = size * 1.84
		ssm.radial_segments = 20
		ssm.rings = 12
		shield.mesh = ssm
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(String(def.get("colour", "#8fb8ff")))
		smat.albedo_color.a = 0.30
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shield.material_override = smat
		orb.add_child(shield)
		orb.set_meta("shield_node", shield)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = maxf(size * 0.6, 0.3)
	cs.shape = sphere
	body.add_child(cs)
	orb.add_child(body)
	# keep orbs down-range of the player so they are always in play, not behind the camera
	var ang := deg_to_rad(randf_range(-52.0, 52.0))
	var dist := MIN_SPAWN_DIST + randf() * (MAX_SPAWN_DIST - MIN_SPAWN_DIST)
	var origin := cam.global_position if cam != null else Vector3.ZERO
	var flat := Vector2(sin(ang), -cos(ang))
	var target := Vector2(origin.x, origin.z) + flat * dist
	# never let a clamp to the room pull a target close to the player's face
	target = Vector2(clampf(target.x, -ROOM + 4.0, ROOM - 4.0), clampf(target.y, -ROOM + 4.0, ROOM - 4.0))
	var flat_origin := Vector2(origin.x, origin.z)
	if flat_origin.distance_to(target) < MIN_SPAWN_DIST:
		var away := target - flat_origin
		if away.length() < 0.01:
			away = Vector2(0, 1)
		target = flat_origin + away.normalized() * MIN_SPAWN_DIST
		target = Vector2(clampf(target.x, -ROOM + 4.0, ROOM - 4.0), clampf(target.y, -ROOM + 4.0, ROOM - 4.0))
	if flat_origin.distance_to(target) < MIN_SPAWN_DIST:
		# corner case: aim at the room centre instead of into the wall
		var inward := (Vector2.ZERO - flat_origin)
		if inward.length() > 0.01:
			target = flat_origin + inward.normalized() * MIN_SPAWN_DIST
			target = Vector2(clampf(target.x, -ROOM + 4.0, ROOM - 4.0), clampf(target.y, -ROOM + 4.0, ROOM - 4.0))
	orb.position = Vector3(target.x, 1.25 + randf() * 1.1, target.y)
	if OS.get_cmdline_user_args().has("--spawn-test"):
		print("ORB_SPAWN dist=%.2f" % flat_origin.distance_to(target))
	orb.set_meta("hp", int(def.get("hp", 1)))
	orb.set_meta("target_id", id)
	orb.set_meta("points", int(def.get("points", 10)))
	orb.set_meta("speed", float(def.get("speed", 0.0)))
	orb.set_meta("phase", randf() * TAU)
	orb.set_meta("base", orb.position)
	add_child(orb)
	orbs.append(orb)

func _update_orbs(delta: float) -> void:
	_orb_time += delta
	for o in orbs:
		if not is_instance_valid(o):
			continue
		var sp := float(o.get_meta("speed", 0.0))
		var ph := float(o.get_meta("phase", 0.0))
		var base: Vector3 = o.get_meta("base", o.position)
		o.position = base + Vector3(sin(_orb_time * sp + ph) * 1.6,
			sin(_orb_time * 1.7 + ph) * 0.18, cos(_orb_time * sp * 0.7 + ph) * 1.2)
		o.rotate_y(delta * 0.9)

func _pop_orb(o: Node3D) -> void:
	var id := String(o.get_meta("target_id", "orb_basic"))
	var pts := int(o.get_meta("points", 10))
	var at := o.global_position
	orbs.erase(o)
	o.queue_free()
	_death_fx(at)
	if match_ctl != null:
		match_ctl.register_tag(id, pts)
	score += pts
	_update_hud()
	if drones.is_empty() and orbs.is_empty():
		wave += 1
		_start_wave()

func _spawn_drone(i: int, id: String = "drone_slow", force_ang: float = 99.0) -> void:
	var def: Dictionary = target_defs.get(id, {})
	var d := Node3D.new()
	var model: Node3D = DRONE_MODEL.instantiate()
	var dsize := float(def.get("size", 1.0))
	model.scale = Vector3(1.15, 1.15, 1.15) * maxf(dsize, 0.6)
	d.add_child(model)
	_soften_metal(model)
	# a small light so the drone reads at distance in the dark room
	var glow := OmniLight3D.new()
	glow.light_color = Color(String(def.get("colour", "#ff4d8d")))
	glow.light_energy = 1.5 if id != "drone_boss" else 2.4
	glow.omni_range = 3.4 if id != "drone_boss" else 5.0
	glow.position = Vector3(0, -0.14, 0)
	d.add_child(glow)
	# spawn on a ring around the PLAYER, never next to them
	var ang := float(i) / float(max(1, wave_pending)) * TAU + randf() * 0.5
	if force_ang < 90.0:
		ang = force_ang
	var dist := 8.5 + float(i % 3) * 1.8
	if id == "drone_boss":
		dist = 9.0
	var origin := cam.global_position if cam != null else Vector3.ZERO
	d.position = Vector3(origin.x + cos(ang) * dist, 1.5 + 0.3 * float(i % 2), origin.z + sin(ang) * dist)
	d.position.x = clamp(d.position.x, -ROOM + 2.0, ROOM - 2.0)
	d.position.z = clamp(d.position.z, -ROOM + 2.0, ROOM - 2.0)
	var hitbox := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.34
	cs.shape = shape
	hitbox.add_child(cs)
	d.add_child(hitbox)
	# hp is the number of tags the target takes, straight from data/targets.json
	d.set_meta("hp", int(def.get("hp", 1)))
	d.set_meta("max_hp", int(def.get("hp", 1)))
	d.set_meta("is_drone", true)
	d.set_meta("target_id", id)
	d.set_meta("points", int(def.get("points", 30)))
	d.set_meta("phase", randf() * TAU)
	add_child(d)
	drones.append(d)

func _soften_metal(root: Node) -> void:
	# gl_compatibility has no reflection probe here, so a highly metallic surface reads
	# almost black. Ease metallic down and lift the albedo so the model stays visible.
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			if src == null:
				continue
			var mat := src.duplicate() as StandardMaterial3D
			if mat == null:
				continue
			if mat.emission_enabled:
				mat.emission_energy_multiplier = mat.emission_energy_multiplier * 1.8
			mat.metallic = minf(mat.metallic, 0.25)
			mat.roughness = clampf(mat.roughness, 0.35, 0.7)
			m.set_surface_override_material(i, mat)

func _aim_at(p: Vector3) -> void:
	var dir := (p - cam.global_position).normalized()
	yaw = atan2(-dir.x, -dir.z)
	pitch = asin(clampf(dir.y, -1.0, 1.0))
	cam.rotation = Vector3(pitch, yaw, 0)

func _selftest() -> void:
	# Aim at the nearest drone, fire three times, and report what actually happened.
	await get_tree().process_frame
	var target: Node3D = null
	var best := 1e9
	var fwd := -cam.global_transform.basis.z
	for d in drones:
		var to: Vector3 = d.global_position - cam.global_position
		if fwd.dot(to.normalized()) < 0.2:
			continue   # behind the player: the view would have to spin to see it
		var dist: float = to.length()
		if dist < best:
			best = dist
			target = d
	if target == null:
		print("SELFTEST no drones")
		get_tree().quit()
		return
	var hp0: float = float(target.get_meta("hp"))
	_aim_at(target.global_position)
	await get_tree().process_frame
	for i in 3:
		if not is_instance_valid(target):
			break
		_aim_at(target.global_position)
		_fire()
		await get_tree().create_timer(0.14).timeout
	print("SELFTEST drone_hp_before=%.0f drone_hp_after=%.0f score=%d ammo=%d alive=%s" % [
		hp0, float(target.get_meta("hp")) if is_instance_valid(target) else -1.0,
		score, ammo, str(is_instance_valid(target))])
	if _shot_path != "":
		# capture the kill FX a moment after the drone breaks
		await get_tree().create_timer(0.07).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		print("FXSHOT ", _shot_path)
		_shot_path = ""
	get_tree().quit()

func _process(delta: float) -> void:
	_update_look(delta)
	if _practice and _tut_step >= 0:
		_tut_update(delta)
	_update_drones(delta)
	_update_orbs(delta)
	_team_tick(delta)
	firing_cool = max(0.0, firing_cool - delta)
	if reloading and firing_cool <= 0.0:
		reloading = false
		ammo = mag
		sfx_reload.play()
		_update_hud()
	if _shot_path != "":
		_frames += 1
		if _frames == 24:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shot_path)
			print("SHOT ", _shot_path)
			get_tree().quit()

# Touch look: drag anywhere the HUD is not, and the view follows the finger.
# Unhandled input, so the TAG / pause / tutorial buttons keep their own touches.
func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	var sens := float(SettingsManager.get_value("touch_sensitivity", 1.0))
	var rel := Vector2.ZERO
	if event is InputEventScreenDrag:
		rel = (event as InputEventScreenDrag).relative
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		rel = (event as InputEventMouseMotion).relative
	if rel == Vector2.ZERO:
		return
	# drag distances arrive in screen pixels; convert to canvas units so the
	# feel is the same on a 720p phone and on a 1612-wide one
	var to_canvas := get_viewport().get_visible_rect().size.x / maxf(1.0, float(get_window().size.x))
	rel *= to_canvas
	yaw -= rel.x * 0.0035 * sens
	pitch = clampf(pitch - rel.y * 0.0030 * sens, -1.2, 1.2)
	if OS.get_cmdline_user_args().has("--drag-test"):
		print("DRAG_EVENT rel=", rel, " yaw=", yaw)
	get_viewport().set_input_as_handled()

func _update_look(delta: float) -> void:
	# optional gyro look: off unless the player turns it on in Settings
	if bool(SettingsManager.get_value("gyro_enabled", false)):
		var g := Input.get_gyroscope()
		var gs := float(SettingsManager.get_value("gyro_sensitivity", 1.0))
		var inv := -1.0 if bool(SettingsManager.get_value("invert_gyro", false)) else 1.0
		yaw -= g.y * delta * 1.6 * gs * inv
		pitch = clampf(pitch - g.x * delta * 1.6 * gs * inv, -1.2, 1.2)
	var kb := Vector2(
		float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP))
	)
	if kb != Vector2.ZERO:
		yaw -= kb.x * 2.2 * delta
		pitch -= kb.y * 1.6 * delta
	pitch = clamp(pitch, -1.2, 1.2)
	cam.rotation = Vector3(pitch, yaw, 0)

# Team mode without LAN: you plus a bot teammate against two rival bots.
# Both sides collect the same targets; whoever banks more points before the timer wins.
func _team_tick(delta: float) -> void:
	if not _team:
		return
	_bot_a_t -= delta
	_bot_b_t -= delta
	if _bot_a_t <= 0.0:
		_bot_a_t = randf_range(4.0, 6.5)
		_bot_tag(0)
	if _bot_b_t <= 0.0:
		_bot_b_t = randf_range(3.2, 5.4)
		_bot_tag(1)

func _bot_tag(side: int) -> void:
	if orbs.is_empty():
		return
	var pick: Node3D = null
	for o in orbs:
		if is_instance_valid(o) and int(o.get_meta("hp", 1)) <= 1:
			pick = o
			break
	if pick == null:
		return
	var pts := int(pick.get_meta("points", 10))
	if side == 0:
		team_a += pts
	else:
		team_b += pts
	_death_fx(pick.global_position)
	orbs.erase(pick)
	pick.queue_free()
	if match_ctl != null:
		match_ctl.score = int(match_ctl.score) + 0
	_update_hud()
	print("BOT_TAG side=%s pts=%d a=%d b=%d" % ["you" if side == 0 else "rivals", pts, team_a, team_b])

func _update_drones(delta: float) -> void:
	for d in drones:
		if not is_instance_valid(d):
			continue
		var phase: float = float(d.get_meta("phase"))
		phase += delta
		d.set_meta("phase", phase)
		d.rotate_y(delta * 1.1)
		d.position.y = 1.5 + 0.12 * sin(phase * 2.2)
		var to := cam.global_position - d.global_position
		to.y = 0
		if to.length() > 1.2:
			d.global_position += to.normalized() * 1.9 * delta
		d.global_position.y = 1.5 + sin(phase * 2.0) * 0.22
		if d.global_position.distance_to(cam.global_position) < 1.4:
			health = max(0.0, health - 14.0 * delta)
			_update_hud()

func _sfx_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p

func _start_match() -> void:
	var explicit_seconds := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--match-seconds="):
			match_seconds = float(a.substr(16))
			explicit_seconds = true
	match_ctl = MATCH_SCRIPT.new()
	add_child(match_ctl)
	match_ctl.tick.connect(_on_match_tick)
	match_ctl.finished.connect(_on_match_finished)
	if _practice and not explicit_seconds:
		match_seconds = 300.0
	if _team and not explicit_seconds:
		match_seconds = 90.0
	if _time_challenge and not explicit_seconds:
		match_seconds = 60.0
	var mode_key := "solo"
	if _practice:
		mode_key = "practice"
	elif _team:
		mode_key = "team"
	elif _time_challenge:
		mode_key = "time_challenge"
	elif GameManager.current_mode == "classic":
		mode_key = "classic"
	match_ctl.start(mode_key, match_seconds)
	if _team:
		print("TEAM_START you=A rival=B seconds=%d" % int(match_seconds))
	if _practice:
		_practice_hints()
		for a in OS.get_cmdline_user_args():
			if a == "--tut-test":
				_tutorial_selftest()

var _tut_step := -1
var _tut_box: Panel
var _tut_title: Label
var _tut_body: Label
var _tut_replay: Button
var _tut_look := 0.0
var _tut_aim_t := 0.0
var _tut_tagged := false
var _tut_recharged := false
var _tut_last_yaw := 0.0

const MIN_SPAWN_DIST := 6.5
const MAX_SPAWN_DIST := 11.0
const TUT_STEPS := [
	["1 / 5   LOOK", "Drag across the screen to look around. Turn until a different wall is in front of you."],
	["2 / 5   AIM", "Put the ring on a floating orb and hold it there for a moment."],
	["3 / 5   TAG", "Tap TAG while the ring is on the orb."],
	["4 / 5   RECHARGE", "Energy refills by itself. Watch the ammo bar fill back up."],
	["5 / 5   PAUSE", "Pause is top-left and the round keeps its time. Tutorial done - REPLAY runs it again."],
]

func _practice_hints() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_tut_box = Panel.new()
	_tut_box.position = Vector2(56, 528)
	_tut_box.size = Vector2(640, 156)
	_tut_box.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.88), 14, Color(1, 1, 1, 0.12), 1))
	layer.add_child(_tut_box)
	_tut_title = Label.new()
	_tut_title.position = Vector2(18, 12)
	_tut_title.add_theme_font_override("font", LKUI.DISPLAY)
	_tut_title.add_theme_font_size_override("font_size", 20)
	_tut_box.add_child(_tut_title)
	_tut_body = Label.new()
	_tut_body.position = Vector2(18, 44)
	_tut_body.size = Vector2(600, 62)
	_tut_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_body.add_theme_font_size_override("font_size", 15)
	_tut_box.add_child(_tut_body)
	_tut_replay = LKUI.button("REPLAY TUTORIAL")
	_tut_replay.position = Vector2(18, 108)
	_tut_replay.size = Vector2(220, 38)
	_tut_replay.visible = false
	_tut_replay.pressed.connect(func() -> void: _tut_begin())
	_tut_box.add_child(_tut_replay)
	_tut_last_yaw = yaw
	_tut_begin()

func _tut_begin() -> void:
	_tut_look = 0.0
	_tut_aim_t = 0.0
	_tut_tagged = false
	_tut_recharged = false
	_tut_last_yaw = yaw
	_tut_replay.visible = false
	_tut_set(0)

func _tut_set(step: int) -> void:
	_tut_step = step
	if step < 0 or step >= TUT_STEPS.size():
		_tut_box.visible = false
		return
	_tut_box.visible = true
	_tut_title.text = TUT_STEPS[step][0]
	_tut_body.text = TUT_STEPS[step][1]
	_tut_replay.visible = step == TUT_STEPS.size() - 1
	if step == TUT_STEPS.size() - 1:
		var prog := SaveManager.section("progress")
		prog["tutorial_done"] = true
		SaveManager.put_section("progress", prog)

func _tut_update(delta: float) -> void:
	if _tut_step < 0:
		return
	# looking: any change of yaw counts, whether from drag or keys
	_tut_look += absf(yaw - _tut_last_yaw)
	_tut_last_yaw = yaw
	if ammo >= mag:
		_tut_recharged = true
	# aim: an orb sitting inside the ring for half a second
	var on_target := false
	var fwd := -cam.global_transform.basis.z
	for o in drones:
		if not is_instance_valid(o):
			continue
		var to: Vector3 = o.global_position - cam.global_position
		if to.length() > 0.1 and rad_to_deg(fwd.angle_to(to)) < 5.0:
			on_target = true
			break
	_tut_aim_t = _tut_aim_t + delta if on_target else 0.0
	match _tut_step:
		0:
			if _tut_look > 1.2:
				_tut_set(1)
		1:
			if _tut_aim_t > 0.5:
				_tut_set(2)
		2:
			if _tut_tagged:
				_tut_set(3)
		3:
			if _tut_recharged:
				_tut_set(4)

func _tutorial_selftest() -> void:
	var passes := 0
	var fails: Array[String] = []
	await get_tree().process_frame
	if _tut_step != 0:
		fails.append("step0_start")
	else:
		passes += 1
	# step 0 -> 1 : looking
	yaw += 1.35
	_tut_update(0.05)
	if _tut_step == 1:
		passes += 1
	else:
		fails.append("step1_look")
	# step 1 -> 2 : an orb held inside the ring
	var probe: Node3D = null
	for d in drones:
		if is_instance_valid(d):
			probe = d
			break
	if probe != null:
		var fwd := -cam.global_transform.basis.z
		probe.global_position = cam.global_position + fwd * 5.0
		for i in 40:
			_tut_update(0.02)
	if _tut_step == 2:
		passes += 1
	else:
		fails.append("step2_aim")
	# step 2 -> 3 : a tag landed
	_tut_tagged = true
	_tut_update(0.02)
	if _tut_step == 3:
		passes += 1
	else:
		fails.append("step3_tag")
	# step 3 -> 4 : energy back to full
	ammo = mag
	_tut_update(0.02)
	if _tut_step == 4:
		passes += 1
	else:
		fails.append("step4_recharge")
	var replay_ok := _tut_replay != null and _tut_replay.visible
	var saved := bool(SaveManager.section("progress").get("tutorial_done", false))
	print("TUT_TEST pass=%d/5 replay_button=%s saved=%s fails=%s" % [passes, str(replay_ok), str(saved), ",".join(fails)])
	get_tree().quit()

func _on_match_tick(remaining: float) -> void:
	if _team and hud_wave != null:
		hud_wave.text = "YOU %d   ·   RIVALS %d   ·   %ds" % [team_a, team_b, int(ceil(remaining))]
	elif hud_wave != null:
		if _practice:
			hud_wave.text = "PRACTICE   ·   %ds" % int(ceil(remaining))
		elif _time_challenge:
			hud_wave.text = "TIME ATTACK   ·   %ds" % int(ceil(remaining))
		else:
			hud_wave.text = "WAVE %d   ·   %ds" % [wave, int(ceil(remaining))]

var _pause_layer: CanvasLayer
var _leaving_to_menu := false

# real pause: the round stops, and the player can resume, change settings, or leave
func _open_pause() -> void:
	if _pause_layer != null and is_instance_valid(_pause_layer):
		return
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 8
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.10, 0.72)
	shade.size = Vector2(1280, 720)
	_pause_layer.add_child(shade)
	var box := Panel.new()
	box.position = Vector2(390, 130)
	box.size = Vector2(500, 500)
	box.add_theme_stylebox_override("panel", LKUI.box(Color(0.04, 0.09, 0.17, 0.97), 18, Color(1, 1, 1, 0.14), 1))
	_pause_layer.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.position = Vector2(28, 24)
	title.add_theme_font_override("font", LKUI.DISPLAY)
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var res := LKUI.button("RESUME", accent, true, "play")
	res.position = Vector2(28, 92)
	res.size = Vector2(444, 64)
	res.pressed.connect(_close_pause)
	box.add_child(res)
	var setb := LKUI.button("SETTINGS", accent, true, "settings")
	setb.position = Vector2(28, 208)
	setb.size = Vector2(444, 64)
	setb.pressed.connect(func() -> void:
		_close_pause()
		SceneRouter.go("settings"))
	box.add_child(setb)
	var home := LKUI.button("MAIN MENU", Color("#e0574a"), true, "home")
	home.position = Vector2(28, 324)
	home.size = Vector2(444, 64)
	home.pressed.connect(_pause_main_menu)
	box.add_child(home)
	var note := Label.new()
	note.text = "Leaving saves this round's coins and XP."
	note.position = Vector2(28, 448)
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", LKUI.C_MUTED)
	box.add_child(note)
	get_tree().paused = true

func _close_pause() -> void:
	get_tree().paused = false
	if _pause_layer != null and is_instance_valid(_pause_layer):
		_pause_layer.queue_free()
	_pause_layer = null

func _pause_main_menu() -> void:
	_leaving_to_menu = true
	get_tree().paused = false
	if match_ctl != null:
		match_ctl.finish()
	else:
		SceneRouter.go("main_menu")

func _on_match_finished(result: Dictionary) -> void:
	if _team:
		result["team_a"] = team_a
		result["team_b"] = team_b
		result["winner"] = "you" if team_a >= team_b else "rivals"
		print("TEAM_END you=%d rivals=%d winner=%s" % [team_a, team_b, String(result["winner"])])
	print("MATCH_END score=%d tags=%d shots=%d accuracy=%.2f combo=%d xp=%d coins=%d" % [
		int(result["score"]), int(result["tags"]), int(result["shots"]),
		float(result["accuracy"]), int(result["best_combo"]), int(result["xp"]), int(result["coins"])])
	SceneRouter.go("main_menu" if _leaving_to_menu else "results")

func _fire() -> void:
	if reloading or firing_cool > 0.0:
		return
	if ammo <= 0:
		reloading = true
		firing_cool = 1.6
		sfx_empty.play()
		_update_hud()
		return
	ammo -= 1
	if match_ctl != null:
		match_ctl.register_shot()
	firing_cool = 0.11
	sfx_fire.play()
	if _muzzle_node != null:
		_muzzle_node.visible = true
		get_tree().create_timer(0.05).timeout.connect(func(): if is_instance_valid(_muzzle_node): _muzzle_node.visible = false)
	_update_hud()
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * 60.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var node: Node = hit.get("collider")
	var drone: Node3D = null
	var probe: Node = node
	while probe != null:
		if probe.has_meta("hp"):
			drone = probe
			break
		probe = probe.get_parent()
	if drone != null and drone.has_meta("target_id"):
		# every target counts down in tags: an orb takes 1, a shielded target 2, the boss 5
		var ohp: int = int(drone.get_meta("hp", 1)) - 1
		drone.set_meta("hp", ohp)
		sfx_hit.play()
		_flash_hit()
		if ohp > 0:
			# shield break: the shell drops, the target itself stays for one more tag
			if drone.has_meta("shield_node"):
				var sh = drone.get_meta("shield_node")
				if sh != null and is_instance_valid(sh):
					sh.queue_free()
					_death_fx(drone.global_position)
				drone.remove_meta("shield_node")
			return
		_tut_tagged = true
		if sfx_tag != null:
			sfx_tag.play()
		if bool(SettingsManager.get_value("vibrate", true)) and OS.get_name() == "Android":
			Input.vibrate_handheld(35)
		if bool(drone.get_meta("is_drone", false)):
			_kill_drone(drone)
		else:
			_pop_orb(drone)
		return

func _flash_hit() -> void:
	hit_marker.color = Color(accent.r, accent.g, accent.b, 0.9)
	var tw := create_tween()
	tw.tween_property(hit_marker, "color:a", 0.0, 0.25)

func _death_fx(at: Vector3) -> void:
	# short CPU particle burst: works on gl_compatibility and on weak phones
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -7.0, 0)
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.26
	var pm := SphereMesh.new()
	pm.radius = 0.5
	pm.height = 1.0
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color("#ff7a3d")
	pmat.emission_enabled = true
	pmat.emission = Color("#ff9a4d")
	pmat.emission_energy_multiplier = 2.5
	pm.material = pmat
	p.mesh = pm
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)

	var flash := MeshInstance3D.new()
	var fsm := SphereMesh.new()
	fsm.radius = 0.35
	fsm.height = 0.7
	flash.mesh = fsm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.albedo_color = Color(1.0, 0.55, 0.25, 0.85)
	fmat.emission_enabled = true
	fmat.emission = Color("#ffb066")
	fmat.emission_energy_multiplier = 3.0
	flash.material_override = fmat
	flash.position = at
	add_child(flash)
	var ftw := create_tween()
	ftw.set_parallel(true)
	ftw.tween_property(flash, "scale", Vector3(3.2, 3.2, 3.2), 0.28)
	ftw.tween_property(flash, "material_override:albedo_color:a", 0.0, 0.28)
	ftw.chain().tween_callback(func() -> void:
		if is_instance_valid(flash):
			flash.queue_free()
	)

	var pop := Label3D.new()
	pop.text = "+100"
	pop.font_size = 96
	pop.pixel_size = 0.007
	pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pop.modulate = Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 1.0)
	pop.outline_size = 18
	pop.outline_modulate = Color(0, 0, 0, 0.8)
	pop.position = at + Vector3(0, 0.35, 0)
	add_child(pop)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(pop, "position:y", at.y + 1.5, 0.8)
	tw.tween_property(pop, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(pop):
			pop.queue_free()
	)

func _kill_drone(d: Node3D) -> void:
	var at := d.global_position
	var did := String(d.get_meta("target_id", "drone_slow"))
	var pts := int(d.get_meta("points", 30))
	drones.erase(d)
	d.queue_free()
	_death_fx(at)
	if match_ctl != null:
		match_ctl.register_tag(did, pts)
	score += pts
	_update_hud()
	if drones.is_empty() and orbs.is_empty():
		wave += 1
		_start_wave()
		_update_hud()

func _update_hud() -> void:
	if _energy_fill != null:
		var frac: float = clampf(float(ammo) / float(max(1, mag)), 0.0, 1.0)
		_energy_fill.size = Vector2(220.0 * frac, 12)
		for i in _ammo_segs.size():
			_ammo_segs[i].visible = frac > float(i) / float(_ammo_segs.size())
	hud_score.text = "SCORE  %d" % score
	hud_health.text = "HEALTH  %d" % int(health)
	if not _team:
		hud_wave.text = "WAVE %d" % wave
	hud_ammo.text = "%d / %d" % [ammo, mag]
