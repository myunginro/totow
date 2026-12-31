class_name V6Content
extends RefCounted

const REVISION := "v6-economy-1"
const CONTENT := "core13-1"
const RESEARCH := "1e69f8d326aeb06efff9e784af3924a595125ad7"
const SCENARIOS := {"corridor-4": "Industrial corridor", "maritime-4": "Maritime interdependence"}
const GOODS := ["food", "oil", "ore"]


static func opening(id: String) -> Dictionary:
	if not SCENARIOS.has(id):
		return {}
	var path := "res://data/v6/%s.json" % id
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("schema") != 1 or data.get("id") != id:
		return {}
	if data.get("rules_revision") != REVISION or data.get("content_revision") != CONTENT or data.get("research") != RESEARCH:
		return {}
	if data.nations.size() != 4 or data.sites.is_empty():
		return {}
	for i in data.sites.size():
		var site: Dictionary = data.sites[i]
		if site.id != i or site.owner < -1 or site.owner >= data.nations.size():
			return {}
	for edge: Dictionary in data.edges:
		if edge.a < 0 or edge.b >= data.sites.size() or edge.a >= edge.b or edge.base <= 0:
			return {}
	for nation: Dictionary in data.nations:
		nation.known = nation.known.map(func(id: float) -> int: return int(id))
	var cell_path := "res://data/v6/%s-cells.json" % id
	var cell_map: Variant = JSON.parse_string(FileAccess.get_file_as_string(cell_path))
	if not cell_map is Dictionary or cell_map.get("schema") != 1 or cell_map.get("scenario_id") != id or cell_map.get("research") != RESEARCH:
		return {}
	if cell_map.sites.size() != data.sites.size():
		return {}
	data["cell_map"] = cell_map.sites
	data["scenario_hash"] = FileAccess.get_sha256(path)
	return data


static func designs() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/v6/%s.json" % CONTENT))
	if not data is Dictionary or data.get("schema") != 1 or data.get("revision") != CONTENT:
		return []
	return data.designs.filter(func(design: Dictionary) -> bool: return design.alpha_status == "core")
