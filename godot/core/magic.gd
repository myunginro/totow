## Magic circles, courting, rites, the Veil (turbulence and breaches), landmarks, the Door and the Hole
## (port of the magic parts of v8/game.py).
class_name Magic
extends RefCounted

const MIL_RITES := ["warcraft", "ward", "raise", "ballistics", "blast", "assassinate"]

var s: GameState
var rules: Rules


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


func make_circle(name: String) -> Dictionary:
	var c: Dictionary = Content.table("CIRCLES")[name].duplicate(true)
	c["name"] = name
	c["favour"] = 0
	c["revealed"] = false
	return c


func init_circles() -> void:
	var CIR: Dictionary = Content.table("CIRCLES")
	var names: Array = CIR.keys()
	names.sort()
	var hidden: Array = []
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		r["circle"] = {}
		if r["kind"] == "gp":
			continue
		var odds := 0.18 + (0.15 if r["rtype"] in ["University Town", "Wild Moor", "Old Castle", "Monastery Valley", "Cathedral City"] else 0.0)
		if s.rng.randf() < odds:
			var fit: Array = names.filter(func(x): return CIR[x]["tags"].has(r["tag"]))
			if fit.is_empty():
				fit = names
			r["circle"] = make_circle(s.pick(fit))
			hidden.append(n)
	for n in s.sample(hidden, min(hidden.size(), s.seats / 2 + 1)):
		s.regions[n]["circle"]["revealed"] = true


func circles_of(p: PlayerState, allied: bool = true) -> Array:
	return s.owned(p.pid).filter(func(r): return not r["circle"].is_empty() and r["circle"]["revealed"] and (r["circle"]["favour"] >= 2 or not allied))


func mage_cap(p: PlayerState) -> int:
	var t := 0
	for r in circles_of(p):
		t += int(r["circle"]["size"])
	return t


func reveal(r: Dictionary, how: String) -> bool:
	var c: Dictionary = r["circle"]
	if not c.is_empty() and not c["revealed"]:
		c["revealed"] = true
		s.stat("circle_found_" + how)
		if r["owner"] >= 0:
			s.emit("circle", {"pid": r["owner"], "text": "A hidden circle is found in %s: %s" % [r["name"], c["name"]]})
		return true
	return false


func seek_circle(p: PlayerState, chance: float, near: Array = []) -> bool:
	var src: Array = near if not near.is_empty() else s.owned_names(p.pid)
	var pool: Array = src.filter(func(n): return not s.regions[n]["circle"].is_empty() and not s.regions[n]["circle"]["revealed"])
	pool.sort()
	if not pool.is_empty() and s.rng.randf() < chance:
		return reveal(s.regions[s.pick(pool)], "search")
	return false


## Meet a circle's demand once: +1 favour (allied at 2).
func court(p: PlayerState, r: Dictionary) -> bool:
	var c: Dictionary = r["circle"]
	if c.is_empty() or r["owner"] != p.pid or not c["revealed"] or c["favour"] >= 2:
		return false
	var d: String = c["demand"]
	if p.pentagramaticon and c["favour"] == 0 and not p.penta_used:
		p.penta_used = true
		c["favour"] = 1
		return true
	match d:
		"gold_renown":
			if p.gold < 4 or p.renown < 1:
				return false
			p.gold -= 4
			p.renown -= 1
		"morale":
			for a in rules.mil.armies_of(p.pid):
				a["morale"] = max(3.0, a["morale"] - 2)
		"wild":
			r["druid_ward"] = true
		"curse":
			rules.add_issue(p, "Hex")
		"tithe":
			if p.gold < 3:
				return false
			p.gold -= 3
		"luxury":
			if p.stock["Luxuries"] < 2:
				return false
			p.stock["Luxuries"] -= 2
		"renown":
			if p.renown < 2:
				return false
			p.renown -= 2
		"sacrifice":
			var ar: Array = rules.mil.armies_of(p.pid).filter(func(a): return a["units"].size() > 1)
			if ar.is_empty():
				return false
			var pw: Dictionary = Content.table("UNITS")
			var low: Dictionary = ar[0]["units"][0]
			for u in ar[0]["units"]:
				if pw.get(u["t"], 1) < pw.get(low["t"], 1):
					low = u
			ar[0]["units"].erase(low)
		"fey":
			rules.add_issue(p, "Fey Debt")
		"contract":
			if p.gold < 5:
				return false
			p.gold -= 5
		"bribe":
			if p.gold < 2:
				return false
			p.gold -= 2
			rules.est_add(p, "Merchants", -1.0)
		"unrest":
			var rs: Array = s.owned(p.pid).filter(func(x): return not x["restless"] and x["kind"] != "capital")
			if rs.is_empty():
				return false
			rs[0]["restless"] = true
	c["favour"] += 1
	s.stat("court_" + d)
	if c["favour"] == 2:
		s.stat("circles_allied")
		s.emit("circle", {"pid": p.pid, "text": "%s allies with the %s in %s" % [p.civ, c["name"], r["name"]]})
	return true


