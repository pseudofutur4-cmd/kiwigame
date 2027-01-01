class_name SaveGame
## Progress on disk. The last good save is kept beside the current one, and
## nothing unreadable is ever deleted.

const VERSION := 1

static var path := "user://progress.json"


static func exists() -> bool:
	return not read().is_empty()


## The newest readable save, or an empty dictionary.
static func read() -> Dictionary:
	for file: String in [path, path + ".bak"]:
		var data := _read_file(file)
		if data:
			return data
	return {}


## Writes to a side file first, so a crash cannot leave half a save.
static func write(progress: Dictionary) -> bool:
	var data := progress.duplicate()
	data["version"] = VERSION
	var side := path + ".new"
	var file := FileAccess.open(side, FileAccess.WRITE)
	if not file:
		push_warning("Progress could not be saved.")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if _read_file(side).is_empty():
		push_warning("Progress could not be saved.")
		return false
	if FileAccess.file_exists(path):
		# Set aside anything this version cannot read instead of losing it.
		var keep := ".bak" if _read_file(path) else ".unreadable"
		DirAccess.rename_absolute(path, path + keep)
	return DirAccess.rename_absolute(side, path) == OK


static func _read_file(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(file)) != OK:
		return {}
	return _valid(parser.data)


static func _valid(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {}
	if not _number(data.get("version"), 1, VERSION) or not data.get("nest") is String:
		return {}
	if not _number(data.get("weight"), 0, Kiwi.MAX_WEIGHT) or not data.get("abilities") is Array:
		return {}
	if not data.get("pieces") is Array or not _number(data.get("layout"), 0, 1e9):
		return {}
	for piece: Variant in data.pieces:
		if not (piece is Array and piece.size() == 2
				and _number(piece[0], -2000, 2000) and _number(piece[1], -2000, 20000)):
			return {}
	return data


static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and value >= low and value <= high
