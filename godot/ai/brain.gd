## Brain: the CPU's strategic layer, on top of the classic utility CPU (ai/cpu.gd).
##
## Ideas borrowed from shipped strategy games:
## - Personality = a public agenda from the nation and focus, plus a hidden agenda drawn each game (Civ VI agendas),
##   and trait sliders such as aggression, honour and greed (Civ "flavors").
## - Standing postures (economy, military, diplomacy) re-rolled semi-randomly when "change points" build up,
##   and a per-rival "desire" (befriend, ignore, contain, conquer) (Victoria 3 AI strategies and strategic desires).
## - Semi-randomness: scores are jittered by +/-R so close options swap while clear winners stay (Victoria 3).
## - War needs Confidence (relative strength near the target) plus a hidden Boldness over a threshold (Victoria 3).
## - Opinion with remembered reasons that decay, so the CPU is predictable and explains itself (Old World).
## - Hard CPUs add determinized lookahead on the hand: try a few play orders on a cloned state, keep the best.
class_name Brain
extends RefCounted

const AGENDAS := {
	"Colonial Ambition": {"text": "Wants overseas land and the sea lanes", "tilt": {"exp": 1.4, "route": 1.2}, "extra_ships": 1, "sea": 1.0},
	"Merchant Prince": {"text": "Wants trade routes and a full treasury", "tilt": {"route": 1.4, "gold": 1.15}, "peace": 0.6},
	"Iron Fist": {"text": "Respects only strength; covets weak neighbours", "tilt": {"unit": 1.3, "campaign": 1.3}, "aggression": 0.5, "extra_units": 2},
	"Grudge Keeper": {"text": "Never forgets a wrong", "grudge": 2.0},
	"Arcane Seeker": {"text": "Courts the circles and works the Veil", "tilt": {"draw": 1.1}, "magic": 1.0},
	"Peacemaker": {"text": "Prefers treaties to battles", "aggression": -0.5, "peace": 1.0},
	"Opportunist": {"text": "Strikes whoever is weak or distracted", "opportunist": 1.0, "aggression": 0.2},
	"Kingmaker": {"text": "Turns on whoever leads the race", "anti_leader": 1.5},
	"Builder of Wonders": {"text": "Pours wealth into wonders and great towns", "tilt": {"patron": 1.5, "works": 1.1}},
	"Spymaster": {"text": "Works from the shadows", "tilt": {"covert": 1.5, "spies": 1.4}},
}

const PLAN_KEYS := {"explore": ["exp"], "trade": ["route"], "build": ["works", "patron"], "war": ["unit", "campaign"]}

const DIFFICULTY := {
	"easy": {"noise": 0.45, "skip": 0.15, "bold": -0.3, "lookahead": false, "coordinate": false},
	"normal": {"noise": 0.15, "skip": 0.0, "bold": 0.0, "lookahead": false, "coordinate": true},
	"hard": {"noise": 0.05, "skip": 0.0, "bold": 0.15, "lookahead": true, "coordinate": true},
}


# ================================================================== setup
static func init_players(rules: Rules, difficulty = "normal") -> void:
	var s := rules.s
	var names: Array = AGENDAS.keys()
	names.sort()
	for p in s.players:
		var rng := RandomNumberGenerator.new()
		rng.seed = s.world_seed * 131 + p.pid * 977 + 7
		var hidden: String = names[rng.randi_range(0, names.size() - 1)]
		var public := _public_agenda(p)
		p.personality = {
			"public": public, "hidden": hidden, "difficulty": (difficulty[p.pid % difficulty.size()] if difficulty is Array else difficulty) if p.is_cpu else "human",
			"aggression": clampf(rng.randfn(0.0, 0.3) + (0.4 if p.focus == "war" else 0.0), -1.0, 1.0),
			"boldness": rng.randf_range(-0.3, 0.3),
			"honour": rng.randf_range(0.0, 1.0),
			"greed": rng.randf_range(0.0, 1.0),
			"posture": "build-up", "econ": "balanced", "change": 0.0,
		}
		p.memory = {"opinion": {}, "reasons": {}, "desire": {}, "tilt": {}, "said": {}, "rng": rng}


