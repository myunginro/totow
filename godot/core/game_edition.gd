## Which campaign the title screen launches. Editions share the map, screens and match engine.
class_name GameEdition
extends RefCounted

const V4 := "v4"
const V65 := "v65"
const DEFAULT := V65
const IDS := [V4, V65]
const LABELS := ["V4 · Classic", "V6.5 · Development"]
const V65_FORMAT := 6


static func normalize(value: Variant) -> String:
	return V4 if value == V4 else V65


static func save_dir(value: String) -> String:
	return "user://saves" if value == V4 else "user://v65-campaign-saves"


static func sim_dir(value: String) -> String:
	return "user://sims" if value == V4 else "user://v65-campaign-sims"


static func format_for(value: String) -> int:
	return 1 if value == V4 else V65_FORMAT


## Older files identified the ruleset through the format number alone.
static func saved_edition(data: Dictionary) -> String:
	var format: Variant = data.get("version")
	var setup: Variant = data.get("setup")
	if not setup is Dictionary:
		return ""
	for edition: String in IDS:
		if format == format_for(edition) and setup.get("edition", edition) == edition:
			return edition
	return ""
