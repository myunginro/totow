## The V6.6 view models (context/docs/v66_build.md): what one nation may know and how it is said. The map and every
## screen read these and nothing else. What §14 hides is left empty here, not merely unused.
## Pure reading, except remember(), which the engine calls after Upkeep. No rule is worked out here: the parts are asked.
## Each public call gathers once (`gather`); a caller that asks for many things passes that dictionary along.
extends RefCounted

const Names := preload("res://ui/names.gd")

const STAGES := ["Unclaimed", "Claimed", "Secured", "Integrated"]
const MOODS := ["Mutinous", "Sullen", "Steady", "Content", "Eager"]
const LINKS := {"track": "Track", "barge": "River barge", "road": "Road", "sea": "Sea lane", "rail": "Rail"}
const GOOD_ICON := {"Grain": "grain", "Materiel": "steel", "Fuel": "fuel", "Luxuries": "lux", "Machines": "engineer",
	"Arms": "guns", "gold": "gold", "works": "works"}
const IDENTITY_ICON := {"farmland": "grain", "coalfield": "fuel", "foundry": "works", "port": "ship",
	"market": "exchange", "fortress": "fort", "capital": "city"}
## Worst first (§18): [icon, the words on a slip]
const ALERTS := {"enemy": ["threat", "Enemy inside"], "starving": ["hungry", "Hungry"], "mutinous": ["restless", "Mutinous"],
	"cut": ["cutoff", "Cut off"], "idle": ["idle", "Idle"], "full": ["carry", "Link full"], "crowded": ["house", "Crowded"],
	"slot": ["develop", "Free slot"]}
const ORDER := ["enemy", "starving", "mutinous", "cut", "idle", "full", "crowded", "slot"]

# told apart without red-green sight: they differ in blue against yellow and in lightness
const BLUE := Color("#0b5c9e")
const SKY := Color("#73c2ee")
const PALE := Color("#c9c4b6")
const AMBER := Color("#e69f00")
const DARK := Color("#5a1e0a")
const YELLOW := Color("#f5e663")
const INDEPENDENT := Color("#8a7f6a")

var e


func _init(engine) -> void:
	e = engine


func setup() -> void:
	for p: PlayerState in e.s.players:
		remember(p.pid)


# ================================================================== gathering
## What one call needs, filled as it is asked. Never kept by this object.
func gather(pid: int) -> Dictionary:
	var s: GameState = e.s
	return {"pid": pid, "s": s, "v": s.v66, "me": s.players[pid], "planning": bool(e.rules.planning),
		"sight": null, "know": {}, "targets": {}, "armies": null, "forecast": null, "problems": {}}


func _sight(g: Dictionary) -> PackedByteArray:
	if g["sight"] == null:
		var s: GameState = g["s"]
		var out := PackedByteArray()
		if s.mhex != null:
			out = e.rules.war.sight(g["pid"]) if e.rules.war != null else s.mhex.fog(s, g["pid"])
		g["sight"] = out
	return g["sight"]


func _marks(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid].get("marks", {})


func _memory(g: Dictionary, rn: String) -> Dictionary:
	return _marks(g["pid"]).get("look", {}).get(rn, {})


func _reg(rn: String) -> Dictionary:
	return e.s.v66["regions"].get(rn, {})


func _owner(rn: String) -> int:
	return int(e.s.regions[rn]["owner"])


func _tids(rn: String) -> Array:
	var out: Array = e.s.regions[rn]["terr"].keys()
	out.sort()
	return out


func _site_of(tid: String) -> Dictionary:
	return e.s.v66["sites"].get(tid, {})


func _name(rn: String) -> String:
	return Names.place(rn)


func _good(g: String) -> String:
	return "Ore" if g == "Materiel" else ("Gold" if g == "gold" else ("Works" if g == "works" else g))


func _civ(pid: int) -> String:
	return Names.short(e.s.players[pid].civ)


func _building(id: String) -> String:
	return String(Data66.table("economy").get("buildings", {}).get(id, {}).get("name", id.capitalize()))


# ================================================================== knowledge
## 0 unknown, 1 remembered, 2 seen, 3 inside (§14).
func know(pid: int, rn: String, g := {}) -> int:
	if g.is_empty():
		g = gather(pid)
	if not g["know"].has(rn):
		g["know"][rn] = _know(g, rn)
	return g["know"][rn]


func _know(g: Dictionary, rn: String) -> int:
	var s: GameState = g["s"]
	if not s.regions.has(rn):
		return 0
	var pid: int = g["pid"]
	var owner := _owner(rn)
	if owner == pid:
		return 3
	var silent := int(_reg(rn).get("mods", {}).get("silence", -1)) >= s.turn      # Rite of Silence
	if not silent:
		if owner >= 0 and e.rules.war != null and e.rules.war.sees(pid, owner):
			return 3
		if int(g["v"]["agents"].get("%d|%s" % [pid, rn], -1)) >= s.turn:
			return 3
	var best := 0
	var sight := _sight(g)
	if not sight.is_empty():
		for tid: String in s.regions[rn]["terr"]:
			for i: int in s.mhex.hexes_of.get(tid, []):
				best = maxi(best, sight[i])
				if best == 2:
					break
			if best == 2:
				break
	if best == 0 and not _memory(g, rn).is_empty():
		best = 1
	return mini(best, 1) if silent else best


## Called by the engine after Upkeep (and by setup): keeps what is in sight, for when it no longer is.
func remember(pid: int) -> void:
	var s: GameState = e.s
	var g := gather(pid)
	var marks: Dictionary = s.v66["nations"][pid]["marks"]
	var memory: Dictionary = marks.get("look", {})
	for rn: String in s.region_names:
		if _reg(rn).is_empty() or know(pid, rn, g) < 2:
			continue
		var sites := {}
		for tid: String in _tids(rn):
			var st := _site_of(tid)
			sites[tid] = {"good": String(st.get("good", "")), "level": int(st.get("level", 0)),
				"limit": int(st.get("limit", 0)), "place": String(s.TTYPE.get(tid, ""))}
		memory[rn] = {"round": s.turn, "owner": _owner(rn), "npc": String(s.regions[rn]["npc"]),
			"identity": _identity(rn), "prize": String(_reg(rn).get("prize", "")), "sites": sites}
	marks["look"] = memory
	# the lines of the round just ended lie between the last two calls
	var was: Array = marks.get("look_log", [0, 0])
	marks["look_log"] = [was[1], s.log_lines.size()]


func _identity(rn: String) -> String:
	return String(e.land.identity(rn)) if e.land != null else ""


func _who(owner: int, npc: String, pid: int) -> String:
	if owner == pid:
		return "You"
	if owner >= 0:
		return _civ(owner)
	return Names.kingdom(npc) if npc != "" else "Free land"


# ================================================================== problems and their fixes
## The kinds wrong with one of the viewer's own regions, worst first: [[kind, words, data]]. Cheap: no fixes.
func _problems(g: Dictionary, rn: String) -> Array:
	if g["problems"].has(rn):
		return g["problems"][rn]
	var s: GameState = g["s"]
	var pid: int = g["pid"]
	var r := _reg(rn)
	var out: Array = []
	if _owner(rn) == pid and not r.is_empty():
		var occupied := _tids(rn).filter(func(t): return int(s.occ.get(t, pid)) != pid)
		var foes := _armies_in(g, rn).filter(func(a): return a["owner"] != pid and e.rules.war != null \
				and e.rules.war.hostile(pid, a["owner"]))
		if not occupied.is_empty():
			out.append(["enemy", "Enemy holds %s" % Names.territory(s, occupied[0]), {"tid": occupied[0]}])
		elif not foes.is_empty():
			out.append(["enemy", "%s army inside" % _civ(foes[0]["owner"]), {"tid": foes[0]["ter"]}])
		var short: Dictionary = r.get("short", {})
		if short.has("Grain") or int(r.get("hungry", 0)) > 0:
			out.append(["starving", "%d Grain short" % int(short["Grain"]) if short.has("Grain") else "No food",
				{"good": "Grain", "n": int(short.get("Grain", 1))}])
		if int(r.get("mood", 2)) <= 0:
			var causes: Array = r.get("why", []).filter(func(c): return int(c[1]) < 0).map(func(c): return c[0])
			var cause := ": " + String(causes[0]) if not causes.is_empty() else ""
			# one Upkeep more of this and it drops a stage (§7)
			out.append(["mutinous", ("About to rebel: calm it this round" + cause) if int(r.get("mut", 0)) >= 1
					else "Mutinous" + cause, {}])
		if int(r.get("cut", 0)) > 0:
			out.append(["cut", "Cut off from your store", {}])
		var idle: Array = r.get("idle", [])
		if not idle.is_empty():
			var x: Array = idle[0]
			out.append(["idle", "%s: %s" % [_building(x[1]), _cause(x[2])], {"tid": x[0], "cause": x[2], "build": x[1]}])
		var left: Dictionary = r.get("left", {})
		var lost := left.keys().filter(func(k): return int(left[k]) > 0)
		if not lost.is_empty():
			out.append(["full", "%d %s left behind" % [int(left[lost[0]]), _good(lost[0])], {"good": lost[0]}])
		if e.land != null and int(r.get("people", 0)) > int(e.land.room(rn)):
			out.append(["crowded", "No room: %d people, room for %d" % [int(r["people"]), e.land.room(rn)], {}])
		if g["planning"] and e.land != null and int(r.get("stage", 0)) >= 2:
			for tid: String in _tids(rn):
				if not s.occ.has(tid) and int(e.land.free_slots(tid)) > 0:
					out.append(["slot", "Free slot at %s" % Names.territory(s, tid), {"tid": tid}])
					break
	g["problems"][rn] = out
	return out


func _cause(why: String) -> String:
	match why:
		"Industrialists":
			return "Industrialists are Opposed"
		"stopped":
			return "Sabotaged"
	return why.left(1).to_upper() + why.substr(1)


## Where an `at` points: does it touch this region?
func _touches(at: Dictionary, rn: String) -> bool:
	var s: GameState = e.s
	if at.get("rn", "") == rn or rn in at.get("rns", []):
		return true
	var tids: Array = at.get("tids", []).duplicate()
	if at.has("tid"):
		tids.append(at["tid"])
	if tids.any(func(t): return s.T.has(t) and s.T[t]["h"] == rn):
		return true
	var links: Array = at.get("links", []).duplicate()
	if at.has("link"):
		links.append(at["link"])
	return links.any(func(k): return rn in String(k).split("|"))


