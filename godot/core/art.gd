## Sprites sliced from the art sheets (tools/slice_sheets.py writes art/sprites/index.json).
## Every lookup can come back null: the game then draws its placeholder, so the art can arrive sheet by sheet.
class_name Art
extends RefCounted

const INDEX := "res://art/sprites/index.json"
const EASTERN := ["Ascended Emperor", "Pashar", "Jubal Haikhor", "Khasadar"]
const TROPICAL := ["Kahedriya", "Mari Dorion", "Gyomori Tal'ad", "Savona"]

static var index: Dictionary = {}
static var cache: Dictionary = {}
static var loaded := false


static func slug(s: String) -> String:
	var out := ""
	var gap := false
	for ch in s.to_lower().replace("’", "'"):
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			if gap and out != "":
				out += "_"
			out += ch
			gap = false
		else:
			gap = true
	return out


static func _load() -> void:
	loaded = true
	if not FileAccess.file_exists(INDEX):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	if d is Dictionary:
		index = d


static func reload() -> void:
	cache.clear()
	_load()


static func has(kind: String, name: String) -> bool:
	if not loaded:
		_load()
	return index.get(kind, {}).has(slug(name))


## The texture for a sprite, e.g. tex("unit_token", "Conscripts"), tex("card", "Ministry"); null if not made yet.
static func tex(kind: String, name: String) -> Texture2D:
	if not loaded:
		_load()
	var f: String = index.get(kind, {}).get(slug(name), "")
	if f == "":
		return null
	if cache.has(f):
		return cache[f]
	var path := "res://art/sprites/" + f
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	else:
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	cache[f] = t
	return t


## The first of several names that has a sprite.
static func first(kind: String, names: Array) -> Texture2D:
	for n in names:
		var t := tex(kind, n)
		if t != null:
			return t
	return null


static func culture(civ: String) -> String:
	return "Eastern" if civ in EASTERN else ("tropical" if civ in TROPICAL else "European")


## The settlement sprite for a region of this tier (capital, city-state seat, great power and colony get their own).
static func settlement(r: Dictionary, civ: String, overseas := false) -> Texture2D:
	var c := culture(civ)
	if r["kind"] == "capital":
		return first("settlement", ["capital palace"])
	if r["kind"] in ["kingdom", "militarist"] and r["owner"] < 0:
		return first("settlement", ["city-state seat"])
	if r["kind"] == "gp" and r["owner"] < 0:
		return first("settlement", ["great power fortress-city"])
	if overseas and int(r["level"]) == 1:
		return first("settlement", ["colonial outpost"])
	if r["imps"].has("City"):
		return first("settlement", ["City " + c, "City European"])
	var lv := int(r["level"])
	var nm: String = ["tier-1 village", "tier-2 town", "tier-3 town"][clampi(lv - 1, 0, 2)]
	return first("settlement", [nm + " " + c, nm + " European", "tier-3 large town", "tier-1 village European"])


static func card(c: String) -> Texture2D:
	return first("card", [c.substr(2).split("@")[0]])
