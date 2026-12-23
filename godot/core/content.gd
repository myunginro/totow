## Content tables exported from the Python simulator (data/content.json).
class_name Content
extends RefCounted

static var _data: Dictionary = {}

static func load_all(path: String = "res://data/content.json") -> void:
	if not _data.is_empty():
		return
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing " + path)
	_data = JSON.parse_string(f.get_as_text())

static func table(name: String) -> Variant:
	load_all()
	return _data.get(name)

static func rule(key: String) -> Variant:
	load_all()
	return _data["RULES"][key]

static func good_of(rtype: String) -> String:
	var g = table("GOOD").get(rtype)
	return "" if g == null else g

static func load_world(seats: int, seed: int) -> Dictionary:
	var path := "res://data/worlds/%d_%d.json" % [seats, seed]
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing " + path)
	return JSON.parse_string(f.get_as_text())