func _targets(g: Dictionary, card: String) -> Array:
	if not g["targets"].has(card):
		g["targets"][card] = known_targets(card, e.cards.targets(g["me"], card)) if e.cards != null else []
	return g["targets"][card]


# ------------------------------------------------------------------ Wonders and Circles (§14)
## A Circle is known once found, or to everyone while the Veil is thin.
func _circle_known(tid: String) -> bool:
	var s: GameState = e.s
	if not s.T.get(tid, {}).has("circle"):
		return false
	return bool(s.T[tid]["circle"].get("found", false)) \
			or not e.rules.planning and s.veil <= float(Data66.table("land").get("magic", {}).get("circles_shown", 8))


## The targets of a card without those that would give away a hidden Wonder or an unknown Circle.
func known_targets(card: String, ats: Array) -> Array:
	match card:
		"C:Restore a Wonder":
			return ats.filter(func(at): return bool(e.s.wonders.get(at.get("tid", ""), {}).get("found", false)))
		"C:Seal the Circle":
			return ats.filter(func(at): return _circle_known(at.get("tid", "")))
	return ats


## {} unless this territory holds a Wonder the viewer knows of.
func _wonder_view(g: Dictionary, tid: String) -> Dictionary:
	var w: Dictionary = e.cards.wonder(tid) if e.cards != null else {}
	if w.is_empty() or not w["known"]:
		return {}
	var done := bool(g["s"].wonders[tid]["restored"])
	var card := "C:Restore a Wonder"
	var held: bool = not done and g["me"].hand.has(card)
	return {"tid": tid, "place": Names.territory(g["s"], tid), "name": w["name"], "now": w["text"],
		"restore": "" if done else String(w["restored"]), "done": done,
		"card": card.trim_prefix("C:") if held else "",
		"reach": held and g["planning"] and _targets(g, card).any(func(at): return at.get("tid", "") == tid)}


func _circle_view(g: Dictionary, tid: String) -> Dictionary:
	if not _circle_known(tid):
		return {}
	var circle: Dictionary = g["s"].T[tid]["circle"]
	var sealed := bool(circle.get("sealed", false))
	var card := "C:Seal the Circle"
	var held: bool = not sealed and g["me"].hand.has(card)
	var words := "Sealed: it gives no more rites."
	if not sealed:
		var back := 2
		for d: Dictionary in Data66.table("cards").get("cards", []):
			if d.get("fx", "") == "seal":
				back = int(d.get("p", {}).get("veil", back))
		words = "Sealing restores %d Veil; it then gives no more rites." % back
	return {"tid": tid, "place": Names.territory(g["s"], tid), "name": String(circle["name"]), "sealed": sealed,
		"words": words, "card": card.trim_prefix("C:") if held else "",
		"reach": held and g["planning"] and _targets(g, card).any(func(at): return at.get("tid", "") == tid)}


## A region shows the Wonder and the Circle of its territories.
func _region_magic(out: Dictionary) -> void:
	for t: Dictionary in out["sites"]:
		for key: String in ["wonder", "circle"]:
			if not t[key].is_empty():
				out[key] = t[key]


## A hidden Wonder's name must not reach the screen as the cause of a mood.
func _unnamed(why: Array) -> Array:
	var hidden: Array = e.s.wonders.values().filter(func(w): return not w["found"]).map(func(w): return w["name"])
	return why.filter(func(c): return not (c is Array and hidden.has(c[0])))


## The Gold a known Wonder brings pid: the ledger's "wonders" line.
func _wonder_gold(pid: int) -> int:
	if e.cards == null:
		return 0
	var table: Dictionary = Data66.table("wonders").get("wonders", {})
	for w: Dictionary in e.s.wonders.values():
		if w["found"] and table.get(w["name"], {}).get("key", "") == "gold":
			return int(e.cards.wonder_effect(pid, "gold"))
	return 0


## A fix for each named card that is in hand, payable, and can reach the region now.
func _card_fixes(g: Dictionary, rn: String, names: Array) -> Array:
	var out: Array = []
	if not g["planning"]:
		return out
	for name_: String in names:
		var card := "C:" + name_
		if g["me"].hand.has(card) and _targets(g, card).any(func(at): return at.is_empty() or _touches(at, rn)):
			out.append({"label": "Play %s" % name_, "card": card, "how": "card"})
	return out


## A Basic Order that can go there, with the card that would be turned face down: one with no other use if possible.
func _basic_fix(g: Dictionary, rn: String, what: String, label: String) -> Array:
	var p: PlayerState = g["me"]
	if not g["planning"] or e.deck == null or e.cards == null or p.hand.is_empty() or e.deck.orders_left(p) <= 0:
		return []
	if p.works < 1.0 or not e.deck.basic_targets(p, what).any(func(at): return _touches(at, rn)):
		return []
	var idle: Array = p.hand.filter(func(c): return _targets(g, c).is_empty())
	return [{"label": label, "card": String(idle[0] if not idle.is_empty() else p.hand[-1]), "how": what}]


func _buy_fix(g: Dictionary, good: String, n: int) -> Array:
	if not g["planning"] or e.pol == null:
		return []
	var out: Array = [{"label": "Trade for %s" % _good(good), "lens": "trade"}]
	if e.pol.has_method("price"):
		var price := int(e.pol.price(good, g["pid"]))
		var count := clampi(n, 1, 4)
		if g["me"].gold >= price * count:
			out.append({"label": "Post a buy order: %d %s for %d Gold each" % [count, _good(good), price],
				"cmd": {"type": "buy", "good": good, "n": count, "price": price}})
	return out


func _fixes(g: Dictionary, rn: String, kind: String, data: Dictionary) -> Array:
	var s: GameState = g["s"]
	var pid: int = g["pid"]
	var out: Array = []
	match kind:
		"enemy":
			if g["planning"] and s.armies.any(func(a): return a["owner"] == pid and not a["units"].is_empty()):
				out.append({"label": "March an army there", "lens": "war"})
			out.append_array(_basic_fix(g, rn, "militia", "Raise Militia"))
			out.append_array(_card_fixes(g, rn, ["Partisans", "Field Works"]))
		"starving":
			out.append_array(_card_fixes(g, rn, ["Relief Trains", "Granary"]))
			out.append_array(_buy_fix(g, "Grain", int(data.get("n", 1))))
		"mutinous":
			out.append_array(_card_fixes(g, rn, ["Amnesty", "Harvest Fair", "Garden Towns"]))
		"cut":
			out.append_array(_basic_fix(g, rn, "repair", "Repair the link"))
			out.append_array(_card_fixes(g, rn, ["Depot", "Road Gang", "River Barges", "Port Works"]))
		"idle":
			match String(data.get("cause", "")):
				"no Fuel":
					out.append_array(_buy_fix(g, "Fuel", 1))
					out.append_array(_card_fixes(g, rn, ["Charcoal Process", "Fuel-saving Engines"]))
				"no Ore":
					out.append_array(_card_fixes(g, rn, ["Salvage"]))
					out.append_array(_buy_fix(g, "Materiel", 1))
				"no worker":
					if g["planning"]:
						out.append({"label": "Send new people here", "cmd": {"type": "favour", "rn": rn}})
					out.append_array(_card_fixes(g, rn, ["Resettlement", "Open Invitation"]))
				"damaged":
					out.append_array(_basic_fix(g, rn, "repair", "Repair it"))
				"link full", "cut off":
					out.append_array(_card_fixes(g, rn, ["Road Gang", "River Barges", "Railway", "Depot"]))
				"Mutinous":
					out.append_array(_card_fixes(g, rn, ["Amnesty", "Harvest Fair"]))
		"full":
			out.append_array(_card_fixes(g, rn, ["Road Gang", "Railway", "River Barges", "Transcontinental Line",
				"Freight Company", "Depot", "Granary"]))
		"crowded":
			out.append_array(_card_fixes(g, rn, ["Housing", "Garden Towns", "Resettlement"]))
		"slot":
			var tid: String = data.get("tid", "")
			if g["planning"]:
				for card: String in g["me"].hand:
					if _targets(g, card).any(func(at): return at.get("tid", "") == tid):
						out.append({"label": "Play %s" % card.trim_prefix("C:"), "card": card, "how": "card"})
	return out


func _alert(g: Dictionary, rn: String, problem: Array) -> Dictionary:
	var kind: String = problem[0]
	var fix := _fixes(g, rn, kind, problem[2])
	var words: String = problem[1]
	# a free slot is a chance, not a trouble: it is said quietly and needs no excuse
	var quiet := kind == "slot"
	if fix.is_empty() and not quiet:
		words += ". No fix this round"
	return {"kind": kind, "icon": ALERTS[kind][0], "words": words, "short": ALERTS[kind][1], "fix": fix,
		"tid": String(problem[2].get("tid", "")), "quiet": quiet}


# ================================================================== regions
func _blank_region(rn: String) -> Dictionary:
	return {"rn": rn, "name": "", "owner": -1, "npc": "", "who": "", "know": 0, "round_seen": 0, "stage": -1,
		"stage_name": "", "next": "", "need": [], "identity": "", "icon": "", "people": -1, "room": -1, "mood": -1,
		"mood_name": "", "why": [], "jobs": {}, "makes": {}, "needs": {}, "net": {}, "main": [], "alert": {},
		"alerts": [], "prize": "", "sites": [], "links": [], "claims": [], "occupied": {}, "could": [], "projects": [],
		"occupy": "", "favoured": false, "wonder": {}, "circle": {}}


## {rn: region(pid, rn)} for every region that is not blank paper.
func regions(pid: int) -> Dictionary:
	var g := gather(pid)
	var out := {}
	for rn: String in e.s.region_names:
		if know(pid, rn, g) > 0:
			out[rn] = region(pid, rn, g)
	return out


