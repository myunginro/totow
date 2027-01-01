## Which campaign the title screen launches. Editions share the map, screens and match engine.
class_name GameEdition
extends RefCounted

const V4 := "v4"
const V65 := "v65"
const V66 := "v66"
const DEFAULT := V66
## What a caller that names no edition gets (tests, batch tools, computer play): V6.6 has no computer players yet,
## so only the screens, which always name one, start it by default.
const UNNAMED := V65
const IDS := [V4, V65, V66]
const LABELS := ["V4 · Classic", "V6.5 · Development", "V6.6 · Prototype"]
const V65_FORMAT := 6
const V66_FORMAT := 7


static func normalize(value: Variant) -> String:
	return value if value is String and IDS.has(value) else DEFAULT


static func save_dir(value: String) -> String:
	return {V4: "user://saves", V66: "user://v66-saves"}.get(value, "user://v65-campaign-saves")


static func sim_dir(value: String) -> String:
	return {V4: "user://sims", V66: "user://v66-sims"}.get(value, "user://v65-campaign-sims")


static func format_for(value: String) -> int:
	return {V4: 1, V66: V66_FORMAT}.get(value, V65_FORMAT)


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