static func _public_agenda(p: PlayerState) -> String:
	match p.focus:
		"war":
			return "Iron Fist"
		"trade":
			return "Merchant Prince"
		"explore":
			return "Colonial Ambition"
	return "Builder of Wonders" if p.plan != "subvert" else "Spymaster"


static func agenda_val(p: PlayerState, key: String) -> float:
	var v := 0.0
	for a in [p.personality.get("public", ""), p.personality.get("hidden", "")]:
		if AGENDAS.has(a):
			v += float(AGENDAS[a].get(key, 0.0))
	return v


static func noise(p: PlayerState) -> float:
	return float(DIFFICULTY.get(p.personality.get("difficulty", "normal"), DIFFICULTY["normal"])["noise"])


static func jitter(p: PlayerState, x: float) -> float:
	var r := noise(p)
	var rng: RandomNumberGenerator = p.memory["rng"]
	return x * rng.randf_range(1.0 / (1.0 + r), 1.0 + r) if x > 0 else x * rng.randf_range(1.0 - r * 0.5, 1.0 + r * 0.5)


# ================================================================== the round: perceive, remember, choose postures
static func round_start(rules: Rules) -> void:
	var s := rules.s
	for p in s.players:
		if not p.is_cpu or p.memory.is_empty():
			continue
		update_opinions(rules, p)
		choose_postures(rules, p)
		apply_postures(rules, p)


## Opinion of each rival, with reasons (Old World style): remembered wrongs decay slowly, standing facts are recomputed.
static func update_opinions(rules: Rules, p: PlayerState) -> void:
	var s := rules.s
	var mine := {}
	for n in s.owned_names(p.pid):
		mine[n] = true
	var grudge_k := 1.0 + agenda_val(p, "grudge")
	for q in s.players:
		if q == p:
			continue
		var reasons: Dictionary = p.memory["reasons"].get(q.pid, {})
		for k in reasons.keys():
			if k.begins_with("!"):
				reasons[k] *= 0.92 if grudge_k <= 1.0 else 0.97
				if abs(reasons[k]) < 0.2:
					reasons.erase(k)
		var border := 0
		for n in s.owned_names(q.pid):
			if Array(s.regions[n]["adj"]).any(func(x): return mine.has(x)):
				border += 1
		reasons["shares a border"] = -0.3 * min(4, border)
		var took := 0
		for n in p.claims:
			if s.regions[n]["owner"] == q.pid:
				took += 1
		reasons["holds our land"] = -1.5 * took * grudge_k
		reasons["at war with us"] = -3.0 if rules.at_war(p.pid, q.pid) else 0.0
		reasons["trades with us"] = 0.5 * (p.routes.keys().filter(func(rn): return s.regions[rn]["owner"] == q.pid).size() + q.routes.keys().filter(func(rn): return s.regions[rn]["owner"] == p.pid).size())
		var lead := 0
		for x in s.players:
			if x.vp > q.vp:
				lead += 1
		reasons["leads the race"] = -1.5 * agenda_val(p, "anti_leader") if lead == 0 and s.turn >= 8 else 0.0
		reasons["relations"] = 0.4 * (s.get_rel(p.pid, q.pid) - 5)
		p.memory["reasons"][q.pid] = reasons
		var tot := 0.0
		for k in reasons:
			tot += reasons[k]
		p.memory["opinion"][q.pid] = tot


## Called by the rules when something memorable happens between two nations.
static func remember(rules: Rules, victim: int, culprit: int, what: String, amount: float) -> void:
	var p: PlayerState = rules.s.players[victim]
	if p.memory.is_empty() or victim == culprit or culprit < 0:
		return
	if not p.memory["reasons"].has(culprit):
		p.memory["reasons"][culprit] = {}
	var key := "!" + what
	p.memory["reasons"][culprit][key] = p.memory["reasons"][culprit].get(key, 0.0) + amount
	p.personality["change"] = p.personality.get("change", 0.0) + abs(amount) * 10