func region(pid: int, rn: String, g := {}) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var out := _blank_region(rn)
	var k := know(pid, rn, g)
	var r := _reg(rn)
	if k == 0 or r.is_empty():
		return out
	var s: GameState = g["s"]
	out["know"] = k
	out["name"] = _name(rn)
	if k == 1:
		_old_region(g, rn, out)
		return out
	var owner := _owner(rn)
	var npc := String(s.regions[rn]["npc"])
	var stage := int(r["stage"])
	out["owner"] = owner
	out["npc"] = npc
	out["who"] = _who(owner, npc, pid)
	out["round_seen"] = s.turn
	out["stage"] = stage
	out["stage_name"] = "Disputed" if r["claims"].size() > 1 else STAGES[stage]
	out["identity"] = _identity(rn)
	out["icon"] = IDENTITY_ICON.get(out["identity"], "")
	out["prize"] = String(r.get("prize", ""))
	out["claims"] = r["claims"].duplicate()
	for tid: String in _tids(rn):
		if s.occ.has(tid):
			out["occupied"][tid] = int(s.occ[tid])
		out["sites"].append(site(pid, tid, g))
	_region_magic(out)
	out["links"] = _region_links(g, rn)
	out["could"] = _could(g, rn, k)
	_independent(g, npc, out)
	if out["occupied"].values().has(pid):
		out["occupy"] = String(g["v"]["occupy"].get(rn, ""))
	if k == 2:
		# flags on the map show only trouble
		if int(r["mood"]) <= 1 and (owner >= 0 or npc != ""):
			out["mood"] = int(r["mood"])
			out["mood_name"] = MOODS[int(r["mood"])]
		return out
	out["people"] = int(r["people"])
	out["room"] = int(e.land.room(rn)) if e.land != null else -1
	out["mood"] = int(r["mood"])
	out["mood_name"] = MOODS[int(r["mood"])]
	out["why"] = _unnamed(r.get("why", []).duplicate(true))
	if e.eco != null:
		out["jobs"] = e.eco.jobs(rn)
		var made: Dictionary = e.eco.out(rn)
		made.erase("works")
		out["makes"] = made
	out["net"] = r.get("net", {}).duplicate()
	out["needs"] = _needs(out["makes"], out["net"], r.get("short", {}))
	out["main"] = _main(out["net"], out["makes"])
	if owner == pid:
		out["favoured"] = String(g["v"]["nations"][pid].get("favoured", "")) == rn
		out["need"] = e.land.stage_need(rn) if e.land != null else []
		out["next"] = _next(stage, out["need"])
		for problem: Array in _problems(g, rn):
			out["alerts"].append(_alert(g, rn, problem))
		if not out["alerts"].is_empty():
			out["alert"] = out["alerts"][0]
	for pr: Dictionary in g["v"]["projects"]:
		if String(pr.get("rn", "")) == rn:
			out["projects"].append(_project(pr))
	return out


func _old_region(g: Dictionary, rn: String, out: Dictionary) -> void:
	var s: GameState = g["s"]
	var m := _memory(g, rn)
	out["who"] = "Unknown"
	if not m.is_empty():
		out["owner"] = m["owner"]
		out["npc"] = m["npc"]
		out["who"] = _who(m["owner"], m["npc"], g["pid"])
		out["round_seen"] = m["round"]
		out["identity"] = m["identity"]
		out["icon"] = IDENTITY_ICON.get(out["identity"], "")
		out["prize"] = m["prize"]
	_independent(g, String(out["npc"]), out)
	for tid: String in _tids(rn):
		out["sites"].append(site(g["pid"], tid, g))
	_region_magic(out)
	out["could"] = _could(g, rn, 1)
	out["next"] = ("Seen in round %d" % out["round_seen"] if int(out["round_seen"]) > 0 else "Known from before the first round") if not m.is_empty() else "Only the ground is known"
	if s.turn <= 0:
		out["next"] = "Only the ground is known"


## What an independent people wants and offers, what it can spend and what it thinks of each nation: all public.
func _independent(g: Dictionary, npc: String, out: Dictionary) -> void:
	var free: Dictionary = g["v"]["free"].get(npc, {}) if npc != "" else {}
	if free.is_empty():
		return
	out["want"] = String(free.get("want", ""))
	out["offer"] = String(free.get("offer", ""))
	out["budget"] = int(free.get("gold", 0))
	out["infl"] = free.get("infl", []).duplicate()
	out["influence"] = int(out["infl"][g["pid"]]) if g["pid"] < out["infl"].size() else 0
	out["character"] = String(free.get("character", ""))


func _needs(made: Dictionary, net: Dictionary, short: Dictionary) -> Dictionary:
	var out := {}
	for good: String in net:
		var used := int(made.get(good, 0)) - int(net[good])
		if used > 0 and good != "works":
			out[good] = used
	for good: String in short:
		out[good] = maxi(int(out.get(good, 0)), int(short[good]))
	return out


## The good that says most about a region: the largest balance, else the largest output.
func _main(net: Dictionary, made: Dictionary) -> Array:
	for from: Dictionary in [net, made]:
		var best := ""
		var most := 0
		var goods := from.keys()
		goods.sort()
		for good: String in goods:
			if good != "works" and absi(int(from[good])) > absi(most):
				best = good
				most = int(from[good])
		if best != "":
			return [best, most]
	return []


func _next(stage: int, need: Array) -> String:
	if stage >= 3:
		return "Integrated"
	var verb: String = ["Claimed", "Secured", "Integrates"][clampi(stage, 0, 2)]
	if need.is_empty():
		return ("Integrates" if stage == 2 else "Becomes " + verb) + " next Upkeep"
	if stage == 2 and need.size() == 1 and String(need[0]).ends_with("Secured"):
		var n := String(need[0]).to_int()
		return "Integrates in %d round%s if Steady" % [n, "" if n == 1 else "s"]
	return ("To integrate: " if stage == 2 else "To secure: " if stage == 1 else "Needs ") + ", ".join(need)


## What the land could become: deposit limits, free slots and ways out (§7).
func _could(g: Dictionary, rn: String, k: int) -> Array:
	var s: GameState = g["s"]
	var out: Array = []
	var m := _memory(g, rn)
	var slots := 0
	for tid: String in _tids(rn):
		var st: Dictionary = _site_of(tid) if k >= 2 else m.get("sites", {}).get(tid, {})
		if String(st.get("good", "")) != "" and int(st.get("limit", 0)) > int(st.get("level", 0)):
			out.append("%s at %s can reach %d" % [_good(st["good"]), Names.territory(s, tid), int(st["limit"])])
		if k >= 2 and e.land != null:
			slots += int(e.land.free_slots(tid))
	if slots > 0:
		out.append("%d free slot%s" % [slots, "" if slots == 1 else "s"])
	if k >= 2:
		for key: String in g["v"]["links"]:
			var l: Dictionary = g["v"]["links"][key]
			if (l["a"] == rn or l["b"] == rn) and l["kind"] == "track":
				var other: String = l["b"] if l["a"] == rn else l["a"]
				if know(g["pid"], other, g) > 0:
					out.append("%s to %s" % ["River barge or road" if l.get("river", false) else "Road", _name(other)])
	var prize: String = String(_reg(rn).get("prize", "")) if k >= 2 else String(m.get("prize", ""))
	if prize != "":
		out.append("Prize: " + prize)
	return out


func _project(pr: Dictionary) -> Dictionary:
	var total := maxi(1, int(pr.get("total", 1)))
	var what := String(pr.get("what", ""))
	var name_ := _building(what) if Data66.table("economy").get("buildings", {}).has(what) \
			else String(pr.get("card", what)).trim_prefix("C:")
	return {"id": pr.get("id", -1), "name": name_, "what": what, "tid": String(pr.get("tid", "")),
		"link": String(pr.get("link", "")), "left": int(pr.get("left", 0)), "total": total,
		"done": clampf(1.0 - float(pr.get("left", 0)) / total, 0.0, 1.0)}


# ================================================================== sites
func _blank_site(tid: String) -> Dictionary:
	return {"tid": tid, "rn": "", "name": "", "ground": "", "place": "", "good": "", "level": -1, "limit": -1,
		"slots": -1, "free": -1, "builds": [], "gives": {}, "state": "", "why": "", "occupier": -1, "project": {}, "can": [],
		"wonder": {}, "circle": {}}


## What one territory gives at full supply, as the economy reckons it.
func _gives(rn: String, tid: String) -> Dictionary:
	var out := {}
	var r := _reg(rn)
	if e.eco == null or not e.eco.has_method("_staff") or _owner(rn) < 0 or int(r.get("mood", 2)) <= 0:
		return out
	var staff: Dictionary = e.eco._staff(rn)
	if staff["dig"].has(tid):
		var n: int = e.eco._dug(rn, tid, staff["dig"][tid])
		if n > 0:
			out[e.eco._good(_site_of(tid))] = n
	for plant: Dictionary in staff["plants"]:
		if plant["tid"] != tid:
			continue
		var made: Dictionary = Data66.table("economy")["plants"][plant["id"]]["out"]
		for good: String in made:
			var n: int = int(made[good]) * int(plant["staffed"])
			if int(r["mood"]) == 1:
				n = maxi(0, n - 1)
			if n > 0:
				out[good] = int(out.get(good, 0)) + n
	return out


func site(pid: int, tid: String, g := {}) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var s: GameState = g["s"]
	var out := _blank_site(tid)
	if not s.T.has(tid):
		return out
	var rn: String = s.T[tid]["h"]
	var k := know(pid, rn, g)
	if k == 0:
		return out
	out["rn"] = rn
	out["name"] = Names.territory(s, tid)
	out["ground"] = String(Names.GROUND.get(s.TT.get(tid, "plains"), "Land"))
	var st := _site_of(tid)
	out["wonder"] = _wonder_view(g, tid)
	out["circle"] = _circle_view(g, tid)
	if k == 1:
		var m: Dictionary = _memory(g, rn).get("sites", {}).get(tid, {})
		out["good"] = String(m.get("good", ""))
		out["level"] = int(m.get("level", -1))
		out["limit"] = int(m.get("limit", -1))
		out["place"] = String(m.get("place", ""))
		return out
	var owner := _owner(rn)
	out["place"] = String(s.TTYPE.get(tid, ""))
	out["good"] = String(st.get("good", ""))
	out["level"] = int(st.get("level", 0))
	out["limit"] = int(st.get("limit", 0))
	out["slots"] = int(st.get("slots", 0))
	out["free"] = int(e.land.free_slots(tid)) if e.land != null else 0
	var idle := false
	var damaged := false
	var economy := Data66.table("economy")
	for b: Dictionary in st.get("builds", []):
		var state := String(b.get("state", "ok"))
		idle = idle or state == "idle"
		damaged = damaged or state == "damaged"
		var recipe: Dictionary = economy.get("plants", {}).get(b["id"], {})
		out["builds"].append({"id": b["id"], "name": _building(b["id"]), "level": int(b.get("level", 1)), "state": state,
			"why": _cause(String(b.get("why", ""))) if k >= 3 and state != "ok" else "",
			"takes": recipe.get("in", {}).duplicate() if k >= 3 else {},
			"makes": recipe.get("out", {}).duplicate() if k >= 3 else {},
			"staff": int(b.get("level", 1)) if not recipe.is_empty() else 0})
		if k >= 3 and state != "ok" and out["why"] == "":
			out["why"] = _cause(String(b.get("why", ""))) if String(b.get("why", "")) != "" else state.capitalize()
	if s.occ.has(tid):
		out["occupier"] = int(s.occ[tid])
		out["state"] = "occupied"
		out["why"] = "Held by " + ("you" if out["occupier"] == pid else _civ(out["occupier"]))
	elif damaged:
		out["state"] = "damaged"
	elif idle:
		out["state"] = "idle"
	elif out["builds"].is_empty() and out["good"] == "":
		out["state"] = "empty"
	else:
		out["state"] = "working" if owner >= 0 or String(s.regions[rn]["npc"]) != "" else "empty"
	for pr: Dictionary in g["v"]["projects"]:
		if String(pr.get("tid", "")) == tid:
			var p := _project(pr)
			# from outside a building site shows what and how far, not the Works behind it
			out["project"] = {"name": p["name"], "done": p["done"], "left": p["left"] if k >= 3 else -1}
			break
	if k >= 3:
		out["gives"] = _gives(rn, tid)
	if owner == pid and g["planning"]:
		for card: String in g["me"].hand:
			if _targets(g, card).any(func(at): return at.get("tid", "") == tid):
				out["can"].append(card.trim_prefix("C:"))
	return out


