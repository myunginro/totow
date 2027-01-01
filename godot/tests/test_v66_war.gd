## V6.6 war: each aim enforced and each stopped by retaking a part, causes, occupation, reserves, exhaustion and the
## captured store, in small positions made by hand on one opening.
extends SceneTree

var failures := 0
var m: Match
var s: GameState
var v
var a := 0       # the attacker
var b := 1       # the defender
var rn := ""     # a region of b's that is not its capital


func _initialize() -> void:
	Content.load_all()
	_causes()
	_default_aim()
	_annex()
	_open()
	_reparations()
	_arms()
	_beaten_army()
	_liberate()
	_occupation()
	_reserves()
	_exhaustion()
	_store()
	_siege()
	_passage()
	_siege_guns()
	_general_staff()
	_partisans()
	m.rules.dispose()
	quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + what)


func _fresh() -> void:
	if m != null:
		m.rules.dispose()
	m = Match.from_setup({"edition": GameEdition.V66, "seats": 4, "seed": 5000, "rounds": 8, "world": {"size": 0.5},
		"seat_kinds": range(4).map(func(_i): return {"kind": "human"})})
	s = m.state
	v = m.rules.v66
	s.offers = []
	s.v66["contracts"] = []
	s.playback = []
	a = 0
	b = 1
	rn = v.land.regions_of(b).filter(func(x): return x != s.players[b].capital)[0]


func _tids(region: String) -> Array:
	var out: Array = s.regions[region]["terr"].keys()
	out.sort()
	return out


## Occupy a territory, with an army standing on it so that the occupation lasts.
func _occupy(tid: String, by := 0) -> void:
	if not s.armies.any(func(x): return x["owner"] == by and x["ter"] == tid):
		var army: Dictionary = m.rules.war.new_army(by, tid)
		army["units"].append({"t": "Conscripts", "hp": 10.0})
		army["reserve"] = false
	s.players[by].pending = []
	s.occ[tid] = by
	s.occ_since[tid] = s.turn


func _free(tid: String) -> void:
	s.occ.erase(tid)
	s.occ_since.erase(tid)


func _war(by := 0, on := 1) -> void:
	v.war.on_hostile(by, on)


func _upkeep() -> void:
	v.war.settlement()
	s.turn += 1


func _named(aim: String, at: String) -> Dictionary:
	var found: Array = v.war.aims_against(a, b)
	return found[0] if found.size() == 1 and found[0]["aim"] == aim and found[0]["at"] == at else {}


func _done(x: Dictionary) -> bool:
	return not x.is_empty() and x["done"] and not s.wars.has("%d|%d" % [a, b]) and v.war.war_score(a, b) == 0


## Declare, start the war, hold, lose a part, hold again: enforced only after two Upkeeps in a row.
func _enforce(aim: String, at: String, parts: Array, what: String) -> Dictionary:
	check(v.war.set_aim(s.players[a], b, aim, at), "%s: the aim can be named" % what)
	_war()
	var x := _named(aim, at)
	for tid: String in parts:
		_occupy(tid)
	_upkeep()
	check(x.get("held", 0) == 1 and not x["done"], "%s: one Upkeep is not enough" % what)
	_free(parts[0])
	_upkeep()
	check(x["held"] == 0 and not x["done"], "%s: retaking a part stops it" % what)
	_occupy(parts[0])
	_upkeep()
	check(not x["done"], "%s: the count starts again" % what)
	_upkeep()
	check(_done(x), "%s: two Upkeeps in a row enforce it, the score is spent and the war ends" % what)
	return x


func _causes() -> void:
	_fresh()
	var mood: int = s.v66["regions"][s.players[a].capital]["mood"]
	check(not v.war.has_cause(a, b), "no cause at the start")
	_war()
	check(v.pol.trust(a, b) == -1 and v.pol.witnesses(a, b).all(func(w): return v.pol.trust(a, w) == -1),
		"attacking without cause makes every witness Wary")
	check(s.v66["regions"][s.players[a].capital]["mood"] == mood - 1, "and costs the attacker's regions 1 mood")
	check(v.war.has_cause(b, a), "the attacked has a cause")
	_war()
	check(s.v66["regions"][s.players[a].capital]["mood"] == mood - 1, "the price is paid once")
	_fresh()
	s.v66["causes"]["%d|%d" % [a, b]] = s.turn
	_war()
	check(v.pol.trust(a, b) == -1 and s.v66["regions"][s.players[a].capital]["mood"] == mood,
		"a pressed claim costs no mood")
	_fresh()
	s.v66["regions"][rn]["claims"] = [a, b]
	check(v.war.has_cause(a, b), "a disputed claim is a cause")
	_fresh()
	v.war.transfer(s.players[a].capital if false else rn, a, 1, 2)
	check(v.war.has_cause(b, a), "so is former land")
	_fresh()
	v.pol.offer(s.players[b], {"to": a, "give": [{"t": "nap"}]})
	v.pol.answer(s.players[a], s.offers[-1]["id"], true)
	s.v66["causes"]["%d|%d" % [a, b]] = s.turn
	_war()
	check(v.pol.trust(a, b) == -1 and not s.treaties.any(func(t): return t["kind"] == "nap"),
		"breaking a pact makes them Wary whatever the cause")