static func opinion(p: PlayerState, q: int) -> float:
	return float(p.memory.get("opinion", {}).get(q, 0.0))


## Strength I can bring to bear near q's land, and q's near mine.
static func confidence(rules: Rules, p: PlayerState, q: int) -> float:
	var s := rules.s
	var mine := 0.0
	var theirs := 0.0
	var qland := {}
	for n in s.owned_names(q):
		qland[n] = true
	for a in rules.mil.armies_of(p.pid):
		var near := qland.has(a["reg"]) or Array(s.regions[a["reg"]]["adj"]).any(func(x): return qland.has(x))
		mine += Cpu.power(a["units"]) * (1.0 if near else 0.5)
	for a in rules.mil.armies_of(q):
		theirs += Cpu.power(a["units"])
	for n in qland:
		var r: Dictionary = s.regions[n]
		theirs += 0.3 * r["level"]
	var busy := rules.wars_of(q).size()
	return (mine + 0.5) / (theirs + 1.0) * (1.0 + 0.3 * busy)


## What winning against q is worth: its border land, its lead, our grievances.
static func war_value(rules: Rules, p: PlayerState, q: int) -> float:
	var s := rules.s
	var mine := {}
	for n in s.owned_names(p.pid):
		mine[n] = true
	var v := 0.0
	var by_share: bool = rules.q.get("brain_land_share", false) and rules.tm.on()
	for n in s.owned_names(q):
		var r: Dictionary = s.regions[n]
		if Array(r["adj"]).any(func(x): return mine.has(x)):
			# with territories a region can be several holdings: weigh each by the share of the region it is
			var w := float(r["terr"].size()) / float(rules.tm.size_of(r)) if by_share else 1.0
			v += w * (0.6 * r["level"] + (1.0 if r["good"] != "" else 0.0) + (1.5 if p.claims.has(n) else 0.0) + (2.0 if r["kind"] == "capital" else 0.0))
	var top := 0
	for x in s.players:
		top = max(top, x.vp)
	if s.players[q].vp == top and s.turn >= 6:
		v += 2.0 + 2.0 * agenda_val(p, "anti_leader")
	v += -0.5 * opinion(p, q)
	return v