## {tid: {"icon", "words", "progress", "bad", "free"}} for realm.ask_site: only places with something to say.
func sites(pid: int) -> Dictionary:
	var g := gather(pid)
	var s: GameState = g["s"]
	var out := {}
	var busy := {}
	for pr: Dictionary in g["v"]["projects"]:
		busy[String(pr.get("tid", ""))] = pr
	for rn: String in s.region_names:
		var k := know(pid, rn, g)
		if k < 2 or _reg(rn).is_empty():
			continue
		for tid: String in _tids(rn):
			var st := _site_of(tid)
			var row := {}
			var bad: Dictionary = {}
			for b: Dictionary in st.get("builds", []):
				if String(b.get("state", "ok")) != "ok":
					bad = b
					break
			if s.occ.has(tid):
				row = {"icon": "occupied", "words": "Occupied", "progress": -1.0, "bad": true, "free": false}
			elif not bad.is_empty():
				var damaged: bool = bad["state"] == "damaged"
				var words := "Damaged" if damaged else "Idle"
				if k >= 3 and String(bad.get("why", "")) != "":
					words = _cause(bad["why"])
				row = {"icon": "broken" if damaged else "idle", "words": words, "progress": -1.0, "bad": true, "free": false}
			elif busy.has(tid):
				var p := _project(busy[tid])
				row = {"icon": "building", "words": p["name"], "progress": p["done"], "bad": false, "free": false}
			elif _owner(rn) == pid and g["planning"] and int(_reg(rn)["stage"]) >= 2 and e.land != null \
					and int(e.land.free_slots(tid)) > 0:
				row = {"icon": "develop", "words": "", "progress": -1.0, "bad": false, "free": true}
			if not row.is_empty():
				out[tid] = row
	return out


# ================================================================== links
## `ahead`: before the first Upkeep, work out what the next one will carry.
func link(pid: int, key: String, g := {}, ahead := false) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var l: Dictionary = g["v"]["links"].get(key, {})
	if l.is_empty():
		return {}
	var ka := know(pid, l["a"], g)
	var kb := know(pid, l["b"], g)
	if mini(ka, kb) < 1 or maxi(ka, kb) < 2:
		return {}
	var s: GameState = g["s"]
	var inside := maxi(ka, kb) >= 3
	var cut := int(l.get("cut", 0)) >= s.turn and int(l.get("cut", 0)) > 0
	var stopped := int(l.get("stopped", l.get("mods", {}).get("stopped", -1))) >= s.turn
	var cap := int(e.eco.cap(key)) if e.eco != null else int(l.get("cap", 0))
	var used := int(l.get("used", 0)) if inside else 0
	# "left" on a link: what stayed behind because this stretch was full
	var left := int(l.get("left", 0)) if inside else 0
	var full := inside and cap > 0 and used >= cap and left > 0
	var why := ""
	if cut:
		why = "Cut this round"
	elif stopped:
		why = "Sabotaged this round"
	elif full:
		why = "Full: %d left behind" % left
	elif l["kind"] == "sea" and cap <= 0:
		why = "Needs a Port at both ends"
	var way: Dictionary = l.get("way", {}).duplicate(true) if inside else {}
	var planned := ahead and inside and _nothing_moved(g)
	if planned:
		var next: Dictionary = _forecast(g).get("links", {}).get(key, {})
		way = next.get("way", {})
	return {"key": key, "a": l["a"], "b": l["b"], "kind": l["kind"], "used": used, "cap": cap, "way": way, "planned": planned,
		"goods": l.get("goods", {}).duplicate() if inside else {}, "left": left, "full": full, "cut": cut or stopped,
		"why": why}


## What moves on the map, for map3d/traffic.gd: the links whose load the viewer knows, and the ways from the viewer's own
## deposits and plants to the town their region's road or rail runs from. Before the first Upkeep nothing has moved yet,
## and what the next one will carry is shown ("planned").
## {"links": [{"key", "kind", "from", "to" (territories), "a", "b", "way": {region it goes to: {good: n}}, "used", "cap",
## "full", "cut", "owner"}], "feeds": [{"from", "to", "goods", "rn", "owner"}], "planned"}
func traffic(pid: int) -> Dictionary:
	var g := gather(pid)
	var s: GameState = g["s"]
	var out := {"links": [], "feeds": [], "planned": _nothing_moved(g)}
	if e.land == null:
		return out
	for key: String in g["v"]["links"]:
		var l := link(pid, key, g, true)
		if l.is_empty():
			continue
		l["from"] = e.land.way_end(l["a"], l["kind"])
		l["to"] = e.land.way_end(l["b"], l["kind"])
		l["owner"] = _owner(l["a"]) if _owner(l["a"]) >= 0 else _owner(l["b"])
		out["links"].append(l)
	for rn: String in s.region_names:
		if _owner(rn) != pid or know(pid, rn, g) < 3:
			continue
		var hub: String = e.land.way_end(rn, "road")
		for tid: String in s.regions[rn]["terr"]:
			var goods := _gives(rn, tid) if tid != hub else {}
			goods.erase("Works")
			if not goods.is_empty():
				out["feeds"].append({"from": tid, "to": hub, "goods": goods, "rn": rn, "owner": pid})
	return out


func _nothing_moved(g: Dictionary) -> bool:
	return g["s"].turn <= 1


func _region_links(g: Dictionary, rn: String) -> Array:
	var out: Array = []
	var keys: Array = g["v"]["links"].keys()
	keys.sort()
	for key: String in keys:
		var l: Dictionary = g["v"]["links"][key]
		if l["a"] == rn or l["b"] == rn:
			var view := link(g["pid"], key, g)
			if not view.is_empty():
				out.append(view)
	return out


## For realm.ask_links. `loud` ones are the viewer's own and are drawn whatever the lens.
func links(pid: int) -> Array:
	var g := gather(pid)
	var out: Array = []
	for key: String in g["v"]["links"]:
		var view := link(pid, key, g)
		if not view.is_empty():
			view["loud"] = _owner(view["a"]) == pid or _owner(view["b"]) == pid
			out.append(view)
	return out


# ================================================================== armies
func _armies_in(g: Dictionary, rn: String) -> Array:
	if g["armies"] == null:
		var by := {}
		for a: Dictionary in g["s"].armies:
			if a["units"].is_empty() or not g["s"].T.has(a.get("ter", "")):
				continue
			var at: String = g["s"].T[a["ter"]]["h"]
			if not by.has(at):
				by[at] = []
			by[at].append(a)
		g["armies"] = by
	return g["armies"].get(rn, [])


## [lowest, highest] power a stack of this size could have.
func _power_range(n: int) -> Array:
	var units: Dictionary = Data66.table("war").get("units", {})
	var powers: Array = []
	for id: String in units:
		var v4: String = String(units[id].get("v4", id)) if units[id] is Dictionary else String(units[id])
		powers.append(e.rules.war.power({"t": v4, "hp": 10.0}))
	if powers.is_empty():
		for t: String in ["Levy", "Infantry", "Cavalry", "Artillery"]:
			powers.append(e.rules.war.power({"t": t, "hp": 10.0}))
	return [int(floor(n * powers.min())), int(ceil(n * powers.max()))]


func army(pid: int, id: int, g := {}) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var s: GameState = g["s"]
	var a: Dictionary = {}
	for x: Dictionary in s.armies:
		if x["id"] == id:
			a = x
			break
	if a.is_empty() or a["units"].is_empty():
		return {}
	var owner: int = a["owner"]
	var full: bool = owner == pid or (e.rules.war != null and e.rules.war.sees(pid, owner))
	if not full:
		var sight := _sight(g)
		var seen: bool = s.T.has(a.get("ter", "")) and know(pid, s.T[a["ter"]]["h"], g) >= 2
		if not seen and not sight.is_empty():
			seen = s.mhex.footprint(a).any(func(key): return s.mhex.index.has(key) and sight[s.mhex.index[key]] == 2)
		if not seen:
			return {}
	var out := {"id": id, "owner": owner, "general": {}, "spec": "", "units": [], "size": a["units"].size(),
		"power": [], "ready": null, "supplied": null, "order": {}, "aim": {}}
	for aim: Dictionary in g["v"]["aims"]:
		if int(aim["by"]) == owner and (owner == pid or int(aim["on"]) == pid):
			out["aim"] = aim.duplicate(true)
			break
	if not full:
		out["power"] = _power_range(a["units"].size()) if e.rules.war != null else []
		return out
	var general: Dictionary = a.get("general", {}) if a.get("general") is Dictionary else {}
	out["general"] = general.duplicate(true)
	out["spec"] = String(general.get("spec", ""))
	for u: Dictionary in a["units"]:
		out["units"].append({"unit": u["t"], "hp": u["hp"]})
	out["power"] = roundi(e.rules.war.strength(a["units"])) if e.rules.war != null else []
	out["order"] = a.get("order", {}).duplicate(true)
	if e.war != null:
		out["ready"] = bool(e.war.ready(a))
	out["supplied"] = _supplied(a)
	return out


