extends Node
## Dev-only screen audit, driven by --buttons-test.
## Prints one line per button and a summary the build gate can grep.

const MIN_W := 96.0
const MIN_H := 88.0
const MIN_GAP := 8.0


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--buttons-test"):
		return
	_run.call_deferred()


func _run() -> void:
	for i in 4:
		await get_tree().process_frame
	var scene := get_tree().current_scene
	if scene == null:
		print("BUTTONS_TEST screen=? total=0 too_small=0 no_icon=0 unwired=0 overlap=0 gap=0")
		get_tree().quit()
		return
	var nm := String(scene.name).to_lower()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--audit-name="):
			nm = a.substr(13)
	audit(scene, nm)
	get_tree().quit()


func audit(root: Node, screen_name: String) -> void:
	var buttons: Array[Button] = []
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.is_visible_in_tree():
			buttons.append(b)
	var labels: Array[Label] = []
	for n in root.find_children("*", "Label", true, false):
		var l := n as Label
		if l == null or not l.is_visible_in_tree():
			continue
		if _inside_button(l):
			continue
		labels.append(l)

	var too_small := 0
	var no_icon := 0
	var unwired := 0
	for b in buttons:
		var sz := b.size if b.size.length() > 0.0 else b.custom_minimum_size
		var touch_ok := sz.x >= MIN_W and sz.y >= MIN_H
		var icon_ok := b.icon != null or _has_icon_child(b)
		var conns := b.pressed.get_connections().size()
		var wired_ok := conns > 0 or b.toggle_mode
		if not touch_ok:
			too_small += 1
		if not icon_ok:
			no_icon += 1
		if not wired_ok:
			unwired += 1
		print("BUTTON screen=%s label=%s pos=%d,%d size=%dx%d icon=%s wired=%d touch_ok=%s" % [
			screen_name, b.text.replace("\n", " "), int(b.global_position.x), int(b.global_position.y), int(sz.x), int(sz.y),
			str(icon_ok), conns, str(touch_ok)])

	var outside := 0
	for b in buttons:
		var panel := _panel_ancestor(b)
		if panel == null:
			continue
		var pr := _rect(panel)
		var br := _rect(b)
		if br.position.x < pr.position.x - 0.5 or br.position.y < pr.position.y - 0.5 \
				or br.end.x > pr.end.x + 0.5 or br.end.y > pr.end.y + 0.5:
			outside += 1
			print("INSIDE screen=%s label=%s button=%d,%d+%dx%d panel=%d,%d+%dx%d" % [
				screen_name, b.text, int(br.position.x), int(br.position.y), int(br.size.x), int(br.size.y),
				int(pr.position.x), int(pr.position.y), int(pr.size.x), int(pr.size.y)])

	var overlap := 0
	var gap := 0
	for i in buttons.size():
		var ri := _rect(buttons[i])
		var worst := 1e9
		for j in buttons.size():
			if i == j:
				continue
			var rj := _rect(buttons[j])
			if ri.intersects(rj):
				overlap += 1
				print("OVERLAP screen=%s a=%s@%d,%d+%dx%d b=%s@%d,%d+%dx%d" % [screen_name, buttons[i].text, int(ri.position.x), int(ri.position.y), int(ri.size.x), int(ri.size.y), buttons[j].text, int(rj.position.x), int(rj.position.y), int(rj.size.x), int(rj.size.y)])
				worst = 0.0
			else:
				worst = minf(worst, _gap_between(ri, rj))
		for l in labels:
			if ri.intersects(_rect(l)):
				overlap += 1
				print("OVERLAP screen=%s a=%s@%d,%d+%dx%d label=%s@%d,%d+%dx%d" % [screen_name, buttons[i].text, int(ri.position.x), int(ri.position.y), int(ri.size.x), int(ri.size.y), l.text, int(l.global_position.x), int(l.global_position.y), int(l.size.x), int(l.size.y)])
				worst = 0.0
		if worst < MIN_GAP:
			gap += 1
			print("TIGHT screen=%s label=%s gap=%.1f" % [screen_name, buttons[i].text, worst])

	print("BUTTONS_TEST screen=%s total=%d too_small=%d no_icon=%d unwired=%d overlap=%d gap=%d inside_panel=%d" % [
		screen_name, buttons.size(), too_small, no_icon, unwired, overlap, gap, outside])


func _panel_ancestor(c: Node) -> Control:
	var p := c.get_parent()
	while p != null:
		if p is Panel:
			return p as Control
		p = p.get_parent()
	return null


func _rect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _inside_button(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is Button:
			return true
		p = p.get_parent()
	return false


func _has_icon_child(b: Button) -> bool:
	for n in b.find_children("*", "TextureRect", true, false):
		var t := n as TextureRect
		if t != null and t.texture != null and t.is_visible_in_tree():
			return true
	return false


func _gap_between(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy := maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y))
	return maxf(dx, dy)
