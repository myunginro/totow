## Covert actions from a region card (port of v8/bots.py covert rules): three context options,
## spies committed, d6 + 2 per spy against d6 + defence, five result bands.
class_name Intrigue
extends RefCounted

var s: GameState
var rules: Rules


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


func _bonus(r: Dictionary) -> int:
	var b := 0
	for e in r["enh"]:
		var eff = Content.table("ENH")[e[0]][e[1]]
		if eff != null:
			b += int(eff.get("intrigue", 0))
	return b


## Up to three options: {kind, target, defence, label, value}. Value is a neutral hint; CPUs re-score.
func covert_options(p: PlayerState, r: Dictionary) -> Array:
	var opts: Array = []
	var bonus := _bonus(r)
	var agit := p.all_cards().any(func(c): return c.begins_with("I:Agitators") or c.begins_with("I:Scandal"))
	if agit:
		opts.append({"kind": "purge_agitators", "target": null, "defence": 7 - bonus, "label": "Root out agitators", "value": 3.0})
	elif rules.mg.circles_of(p).is_empty() and s.turn <= 14:
		opts.append({"kind": "seek", "target": null, "defence": 6 - bonus, "label": "Seek a hidden circle", "value": 1.8})
	else:
		opts.append({"kind": "counterintel", "target": null, "defence": 6 - bonus, "label": "Counter-intelligence", "value": 1.0})
	var near := {}
	for n in r["adj"]:
		near[n] = true
		for m in s.regions[n]["adj"]:
			near[m] = true
	var rivals := {}
	for n in near:
		var o: int = s.regions[n]["owner"]
		if o >= 0 and o != p.pid:
			if not rivals.has(o):
				rivals[o] = []
			rivals[o].append(n)
	var best := {}
	var mine := {}
	for n in s.owned_names(p.pid):
		mine[n] = true
	for o in rivals:
		var d := rules.spy_defence(o)
		for n in rivals[o]:
			var tr: Dictionary = s.regions[n]
			if tr["kind"] == "capital":
				continue
			var adjmine := Array(tr["adj"]).any(func(x): return mine.has(x))
			var v := 2.0 + 1.5 * int(adjmine) + 1.0 * int(p.claims.has(n)) + 0.5 * s.dget(n, p.pid) - 0.25 * d
			if best.is_empty() or v > best["value"]:
				best = {"kind": "incite", "target": n, "defence": rules.spy_defence(o, tr) - bonus, "label": "Incite unrest in %s (%s)" % [n, s.players[o].civ], "value": v}
	if not best.is_empty():
		opts.append(best)
	var wars := rules.wars_of(p.pid)
	if not wars.is_empty():
		var o2: int = wars[0]
		if not p.dossiers.has(o2):
			opts.append({"kind": "dossier", "target": o2, "defence": rules.spy_defence(o2) - bonus, "label": "Steal %s's war plans" % s.players[o2].civ, "value": 2.5})
		else:
			opts.append({"kind": "sabotage", "target": o2, "defence": rules.spy_defence(o2) - bonus, "label": "Sabotage %s's armies" % s.players[o2].civ, "value": 2.0})
	elif not rivals.is_empty():
		var o3: int = rivals.keys()[0]
		for o in rivals:
			if s.players[o].vp > s.players[o3].vp:
				o3 = o
		opts.append({"kind": "steal", "target": o3, "defence": rules.spy_defence(o3) - bonus, "label": "Rob %s's treasury" % s.players[o3].civ, "value": 2.0})
	return opts.slice(0, 3)


func spies_needed(p: PlayerState, opt: Dictionary) -> int:
	var need: int = int(opt["defence"]) + 4
	var k: int = max(1, min(p.spies, 4, int(ceil(need / 2.0))))
	if opt["kind"] == "steal" and p.spies >= 3:
		k = max(k, min(4, p.spies) if p.plan == "subvert" else 3)
	return k