func _default_aim() -> void:
	_fresh()
	m.rules.war.set_order(s.players[a], "hold", {"army": s.armies.filter(func(x): return x["owner"] == a)[0]["id"]})
	v.war.on_hostile(a, b, _tids(rn)[0])
	check(not _named("annex", rn).is_empty() and s.log_lines.any(func(l): return l.contains("No aim was named")),
		"a hostile order without an aim takes Annex of the attacked region, and says so")
	check(not v.war.set_aim(s.players[a], b, "reparations", ""), "the aim stands once the war has begun")
	check(not v.war.aim_targets(a, b).any(func(x): return x["aim"] == "annex" and x["at"] == s.players[b].capital),
		"a capital cannot be annexed")


func _annex() -> void:
	_fresh()
	_enforce("annex", rn, _tids(rn), "annex")
	check(s.regions[rn]["owner"] == a and s.v66["regions"][rn]["stage"] == 1 and s.v66["regions"][rn]["mood"] == 1,
		"annex: the title passes, Claimed and Sullen")
	_fresh()
	v.war.set_aim(s.players[a], b, "annex", rn)
	_war()
	for tid: String in _tids(rn):
		_occupy(tid)
	v.war._score(b, a, 20, "a test")
	_upkeep()
	_upkeep()
	_upkeep()
	check(s.regions[rn]["owner"] == b and not _named("annex", rn)["done"], "without a war score 3 ahead nothing is enforced")


func _open() -> void:
	_fresh()
	var other: String = v.land.regions_of(b).filter(func(x): return x != rn)[0]
	s.v66["links"] = {}
	v.land.new_link(rn, v.land.regions_of(a)[0], "road", false)
	var key: String = v.land.key_of(rn, v.land.regions_of(a)[0])
	var cap: int = s.v66["links"][key]["cap"]
	_enforce("open", key, [_tids(rn)[0]], "open the way")
	check(v.pol.may_cross(a, rn) and v.pol.may_cross(a, other) == false, "open the way: transit across that land")
	check(s.v66["links"][key]["bonus"] == 2 and s.v66["links"][key]["cap"] == cap + 2, "open the way: 2 more on the link")


func _reparations() -> void:
	_fresh()
	var parts: Array = [_tids(rn)[0], _tids(rn)[1]]
	var x := _enforce("reparations", "", parts, "reparations")
	var gold := [s.players[a].gold, s.players[b].gold]
	s.players[b].gold = 3.0
	v.war.tick()
	check(s.players[a].gold == gold[0] + 3 and s.players[b].gold == 0.0 and x["paying"] == 2, "reparations: 3 Gold a round")
	s.players[b].stock = {"Grain": 5.0, "Fuel": 1.0}
	var grain := float(s.players[a].stock.get("Grain", 0.0))
	v.war.tick()
	check(s.players[a].stock["Grain"] == grain + 2 and s.players[b].stock["Grain"] == 3.0, "reparations: or 2 goods")
	v.war.tick()
	v.war.tick()
	check(x["paying"] == 0 and s.players[b].stock["Grain"] == 1.0, "reparations: for three rounds only")


func _arms() -> void:
	_fresh()
	var fort: String = _tids(rn)[0]
	s.v66["sites"][fort]["builds"].append({"id": "fort", "level": 1, "state": "ok", "why": "", "ran": 0})
	var n: int = v.war._count(b)
	var people: int = s.v66["regions"][s.players[b].capital]["people"]
	_enforce("arms", fort, [fort], "break their arms")
	check(v.war._count(b) == n - 2 and s.v66["regions"][s.players[b].capital]["people"] == people + 2,
		"break their arms: two units disbanded, their people home")
	var home: String = s.players[a].capital
	check(m.rules.dip.barred(b, home) and not m.rules.dip.barred(a, rn), "break their arms: the loser alone is kept out")