## The warfare part says; without it, an army is out of supply in a region cut off from the store.
func _supplied(a: Dictionary) -> bool:
	if e.war != null and e.war.has_method("in_supply"):
		return bool(e.war.in_supply(a))
	var s: GameState = e.s
	if not s.T.has(a.get("ter", "")):
		return true
	var rn: String = s.T[a["ter"]]["h"]
	return not (_owner(rn) == a["owner"] and int(_reg(rn).get("cut", 0)) > 0)


# ================================================================== the map
## For realm.ask. {} for blank paper.
func plaque(pid: int, rn: String, lens_name := "realm", g := {}) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var k := know(pid, rn, g)
	var r := _reg(rn)
	if k == 0 or r.is_empty():
		return {}
	var out := {"title": _name(rn), "ring": 0, "progress": 0.0, "icon": "", "number": "", "alert": "", "tone": "old",
		"faded": k == 1, "col": null, "prize": ""}
	if k == 1:
		var m := _memory(g, rn)
		if not m.is_empty():
			out["icon"] = IDENTITY_ICON.get(m["identity"], "")
			out["prize"] = m["prize"]
			out["number"] = "round %d" % m["round"] if int(m["round"]) > 0 else ""
		return out
	var owner := _owner(rn)
	var npc := String(g["s"].regions[rn]["npc"])
	var stage := int(r["stage"])
	out["ring"] = stage
	out["prize"] = String(r.get("prize", ""))
	out["tone"] = "own" if owner == pid else "rival" if owner >= 0 else "npc" if npc != "" else "free"
	out["col"] = e.s.players[owner].color if owner >= 0 else null
	out["icon"] = IDENTITY_ICON.get(_identity(rn), "")
	var made := {}
	var net: Dictionary = r.get("net", {})
	if k >= 3 and e.eco != null and net.is_empty():
		made = e.eco.out(rn)
	var main := _main(net, made) if k >= 3 else []
	if owner == pid:
		var need: Array = e.land.stage_need(rn) if e.land != null and (stage < 3 and (lens_name == "future" or stage > 0)) else []
		if stage > 0 and stage < 3:
			out["progress"] = 1.0 if need.is_empty() else 1.0 / (1.0 + need.size())
		var problems := _problems(g, rn)
		# the red ring is for troubles; a free slot shows on the ground
		if not problems.is_empty() and problems[0][0] != "slot":
			out["alert"] = ALERTS[problems[0][0]][0]
	if not main.is_empty():
		out["icon"] = GOOD_ICON.get(main[0], out["icon"])
		# a region that takes in what it lacks is no trouble: only a real shortage gets the minus the map writes in red
		out["number"] = "%+d" % main[1]
		if int(main[1]) < 0 and not r.get("short", {}).has(main[0]):
			out["number"] = "−%d" % -int(main[1])
	match lens_name:
		"people":
			if k >= 3 and e.land != null:
				out["icon"] = "people"
				out["number"] = "%d/%d" % [int(r["people"]), e.land.room(rn)]
			else:
				out["number"] = ""
		"war":
			var fort := 0
			for tid: String in _tids(rn):
				for b: Dictionary in _site_of(tid).get("builds", []):
					if b["id"] == "fort":
						fort = maxi(fort, int(b.get("level", 1)))
			out["icon"] = "fort" if fort > 0 else ""
			out["number"] = "Fort %d" % fort if fort > 0 else ""
		"future":
			out["icon"] = ""
			out["number"] = ""
			if owner == pid and stage < 3 and e.land != null:
				out["number"] = _next(stage, e.land.stage_need(rn))
				if out["number"].begins_with("To ") or out["number"].begins_with("Needs"):
					out["number"] = "%d to do" % e.land.stage_need(rn).size()
				elif out["number"].begins_with("Integrates in"):
					out["number"] = "%d rounds" % int(out["number"].to_int())
				else:
					out["number"] = "Next Upkeep"
		"supply":
			var in_n := 0
			var out_n := 0
			if k >= 3:
				for good: String in net:
					if int(net[good]) > 0:
						out_n += int(net[good])
					else:
						in_n -= int(net[good])
			out["icon"] = "carry" if in_n + out_n > 0 else ""
			out["number"] = "in %d, out %d" % [in_n, out_n] if in_n + out_n > 0 else ""
		"trade":
			var through := 0
			if k >= 3:
				for key: String in g["v"]["links"]:
					var l: Dictionary = g["v"]["links"][key]
					if l["a"] == rn or l["b"] == rn:
						through += int(l.get("foreign", 0))
			out["icon"] = "trade" if through > 0 else ""
			out["number"] = str(through) if through > 0 else ""
	return out


## {rn: plaque} for every region with something to say, gathered once.
func plaques(pid: int, lens_name := "realm") -> Dictionary:
	var g := gather(pid)
	var out := {}
	for rn: String in e.s.region_names:
		var p := plaque(pid, rn, lens_name, g)
		if not p.is_empty():
			out[rn] = p
	return out


## The owner as the viewer knows it, and how old that knowledge is.
func _known_owner(g: Dictionary, rn: String, k: int) -> int:
	return _owner(rn) if k >= 2 else int(_memory(g, rn).get("owner", -1))


func _lens_colour(g: Dictionary, rn: String, lens_name: String, k: int) -> Variant:
	var s: GameState = g["s"]
	var pid: int = g["pid"]
	var r := _reg(rn)
	var owner := _known_owner(g, rn, k)
	match lens_name:
		"realm":
			if owner >= 0:
				return s.players[owner].color
			return INDEPENDENT if k >= 2 and String(s.regions[rn]["npc"]) != "" else null
		"supply":
			if owner != pid:
				return null
			if int(r.get("cut", 0)) > 0:
				return DARK
			return AMBER if not r.get("short", {}).is_empty() or not r.get("left", {}).is_empty() else BLUE
		"trade":
			if owner == pid:
				return BLUE
			if owner < 0:
				return PALE if k >= 2 and String(s.regions[rn]["npc"]) != "" else null
			if e.rules.at_war(pid, owner):
				return DARK
			for key: String in g["v"]["depend"]:
				var parts := key.split("|")
				if int(g["v"]["depend"][key]) > 0 and ((int(parts[0]) == pid and int(parts[1]) == owner) \
						or (int(parts[0]) == owner and int(parts[1]) == pid)):
					return YELLOW
			if g["v"]["contracts"].any(func(c): return (int(c["from"]) == pid and int(c["to"]) == owner) \
					or (int(c["to"]) == pid and int(c["from"]) == owner)):
				return SKY
			return PALE
		"people":
			if k < 2 or (owner < 0 and String(s.regions[rn]["npc"]) == ""):
				return null
			var mood := int(r.get("mood", 2))
			if k < 3 and mood > 1:
				return null
			return [DARK, AMBER, PALE, SKY, BLUE][mood]
		"war":
			if k >= 2 and _tids(rn).any(func(t): return s.occ.has(t)):
				return DARK
			if g["v"]["aims"].any(func(a): return String(a.get("at", "")) == rn and (int(a["by"]) == pid or int(a["on"]) == pid)):
				return YELLOW
			if owner == pid:
				return BLUE
			if owner >= 0 and e.rules.at_war(pid, owner):
				return AMBER
			return PALE if owner >= 0 else null
		"future":
			if k < 2:
				return null
			if owner < 0:
				return YELLOW if String(s.regions[rn]["npc"]) == "" else null
			if int(r.get("stage", 0)) >= 3:
				return BLUE
			if owner != pid:
				return PALE
			return SKY if e.land != null and e.land.stage_need(rn).is_empty() else AMBER
	return null


func _legend(pid: int, lens_name: String) -> Array:
	match lens_name:
		"supply":
			return [[BLUE, "Fully supplied"], [AMBER, "Short, or goods left behind"], [DARK, "Cut off"]]
		"trade":
			return [[BLUE, "You"], [SKY, "Contract partner"], [YELLOW, "Depended on"], [DARK, "At war"], [PALE, "No trade"]]
		"people":
			return [[DARK, "Mutinous"], [AMBER, "Sullen"], [PALE, "Steady"], [SKY, "Content"], [BLUE, "Eager"]]
		"war":
			return [[BLUE, "Yours"], [AMBER, "Enemy"], [DARK, "Occupied"], [YELLOW, "Aimed at"], [PALE, "Others"]]
		"future":
			return [[BLUE, "Integrated"], [SKY, "Rises next Upkeep"], [AMBER, "Still needs something"],
				[YELLOW, "Free land"], [PALE, "Others"]]
	var out: Array = []
	for p: PlayerState in e.s.players:
		out.append([p.color, "You" if p.pid == pid else _civ(p.pid)])
	out.append([INDEPENDENT, "Independent"])
	return out


func lens(pid: int, lens_name: String) -> Dictionary:
	var g := gather(pid)
	var s: GameState = g["s"]
	var out := {"regions": {}, "legend": _legend(pid, lens_name), "links": lens_name in ["supply", "trade"], "arrows": []}
	for rn: String in s.region_names:
		var k := know(pid, rn, g)
		if k == 0 or _reg(rn).is_empty():
			continue
		var c: Variant = _lens_colour(g, rn, lens_name, k)
		if c != null:
			out["regions"][rn] = c
	if lens_name == "people" and e.eco != null:
		for move: Array in _forecast(g).get("move", []):
			if know(pid, move[0], g) > 0 and know(pid, move[1], g) > 0:
				out["arrows"].append([move[0], move[1], "1 person moves"])
	elif lens_name == "war":
		for aim: Dictionary in g["v"]["aims"]:
			var by := int(aim["by"])
			var on := int(aim["on"])
			var to := _aim_region(String(aim.get("at", "")))
			if (by != pid and on != pid) or to == "" or know(pid, to, g) == 0:
				continue
			var from := String(s.players[by].capital)
			if know(pid, from, g) > 0:
				out["arrows"].append([from, to, "%s: %s" % ["You" if by == pid else _civ(by), String(aim.get("aim", "")).capitalize()]])
	return out


## An aim points at a region, a link or a territory.
func _aim_region(at: String) -> String:
	if e.s.regions.has(at):
		return at
	if e.s.T.has(at):
		return e.s.T[at]["h"]
	var first := at.get_slice("|", 0)
	return first if e.s.regions.has(first) else ""


