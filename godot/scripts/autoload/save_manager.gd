extends Node
## Versioned local save in user:// with a backup copy and corrupt-file recovery.

const PATH := "user://save.json"
const BACKUP := "user://save.bak.json"
const VERSION := 1

signal saved
signal loaded
signal reset_done

var data: Dictionary = {}

func _ready() -> void:
	data = _load_from_disk()
	loaded.emit()

func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"settings": {},
		"profile": {},
		"best_scores": {},
		"missions": {},
		"cosmetics": {},
		"history": [],
	}

func _load_from_disk() -> Dictionary:
	for path in [PATH, BACKUP]:
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var text := f.get_as_text()
		f.close()
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			var d: Dictionary = parsed
			if int(d.get("version", 0)) > VERSION:
				push_warning("save: newer version on disk, keeping defaults")
				continue
			return _migrate(d)
		push_warning("save: %s was not readable JSON, trying next copy" % path)
	return defaults()

func _migrate(d: Dictionary) -> Dictionary:
	var base := defaults()
	for k in base.keys():
		if not d.has(k) or typeof(d[k]) != typeof(base[k]):
			d[k] = base[k]
	d["version"] = VERSION
	return d

func save_game() -> bool:
	if FileAccess.file_exists(PATH):
		var old := FileAccess.get_file_as_string(PATH)
		var b := FileAccess.open(BACKUP, FileAccess.WRITE)
		if b != null:
			b.store_string(old)
			b.close()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("save: cannot open %s for writing" % PATH)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	saved.emit()
	return true

func reset_all() -> void:
	data = defaults()
	save_game()
	reset_done.emit()

func section(key: String) -> Dictionary:
	if not (data.get(key) is Dictionary):
		data[key] = {}
	return data[key]

func put_section(key: String, value: Dictionary) -> void:
	data[key] = value
