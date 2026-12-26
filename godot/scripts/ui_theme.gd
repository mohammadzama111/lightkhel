extends RefCounted
class_name LKUI
## One place for every button in LightKhel, so the menu, MOD LAB and the HUD all
## use the same shapes, states and press feel as the reference UI.
##
## Rules baked in here:
##   flat fill, 12-14px radius (pills use 999), no bevel
##   normal = deep translucent surface, hover/press = accent fill + glow + 0.96 scale
##   disabled = 50% opacity, no glow
##   selected = mint underline/border
##   every press plays the same short click

const C_MINT := Color("#2fe3b6")
const C_ORANGE := Color("#ff8a3d")
const C_TEXT := Color("#eaf1fb")
const C_MUTED := Color("#9db0cc")
const C_SURFACE := Color(0.07, 0.14, 0.26, 0.95)
const C_LINE := Color(0.25, 0.42, 0.66, 0.6)
const CLICK := preload("res://assets/sfx/click.wav")

static var DISPLAY := load("res://assets/fonts/BarlowCondensed-BoldItalic.ttf") as Font
static var SEMI := load("res://assets/fonts/BarlowCondensed-SemiBoldItalic.ttf") as Font
static var MEDIUM := load("res://assets/fonts/BarlowCondensed-Medium.ttf") as Font
static var BODY := load("res://assets/fonts/Barlow-Regular.ttf") as Font

static func box(col: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s

static func icon(name: String) -> Texture2D:
	if name == "":
		return null
	var path := "res://assets/icons/%s.svg" % name
	return load(path) if ResourceLoader.exists(path) else null

## Touch-first button: never smaller than 200x88 canvas units (~48dp on a 720p phone),
## icon on the left, label on the right, so it is readable and tappable with a thumb.

## Every button gets an icon: if the caller names none, pick one from the label.
static func auto_icon(label: String) -> String:
	var t := label.to_lower().strip_edges()
	if t.contains("unlock"):
		return "lock"
	if t.contains("claim"):
		return "claim"
	if t.contains("save"):
		return "save"
	if t.contains("reset"):
		return "reset"
	if t.contains("host"):
		return "host"
	if t.contains("join"):
		return "join"
	if t.contains("looks"):
		return "looks"
	if t.contains("fps") or t.contains("auto"):
		return "speed"
	if t.contains("quality") or t == "low" or t == "medium" or t == "high":
		return "gauge"
	if t == "off":
		return "off"
	if t == "on":
		return "select"
	if t.contains("select") or t.contains("fitted") or t.contains("equip"):
		return "select"
	if t.contains("retry"):
		return "retry"
	if t.contains("replay"):
		return "replay"
	if t.contains("close"):
		return "close"
	if t.contains("back"):
		return "back"
	if t.contains("play"):
		return "play"
	if t.contains("tag"):
		return "tag"
	return "select"

static func button(text: String, accent: Color = C_MINT, big := false, icon_name := "") -> Button:
	if icon_name == "":
		icon_name = auto_icon(text)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 104) if big else Vector2(200, 88)
	var tex := icon(icon_name)
	if tex != null:
		b.icon = tex
		b.add_theme_constant_override("icon_max_width", 44 if big else 36)
		b.expand_icon = false
		b.add_theme_constant_override("h_separation", 14)
	b.add_theme_font_override("font", MEDIUM)
	b.add_theme_font_size_override("font_size", 24 if big else 19)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_hover_color", C_TEXT)
	b.add_theme_color_override("font_pressed_color", C_TEXT)
	b.add_theme_color_override("font_disabled_color", Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.5))
	b.add_theme_stylebox_override("normal", box(C_SURFACE, 13, C_LINE, 1))
	b.add_theme_stylebox_override("hover", box(accent.darkened(0.55), 13, accent, 2))
	b.add_theme_stylebox_override("pressed", box(accent.darkened(0.35), 13, accent, 2))
	b.add_theme_stylebox_override("disabled", box(Color(C_SURFACE.r, C_SURFACE.g, C_SURFACE.b, 0.5), 13, Color(0, 0, 0, 0)))
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.button_down.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.96, 0.96), 0.05)
	)
	b.button_up.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.09)
	)
	b.pressed.connect(func() -> void: _click(b))
	return b

## Icon-over-label tile: the label gets the full width because it is a Label child,
## not the Button's own text (which clips when an icon shares the row).
static func tile(label: String, icon_name: String, accent: Color = C_MINT, size := Vector2(102, 88)) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_stylebox_override("normal", box(C_SURFACE, 10, C_LINE, 1))
	b.add_theme_stylebox_override("hover", box(accent.darkened(0.55), 10, accent, 2))
	b.add_theme_stylebox_override("pressed", box(accent.darkened(0.35), 10, accent, 2))
	b.pressed.connect(func() -> void: _click(b))
	var tex := icon(icon_name)
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.custom_minimum_size = Vector2(28, 28)
		ic.size = Vector2(28, 28)
		ic.position = Vector2((size.x - 28) * 0.5, 8)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
	var l := Label.new()
	l.text = label
	l.position = Vector2(0, size.y - 26)
	l.size = Vector2(size.x, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", MEDIUM)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", C_TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b

static func pill(text: String, accent: Color = C_MINT) -> Button:
	var b := button(text, accent, false)
	b.add_theme_stylebox_override("normal", box(C_SURFACE, 999, C_LINE, 1))
	b.add_theme_stylebox_override("hover", box(accent.darkened(0.55), 999, accent, 2))
	return b

static func square(icon: String, accent: Color = C_MINT, size := 40) -> Button:
	var b := button(icon, accent, false)
	b.custom_minimum_size = Vector2(size, size)
	b.add_theme_stylebox_override("normal", box(C_SURFACE, 10, C_LINE, 1))
	b.add_theme_stylebox_override("hover", box(accent.darkened(0.55), 10, accent, 2))
	b.pivot_offset = Vector2(size, size) * 0.5
	return b

static func _click(node: Node) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = CLICK
	p.volume_db = -10.0
	node.get_tree().current_scene.add_child(p)
	p.play()
	p.finished.connect(func() -> void: p.queue_free())
