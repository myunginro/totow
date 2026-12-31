## The whole geographic region behind a holding: what the holding has, and the rest of it, each with who holds it as
## far as the viewer knows. Land never explored says nothing of itself. Main thread only.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Developments := preload("res://core/v4/developments.gd")
const LandMarks := preload("res://ui/land_marks.gd")

## Card title -> parts_of(): game.gd leaves it here for the face of a region card (ui/fm_card.gd).
static var faces := {}


## {"mine": [tid], "gives": {good: n}, "places": [emblem], "others": [{tid, known, good, emblem (null: nobody), city, said}]};
## unexplored ones come last.
static func parts_of(rules: Rules, pid: int, rn: String, fog_on := true) -> Dictionary:
	var s: GameState = rules.s
	var r: Dictionary = s.regions.get(rn, {})
	var out := {"mine": [], "others": [], "gives": {}, "places": []}
	if r.is_empty():
		return out
	var terr: Dictionary = r.get("terr", {})
	out["mine"] = terr.keys()
	out["mine"].sort()
	out["gives"] = rules.dev.region_output(r)
	for tid in out["mine"]:
		var em := LandMarks.emblem(s, tid)
		if em != null:
			out["places"].append(em)
	var rest: Array = s.T.keys().filter(func(t): return s.T[t].get("geo", "") == r.get("geo", "?") and not terr.has(t))
	if rest.is_empty():
		return out
	rest.sort()
	var mh: MiniHex = s.mhex
	var blind: bool = fog_on and not s.over and mh != null
	if blind:
		mh.fog(s, pid)        # brings state.explored up to date
	var seen: Dictionary = s.explored.get(pid, {})
	var unknown: Array = []
	for tid in rest:
		var owner: int = rules.owner_of(tid)
		var known: bool = not blind or owner == pid or mh.hexes_of.get(tid, []).any(func(i): return seen.has(mh.keys[i]))
		var e := {"tid": tid, "known": known, "good": "", "emblem": null, "city": false, "said": "Unexplored: who holds it is not known."}
		if not known:
			unknown.append(e)
			continue
		e["good"] = LandMarks.main_icon(s, tid)
		var holding: Dictionary = s.regions.get(s.T[tid]["h"], {})
		var npc: String = holding.get("npc", "")
		if owner >= 0:
			var civ: String = s.players[owner].civ
			var crest: Texture2D = ArtMap.crest(civ)
			e["emblem"] = crest if crest != null else FM.icon("m_nations")
			e["said"] = "Yours, in %s." % Names.place(s.T[tid]["h"]) if owner == pid else "Held by %s." % civ
		elif LandMarks.is_city(s, tid):
			e["city"] = true
			e["emblem"] = FM.icon("house")
			e["said"] = "Held by %s." % rules.holder_name(tid)
		elif npc != "":
			e["emblem"] = FM.icon("kingdom")
			e["said"] = "Held by %s." % Names.kingdom(npc)
		else:
			e["said"] = "Unowned. Expand from a region beside it to claim it."
			if rules.has_v65_rules():
				e["said"] = "Unowned. Survey it or fund settlement from a neighbouring holding."
		out["others"].append(e)
	out["others"].append_array(unknown)
	return out


## The dashed ring that stands where an owner's crest would, for land nobody holds.
static func ring(on: CanvasItem, at: Vector2, radius: float) -> void:
	on.draw_circle(at, radius, Color(FM.LIGHT, 0.9))
	for i in 7:
		on.draw_arc(at, radius, TAU * i / 7.0, TAU * (i + 0.55) / 7.0, 6, Color(FM.INK, 0.75), 1.1, true)