func covert(p: PlayerState, r: Dictionary, opt, spies: int = -1) -> String:
	if opt == null or p.spies < 1:
		return ""
	var kind: String = opt["kind"]
	var tgt = opt["target"]
	var dfn: int = int(opt["defence"])
	var k: int = clampi(spies if spies > 0 else spies_needed(p, opt), 1, min(4, p.spies))
	p.spies -= k
	var att := s.rng.randi_range(1, 6) + 2 * k
	var m: int
	if kind in ["purge_agitators", "counterintel", "seek"]:
		m = att - (s.rng.randi_range(1, 6) + dfn - 2)
	else:
		m = att - (s.rng.randi_range(1, 6) + dfn + 2)
	s.stat("covert")
	s.stat("covert_" + kind)
	if tgt is int and tgt != p.pid:
		s.first("covert_vs_rival")
	var band := "discovered"
	if m >= 5:
		band = "great"
	elif m >= 2:
		band = "success"
	elif m >= -1:
		band = "nothing"
	elif m >= -4:
		band = "fail"
	p.covert_log[band] = p.covert_log.get(band, 0) + 1
	if band in ["great", "success"]:
		p.covert_log["wins"] = p.covert_log.get("wins", 0) + 1
		if not kind in ["purge_agitators", "counterintel", "seek"] and k >= 2:
			p.covert_log["coups"] = p.covert_log.get("coups", 0) + 1
			if p.covert_log["coups"] % 2 == 0 and p.covert_log["coups"] <= 8:
				rules.vp(p, "Intelligence", 1)
	if band in ["nothing", "success"]:
		p.spies += k - 1
	if band == "great":
		p.spies += k
	if band in ["great", "success"]:
		var mult := 2 if band == "great" else 1
		match kind:
			"purge_agitators":
				if not rules.remove_issue(p, "Agitators"):
					rules.remove_issue(p, "Scandal")
				if mult == 2:
					rules.calm(p, 1)
			"seek":
				rules.mg.seek_circle(p, 0.6 * mult, s.owned_names(p.pid) + rules.adj_owned(p.pid))
			"counterintel":
				p.security_until = s.turn + 2 + mult
				p.spies += mult - 1
			"incite":
				var o: int = s.regions[tgt]["owner"]
				s.dadd(tgt, p.pid, 0.7 if mult == 1 else 1.4)
				if o >= 0 and (mult == 2 or s.dget(tgt, p.pid) >= 2):
					rules.add_issue(s.players[o], "Agitators", tgt)
			"dossier":
				p.dossiers[tgt] = true
			"sabotage":
				for a in rules.mil.armies_of(tgt):
					a["morale"] = max(3.0, a["morale"] - mult)
					a["works"] = 0
			"steal":
				var qp: PlayerState = s.players[tgt]
				var take: float = min(qp.gold, 3.0)
				qp.gold -= take
				p.gold = min(float(rules.q["gold_cap"]), p.gold + take)
				if k >= 3 and mult == 2:
					var best := rules.best_slot_region(p)
					if best != "":
						rules.draft_enhancement(p, best)
	elif band == "discovered":
		if tgt != null and not kind in ["purge_agitators", "counterintel"]:
			var o2: int = tgt if tgt is int else int(s.regions[tgt]["owner"])
			if o2 >= 0:
				s.set_rel(p.pid, o2, min(s.get_rel(p.pid, o2) - 2, 3))
				Brain.remember(rules, o2, p.pid, "caught spying on us", -1.5)
				s.players[o2].spies = min(int(rules.q["spy_cap"]), s.players[o2].spies + 1)
				s.emit("covert", {"pid": o2, "text": "%s's agents are caught working against %s" % [p.civ, s.players[o2].civ]})
		rules.add_issue(p, "Scandal")
	s.emit("covert", {"pid": p.pid, "private": true, "text": "%s: %s - %s" % [p.civ, opt["label"], band]})
	return band