static func choose_postures(rules: Rules, p: PlayerState) -> void:
	var s := rules.s
	var rng: RandomNumberGenerator = p.memory["rng"]
	var pers := p.personality
	var diff: Dictionary = DIFFICULTY.get(pers["difficulty"], DIFFICULTY["normal"])
	var wars := rules.wars_of(p.pid)
	# per-rival desire
	var best_target := -1
	var best_score := 0.0
	for q in s.players:
		if q == p or s.owned(q.pid).is_empty():
			continue
		var conf := confidence(rules, p, q.pid)
		var val := war_value(rules, p, q.pid)
		var bold: float = pers["boldness"] + float(diff["bold"]) + agenda_val(p, "aggression") * 0.3 + pers["aggression"] * 0.3
		var desire := "ignore"
		var opin := opinion(p, q.pid)
		if rules.at_war(p.pid, q.pid):
			desire = "conquer"
		elif opin >= 1.5:
			desire = "befriend"
		elif opin <= -2.0 or val >= 4.0:
			desire = "contain"
		var score := jitter(p, val * (conf + bold) - (2.0 if rules.mil.truce(p.pid, q.pid) else 0.0) - 1.5 * wars.size())
		score += agenda_val(p, "opportunist") * (1.5 if rules.wars_of(q.pid).size() > 0 else 0.0)
		if s.turn >= 4 and conf + bold >= 1.3 and score > best_score and not rules.mil.truce(p.pid, q.pid):
			best_score = score
			best_target = q.pid
		p.memory["desire"][q.pid] = desire
	# military posture
	var threat := 0.0
	var mine := {}
	for n in s.owned_names(p.pid):
		mine[n] = true
	for a in s.armies:
		if a["owner"] != p.pid and not a["units"].is_empty() and (mine.has(a["reg"]) or Array(s.regions[a["reg"]]["adj"]).any(func(x): return mine.has(x))):
			threat += Cpu.power(a["units"]) * (1.5 if rules.at_war(p.pid, a["owner"]) else (0.6 if opinion(p, a["owner"]) < -1 else 0.2))
	var my_pow := 0.0
	for a in rules.mil.armies_of(p.pid):
		my_pow += Cpu.power(a["units"])
	var war_threshold = 6.0 - 3.0 * pers["aggression"] - 2.0 * agenda_val(p, "aggression") + 2.0 * agenda_val(p, "peace")
	if p.focus != "war":
		war_threshold += float(rules.q.get("brain_calm", 0.0))     # nations not planning on war need a better reason
	var posture := "peace"
	if not wars.is_empty():
		posture = "war"
	elif best_target >= 0 and best_score >= war_threshold:
		posture = "war"
	elif threat > my_pow * 0.8 or (p.focus == "war" and best_target >= 0):
		posture = "build-up"
	pers["posture"] = posture
	pers["threat"] = threat
	# peaceful plans don't start wars of choice (as in the Python reference CPU); they still arm against threats
	if posture == "war" and wars.is_empty() and bool(rules.q.get("brain_peaceful_plans", false)) and p.focus != "war" and not p.secondary.has("war"):
		posture = "build-up"
		pers["posture"] = posture
	if posture == "war" and wars.is_empty() and best_target >= 0:
		if p.memory.get("war_target", -1) != best_target:
			say(rules, p, best_target, "threat", "%s masses troops toward %s" % [p.civ, s.players[best_target].civ])
		p.memory["war_target"] = best_target
	elif not wars.is_empty():
		var main: int = wars[0]
		for w in wars:
			if war_value(rules, p, w) > war_value(rules, p, main):
				main = w
		p.memory["war_target"] = main
	else:
		p.memory.erase("war_target")
	# economic posture (re-rolled on change points, semi-random)
	pers["change"] = pers.get("change", 0.0) + 10.0 + (20.0 if p.ledger.get("short", {}).get("people", 0.0) > 0 else 0.0)
	if pers["change"] >= 100.0 or s.turn == 1:
		pers["change"] = 0.0
		var opts := {"balanced": 1.0, "develop": 1.0 + (1.0 if p.focus == "build" else 0.0), "trade": 1.0 + (1.0 if p.focus == "trade" else 0.0) + agenda_val(p, "sea"),
			"expand": 1.0 + (1.0 if p.focus == "explore" else 0.0) + agenda_val(p, "sea")}
		var best := "balanced"
		var bv := -1.0
		for k in opts:
			var v := jitter(p, opts[k])
			if v > bv:
				bv = v
				best = k
		pers["econ"] = best
	# friendship and warnings make the CPU readable
	for q in s.players:
		if q == p or q.is_cpu:
			continue
		var d: String = p.memory["desire"].get(q.pid, "ignore")
		if d == "befriend":
			say(rules, p, q.pid, "friend", "%s sends warm words to %s" % [p.civ, q.civ])
		elif d == "contain" and opinion(p, q.pid) <= -2.0:
			say(rules, p, q.pid, "denounce", "%s denounces %s" % [p.civ, q.civ])


static func say(rules: Rules, p: PlayerState, q: int, kind: String, text: String) -> void:
	var key := "%s:%d" % [kind, q]
	if int(p.memory["said"].get(key, -99)) > rules.s.turn - 4:
		return
	p.memory["said"][key] = rules.s.turn
	rules.s.emit("diplomacy", {"pid": p.pid, "target": q, "text": text})


