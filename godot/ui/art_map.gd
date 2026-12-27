## Which placeholder painting goes where: art/fm/<set>/<name>.png (cut from the sheets by tools/slice_art.py).
## Every lookup falls back to something sensible, so missing pictures never break a screen.
class_name ArtMap
extends RefCounted
const Developments := preload("res://core/v4/developments.gd")

static var _c := {}

const WORKS_OF_TYPE := {"Mine": "mine", "Quarry": "mine", "Farmland": "farmland", "Mill Town": "mill", "University Town": "university",
	"Garrison Town": "fortress", "Harbour": "port", "Post Town": "railway", "Prospect": "foundry", "Market Town": "exhibition",
	"Cathedral Town": "parliament"}
const LANDS_OF_TER := {"mountains": ["alpine", "mountaincity"], "hills": ["terraces", "hilltown", "rivercastle"], "forest": ["alpine", "rivercastle"],
	"jungle": ["stilts", "tropicport"], "steppe": ["steppe"], "marsh": ["stilts", "rivercastle"], "plains": ["hilltown", "rivercastle", "palace"],
	"urban": ["industrial", "walledcity"]}
const COAST_LANDS := ["cliffport", "coastcastle", "tropicport"]
const ROLE_MINI := {"art": "Artillery", "cav": "Uhlans", "skirm": "Jager", "line": "Conscripts"}


static func tex(set_name: String, name: String) -> Texture2D:
	var k := set_name + "/" + name
	if not _c.has(k):
		var p := "res://art/fm/%s/%s.png" % [set_name, name.replace("'", "")]
		_c[k] = load(p) if ResourceLoader.exists(p) else null
	return _c[k]


static func _pick(list: Array, key: String) -> String:
	return list[absi(hash(key)) % list.size()]


## Nations: the sheet names some nations by their long form.
static func _nation_key(civ: String, set_name: String) -> String:
	for cand in [civ, "Order of " + civ, civ + " Empire"]:
		if tex(set_name, cand) != null:
			return cand
	return civ


static func crest(civ: String) -> Texture2D:
	return tex("crests", _nation_key(civ, "crests"))


static func leader(civ: String) -> Texture2D:
	return tex("leaders", _nation_key(civ, "leaders"))


static func estate(e: String) -> Texture2D:
	var t := tex("estates", e)
	if t != null:
		return t
	if e == "Industrialists":
		return tex("people", "industrialists")
	return tex("people", _pick(["caravan", "explorer", "partisan", "alchemist", "press", "revolution"], e))


static func _base(t: String) -> String:
	return Content.table("NATIONAL_LAND").get(t, {}).get("base", t)


static func unit(t: String) -> Texture2D:
	for n in [t, _base(t)]:
		var x := tex("units", n)
		if x != null:
			return x
	var role: String = Content.table("STATS").get(t, Content.table("STATS").get(_base(t), {})).get("role", "line")
	return tex("units", ROLE_MINI.get(role, "Conscripts"))


## The tabletop miniature that stands for an army on the map: its biggest unit type.
static func mini_for(units: Array) -> Texture2D:
	var cnt := {}
	for u in units:
		cnt[u["t"]] = cnt.get(u["t"], 0) + 1
	var best := ""
	for t in cnt:
		if best == "" or cnt[t] > cnt[best]:
			best = t
	return mini_tex(best)


static func mini_tex(t: String) -> Texture2D:
	for n in [t, _base(t)]:
		var x := tex("minis", n)
		if x != null:
			return x
	var b := _base(t)
	if b in ["Landship", "Steam Walkers", "Treaded Terrors"] or t in ["Steam Walkers", "Treaded Terrors", "Saint-Engines"]:
		return tex("minis", "Landship")
	var role: String = Content.table("STATS").get(t, Content.table("STATS").get(b, {})).get("role", "line")
	if role == "cav" and (t.contains("Cuirass") or t.contains("Knight") or t.contains("Guard")):
		return tex("minis", "Cuirassiers")
	return tex("minis", ROLE_MINI.get(role, "Conscripts"))