## For Map3D.set_realm_map: paint follows stage and occupation, or the lens in use.
func paint(pid: int, lens_name := "realm") -> Dictionary:
	var g := gather(pid)
	var s: GameState = g["s"]
	var out := {"wash": {}, "over": {}, "lens": lens_name != "realm"}
	for rn: String in s.region_names:
		var k := know(pid, rn, g)
		var r := _reg(rn)
		if k == 0 or r.is_empty():
			continue
		if lens_name != "realm":
			var c: Variant = _lens_colour(g, rn, lens_name, k)
			if c != null:
				for tid: String in s.regions[rn]["terr"]:
					out["wash"][tid] = [c, 0.85 if k >= 2 else 0.45]
			continue
		var owner := _known_owner(g, rn, k)
		var npc := String(s.regions[rn]["npc"]) if k >= 2 else String(_memory(g, rn).get("npc", ""))
		var stage := int(r["stage"]) if k >= 2 else 2
		var claims: Array = r["claims"] if k >= 2 else []
		var colour: Variant = s.players[owner].color if owner >= 0 else (INDEPENDENT if npc != "" else null)
		for tid: String in s.regions[rn]["terr"]:
			if claims.size() > 1:
				out["wash"][tid] = [s.players[claims[0]].color, 0.7]
				out["over"][tid] = ["disputed", s.players[claims[1]].color]
			elif colour != null and (stage > 0 or npc != ""):
				var strength: float = [0.3, 0.4, 0.75, 1.0][clampi(stage, 0, 3)]
				out["wash"][tid] = [colour, strength if k >= 2 else 0.45]
				if k >= 2 and stage == 1:
					out["over"][tid] = ["claimed", colour]
				elif k >= 2 and stage == 3:
					out["over"][tid] = ["integrated", colour]
			if k >= 2 and s.occ.has(tid):
				out["over"][tid] = ["occupied", s.players[int(s.occ[tid])].color]
				if not out["wash"].has(tid):
					out["wash"][tid] = [colour if colour != null else INDEPENDENT, 0.75]
	return out


# ================================================================== the store and what needs attention
func _forecast(g: Dictionary) -> Dictionary:
	if g["forecast"] == null:
		g["forecast"] = e.eco.forecast(g["pid"]) if e.eco != null else {}
	return g["forecast"]


## The forecast's goods as they should be said. Growth eats only spare Grain (§6), so it is told apart: "grows" is
## what it takes, "rounds" counts what is left of the loss without it (-1: none), and "red" is a shortage at hand.
func _goods(f: Dictionary) -> Dictionary:
	var out: Dictionary = f["goods"].duplicate(true)
	var hungry: bool = f.get("stops", []).any(func(x): return String(x[0]).begins_with("Hungry"))
	for good: String in out:
		var line: Dictionary = out[good]
		var now := int(line["now"])
		var after := int(line["after"])
		var grows := 0
		if good == "Grain":
			grows = f.get("grow", []).size() * int(Data66.table("economy").get("growth_grain", 2))
		var drain := now - after - grows
		line["grows"] = grows
		line["rounds"] = after / drain if drain > 0 else -1
		line["red"] = (int(line["rounds"]) >= 0 and int(line["rounds"]) <= 1) or (good == "Grain" and hungry)
	return out


## The forecast, with a line of words for each good, the supply order and the Commodity Exchange.
func store(pid: int, g := {}) -> Dictionary:
	if g.is_empty():
		g = gather(pid)
	var out := _forecast(g).duplicate(true)
	if out.is_empty():
		return {}
	out["goods"] = _goods(out)
	var words := {}
	for good: String in out["goods"]:
		var line: Dictionary = out["goods"][good]
		var delta := int(line["after"]) - int(line["now"]) + int(line["grows"])
		var text := "%d %s" % [line["now"], _good(good)]
		if delta != 0:
			text += ", %s next round" % _signed(delta)
		if int(line["grows"]) > 0:
			text += ", grows: %s" % _signed(-int(line["grows"]))
		if int(line["rounds"]) >= 0:
			text += " (%s)" % _left(int(line["rounds"]))
		if int(line.get("lost", 0)) > 0:
			text += ", %d lost" % line["lost"]
		words[good] = text
	out["words"] = words
	out["wonder_gold"] = _wonder_gold(pid)
	var nation: Dictionary = g["v"]["nations"][pid]
	out["supply"] = nation.get("supply", []).duplicate()
	out["exchange"] = {}
	var mods: Dictionary = nation.get("mods", {})
	if mods.has("exchange"):
		var rate: Dictionary = Data66.table("economy").get("exchange", {})
		out["exchange"] = {"give": int(rate.get("give", 2)), "get": int(rate.get("get", 1)),
			"used": int(mods.get("exchanged", -1)) == g["s"].turn}
	return out


func _signed(n: int) -> String:
	return "+%d" % n if n > 0 else "−%d" % -n


func _rounds(n: int) -> String:
	return "%d round%s" % [n, "" if n == 1 else "s"]


## What the forecast says is left after the next Upkeep, in rounds of the same loss.
func _left(n: int) -> String:
	return "then none to spare" if n == 0 else "%s left" % _rounds(n)


## §18: the single line before sealing.
func forecast_line(pid: int) -> String:
	var g := gather(pid)
	var f := _forecast(g)
	if f.is_empty():
		return ""
	var parts: Array = []
	var goods := _goods(f)
	var grows := 0
	for good: String in goods:
		var line: Dictionary = goods[good]
		grows += int(line["grows"])
		var delta := int(line["after"]) - int(line["now"]) + int(line["grows"])
		if delta == 0:
			continue
		var text := "%s %s" % [_signed(delta), _good(good)]
		if int(line["rounds"]) >= 0 and int(line["rounds"]) <= 3:
			text += " (%s)" % _left(int(line["rounds"]))
		parts.append(text)
	if int(f.get("gold", 0)) != 0:
		parts.append("%s Gold" % _signed(int(f["gold"])))
	if e.land != null:
		for rn: String in e.s.region_names:
			if _owner(rn) == pid and int(_reg(rn).get("stage", 0)) == 2 and e.land.stage_need(rn).is_empty():
				parts.append("%s integrates" % _name(rn))
	var growing: Array = f.get("grow", []).map(_name)
	if not growing.is_empty():
		parts.append("grows: %s (%s Grain)" % [" and ".join(growing), _signed(-grows)])
	return "Next round: " + (", ".join(parts) if not parts.is_empty() else "no change") + "."


## What to ask about before sealing: unused orders, new hunger, cut-off armies, expiring deals.
func warnings(pid: int) -> Array:
	return _warnings(pid).map(func(x): return x["tip"])


## The same as chips: {"icon", "text", "tip", "red"}.
func _warnings(pid: int) -> Array:
	var g := gather(pid)
	var s: GameState = g["s"]
	var p: PlayerState = g["me"]
	var out: Array = []
	var add := func(icon: String, text: String, said: String): out.append({"icon": icon, "text": text, "tip": said, "red": true})
	if e.deck != null and not p.hand.is_empty():
		var left := int(e.deck.orders_left(p))
		if left > 0:
			add.call("card", str(left), "%d order%s unused" % [left, "" if left == 1 else "s"])
	for stop: Array in _forecast(g).get("stops", []):
		if String(stop[0]).begins_with("Hungry") and not _reg(stop[1]).get("short", {}).has("Grain"):
			add.call("hungry", _name(stop[1]), "New hunger in %s" % _name(stop[1]))
	for a: Dictionary in s.armies:
		if a["owner"] == pid and not a["units"].is_empty() and not _supplied(a):
			var at: String = s.T[a["ter"]]["h"] if s.T.has(a.get("ter", "")) else ""
			add.call("cutoff", _name(at), "Your army in %s is cut off" % _name(at))
	for c: Dictionary in g["v"]["contracts"]:
		if int(c.get("until", -1)) == s.turn and (int(c["from"]) == pid or int(c["to"]) == pid):
			var other := int(c["to"]) if int(c["from"]) == pid else int(c["from"])
			add.call("caravan", _civ(other), "Your %s contract with %s ends this round" % [_good(c["good"]), _civ(other)])
	for t: Dictionary in s.treaties:
		if int(t.get("until", -1)) == s.turn and t["b"] is int and (t["a"] == pid or t["b"] == pid):
			var other: int = t["b"] if t["a"] == pid else t["a"]
			add.call("pact", _civ(other), "Your pact with %s ends this round" % _civ(other))
	return out


## What of the forecast the rest of the HUD does not show, as chips: {"icon", "text", "tip", "red"}. The goods'
## changes stand in the store, so they are left to forecast_line().
func forecast_bits(pid: int) -> Array:
	var g := gather(pid)
	var f := _forecast(g)
	var out: Array = []
	if e.land != null and not f.is_empty():
		for rn: String in e.s.region_names:
			if _owner(rn) == pid and int(_reg(rn).get("stage", 0)) == 2 and e.land.stage_need(rn).is_empty():
				out.append({"icon": "up", "text": _name(rn), "tip": "%s integrates next round" % _name(rn), "red": false})
	var growing: Array = f.get("grow", []).map(_name)
	if not growing.is_empty():
		out.append({"icon": "people", "text": "+%d" % growing.size(), "tip": "Next round: a new person in %s" % " and ".join(growing), "red": false})
	out.append_array(_warnings(pid))
	return out