## Spend 2 of the circle's users on its rite.
func rite(p: PlayerState, r: Dictionary) -> bool:
	if p.mages < 2 or r["circle"].is_empty() or r["circle"]["favour"] < 2 or r["owner"] != p.pid:
		return false
	if not rules.veil_spend(p, 1):
		return false
	p.mages -= 2
	s.stat("rites")
	var k: String = r["circle"]["rite"]
	var gc: float = rules.q["gold_cap"]
	match k:
		"lecture":
			p.prepare += 2
		"warcraft":
			for a in rules.mil.armies_of(p.pid):
				a["morale"] = min(10.0, a["morale"] + 1)
			p.wiz_discount = true
		"harvest":
			p.stock["Grain"] += 3
		"hex":
			var tg: Array = rules.adj_owned(p.pid).filter(func(n): return s.regions[n]["owner"] >= 0)
			if not tg.is_empty():
				tg.sort_custom(func(a, b): return [s.regions[a]["level"], a] > [s.regions[b]["level"], b])
				s.regions[tg[0]]["restless"] = true
				s.dadd(tg[0], p.pid, 0.5)
		"cure":
			if not rules.remove_issue(p, "Demonic Breach"):
				rules.remove_issue(p)
			else:
				p.v3["rifts"] = int(p.v3.get("rifts", 0)) + 1
			s.turb = max(0.0, s.turb - 3)
		"transmute":
			var need: Array = rules.GOODS.filter(func(g): return rules.econ.unmet_count(p, g) > 0)
			p.stock[need[0] if not need.is_empty() else "Steel"] += 2
		"storm":
			p.export_bonus += 2
		"vision":
			rules.soc.expedition(p, true)
		"foresee":
			p.foresee = true
		"ward":
			s.turb = max(0.0, s.turb - 6)
			for a in rules.mil.armies_of(p.pid):
				a["works"] = min(2, a.get("works", 0) + 1)
			p.security_until = s.turn + 1
		"labour":
			p.bonus_works += 3
		"glamour":
			rules.calm(p, 2)
		"raise":
			rules.add_unit(p, "Levy", r)
			rules.add_unit(p, "Levy", r)
		"ballistics":
			p.ballistics = true
		"blast":
			p.blast = true
		"liminal":
			rules.recall(p)
			p.prepare += 1
		"assassinate":
			var foes: Array = s.players.filter(func(x): return x != p and rules.at_war(p.pid, x.pid))
			var atwar := not foes.is_empty()
			if foes.is_empty():
				var rivals: Array = s.players.filter(func(x): return x != p)
				rivals.sort_custom(func(a, b): return a.vp > b.vp)
				foes = rivals.slice(0, 1)
			if not foes.is_empty():
				var qp: PlayerState = foes[0]
				if atwar:
					for a in rules.mil.armies_of(qp.pid):
						a["morale"] = max(3.0, a["morale"] - 2)
				if not qp.estates.is_empty():
					var top: String = qp.estates[0]
					for e in qp.estates:
						if qp.est.get(e, 0.0) > qp.est.get(top, 0.0):
							top = e
					qp.est[top] = qp.est.get(top, 0.0) - 1.0
				if s.rng.randf() < 0.25:
					s.set_rel(p.pid, qp.pid, s.get_rel(p.pid, qp.pid) - 2)
		"smuggle":
			p.export_bonus += 2
			var need2: Array = rules.GOODS.filter(func(g): return rules.econ.unmet_count(p, g) > 0)
			if not need2.is_empty():
				p.stock[need2[0]] += 1
		"mindtake":
			p.spies = min(int(rules.q["spy_cap"]), p.spies + 2)
		"skyscout":
			seek_circle(p, 1.0, rules.adj_owned(p.pid) + s.owned_names(p.pid))
			p.discovery += 2
		"scry":
			for x in s.players:
				if x != p and rules.at_war(p.pid, x.pid):
					p.dossiers[x.pid] = true
			seek_circle(p, 0.6, rules.adj_owned(p.pid))
	magic_use(p, "rite", r["name"])
	s.emit("rite", {"pid": p.pid, "text": "%s's %s perform the rite of %s" % [p.civ, r["circle"]["name"], k]})
	return true


