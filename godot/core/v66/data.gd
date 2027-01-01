## The V6.6 data tables: every data/v66/<name>.json, read once by Content.load_all(). Never filled lazily: rules run
## on worker threads.
class_name Data66
extends RefCounted

const DIR := "res://data/v66"

static var _data: Dictionary = {}


static func load_all() -> void:
	if not _data.is_empty() or not DirAccess.dir_exists_absolute(DIR):
		return
	var names := Array(DirAccess.get_files_at(DIR))
	names.sort()
	var out := {}
	for n: String in names:
		if not n.ends_with(".json"):
			continue
		var table_: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + n))
		if table_ is Dictionary:
			out[n.get_basename()] = table_
		else:
			push_error("bad JSON in data/v66/" + n)
	_data = out


## {} for a table that has no file.
static func table(name: String) -> Dictionary:
	return _data.get(name, {})