## At most four, worst first.
func slips(pid: int) -> Array:
	var g := gather(pid)
	var s: GameState = g["s"]
	var found: Array = []
	var slots: Array = []          # [region, tid] with room to build: one quiet hint between them
	for rn: String in s.region_names:
		if _owner(rn) != pid:
			continue
		var problems := _problems(g, rn)
		if problems.is_empty():
			continue
		if problems[0][0] == "slot":
			slots.append([rn, String(problems[0][2].get("tid", ""))])
			continue
		var kind: String = problems[0][0]
		var brief := {"place": _name(rn), "short": String(ALERTS[kind][1])}
		if kind == "full":
			var good := String(problems[0][2]["good"])
			brief.merge({"short": "left behind", "good": good, "n": int(_reg(rn).get("left", {}).get(good, 0))}, true)
		elif kind == "starving":
			brief.merge({"good": "Grain", "n": int(_reg(rn).get("short", {}).get("Grain", 0))}, true)
		found.append({"icon": ALERTS[kind][0], "rn": rn, "tid": String(problems[0][2].get("tid", "")),
			"weight": 100 - 10 * ORDER.find(kind), "problem": problems[0]}.merged(brief))
	var f := _forecast(g)
	var goods: Dictionary = _goods(f) if not f.is_empty() else {}
	for good: String in goods:
		var line: Dictionary = goods[good]
		var left := int(line["rounds"])
		if line["red"] and left >= 0:
			found.append({"icon": GOOD_ICON.get(good, "short"), "rn": "", "tid": "", "weight": 75 - left, "place": "", "short": "runs out", "rounds": left,
				"words": "%s runs out %s" % [_good(good), "next round" if left == 0 else "in " + _rounds(left)], "fix": _buy_fix(g, good, 1)})
	for aim: Dictionary in g["v"]["aims"]:
		if int(aim["on"]) == pid and not aim.get("done", false):
			found.append({"icon": "war", "rn": _aim_region(String(aim.get("at", ""))), "tid": "", "weight": 85,
				"who": int(aim["by"]), "place": "", "short": String(aim.get("aim", "")).capitalize(),
				"words": "%s aims at you: %s" % [_civ(int(aim["by"])), String(aim.get("aim", "")).capitalize()],
				"fix": [{"label": "Show the war", "lens": "war"}]})
	for o: Dictionary in s.offers:
		if int(o.get("to", -1)) == pid and String(o.get("state", "")) == "open":
			found.append({"icon": "offer", "rn": "", "tid": "", "weight": 50, "words": "%s offers a deal" % _civ(int(o["from"])),
				"who": int(o["from"]), "place": "", "short": "offers",
				"fix": [{"label": "Look at trade", "lens": "trade"}]})
	var petition: Dictionary = g["v"]["nations"][pid].get("petition", {})
	if petition.get("state", "") == "offered" and g["planning"]:
		found.append({"icon": "estates", "rn": "", "tid": "", "weight": 20, "place": String(petition["estate"]), "short": "petition",
			"words": "%s ask: %s" % [petition["estate"], petition["words"]],
			"fix": [{"label": "Accept", "cmd": {"type": "petition", "yes": true}},
				{"label": "Refuse", "cmd": {"type": "petition", "yes": false}}]})
	if found.is_empty() and not slots.is_empty():
		var words := "Free slot at %s" % Names.territory(s, slots[0][1])
		var brief := {"place": Names.territory(s, slots[0][1]), "short": "free slot"}
		if slots.size() > 1:
			words = "Free slots in %d regions" % slots.size()
			brief = {"place": "", "short": "free slots", "n": slots.size()}
		found.append({"place": brief["place"], "short": brief["short"], "n": brief.get("n", 0),
			"icon": ALERTS["slot"][0], "rn": slots[0][0], "tid": slots[0][1], "weight": 10, "words": words,
			"fix": _fixes(g, slots[0][0], "slot", {"tid": slots[0][1]}), "quiet": true})
	found.sort_custom(func(a, b): return a["weight"] > b["weight"])
	var out: Array = []
	for row: Dictionary in found.slice(0, 4):
		if row.has("problem"):
			var alert := _alert(g, row["rn"], row["problem"])
			var named: bool = String(alert["words"]).contains(_name(row["rn"]))
			row["words"] = alert["words"] if named else "%s: %s" % [_name(row["rn"]), alert["words"]]
			row["fix"] = alert["fix"]
			row.erase("problem")
		elif row["fix"].is_empty() and not row.get("quiet", false):
			row["words"] += ". No fix this round"
		out.append(row)
	return out


## {tid: +n made | -n used} of one good in the viewer's own land, to light up on the map.
func good_users(pid: int, good: String) -> Dictionary:
	var s: GameState = e.s
	var out := {}
	var plants: Dictionary = Data66.table("economy").get("plants", {})
	for rn: String in s.region_names:
		if _owner(rn) != pid:
			continue
		for tid: String in _tids(rn):
			var n := int(_gives(rn, tid).get(good, 0))
			for b: Dictionary in _site_of(tid).get("builds", []):
				n -= int(plants.get(b["id"], {}).get("in", {}).get(good, 0)) * int(b.get("level", 1))
			if n != 0:
				out[tid] = n
	return out


# ================================================================== estates and orders
## Where a petition's task can be worked at: {region or territory: words}.
func _task_places(g: Dictionary, task: String) -> Dictionary:
	var s: GameState = g["s"]
	var pid: int = g["pid"]
	var out := {}
	if e.land == null:
		return out
	for rn: String in s.region_names:
		if _owner(rn) != pid or _reg(rn).is_empty():
			continue
		var stage := int(_reg(rn)["stage"])
		match task:
			"plant", "housing", "deposit":
				for tid: String in _tids(rn):
					var st := _site_of(tid)
					if task == "deposit":
						if String(st.get("good", "")) != "" and int(st.get("level", 0)) < int(st.get("limit", 0)):
							out[tid] = "Improve %s" % _good(st["good"])
					elif int(e.land.free_slots(tid)) > 0 and (task == "housing" or stage >= 2):
						out[tid] = "Housing" if task == "housing" else "Plant"
			"growth":
				var room := int(e.land.room(rn)) - int(_reg(rn)["people"])
				if room > 0:
					out[rn] = "Room for %d" % room
			"regiment":
				if stage >= 2:
					out[rn] = "Raise here"
			"claim":
				for other: String in e.land.neighbours(rn):
					if _owner(other) < 0 and String(s.regions[other]["npc"]) == "" and know(pid, other, g) > 0:
						out[other] = "Claim"
			"road":
				for key: String in g["v"]["links"]:
					var l: Dictionary = g["v"]["links"][key]
					if l["kind"] == "track" and l["a"] == rn and _owner(l["b"]) == pid:
						out[l["a"]] = "Road"
						out[l["b"]] = "Road"
					elif l["kind"] == "track" and l["b"] == rn and _owner(l["a"]) == pid:
						out[rn] = "Road"
	if task == "contract" and e.pol != null:
		for other: PlayerState in s.players:
			if other.pid != pid and s.regions.has(other.capital) and know(pid, other.capital, g) > 0 \
					and not e.pol.suggest(pid, other.pid).is_empty():
				out[other.capital] = "Trade"
	return out


## {"estates": [{"name", "stance": -1|0|1, "word", "wants", "needs": {place: words}}],
## "petition": {} | {"estate", "words", "reward", "until", "state", "progress", "needs"}}
func estates(pid: int) -> Dictionary:
	var g := gather(pid)
	var nation: Dictionary = g["v"]["nations"][pid]
	var data: Dictionary = Data66.table("estates").get("estates", {})
	var petition := {}
	var asked: Dictionary = nation.get("petition", {})
	if not asked.is_empty():
		var reward: Variant = asked.get("reward", "")
		var reward_kind := String(reward.get("kind", "")) if reward is Dictionary else ""
		if reward is Dictionary:
			reward = String(reward["card"]).trim_prefix("C:") if reward.has("card") else String(reward.get("words", ""))
		var task := String(asked.get("task", ""))
		var progress := ""
		if e.est != null and asked.has("goal") and e.est.has_method("count"):
			progress = "%d of %d" % [mini(int(e.est.count(pid, task)), int(asked["goal"])), int(asked["goal"])]
		petition = {"estate": asked["estate"], "words": String(asked.get("words", "")), "reward": String(reward),
			"reward_kind": reward_kind,
			"until": int(asked.get("until", 0)), "state": String(asked.get("state", "")), "progress": progress,
			"needs": _task_places(g, task)}
	var list: Array = []
	for estate: String in nation.get("estates", []):
		var stance := clampi(int(nation.get("stance", {}).get(estate, 0)), -1, 1)
		list.append({"name": estate, "stance": stance, "word": ["Opposed", "Watching", "Backing"][stance + 1],
			"wants": String(data.get(estate, {}).get("wants", "")),
			"needs": petition["needs"] if petition.get("estate", "") == estate else {}})
	return {"estates": list, "petition": petition}


## For the order seals: {"most": n, "left": n, "filled": [{"index", "title", "where", "card"}]}
func orders(pid: int) -> Dictionary:
	var s: GameState = e.s
	var filled: Array = []
	for o: Dictionary in s.v66["nations"][pid].get("orders", []):
		var card := String(o.get("card", "")).trim_prefix("C:")
		var what := String(o.get("what", ""))
		var where := ""
		var at: Dictionary = o.get("at", {})
		for key: String in ["tid", "rn", "link", "name"]:
			var value := String(at.get(key, ""))
			if value == "":
				continue
			where = Names.territory(s, value) if key == "tid" else " to ".join(Array(value.split("|")).map(_name))
			break
		filled.append({"index": filled.size(), "title": what.capitalize() if what != "" else card, "where": where,
			"card": String(o.get("card", "")), "note": String(o.get("note", ""))})
	var most := 3
	var left := most - filled.size()
	if e.deck != null:
		left = int(e.deck.orders_left(s.players[pid]))
		most = maxi(filled.size() + left, 4 if e.deck.policy(pid, "central_control") else 3)
	return {"most": most, "left": left, "filled": filled}


# ================================================================== nations and the report
func _stand(pid: int) -> Dictionary:
	return e.stand.score(pid) if e.stand != null else {}


func nation(pid: int, other: int) -> Dictionary:
	var g := gather(pid)
	var s: GameState = g["s"]
	var v: Dictionary = g["v"]
	var them: PlayerState = s.players[other]
	var out := {"civ": Names.short(them.civ), "trust": 0, "war": false, "aim": {}, "score": 0, "depends": {"you": [], "them": []},
		"contracts": [], "treaties": [], "standing": _stand(other), "rising": {}, "wants": [], "spare": []}
	if e.stand != null:
		out["rising"] = e.stand.rising(other, pid)
	out["trust"] = int(v["trust"].get("%d|%d" % [mini(pid, other), maxi(pid, other)], 0))
	if other != pid:
		out["war"] = bool(e.rules.at_war(pid, other))
		var war: Dictionary = s.wars.get("%d|%d" % [mini(pid, other), maxi(pid, other)], {})
		var score: Variant = war.get("score", 0)
		out["score"] = score.duplicate() if score is Dictionary or score is Array else score
	for aim: Dictionary in v["aims"]:
		if (int(aim["by"]) == other and int(aim["on"]) == pid) or (int(aim["by"]) == pid and int(aim["on"]) == other):
			out["aim"] = aim.duplicate(true)
			break
	for key: String in v["depend"]:
		var parts := key.split("|")
		if int(v["depend"][key]) <= 0:
			continue
		if int(parts[0]) == pid and int(parts[1]) == other:
			out["depends"]["you"].append(parts[2])
		elif int(parts[0]) == other and int(parts[1]) == pid:
			out["depends"]["them"].append(parts[2])
	for c: Dictionary in v["contracts"]:
		if (int(c["from"]) == pid and int(c["to"]) == other) or (int(c["from"]) == other and int(c["to"]) == pid):
			out["contracts"].append(c.duplicate(true))
	for t: Dictionary in s.treaties:
		if t["b"] is int and ((t["a"] == pid and t["b"] == other) or (t["a"] == other and t["b"] == pid)):
			out["treaties"].append({"kind": t["kind"], "until": t["until"]})
	# a buy order is posted for all to read; what lies spare in a store is private
	var buy: Dictionary = v["buy"].get(other, v["buy"].get(str(other), {}))
	if not buy.is_empty():
		out["wants"].append({"good": buy["good"], "n": buy["n"], "price": buy["price"]})
	var capital: String = them.capital
	if other != pid and s.regions.has(capital) and know(pid, capital, g) >= 3:
		for good: String in them.stock:
			if float(them.stock[good]) >= 1.0:
				out["spare"].append({"good": good, "n": int(them.stock[good])})
	return out


