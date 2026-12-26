extends Node
## One safe place for scene changes: no duplicate transitions, a back stack, and
## a clear error if a route is missing.

signal routed(key: String)

const SCREENS := {
	"boot": "res://scenes/boot/boot.tscn",
	"main_menu": "res://scenes/menus/main_menu.tscn",
	"settings": "res://scenes/menus/settings.tscn",
	"profile": "res://scenes/menus/profile.tscn",
	"missions": "res://scenes/menus/missions.tscn",
	"rewards": "res://scenes/menus/rewards.tscn",
	"gallery": "res://scenes/menus/gallery.tscn",
	"loadout": "res://scenes/menus/loadout.tscn",
	"upgrade_lab": "res://scenes/menus/upgrade_lab.tscn",
	"how_to_play": "res://scenes/menus/how_to_play.tscn",
	"credits": "res://scenes/menus/credits.tscn",
	"leaderboard": "res://scenes/menus/leaderboard.tscn",
	"lan": "res://scenes/multiplayer/lan_menu.tscn",
	"classic_arena": "res://scenes/gameplay/classic_arena.tscn",
	"camera_mode": "res://scenes/gameplay/camera_mode.tscn",
	"solo_match": "res://scenes/gameplay/classic_arena.tscn",
	"practice": "res://scenes/gameplay/classic_arena.tscn",
	"results": "res://scenes/ui/results.tscn",
}

var current_key := ""
var _busy := false
var _stack: Array[String] = []

func go(key: String, remember := true) -> void:
	if _busy:
		return
	if not SCREENS.has(key):
		push_error("router: unknown route '%s'" % key)
		return
	if key == current_key:
		return
	_busy = true
	if remember and current_key != "":
		_stack.push_back(current_key)
	var path: String = SCREENS[key]
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("router: could not open %s (%d)" % [path, err])
		_busy = false
		return
	current_key = key
	routed.emit(key)
	await get_tree().process_frame
	await get_tree().process_frame
	_busy = false

func back() -> void:
	if _stack.is_empty():
		go("main_menu", false)
		return
	var prev: String = _stack.pop_back()
	_busy = false
	go(prev, false)

func is_busy() -> bool:
	return _busy