func _beaten_army() -> void:
	_fresh()
	var foe: Dictionary = s.armies.filter(func(x): return x["owner"] == b)[0]
	var mine: Dictionary = s.armies.filter(func(x): return x["owner"] == a)[0]
	_war()
	s.playback = [{"t": "battle", "att": mine["id"], "def": foe["id"], "won": true}]
	v.war._mark_beaten()
	s.playback = []
	var at := "army:%d" % foe["id"]
	s.v66["aims"] = []
	check(v.war.set_aim(s.players[a], b, "arms", at), "a beaten army can be named")
	var x := _named("arms", at)
	check(v.war.holds(x), "it is held while it stays beaten")
	foe["units"].append({"t": "Conscripts", "hp": 10.0})
	check(not v.war.holds(x), "reinforcing it takes that away")
	foe["units"].pop_back()
	s.playback = [{"t": "battle", "att": foe["id"], "def": mine["id"], "won": true}]
	v.war._mark_beaten()
	check(not v.war.holds(x), "so does its winning against the aimer")


func _liberate() -> void:
	_fresh()
	var mine: String = v.land.regions_of(a).filter(func(x): return x != s.players[a].capital)[0]
	s.v66["regions"][mine]["stage"] = 3
	v.war.transfer(mine, b, 1, 1)
	check(v.war.aim_targets(a, b).any(func(x): return x["aim"] == "liberate" and x["at"] == mine), "lost land can be named")
	_enforce("liberate", mine, _tids(mine), "liberate")
	check(s.regions[mine]["owner"] == a and s.v66["regions"][mine]["stage"] == 3, "liberate: it returns at its old stage")


func _occupation() -> void:
	_fresh()
	_war()
	check(not v.war.set_occupy(s.players[a], rn, "requisition"), "nothing occupied, nothing to choose")
	_occupy(_tids(rn)[0])
	check(v.war.set_occupy(s.players[a], rn, "requisition") and s.v66["occupy"][rn] == "requisition", "requisition")
	_fresh()
	v.war.set_aim(s.players[a], b, "annex", rn)
	_war()
	for tid: String in _tids(rn):
		_occupy(tid)
	v.war.set_occupy(s.players[a], rn, "requisition")
	var had := {}
	for good: String in s.players[a].stock:
		had[good] = s.players[a].stock[good]
	v.eco.run()
	check(s.players[a].stock.keys().any(func(g): return s.players[a].stock[g] > had.get(g, 0.0)),
		"requisition: the economy gives the occupier a share")
	_upkeep()
	_upkeep()
	check(s.regions[rn]["owner"] == a and s.v66["regions"][rn]["mood"] == 0, "requisitioned land joins a mood step lower")
	_fresh()
	v.war.set_aim(s.players[a], b, "annex", rn)
	_war()
	for tid: String in _tids(rn):
		_occupy(tid)
	v.war.set_occupy(s.players[a], rn, "administer")
	_upkeep()
	_upkeep()
	check(s.v66["regions"][rn]["mood"] == 1 and int(s.v66["regions"][rn]["mods"].get("reformed", 0)) == 1,
		"administered land integrates an Upkeep sooner")


func _reserves() -> void:
	_fresh()
	var p: PlayerState = s.players[a]
	var army: Dictionary = s.armies.filter(func(x): return x["owner"] == a)[0]
	check(not v.war.ready(army) and v.war.upkeep_units(a) == {"grain": 0.0, "gold": 0, "fuel": 0},
		"the opening army is in reserve and costs nothing")
	var abroad := {"army": army["id"], "hex": s.armies.filter(func(x): return x["owner"] == b)[0]["hex"]}
	var home := {"army": army["id"], "hex": army["hex"]}
	check(not v.war.may_march(p, abroad) and v.war.may_march(p, home), "a reserve cannot attack")
	check(v.war.set_reserve(p, army["id"], false) and not v.war.ready(army), "calling it up takes an Upkeep")
	v.war.tick()
	check(v.war.ready(army) and v.war.upkeep_units(a)["grain"] == 1.0 and v.war.may_march(p, abroad), "then it is Ready")
	check(v.war.set_reserve(p, army["id"], true) and not v.war.ready(army), "standing down is at once")
	var people: int = s.v66["regions"][p.capital]["people"]
	var units: int = v.war._count(a)
	check(v.war.raise(p, "Infantry", p.capital) and v.war._count(a) == units + 1 \
			and s.v66["regions"][p.capital]["people"] == people - 1 and p.pending.is_empty(), "a regiment takes one person")
	var fresh: Array = s.armies.filter(func(x): return x["owner"] == a and x.has("ready_at"))
	check(fresh.size() == 1 and not v.war.ready(fresh[0]), "a new regiment is not Ready yet")
	v.war.tick()
	check(v.war.ready(fresh[0]), "it is after the Upkeep")
	people = s.v66["regions"][p.capital]["people"]
	check(v.war.raise(p, "Militia", p.capital) and s.v66["regions"][p.capital]["people"] == people, "militia take nobody")