## This round's lines: at most five about the viewer and three about the world.
func report(pid: int) -> Dictionary:
	var s: GameState = e.s
	var you: Array = []
	var world: Array = []
	var rec: Dictionary = s.v66["nations"][pid].get("report", {})
	for stop: Array in rec.get("stops", []):
		you.append({"words": "%s: %s" % [_name(stop[1]), stop[0]], "rn": stop[1], "icon": "short"})
	for rn: String in rec.get("grow", []):
		you.append({"words": "%s gains a person" % _name(rn), "rn": rn, "icon": "people"})
	for move: Array in rec.get("move", []):
		var to_owner := _owner(move[1])
		you.append({"words": "1 person moved from %s to %s" % [_name(move[0]), _name(move[1])],
			"rn": move[1] if to_owner == pid else move[0], "icon": "move"})
	var span: Array = _marks(pid).get("look_log", [0, 0])
	for i in range(mini(int(span[0]), s.log_lines.size()), mini(int(span[1]), s.log_lines.size())):
		var who: Variant = s.log_who[i] if i < s.log_who.size() else null
		var at := ""
		if who is Dictionary:
			at = String(who.get("at", ""))
			who = who.get("to")
		if who != null and not pid in who:
			continue
		var line := {"words": Names.prose(s.log_lines[i]), "rn": _aim_region(at), "icon": "log"}
		if who == null:
			world.append(line)
		else:
			you.append(line)
	return {"you": you.slice(0, 5), "world": world.slice(-3)}


# ================================================================== tips
## [title, then at most three lines].
## The one line a tip gives to the Wonder or Circle of a territory or region; "" where there is none to tell.
func _magic_line(d: Dictionary) -> String:
	if not d["wonder"].is_empty():
		return "%s: %s" % [d["wonder"]["name"], d["wonder"]["now"]]
	if not d["circle"].is_empty():
		return "%s: %s" % [d["circle"]["name"], d["circle"]["words"]]
	return ""


func tip(pid: int, kind: String, id: Variant) -> Array:
	return _tip(pid, kind, id, {})


## {line of tip(): [[icon, text], ...]} for the lines that can be shown as icons and numbers ("" = no icon).
func tip_marks(pid: int, kind: String, id: Variant) -> Dictionary:
	var marks := {}
	_tip(pid, kind, id, marks)
	return marks


func _mark(out: Array, marks: Dictionary, line: String, bits: Array) -> void:
	out.append(line)
	marks[line] = bits


func _tip(pid: int, kind: String, id: Variant, marks: Dictionary) -> Array:
	var g := gather(pid)
	var s: GameState = g["s"]
	var out: Array = []
	match kind:
		"site":
			var t := site(pid, String(id), g)
			if t["name"] == "":
				return []
			out.append("%s, %s" % [t["name"], String(t["ground"]).to_lower()])
			var magic := _magic_line(t)
			if magic != "":
				out.append(magic)
			if t["good"] != "":
				var got: Array = t["gives"].keys().map(func(x): return "%d %s" % [t["gives"][x], _good(x)])
				if got.is_empty():
					out.append("%s deposit" % _good(t["good"]))
				else:
					_mark(out, marks, ", ".join(got), t["gives"].keys().map(func(x): return [GOOD_ICON.get(x, "goods"), str(t["gives"][x])]))
			var state := String(t["state"]).capitalize()
			if t["why"] != "":
				state += ": " + t["why"]
			if state != "":
				out.append(state)
			if not t["can"].is_empty():
				out.append("Play: " + ", ".join(t["can"].slice(0, 2)))
			elif t["limit"] > t["level"] and t["good"] != "":
				out.append("Can reach level %d" % t["limit"])
		"region":
			var v := region(pid, String(id), g)
			if v["know"] == 0:
				return []
			out.append(v["name"])
			var magic := _magic_line(v)
			if v["know"] == 1:
				out.append_array([v["who"], v["next"], magic])
			elif magic != "":
				var line := "%s, %s" % [v["who"], v["stage_name"]]
				if v["mood"] >= 0:
					line += " · " + v["mood_name"]
				out.append_array([line, v["alert"]["words"] if not v["alert"].is_empty() else v["next"], magic])
			else:
				out.append("%s, %s" % [v["who"], v["stage_name"]])
				if v["mood"] >= 0:
					if v["people"] < 0:
						out.append(v["mood_name"])
					else:
						_mark(out, marks, "People %d of %d, %s" % [v["people"], v["room"], v["mood_name"]],
							[["people", "%d/%d" % [v["people"], v["room"]]], ["", v["mood_name"]]])
				if not v["alert"].is_empty():
					out.append(v["alert"]["words"])
				elif v["next"] != "":
					out.append(v["next"])
		"link":
			var l := link(pid, String(id), g, true)
			if l.is_empty():
				return []
			out.append("%s: %s to %s" % [LINKS.get(l["kind"], "Link"), _name(l["a"]), _name(l["b"])])
			var inside: bool = maxi(know(pid, l["a"], g), know(pid, l["b"], g)) >= 3
			var load_ := "%d of %d used" % [l["used"], l["cap"]] if inside and not l["planned"] else "Moves %d a round" % l["cap"]
			if l["why"] == "":
				_mark(out, marks, load_, [["carry", "%d/%d" % [l["used"], l["cap"]] if inside and not l["planned"] else str(l["cap"])]])
			else:
				out.append("%s. %s" % [load_, l["why"]])
			for to: String in l["way"]:
				var carried: Array = l["way"][to].keys().map(func(x): return "%d %s" % [l["way"][to][x], _good(x)])
				var icons: Array = l["way"][to].keys().map(func(x): return [GOOD_ICON.get(x, "goods"), str(l["way"][to][x])])
				_mark(out, marks, "%s to %s: %s" % ["Next Upkeep" if l["planned"] else "Carried", _name(to), ", ".join(carried)],
					[["tri_right", _name(to)]] + icons + ([["timer", "next"]] if l["planned"] else []))
			if inside and l["way"].is_empty():
				out.append("Nothing moves on it")
		"army":
			var a := army(pid, int(id), g)
			if a.is_empty():
				return []
			out.append(String(a["general"].get("name", "%s army" % _civ(a["owner"]))))
			var power: Variant = a["power"]
			var strength: String = "%d to %d" % [power[0], power[1]] if power is Array and power.size() == 2 else str(power)
			_mark(out, marks, "%d units, power %s" % [a["size"], strength], [["men", str(a["size"])], ["strength", strength.replace(" to ", "–")]])
			if a["ready"] != null:
				out.append("Ready" if a["ready"] else "Reserve")
			if a["supplied"] != null:
				out.append("In supply" if a["supplied"] else "Out of supply")
		"good":
			var good := String(id)
			var users := good_users(pid, good)
			out.append(_good(good))
			if good == "gold":
				var held := store(pid, g)
				var change := int(held.get("gold", 0))
				var bits: Array = [["gold", str(int(g["me"].gold))]]
				if change != 0:
					bits.append(["up" if change > 0 else "down", _signed(change)])
				_mark(out, marks, "%d Gold%s" % [int(g["me"].gold), "" if change == 0 else ", %s next round" % _signed(change)], bits)
				if int(held.get("wonder_gold", 0)) > 0:
					_mark(out, marks, "From Wonders: %s each round" % _signed(int(held["wonder_gold"])), [["wonders", _signed(int(held["wonder_gold"]))]])
				return out.filter(func(x): return x != "")
			var kept := store(pid, g)
			var said := String(kept.get("words", {}).get(good, ""))
			var line: Dictionary = kept.get("goods", {}).get(good, {})
			if said == "" or line.is_empty():
				out.append(said)
			else:
				var bits: Array = [[GOOD_ICON.get(good, "goods"), str(line["now"])]]
				var delta := int(line["after"]) - int(line["now"]) + int(line["grows"])
				if delta != 0:
					bits.append(["up" if delta > 0 else "down", _signed(delta)])
				if int(line["grows"]) > 0:
					bits.append(["people", _signed(-int(line["grows"]))])
				if int(line["rounds"]) >= 0:
					bits.append(["timer", str(line["rounds"])])
				if int(line.get("lost", 0)) > 0:
					bits.append(["", "%d lost" % line["lost"]])
				_mark(out, marks, said, bits)
			var makers := users.values().filter(func(n): return n > 0).size()
			out.append("Made in %d, used in %d places" % [makers, users.size() - makers])
		"measure":
			var measure := String(id)
			var score := _stand(pid)
			out.append(measure)
			_mark(out, marks, "%d points" % int(score.get(measure, 0)), [["vp", str(int(score.get(measure, 0)))]])
			if e.stand != null:
				var coming := int(e.stand.rising(pid, pid).get(measure, 0))
				_mark(out, marks, "%d if what is coming arrives" % coming, [["up", str(coming)], ["", "on the way"]])
				var shares: Dictionary = e.stand.shares(pid, measure)
				var from: Array = shares.keys().map(func(rn): return "%s %d" % [_name(rn), roundi(shares[rn])])
				if not from.is_empty():
					out.append(", ".join(from.slice(0, 3)))
		"estate":
			var estate := String(id)
			var mine: Dictionary = g["v"]["nations"][pid]
			var data: Dictionary = Data66.table("estates").get("estates", {}).get(estate, {})
			out.append(estate)
			out.append(["Opposed", "Watching", "Backing"][int(mine["stance"].get(estate, 0)) + 1])
			out.append("Wants: " + String(data.get("wants", "")))
			var petition: Dictionary = mine.get("petition", {})
			if petition.get("estate", "") == estate:
				out.append("%s, by round %d" % [petition["words"], petition["until"]])
	return out.filter(func(x): return x != "").slice(0, 4)