## Turn postures into the knobs the classic CPU reads: weight tilts, unit and ship targets, boldness, war bias.
static func apply_postures(rules: Rules, p: PlayerState) -> void:
	var pers := p.personality
	var tilt := {}
	var abl0: String = str(rules.q.get("brain_ablate", ""))
	for a in ([] if "agenda" in abl0 else [pers["public"], pers["hidden"]]):
		for k in AGENDAS[a].get("tilt", {}):
			tilt[k] = tilt.get(k, 1.0) * float(AGENDAS[a]["tilt"][k])
	match ("" if "econ" in abl0 else pers["econ"]):
		"develop":
			tilt["works"] = tilt.get("works", 1.0) * 1.15
			tilt["patron"] = tilt.get("patron", 1.0) * 1.15
		"trade":
			tilt["route"] = tilt.get("route", 1.0) * 1.25
			tilt["gold"] = tilt.get("gold", 1.0) * 1.1
		"expand":
			tilt["exp"] = tilt.get("exp", 1.0) * 1.25
	match ("" if "post" in abl0 else pers["posture"]):
		"war":
			tilt["unit"] = tilt.get("unit", 1.0) * 1.4
			tilt["campaign"] = tilt.get("campaign", 1.0) * 1.3
		"build-up":
			tilt["unit"] = tilt.get("unit", 1.0) * 1.2
		"peace":
			tilt["unit"] = tilt.get("unit", 1.0) * 0.85
	var extra := int(agenda_val(p, "extra_units")) + (3 if pers["posture"] == "war" else (1 if pers["posture"] == "build-up" else 0))
	# peaceful plans arm only when a war is actually on; otherwise the Industry goes into land and works
	var arms := float(rules.q.get("brain_arms_scale", 1.0))
	if p.focus != "war" and rules.wars_of(p.pid).is_empty() and arms < 1.0:
		extra = int(round(extra * arms))
		tilt["unit"] = 1.0 + (tilt.get("unit", 1.0) - 1.0) * arms
	var abl: String = str(rules.q.get("brain_ablate", ""))
	var tp := float(rules.q.get("brain_tilt_pow", 1.0))
	if tp != 1.0:
		for k in tilt.keys():
			tilt[k] = pow(float(tilt[k]), tp)
	if "tilt" in abl:
		tilt = {}
	if "units" in abl:
		extra = 0
	# personality flavours the plan but never buries it: the plan's own levers keep pace with the biggest tilt
	if false and not tilt.is_empty():
		var top := 1.0
		for k in tilt:
			top = maxf(top, float(tilt[k]))
		for k in PLAN_KEYS.get(p.focus, []):
			tilt[k] = maxf(float(tilt.get(k, 1.0)), top)
	p.memory["tilt"] = tilt
	p.memory["extra_units"] = extra
	p.memory["extra_ships"] = int(agenda_val(p, "extra_ships"))
	var diff: Dictionary = DIFFICULTY.get(pers["difficulty"], DIFFICULTY["normal"])
	p.memory["boldness"] = clampf(pers["boldness"] + float(diff["bold"]) + 0.2 * pers["aggression"], -0.4, 0.5)
	p.memory["strict_target"] = bool(diff["coordinate"]) and pers["posture"] == "war"
	p.war_bias = 0.4 * pers["aggression"] - 0.5 * agenda_val(p, "peace") + (0.5 if agenda_val(p, "grudge") > 0 else 0.0)
	if "bias" in abl:
		p.war_bias = 0.0
	if "bold" in abl:
		p.memory["boldness"] = 0.0
	if not p.memory.has("war_target"):
		p.memory.erase("strict_target")


# ================================================================== the turn
static func take_turn(rules: Rules, p: PlayerState) -> void:
	if p.memory.is_empty():
		Cpu.take_turn(rules, p)
		return
	var diff: Dictionary = DIFFICULTY.get(p.personality["difficulty"], DIFFICULTY["normal"])
	var rng: RandomNumberGenerator = p.memory["rng"]
	if not rules.wars_of(p.pid).is_empty():
		Cpu.magic_turn(rules, p, "pre")
	Cpu.army_phase(rules, p)
	Cpu.fleet_phase(rules, p)
	if diff["lookahead"]:
		lookahead_hand(rules, p)
	elif "noise" in str(rules.q.get("brain_ablate", "")):
		Cpu.play_hand(rules, p)
	else:
		noisy_hand(rules, p, float(diff["noise"]), float(diff["skip"]))
	Cpu.spend_works(rules, p)
	Cpu.magic_turn(rules, p, "post")
	Cpu.bazaar_phase(rules, p)