func _exhaustion() -> void:
	_fresh()
	s.v66["causes"]["%d|%d" % [a, b]] = s.turn
	_war()
	var moods := func(pid): return v.land.regions_of(pid).map(func(x): return s.v66["regions"][x]["mood"])
	var before: Array = moods.call(a) + moods.call(b)
	s.turn += 2
	v.war.tick()
	check(moods.call(a) + moods.call(b) == before, "two rounds of war are borne")
	s.turn += 1
	v.war.tick()
	check(moods.call(a) + moods.call(b) == before.map(func(x): return x - 1), "after three both lose 1 mood a round")


func _store() -> void:
	_fresh()
	_war()
	var seat: String = _tids(s.players[b].capital).filter(func(t): return s.TTYPE.get(t, "") == "Capital")[0]
	s.players[b].stock["Grain"] = 8.0
	s.players[a].stock["Grain"] = 0.0
	_occupy(seat)
	_upkeep()
	check(s.players[a].stock["Grain"] == 2.0 and s.players[b].stock["Grain"] == 6.0, "a captured Capital gives a quarter")
	_upkeep()
	check(s.players[a].stock["Grain"] == 2.0, "once")


## A walled region holds until the Upkeeps have worn its walls down, with no V4 Claim or weariness along the way.
func _siege() -> void:
	_fresh()
	var tid: String = _tids(rn)[0]
	s.v66["sites"][tid]["builds"].append({"id": "fort", "level": 1, "state": "ok", "why": "", "ran": 0})
	v.mirror()
	var walls: int = m.rules.war.walls(tid)
	check(walls >= 2, "a Fort walls the region (%d)" % walls)
	_war()
	s.armies = s.armies.filter(func(x): return x["owner"] != b)
	var army: Dictionary = m.rules.war.new_army(a, tid)
	army["units"].append({"t": "Conscripts", "hp": 10.0})
	s.players[a].pending = []
	m.rules.war.resolve_movement()
	check(army.get("siege", {}).get("tid", "") == tid and not s.occ.has(tid), "an army before the walls besieges")
	for i in walls - 1:
		_upkeep()
	check(not s.occ.has(tid) and army.has("siege"), "it holds while walls stand")
	_upkeep()
	check(s.occ.get(tid, -1) == a and not army.has("siege"), "and falls at Upkeep when they are down")
	check(s.claims.is_empty() and s.regions[rn]["owner"] == b, "title does not pass")


## An army of `pid` alone on a territory, ready.
func _lone(pid: int, tid: String) -> Dictionary:
	var army: Dictionary = m.rules.war.new_army(pid, tid)
	army["units"].append({"t": "Conscripts", "hp": 10.0})
	army["reserve"] = false
	s.players[pid].pending = []
	return army


func _passage() -> void:
	_fresh()
	s.armies = []
	var army := _lone(a, _tids(s.players[a].capital)[0])
	# rough country all round: every step costs more than open land
	for i in s.mhex.keys.size():
		s.TT[s.mhex.tid[i]] = "mountains"
	var walk: Dictionary = m.rules.ter.march_field(army)
	army["passage"] = 1
	var rite: Dictionary = m.rules.ter.march_field(army)
	check(walk["range"].keys().all(func(k): return rite["range"].has(k)) and rite["range"].size() > walk["range"].size(),
		"Rite of Passage: the march preview reaches further (%d, then %d hexes)" % [walk["range"].size(), rite["range"].size()])
	var far: Array = rite["range"].keys().filter(func(k): return not walk["range"].has(k))
	var path: Dictionary = m.rules.ter.march_path(rite, far[0])
	check(path["cost"][-1] / path["reach"] <= 0.26, "at rail's price over mountains")
	army.erase("passage")
	check(m.rules.ter.march_path(m.rules.ter.march_field(army), far[0])["path"].is_empty(), "and not without it")
	army["passage"] = 1
	v.war.tick()
	check(not army.has("passage"), "for one round")