## Thin the Veil. Each use risks a rough card for the caster; the risk grows with world turbulence.
func magic_use(p: PlayerState, kind: String, where: String = "") -> void:
	var amt: float = float(Content.table("MAGIC_COST").get(kind, 1))
	s.turb += amt
	p.magic_round += amt
	var chance: float = min(0.6, s.turb / float(rules.q["turb_scale"])) * amt / 2.0
	if s.rng.randf() < chance:
		var own := s.owned_names(p.pid)
		var rn: String = where if where != "" else (s.pick(own) if not own.is_empty() else p.capital)
		if s.rng.randf() < min(0.4, s.turb / 150.0):
			breach(p, rn, "mishap")
		else:
			rules.add_issue(p, "Magical Incident", rn)


func breach(p: PlayerState, rn: String, how: String) -> void:
	if not s.regions.has(rn) or s.regions[rn]["owner"] != p.pid:
		return
	rules.add_issue(p, "Demonic Breach", rn)
	rules.set_unrest(s.regions[rn], true)
	s.stat("breaches")
	s.emit("breach", {"pid": p.pid, "text": "The Veil tears in %s (%s): a demonic breach" % [rn, p.civ]})


## Turbulence ebbs a little each round. Past the threshold, the Veil can tear where magic is used most.
func veil_round() -> void:
	s.turb_log.append(s.turb)
	if s.turb > float(rules.q["breach_at"]):
		var heavy: PlayerState = s.players[0]
		for x in s.players:
			if x.magic_round > heavy.magic_round:
				heavy = x
		if heavy.magic_round > 0 and s.rng.randf() < (s.turb - float(rules.q["breach_at"])) / 60.0:
			var circ := circles_of(heavy)
			var rn: String = heavy.capital
			var best := -1
			for r in circ:
				if int(r["circle"]["size"]) > best:
					best = int(r["circle"]["size"])
					rn = r["name"]
			breach(heavy, rn, "world")
	s.turb *= float(rules.q["turb_decay"])
	for x in s.players:
		x.magic_round = 0.0


func landmarks_round(p: PlayerState) -> void:
	for r in s.owned(p.pid):
		var lm: String = r["landmark"]
		if lm == "":
			continue
		if lm == "The Ancient Wall" and s.turn % 3 == 0:
			p.renown = min(int(rules.q["renown_cap"]), p.renown + 1)
		elif lm == "Kaleidoscopic Refractions":
			var u := s.rng.randf()
			if u < 0.6:
				p.stock[s.pick(rules.GOODS)] += 2
			elif u < 0.85:
				p.hedge += 1
			magic_use(p, "kaleido", r["name"])
		elif lm == "The Geometric Sealed Door" and not r.get("opened", false) and p.pentagramaticon:
			open_door(p, r)


func open_door(p: PlayerState, r: Dictionary) -> void:
	magic_use(p, "door", r["name"])
	r["opened"] = true
	rules.vp(p, "Landmarks", 3)
	rules.draft_enhancement(p, r["name"], true)
	s.emit("door", {"pid": p.pid, "text": "%s opens the Geometric Sealed Door (+3 VP)" % p.civ})


func door_cost(p: PlayerState) -> int:
	var MC: Array = Content.table("MATH_CIRCLES")
	return 1 if circles_of(p).any(func(x): return MC.has(x["circle"]["name"])) else 3


func delve(p: PlayerState) -> void:
	var u := s.rng.randf()
	if u < 0.35:
		rules.vp(p, "Relics", 1)
	elif u < 0.55 and not s.pentagramaticon_taken:
		s.pentagramaticon_taken = true
		p.pentagramaticon = true
		s.emit("delve", {"pid": p.pid, "text": "%s recovers the Pentagramaticon from the Hole into the Dark" % p.civ})
	elif u < 0.85:
		rules.add_issue(p, "Hex")
		magic_use(p, "delve")
	else:
		for r in s.owned(p.pid):
			if r["landmark"] == "The Hole into the Dark":
				reveal(r, "delve")