## Classic greedy play with semi-random jitter (and, on easy, the odd missed play).
static func noisy_hand(rules: Rules, p: PlayerState, r: float, skip: float) -> void:
	var rng: RandomNumberGenerator = p.memory["rng"]
	for it in 30:
		var w := Cpu.W(p)
		var cache := {}
		var best := {}
		var bkey := -INF
		for pl in rules.legal_plays(p):
			var v := Cpu.play_value(rules, p, pl, w, cache)
			if v <= 0.2:
				continue
			v *= rng.randf_range(1.0 / (1.0 + r), 1.0 + r)
			var cost: int = pl["cost"]
			var k: float = (v / max(0.6, cost)) if cost > 0 else v + 50.0
			if k > bkey:
				bkey = k
				best = pl
		if best.is_empty():
			break
		if skip > 0 and rng.randf() < skip:
			break
		if not rules.order(p, "play", best):
			break


## Hard: determinized lookahead. Hidden draws are fixed by the cloned state's RNG, a handful of opening plays are tried,
## each followed by the greedy rest of the turn, and the line with the best end-of-turn evaluation is played for real.
static func lookahead_hand(rules: Rules, p: PlayerState) -> void:
	for step in 30:
		var w := Cpu.W(p)
		var cache := {}
		var cands: Array = []
		for pl in rules.legal_plays(p):
			var v := Cpu.play_value(rules, p, pl, w, cache)
			if v > 0.2:
				var cost: int = pl["cost"]
				cands.append([(v / max(0.6, cost)) if cost > 0 else v + 50.0, pl])
		if cands.is_empty():
			break
		cands.sort_custom(func(a, b): return a[0] > b[0])
		var pick: Dictionary = cands[0][1]
		if cands.size() > 1 and p.energy >= 2:
			var best_eval := -INF
			for c in cands.slice(0, 4):
				var e := simulate_line(rules, p, c[1])
				if e > best_eval:
					best_eval = e
					pick = c[1]
		if not rules.order(p, "play", pick):
			break


static func simulate_line(rules: Rules, p: PlayerState, first: Dictionary) -> float:
	var sim = Snapshot.clone_rules(rules)
	var sp: PlayerState = sim.s.players[p.pid]
	sp.is_cpu = true
	if not sim.play(sp, first):
		sim.dispose()
		return -INF
	Cpu.play_hand(sim, sp)
	Cpu.spend_works(sim, sp)
	var v := evaluate(sim, sp)
	sim.dispose()
	return v


## A position score: VP now plus the engines that make VP later.
static func evaluate(rules: Rules, p: PlayerState) -> float:
	var s := rules.s
	var v: float = p.vp * 3.0
	v += s.owned(p.pid).size() * 1.2 + rules.dev_points(p) * 1.0
	v += p.gold * 0.25 + p.works * 0.15 + p.spies * 0.4 + p.renown * 0.3
	for g in p.stock:
		v += min(p.stock[g], rules.econ.warehouse(p, g)) * 0.3
	v += p.routes.size() * 0.8 + rules.mg.circles_of(p).size() * 1.0
	for a in rules.mil.armies_of(p.pid):
		v += Cpu.power(a["units"]) * 0.25
	v += p.draft_q.size() * 0.8 - rules.issue_count(p) * 0.8
	return v


# ================================================================== decisions
static func decide(rules: Rules, p: PlayerState, kind: String, options: Array, ctx: Dictionary):
	if kind == "cs_offer" and not p.memory.is_empty() and p.personality.get("posture", "") == "war" and options.has("mercenaries") and p.gold >= 4:
		return "mercenaries"
	return Cpu.decide(rules, p, kind, options, ctx)