func _siege_guns() -> void:
	_fresh()
	_war()
	s.armies = []
	var tid: String = _tids(rn)[0]
	var army := _lone(a, tid)
	var march = m.rules.war._march()
	var hex: Vector2i = s.mhex.footprint(army)[0]
	var before: float = march._total(march._own_edges([march._u(army, [hex])]))
	march._assault([march._u(army, [hex])], a, tid)
	var plain: float = s.playback.filter(func(x): return x["t"] == "battle")[-1]["odds"]
	check(s.stats.has("battle|" + tid), "a battle leaves a battlefield")
	_fresh()
	_war()
	s.armies = []
	army = _lone(a, tid)
	army["siege_gun"] = 1
	march = m.rules.war._march()
	check(march._total(march._own_edges([march._u(army, [hex])])) == before + 1, "Siege Train: one more step of gun effect")
	march._assault([march._u(army, [hex])], a, tid)
	var gunned: float = s.playback.filter(func(x): return x["t"] == "battle")[-1]["odds"]
	check(gunned > plain, "and better odds in the battle (%.2f, then %.2f)" % [plain, gunned])
	# Salvage on the field just fought over
	var p: PlayerState = s.players[a]
	var had: float = p.stock.get("Materiel", 0.0)
	s.TTYPE.erase(tid)
	s.regions[rn].erase("ruins")
	v.cards._apply(p, v.cards.data("C:Salvage"), {"tid": tid})
	check(p.stock["Materiel"] - had == 4.0, "Salvage takes 4 Ore from it")


func _general_staff() -> void:
	_fresh()
	s.armies = []
	var march = m.rules.war._march()
	var home: String = _tids(s.players[b].capital)[0]
	var army := _lone(b, home)
	var staffed := func(x_army: Dictionary) -> bool:
		var x_hex: Vector2i = s.mhex.footprint(x_army)[0]
		return march._edges([march._u(x_army, [x_hex])], []).any(func(x): return x[0] == "General Staff")
	check(not staffed.call(army), "no staff, no edge")
	s.v66["nations"][b]["mods"]["staff"] = 1
	check(v.war.in_supply(army) and staffed.call(army), "General Staff: a supplied defender gains +1")
	# the attacker holds everything between, so nothing reaches home
	for region: String in s.region_names:
		if int(s.regions[region]["owner"]) != b:
			s.regions[region]["owner"] = a
			s.regions[region]["npc"] = ""
	var cut := _lone(b, _tids(s.players[a].capital)[0])
	check(not v.war.in_supply(cut) and not staffed.call(cut), "not when cut off")
	var p: PlayerState = s.players[b]
	var fresh: Dictionary = v.war._new_army(p, home)
	var asked: Array = p.pending.filter(func(x): return x["kind"] == "general")
	check(asked.size() == 1 and asked[0]["options"].size() == 5, "a new army's general is picked from five")
	m.rules.war.choose_general(p, asked[0]["ctx"], asked[0]["options"][4])
	check(fresh["general"]["spec"] == asked[0]["options"][4], "and the pick holds")
	p.pending = []
	m.rules.war.offer_general(fresh, true)
	check(p.pending.size() == 1 and p.pending[0]["options"].size() == 5, "a veteran picks from five too")


func _partisans() -> void:
	var got: Array = []
	for risen: bool in [false, true]:
		_fresh()
		_war()
		s.armies = []
		var tid := ""
		for t: String in _tids(rn):
			var site: Dictionary = s.v66["sites"].get(t, {})
			if String(site.get("good", "")) != "":
				tid = t
				site["level"] = 3
				break
		s.v66["regions"][rn]["stage"] = 3
		_occupy(tid)
		s.v66["occupy"][rn] = "requisition"
		if risen:
			s.v66["regions"][rn]["mods"]["partisans"] = s.turn
		v.upkeep()
		got.append(s.v66["nations"][a]["report"]["goods"].values().reduce(func(n, x): return n + int(x["captured"]), 0))
		check(s.v66["occupy"].get(rn, "") == "requisition", "the order to requisition stands")
	check(got[0] > 0 and got[1] == 0, "Partisans: nothing is requisitioned there this Upkeep (%s)" % str(got))