static func ship(t: String) -> Texture2D:
	var x := tex("ships", t)
	if x != null:
		return x
	if t.contains("Iron") or t.contains("Leviathan"):
		return tex("ships", "Ironclad")
	if t.contains("Monitor"):
		return tex("ships", "Monitor")
	if t.contains("Raid") or t.contains("Dhow") or t.contains("Pirate"):
		return tex("ships", "Pirate Brig")
	return tex("ships", "Frigate")


## A land card: the territory's work if it has a telling one, otherwise its landscape.
static func region(s: GameState, r: Dictionary) -> Texture2D:
	var name: String = r["name"]
	if r["kind"] == "capital":
		return tex("lands", "capital")
	if r["terr"].keys().any(func(t): return int(s.people.get(t, 0)) >= 6):
		return tex("lands", _pick(["industrial", "walledcity", "mountaincity"], name))
	var types := {}
	var ters := {}
	for t in r["terr"]:
		var ty: String = Developments.look(s, t)
		types[ty] = types.get(ty, 0) + 1
		var te: String = s.TT.get(t, "plains")
		ters[te] = ters.get(te, 0) + 1
	if types.has("Harbour") or types.has("Fishery"):
		return tex("works", "port") if types.has("Harbour") and absi(hash(name)) % 2 == 0 else tex("lands", _pick(COAST_LANDS, name))
	var best_ty := ""
	for ty in types:
		if WORKS_OF_TYPE.has(ty) and (best_ty == "" or types[ty] > types[best_ty]):
			best_ty = ty
	if best_ty != "" and absi(hash(name + "w")) % 3 != 0:
		return tex("works", WORKS_OF_TYPE[best_ty])
	var best_te := "plains"
	for te in ters:
		if ters[te] > ters.get(best_te, 0):
			best_te = te
	return tex("lands", _pick(LANDS_OF_TER.get(best_te, ["hilltown"]), name))


## A court card, by what it does.
static func court(name: String, e: Dictionary) -> Texture2D:
	var by := [
		[["minister"], "people", "crown"], [["claim_dispute"], "events", "border"], [["forced_march", "campaign"], "actions", "charge"],
		[["unit", "unit2", "war_unit", "peace_unit", "callup", "mamluks", "giant", "alpine"], "actions", "troops"],
		[["drill"], "actions", "charge"], [["security", "fort"], "actions", "fortify"], [["rail", "road"], "actions", "rail"],
		[["levelup", "free_level"], "actions", "construction"], [["works"], "actions", "factory"],
		[["envoy", "peace", "treaty"], "actions", "treaty"], [["spies", "covert"], "actions", "letters"],
		[["college", "expedition", "discovery"], "actions", "academy"], [["seek_circle", "mages", "rite"], "events", "ritual"],
		[["route", "route_slot", "market", "subs", "gold_per_route"], "actions", "port"], [["gold"], "actions", "gold"],
		[["reputation"], "actions", "summit"], [["calm", "purge", "cure", "policy"], "actions", "decree"]]
	# action cards go by what they do
	var deed := {"muster": "troops", "voyage": "port", "plans": "construction", "rail": "rail",
		"levy": "gold", "overproduce": "factory", "monopoly": "gold", "progress": "summit"}
	if e.has("act"):
		return tex("events", "border") if e["act"] == "expand" else tex("actions", deed[e["act"]])
	for row in by:
		for k in row[0]:
			if e.has(k):
				return tex(row[1], row[2])
	return tex("actions", _pick(["decree", "summit", "treaty"], name))


static func issue(name: String) -> Texture2D:
	if name.contains("Breach") or name.contains("Horror"):
		return tex("events", "horror hound")
	if name.contains("Debt"):
		return tex("actions", "gold")
	if name.contains("Mobilization"):
		return tex("actions", "troops")
	if name.contains("Refugee") or name.contains("Bread"):
		return tex("events", "refugees")
	return tex("actions", "revolt")
