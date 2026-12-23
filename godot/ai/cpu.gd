## Classic CPU: a faithful port of v8/bots.py (greedy, focus-weighted utility scoring).
## The layered Brain (ai/brain.gd) sits on top of this and adjusts weights, targets and plans.
class_name Cpu
extends RefCounted

const FOCUS_W := {
	"build": {"works": 1.2, "gold": 0.8, "draw": 1.2, "spies": 0.5, "renown": 0.8, "calm": 1.0, "unit": 0.6, "route": 3.0, "exp": 1.0, "covert": 2.0, "campaign": 0.0, "patron": 2.5, "envoy": 1.0},
	"explore": {"works": 0.9, "gold": 0.9, "draw": 1.2, "spies": 0.6, "renown": 1.0, "calm": 0.8, "unit": 0.6, "route": 3.0, "exp": 4.0, "covert": 2.0, "campaign": 0.0, "patron": 1.5, "envoy": 1.0},
	"trade": {"works": 1.0, "gold": 1.05, "draw": 1.2, "spies": 0.7, "renown": 0.8, "calm": 0.8, "unit": 0.5, "route": 5.0, "exp": 1.5, "covert": 2.2, "campaign": 0.0, "patron": 1.5, "envoy": 2.0},
	"war": {"works": 1.0, "gold": 0.9, "draw": 1.2, "spies": 0.5, "renown": 1.0, "calm": 0.8, "unit": 1.6, "route": 2.6, "exp": 1.0, "covert": 1.8, "campaign": 7.0, "patron": 0.8, "envoy": 0.6},
	"subvert": {"works": 0.9, "gold": 0.9, "draw": 1.2, "spies": 1.6, "renown": 0.8, "calm": 0.8, "unit": 0.5, "route": 2.5, "exp": 1.0, "covert": 5.0, "campaign": 0.0, "patron": 1.0, "envoy": 1.0},
}

const DEMAND_OK := ["gold_renown", "tithe", "morale", "wild", "curse", "fey", "luxury", "renown", "sacrifice", "unrest", "contract", "bribe"]


static func power(units: Array) -> float:
	var pw: Dictionary = Content.table("UNITS")
	var t := 0.0
	for u in units:
		var base: float = {"Levy": 1.2, "Legend": 8.0, "Battle Wizards": 4.5}.get(u["t"], float(pw.get(u["t"], 3)))
		t += base * float(u["hp"]) / 10.0
	return t


static func W(p: PlayerState) -> Dictionary:
	var base: Dictionary = FOCUS_W[p.focus]
	var w := base.duplicate()
	if not p.secondary.is_empty():
		var k := 0.15 * p.secondary.size()
		for key in base:
			var v: float = base[key] * (1 - k)
			for s2 in p.secondary:
				v += 0.15 * float(FOCUS_W[s2][key])
			w[key] = v
		w["campaign"] = max(w["campaign"], 0.0)
	if p.plan == "subvert":
		w["spies"] = 1.6
		w["covert"] = 4.0
		w["campaign"] = min(w["campaign"], 2.0)
	# the Brain may tilt the weights (personality, plan of the moment)
	var tilt: Dictionary = p.memory.get("tilt", {})
	for key in tilt:
		w[key] = w.get(key, 1.0) * float(tilt[key])
	return w


# ================================================================== decision router
static func decide(rules: Rules, p: PlayerState, kind: String, options: Array, ctx: Dictionary):
	match kind:
		"enhancement":
			return pick_enhancement(rules, p, rules.s.regions[ctx["region"]], options)
		"estate_card":
			return pick_card(rules, p, options)
		"war_measure":
			return pick_war_measure(rules, p, options)
		"cs_offer":
			if p.focus == "war" and p.gold >= 4 and options.has("mercenaries"):
				return "mercenaries"
			if p.focus in ["trade", "build"] and options.has("trade_deal"):
				return "trade_deal"
			return "quest" if options.has("quest") else options[0]
		"campaign":
			extra_campaign(rules, p)
			return null
		"end_of_round":
			end_of_round(rules, p)
			return null
		"exports":
			place_exports(rules, p)
			return null
	return options[0]


# ================================================================== a CPU turn
static func take_turn(rules: Rules, p: PlayerState) -> void:
	if not rules.wars_of(p.pid).is_empty():
		magic_turn(rules, p, "pre")
	army_phase(rules, p)
	fleet_phase(rules, p)
	play_hand(rules, p)
	spend_works(rules, p)
	magic_turn(rules, p, "post")
	bazaar_phase(rules, p)


## Buy one Bazaar card when Gold is spare, the deck is lean and the card is clearly good.
static func bazaar_phase(rules: Rules, p: PlayerState) -> void:
	if rules.s3 == null or not rules.s3.on() or rules.s.bazaar.is_empty():
		return
	if p.deck.size() + p.discard.size() + p.hand.size() >= 22:
		return
	var best := ""
	var bv := 2.0
	for c in rules.s.bazaar:
		var price = rules.s3.bazaar_price(c)
		if p.gold < price + 5.0:
			continue
		var cd: Array = Content.table("CARDS")[c]
		var v = eff_value(rules, p, cd[1]) - float(cd[0]) * 0.5 - price * 0.4
		if v > bv:
			bv = v
			best = c
	if best != "":
		rules.order(p, "bazaar", best)


# ================================================================== values
static func eff_value(rules: Rules, p: PlayerState, e: Dictionary) -> float:
	var s := rules.s
	var w := W(p)
	var v := 0.0
	v += float(e.get("gold", 0)) * w["gold"] + float(e.get("works", 0)) * w["works"] + float(e.get("draw", 0)) * w["draw"] + float(e.get("prepare", 0)) * w["draw"] * 0.8
	v += float(e.get("spies", 0)) * w["spies"] + float(e.get("renown", 0)) * w["renown"] + float(e.get("cycle", 0)) * 0.6
	if e.has("gold_per_route"):
		v += float(e["gold_per_route"]) * min(4, p.routes.size()) * w["gold"]
	var unrest := s.owned(p.pid).filter(func(r): return r["unrest"] or r["restless"]).size()
	v += min(float(e.get("calm", 0)), unrest) * 2.0 * w["calm"]
	var issues := rules.issue_count(p)
	v += min(float(e.get("purge", 0)), issues) * 2.5
	if e.has("cure"):
		v += 2.5 if rules.has_issue(p, e["cure"]) else 0.0
	var atwar := not rules.wars_of(p.pid).is_empty()
	var pw: Dictionary = Content.table("UNITS")
	if e.has("unit"):
		v += float(pw.get(e["unit"], 3)) * 0.5 * w["unit"]
	if e.has("unit2"):
		v += 2 * float(pw.get(e["unit2"], 1)) * 0.5 * w["unit"]
	if e.has("war_unit") and atwar:
		v += float(pw.get(e["war_unit"], 3)) * 0.5 * w["unit"]
	if e.has("peace_unit") and not atwar:
		v += float(pw.get(e["peace_unit"], 3)) * 0.5 * w["unit"]
	if e.has("peace_gold") and not atwar:
		v += float(e["peace_gold"]) * w["gold"]
	if e.get("energy", 0) and not p.surged:
		v += 3
	if e.get("recall", false):
		v += 0.5
	if e.has("minister"):
		v += 5.0 if rules.s3.minister_candidate(p) != "" else 0.0
	if e.has("claim_dispute") and rules.hex_rules():
		v += 1.5 if rules.s3.disputes().any(func(d): return d["a"] == p.pid or d["b"] == p.pid) else 0.0
	if e.has("forced_march"):
		v += 1.0 if not rules.wars_of(p.pid).is_empty() else 0.2
	if e.has("envoy"):
		v += float(e["envoy"]) * w["envoy"]
	if e.has("court"):
		v += 1.5
	if e.get("settle", false):
		v += 4.0 if rules.adj_owned(p.pid).any(func(n): return rules.free_wild(n)) else 0.0
	if e.get("route", false):
		v += w["route"] if (p.routes.size() < rules.econ.route_slots(p) or e.get("route_slot", false)) else 0.0
	if e.get("route_slot", false):
		v += 0.4 * w["route"]
	if e.get("invest", false):
		v += 2.0 if p.gold >= 3 else 0.0
	if e.get("expedition", false):
		v += w["exp"]
	if rules.ter.on():
		var atw := not rules.wars_of(p.pid).is_empty()
		if e.has("pontoon"):
			var on_r := rules.mil.armies_of(p.pid).any(func(a): return s.river_banks.has(a.get("ter", "")))
			v += 3.0 if atw and on_r else (1.0 if p.focus == "war" else 0.2)
		if e.has("alpine"):
			var near_m := rules.mil.armies_of(p.pid).any(func(a): return s.T.has(a.get("ter", "")) and s.T[a["ter"]]["adj"].keys().any(func(u): return s.TT.get(u, "") == "mountains"))
			v += 2.5 if atw and near_m else 0.2
		if e.has("road"):
			v += 1.2 + (1.0 if atw else 0.0)
		if e.get("policy", "") == "Drainage Act":
			v += 1.2 * s.owned(p.pid).filter(func(r): return rules.ter.heart_terrain(r) == "marsh").size()
	if e.get("rail", false):
		v += 2
	if e.get("college", false):
		v += 2
	if e.get("drill", false):
		v += 2.0 if atwar else 0.3
	if e.get("campaign", false):
		v += w["campaign"] * 0.6 if atwar or p.focus == "war" else 0.0
	if e.get("callup", false):
		v += 3.0 if (atwar and p.mob < 2) else (1.0 if p.focus == "war" and p.mob == 0 and s.turn >= 4 else -1.0)
	if e.get("security", false):
		v += 1
	if e.get("levelup", false):
		v += 4
	if e.get("mamluks", false):
		v += 3.5 * w["unit"]
	if e.get("giant", false):
		var fd := rules.econ.food(p)
		v += 3.5 * w["unit"] - (1.0 if fd[0] <= fd[1] else 0.0)
	if e.get("seek_circle", false):
		v += 1.4 if rules.mg.circles_of(p).size() < 2 else 0.4
	if e.has("market"):
		v += market_day_value(rules, p, int(e["market"])) * w["gold"]
	if e.has("policy"):
		v += 1.5 + 0.5 * min(4.0, p.overflow_last)
	if e.has("temp_store"):
		v += 0.4 * min(3.0, p.overflow_last)
	if e.has("store") or e.has("store_all"):
		v += 0.3 + 0.3 * min(3.0, p.overflow_last) * (float(e.get("store", 0)) + 3 * float(e.get("store_all", 0)))
	if e.has("subs") or e.has("requisition"):
		var gap := rules.econ.unmet_total(p) - p.subs
		var n: float = float(e.get("subs", 0)) + float(e.get("requisition", 0)) * float(atwar)
		v += 1.5 * max(0.0, min(n, gap))
	if e.has("sell_best"):
		v += market_day_value(rules, p, 2 + int(e["sell_best"])) * w["gold"]
	if e.has("est"):
		v += 0.6 * float(e["est"][1]) if p.estates.has(e["est"][0]) else 0.0
	if e.get("est_low", false):
		v += 1
	if e.has("gold") and float(e["gold"]) < 0 and p.gold < -float(e["gold"]):
		v -= 5
	return v


static func enh_value(rules: Rules, p: PlayerState, r: Dictionary) -> float:
	var ENH: Dictionary = Content.table("ENH")
	var v := 0.0
	for i in r["enh"].size():
		if r["dormant"].has(i):
			continue
		var eff = ENH[r["enh"][i][0]][r["enh"][i][1]]
		if eff != null:
			v += eff_value(rules, p, eff)
	return v


static func market_day_value(rules: Rules, p: PlayerState, extra: int) -> float:
	var spare := rules.econ.spare_goods(p)
	var left: Array = []
	for gd in spare:
		for i in int(spare[gd]):
			left.append(float(p.seen_price.get(gd, Content.table("PRICE")[gd])))
	left.sort()
	left.reverse()
	var cap := rules.econ.export_capacity(p)
	var tot := 0.0
	for i in range(cap, min(left.size(), cap + extra)):
		tot += left[i]
	return 0.8 * tot


static func place_exports(rules: Rules, p: PlayerState) -> void:
	var econ := rules.econ
	var cap := econ.export_capacity(p)
	var spare := econ.spare_goods(p)
	for gd in p.stock:
		var over: float = p.stock[gd] - econ.warehouse(p, gd)
		if over > 0:
			spare[gd] = max(spare.get(gd, 0), int(ceil(over)))
	var lots: Array = []
	for gd in spare:
		for i in int(min(spare[gd], p.stock.get(gd, 0.0))):
			var over2: bool = p.stock[gd] - econ.warehouse(p, gd) > i
			lots.append([float(p.seen_price.get(gd, 3)) + (5.0 if over2 else 0.0), gd])
	lots.sort_custom(func(a, b): return a[0] > b[0])
	p.orders = {}
	for lot in lots.slice(0, cap):
		if lot[0] < 1.5 and p.stock[lot[1]] <= econ.warehouse(p, lot[1]):
			continue
		p.orders[lot[1]] = p.orders.get(lot[1], 0) + 1
	rules.order(p, "set_orders", p.orders.duplicate())


static func sig_value(rules: Rules, p: PlayerState, r: Dictionary, w: Dictionary) -> float:
	var sg: Array = Content.table("SIG").get(r["rtype"], ["gold", 1])
	var kind: String = sg[0]
	var amt = sg[1]
	match kind:
		"gold":
			return (int(amt) + r["level"] - 1) * w["gold"]
		"gold_rel":
			return int(amt) * w["gold"] + 0.5
		"draw":
			return int(amt) * w["draw"]
		"unit":
			return float(Content.table("UNITS").get(amt, 3)) * 0.5 * w["unit"]
		"recall":
			return 1.0
		"sell":
			return market_day_value(rules, p, 1 + int(amt) + int(r["level"] >= 3)) * w["gold"]
		"renown":
			return (int(amt) + int(r["level"] >= 3)) * w["renown"]
		"works":
			return (int(amt) + r["level"]) * w["works"]
		"calm":
			return eff_value(rules, p, {"calm": amt})
		"settle":
			return eff_value(rules, p, {"settle": true})
		"route":
			return eff_value(rules, p, {"route": true})
		"purge":
			return eff_value(rules, p, {"purge": 1}) + 0.3
	return 1.0


## Score one legal play. Returns -INF when the play is not worth considering.
static func play_value(rules: Rules, p: PlayerState, pl: Dictionary, w: Dictionary, cache: Dictionary) -> float:
	var s := rules.s
	var c: String = pl["card"]
	var mode: String = pl["mode"]
	if mode == "card":
		if c.begins_with("C:"):
			var cd: Array = Content.table("CARDS")[c.substr(2)]
			return eff_value(rules, p, cd[1]) + (1.0 if cd[1].get("exhaust", false) else 0.0)
		return eff_value(rules, p, Content.table("SIGNATURE")[c.substr(2)]) + 0.5
	if mode == "issue":
		return 3.0
	var r: Dictionary = s.regions[pl["region"]] if c == "INTRIGUE" else s.regions[c.substr(2)]
	var key := "base:" + c + str(pl.get("region", ""))
	if not cache.has(key):
		cache[key] = enh_value(rules, p, r)
	var base: float = cache[key]
	var v := -INF
	match mode:
		"order":
			v = (r["level"] + 1) * w["works"] + (0.5 if p.focus == "build" else 0.0)
			if bool(rules.q.get("v3_actions", true)):
				v += maxf(0.0, sig_value(rules, p, r, w))
		"sig":
			v = sig_value(rules, p, r, w)
		"sell":
			v = market_day_value(rules, p, 2 + int(r["level"] >= 3)) * w["gold"]
		"route":
			v = w["route"]
		"covert":
			var o: Dictionary = pl["arg"]
			v = covert_value(rules, p, o, w) + (0.3 * p.spies if p.plan == "subvert" else -0.8)
		"muster":
			var mk := "muster:" + c
			if not cache.has(mk):
				cache[mk] = muster_choice(rules, p, r)
			var mc: Array = cache[mk]
			if mc.is_empty() or mc[0] != pl["arg"]:
				return -INF
			v = mc[1]
		"commission":
			var sk := "ship:" + c
			if not cache.has(sk):
				cache[sk] = ship_choice(rules, p, r)
			var sc: Array = cache[sk]
			if sc.is_empty() or sc[0] != pl["arg"]:
				return -INF
			v = sc[1]
		"expedition":
			v = w["exp"] - 1.0
		"expand":
			var ek := "expand:" + c
			if not cache.has(ek):
				cache[ek] = expand_choice(rules, p, r)
			var ec: Array = cache[ek]
			if ec.is_empty() or ec[0] != pl["arg"]:
				return -INF
			v = ec[1]
		"voyage":
			var vk := "voyage:" + c
			if not cache.has(vk):
				cache[vk] = voyage_choice(rules, p, r)
			var vc: Array = cache[vk]
			if vc.is_empty() or vc[0]["target"] != pl["arg"]["target"]:
				return -INF
			v = vc[1]
		"envoy":
			var et = cache.get("envoy_t", null) if cache.has("envoy_t") else rules.soc.envoy_target_default(p)
			cache["envoy_t"] = et
			if et == null or pl["arg"] != et:
				return -INF
			v = w["envoy"] + (1.5 if s.get_rel(p.pid, et) >= 5 and s.get_rel(p.pid, et) < 7 else 0.0)
			if rules.soc.annex_ready(p, et):
				v += 4.0 + 1.5 * s.region_names.filter(func(x): return s.regions[x]["npc"] == et and s.regions[x]["owner"] == -1).size()
		"invest":
			var ts := rules.econ.invest_targets(p)
			if ts.is_empty() or pl["arg"] != ts[0] or p.gold < 4:
				return -INF
			v = 3.5 if p.focus == "trade" else 1.2
		"patronage":
			var wp := wonder_pick(rules, p)
			if wp.is_empty() or pl["arg"] != wp[0]:
				return -INF
			v = w["patron"] * r["level"] / 2.0
	if v == -INF:
		return v
	return v + base


static func covert_value(rules: Rules, p: PlayerState, o: Dictionary, w: Dictionary) -> float:
	match o["kind"]:
		"purge_agitators":
			return 3.0
		"seek":
			return 1.8
		"counterintel":
			return 1.0 + 0.5 * int(p.plan == "subvert")
		"incite":
			return float(o["value"]) * w["covert"] / 3.0
		"dossier":
			return 2.5
		"sabotage":
			return 2.0
		"steal":
			return 2.0 + (2.5 if p.spies >= 3 else 0.0) * (1 + int(p.plan == "subvert"))
	return 1.0


static func play_hand(rules: Rules, p: PlayerState) -> void:
	for it in 30:
		var w := W(p)
		var cache := {}
		var best := {}
		var bkey := -INF
		var bv := 0.0
		for pl in rules.legal_plays(p):
			var v := play_value(rules, p, pl, w, cache)
			if v <= 0.2:
				continue
			var cost: int = pl["cost"]
			var k: float = (v / max(0.6, cost)) if cost > 0 else v + 50.0
			if k > bkey or (k == bkey and v > bv):
				bkey = k
				bv = v
				best = pl
		if best.is_empty():
			break
		if not rules.order(p, "play", best):
			break


static func spend_works(rules: Rules, p: PlayerState) -> void:
	var s := rules.s
	for it in 12:
		var opts: Array = []
		for rn in p.orders_turn:
			var r: Dictionary = s.regions[rn]
			for o in rules.build_options(p, r):
				var val := 0.0
				match o["what"]:
					"level":
						val = 5.0 if r["level"] == 1 else 7.0
					"city":
						val = 9.0
					"fort":
						if not (p.focus == "war" or Array(r["adj"]).any(func(n): return s.regions[n]["owner"] >= 0 and s.regions[n]["owner"] != p.pid)):
							continue
						val = 2.5
					"port":
						val = 6.0 if p.focus == "trade" else 3.0
					"rail":
						val = 2.0
					"battery":
						# worth it only when an enemy fleet threatens this coast
						var threat := false
						for f in s.fleets:
							if f["owner"] >= 0 and f["owner"] != p.pid and rules.at_war(p.pid, f["owner"]) and r["seas"].has(f.get("sea", "")):
								threat = true
						if not threat:
							continue
						val = 4.0
				opts.append([val, o, r])
		if opts.is_empty():
			break
		opts.sort_custom(func(a, b): return a[0] / max(1.0, a[1]["cost"]) + a[0] * 0.05 > b[0] / max(1.0, b[1]["cost"]) + b[0] * 0.05)
		var pick: Array = opts[0]
		if pick[0] / max(1.0, pick[1]["cost"]) < 0.4:
			break
		if not rules.order(p, "build", pick[2], pick[1]["what"]):
			break


static func pick_enhancement(rules: Rules, p: PlayerState, r: Dictionary, offers: Array):
	var ENH: Dictionary = Content.table("ENH")
	var EI: Dictionary = Content.table("ENH_INPUT")
	var sup := rules.econ.income(p)
	var best = offers[0]
	var bv := -INF
	var have: Array = rules.econ.wants(r)[1].map(func(x): return x[1])
	for o in offers:
		var f: String = o[0]
		var t: int = int(o[1])
		var eff = ENH[f][t]
		var v := eff_value(rules, p, eff if eff != null else {}) + t * 0.8
		var gd = EI.get(f)
		if t >= 1 and gd != null and not have.has(gd) and rules.econ.unmet_count(p, gd) + (1 if sup.get(gd, 0.0) == 0 else 0) > 0:
			v *= 0.5
		if f in ["free", "surge"]:
			v += 6
		if p.favoured.has(f) or f == p.unique:
			v += 0.5
		if f == "intrigue":
			v += 2 * int(p.plan == "subvert") + 0.5
		if v > bv:
			bv = v
			best = o
	return best


static func pick_card(rules: Rules, p: PlayerState, opts: Array):
	var best = opts[0]
	var bv := -INF
	for n in opts:
		var cd: Array = Content.table("CARDS")[n]
		var v := eff_value(rules, p, cd[1]) - float(cd[0]) * 0.5 + (0.5 if n in ["Informers", "Black Chamber"] and p.plan == "subvert" else 0.0)
		if v > bv:
			bv = v
			best = n
	return best


static func pick_war_measure(rules: Rules, p: PlayerState, offer: Array):
	var short := rules.econ.unmet_total(p)
	var sq := 0.0
	for g in p.front_short:
		sq += p.front_short[g]
	var best = null
	var bv := -INF
	for c in offer:
		var cd: Array = Content.table("CARDS")[c]
		var e: Dictionary = cd[1]
		var sub := {}
		for k in e:
			if not k in ["policy", "est2", "sullen", "seize", "stock", "sell_colony", "bonds", "ration", "rally"]:
				sub[k] = e[k]
		var v := eff_value(rules, p, sub)
		v += float(e.get("rally", 0)) * (1.0 if not rules.wars_of(p.pid).is_empty() else 0.0)
		if e.has("est2"):
			v += 0.6 * float(e["est2"][1])
		if e.has("seize"):
			v += min(4.0, short) * 0.8
		if e.has("ration"):
			var fd := rules.econ.food(p)
			if fd[0] < fd[1]:
				v += 2.5
		if e.has("stock"):
			v += 2
		if e.has("sell_colony"):
			v += 2.5 if p.gold < 6 else 0.5
		if e.has("sullen"):
			v -= 1.2
		if e.has("bonds"):
			v -= 2.0
		var pol = e.get("policy")
		if pol == "Nationalized Foundries":
			v += 1.5 + 2.0 * p.front_short.get("Steel", 0.0)
		if pol == "Conscription Act":
			v += 2.0 if p.focus == "war" else 0.5
		if pol == "Total War":
			v += (2.0 + sq * 2) if p.focus == "war" else -1.0
		v -= float(cd[0]) * 0.4
		if v > bv:
			bv = v
			best = c
	return best if bv > 0.8 else null


static func wonder_pick(rules: Rules, p: PlayerState) -> Array:
	var s := rules.s
	var cats := rules.categories(p)
	var best: Array = []
	var bv := -INF
	for w in s.wrow:
		var prog: float = s.wprog.get(w[0], {}).get(p.pid, 0.0)
		var v: float = prog / float(w[1]) + (0.5 if cats.has(w[2]) else 0.0)
		if v > bv:
			bv = v
			best = w
	return best


# ================================================================== growth
static func site_value(rules: Rules, p: PlayerState, rn: String) -> float:
	var r: Dictionary = rules.s.regions[rn]
	var gd: String = r["good"]
	var fd := rules.econ.food(p)
	var v := 0.0
	if gd != "":
		v += 0.6 + 0.4 * min(3.0, rules.econ.unmet_count(p, gd))
	if gd == "Grain" and fd[0] <= fd[1]:
		v += 1.0
	if gd == "Luxuries":
		v += 0.6
	if r["landmark"] != "":
		v += 1.5
	if not r["circle"].is_empty():
		v += 0.4
	return v


static func expand_choice(rules: Rules, p: PlayerState, r: Dictionary) -> Array:
	if p.expanded_this_turn >= int(rules.q["expand_per_turn"]) or r["cut_off"]:
		return []
	var ts := rules.expand_targets(r)
	var c := rules.expand_cost(p)
	if ts.is_empty() or c > p.works:
		return []
	var best: String = ts[0]
	var bv := -INF
	for t in ts:
		var sv := site_value(rules, p, t)
		if sv > bv:
			bv = sv
			best = t
	var n := rules.s.owned_names(p.pid).size()
	var v = 3.2 + 0.8 * int(p.focus in ["build", "explore"]) + bv - 0.08 * max(0, n - 8) - 0.15 * c
	return [best, v]


static func voyage_choice(rules: Rules, p: PlayerState, r: Dictionary) -> Array:
	var s := rules.s
	if r["seas"].is_empty() or p.sailed_this_turn or r["cut_off"]:
		return []
	if s.voyages.filter(func(v): return v["pid"] == p.pid).size() >= int(rules.q["voyage_inflight"]):
		return []
	if p.works < float(rules.q["voyage_works"]) or p.stock["Grain"] < float(rules.q["voyage_grain"]) + 0.5 or p.gold < float(rules.q["voyage_gold"]) + 1:
		return []
	var near_free := rules.adj_owned(p.pid).any(func(n): return rules.free_wild(n))
	var keen: bool = p.focus in ["explore", "trade"] or p.secondary.has("explore") or p.secondary.has("trade")
	var best := {}
	var bv := -INF
	for site in rules.voyage_sites(p, r):
		var rn: String = site["target"]
		var rich: bool = s.regions[rn]["far"] and s.regions[rn]["good"] != ""
		if near_free and not keen and not (rich and s.turn >= 3):
			continue
		var gold := rules.voyage_gold(int(site["d"]))
		if gold > p.gold - 1:
			continue
		var v = site_value(rules, p, rn) + 0.8 * min(1, int(site["nb"])) - 0.25 * int(site["d"]) + (0.6 if s.regions[rn]["far"] else 0.0) + (1.2 if rich else 0.0)
		if v > bv:
			bv = v
			best = site
	if best.is_empty():
		return []
	var n := s.owned_names(p.pid).size()
	var val = 3.5 + bv + (2.5 if p.focus == "explore" else 0.0) + (0.8 if p.focus == "trade" or p.secondary.has("explore") else 0.0) \
		- 0.08 * max(0, n - 8) - 0.2 * rules.voyage_gold(int(best["d"]))
	return [best, val]


# ================================================================== military
static func unit_cap(rules: Rules, p: PlayerState) -> Array:
	var units := 0
	for a in rules.mil.armies_of(p.pid):
		units += a["units"].size()
	var ucap: int = 4 + 3 * int(p.focus == "war" or p.secondary.has("war")) + 2 * int(not rules.wars_of(p.pid).is_empty()) + rules.s.turn / 3
	ucap += int(p.memory.get("extra_units", 0))
	var ff := 0.0
	for g in p.front_short:
		ff = max(ff, p.front_short[g])
	if ff > 0.05 or p.gold < 4:
		ucap = min(ucap, units)
	return [units, ucap]


static func muster_choice(rules: Rules, p: PlayerState, r: Dictionary) -> Array:
	var uc := unit_cap(rules, p)
	if uc[0] >= uc[1]:
		return []
	var w := W(p)
	var atwar := not rules.wars_of(p.pid).is_empty()
	var mil := rules.mil
	var pool: Array = ["Conscripts", "Grenadiers", "Artillery", "Jager", "Uhlans"]
	if Content.table("NATIONS").get(p.civ, {}).has("common"):
		pool = mil.available_units(p).filter(func(t): return t != "Levy")
	for u in Content.table("NATION_UNITS").get(p.civ, []):
		if Content.table("NATIONAL_LAND").has(u):
			pool.append(u)
	if p.perks.has("cavalry"):
		pool.append("Cuirassiers")
	var pw: Dictionary = Content.table("UNITS")
	var best: Array = []
	var bv := 0.3
	var has_army := not mil.armies_of(p.pid).is_empty()
	for t in pool:
		if not mil.available_units(p).has(t) or not mil.can_muster(p, r, t):
			continue
		var bas: Dictionary = mil.unit_def(t).get("mobil" if atwar else "garrison", {})
		var upkeep := 0.0
		var scarce := 0
		for g in bas:
			upkeep += float(bas[g]) / 10.0
			if g in ["Steel", "Fuel", "Luxuries"] and p.stock.get(g, 0.0) < 1.5:
				scarce += 1
		var a := mil.muster_target(p, r)
		var cost := mil.muster_cost(p, r, t)
		var v: float = float(pw.get(t, 3)) * 0.6 * w["unit"] * (1.6 if atwar else 1.0) - 0.3 * cost - 0.8 * upkeep - 1.5 * scarce \
			+ (1.0 if Content.table("NATION_UNITS").get(p.civ, []).has(t) else 0.0) + (0.8 if not a.is_empty() and atwar else 0.0) - (1.0 if a.is_empty() and has_army else 0.0)
		if v > bv:
			bv = v
			best = [t, v]
	return best


static func ship_choice(rules: Rules, p: PlayerState, r: Dictionary) -> Array:
	var s := rules.s
	var mil := rules.mil
	var have := {}
	var warships := 0
	for f in mil.fleets_of(p.pid):
		for sh in f["ships"]:
			have[sh["t"]] = have.get(sh["t"], 0) + 1
			if float(mil.ship_def(sh["t"])["guns"]) >= 0.9:
				warships += 1
	var war := not rules.wars_of(p.pid).is_empty()
	var sea_routes := p.routes.values().filter(func(m): return m == "sea").size()
	var home := mil.home_seas(p)
	var d := rules.sea_bfs(home.keys(), 3)
	var pirates_near := s.fleets.any(func(f): return f["owner"] == Military.PIRATE and d.has(f["sea"]))
	var need_war: int = 1 + sea_routes / 2 + (2 if pirates_near else 0) + (3 if war and p.focus == "war" else (1 if war else 0)) + int(p.focus == "trade") + rules.overseas(p).size() / 3
	need_war += int(p.memory.get("extra_ships", 0))
	if warships < need_war:
		var best := ""
		var bv := -INF
		for t in mil.available_ships(p):
			var st := mil.ship_def(t)
			if float(st["guns"]) < 0.9 or not mil.can_commission(p, r, t):
				continue
			var v: float = float(st["guns"]) * float(st["hull"]) / (mil.build_cost(t)[0] + 2)
			if v > bv:
				bv = v
				best = t
		if best != "":
			return [best, 4.0 + 1.5 * (need_war - warships) - 0.15 * mil.build_cost(best)[0]]
	if war and p.focus == "war" and have.get("Transport", 0) < 2 and warships >= 1 and mil.can_commission(p, r, "Transport"):
		return ["Transport", 1.5 - 0.45]
	return []


static func best_attack(rules: Rules, p: PlayerState, a: Dictionary) -> Array:
	var mil := rules.mil
	var s := rules.s
	var mine := power(a["units"])
	var best: Array = []
	var bv := -INF
	for n in mil.attack_targets(p, a):
		var tr: Dictionary = s.regions[n]
		var o: int = tr["owner"]
		if o >= 0 and not mil.at_war(p.pid, o):
			var allowed: bool = (p.focus == "war" or (p.secondary.has("war") and s.turn >= 6)) and rules.wars_of(p.pid).is_empty() and s.turn >= int(rules.q.get("war_open_turn", 4))
			if p.memory.has("war_target"):
				allowed = allowed or int(p.memory["war_target"]) == o
			if not allowed:
				continue
			if p.memory.has("war_target") and int(p.memory["war_target"]) != o and p.memory.get("strict_target", false):
				continue
		if o < 0 and tr["kind"] in ["kingdom", "militarist"] and p.focus != "war" and rules.wars_of(p.pid).is_empty() and s.turn < int(rules.q.get("neutral_open_turn", 99)):
			continue
		if o < 0 and tr["kind"] == "gp" and s.turn < 8:
			continue
		var h := mil.army_at(n)
		var du: Array = h["units"] if not h.is_empty() else mil.defenders(tr)
		var theirs := power(du) + 0.1
		var siege: bool = tr["imps"].has("City") or tr["imps"].has("Fort") or tr["kind"] == "capital" or tr["rtype"] in ["Fortress City", "Old Castle"]
		var ratio := mine / theirs
		var need := 1.5 - (0.3 if p.focus == "war" else 0.0) + (0.3 if p.focus != "war" else 0.0) - float(p.memory.get("boldness", 0.0))
		if ratio < need:
			continue
		var val: float = ratio + (3.0 if o >= 0 else 0.0) + tr["level"] + (2.0 if p.claims.has(n) else 0.0) + (4.0 if tr["kind"] == "capital" else 0.0) + min(2.0, rules.econ.unmet_count(p, tr["good"]))
		if val > bv:
			bv = val
			best = [n, ratio, siege]
	return best


static func extra_campaign(rules: Rules, p: PlayerState) -> void:
	var best: Array = []
	for a in rules.mil.armies_of(p.pid):
		var t := best_attack(rules, p, a)
		if not t.is_empty() and (best.is_empty() or t[1] > best[1]):
			best = [t[0], t[1], a]
	if not best.is_empty():
		rules.order(p, "extra_attack", best[2], best[0])


static func army_phase(rules: Rules, p: PlayerState) -> void:
	var mil := rules.mil
	var s := rules.s
	var ar := mil.armies_of(p.pid)
	var claimer := {}
	if rules.wars_of(p.pid).is_empty() and p.claim_t <= s.turn + 1 and not ar.is_empty():
		claimer = ar[0]
		for a in ar:
			if [not rules.free_wild(a["reg"]), a["units"].size(), a["reg"]] < [not rules.free_wild(claimer["reg"]), claimer["units"].size(), claimer["reg"]]:
				claimer = a
		if ar.size() == 1 and claimer["units"].size() > 6 and p.focus == "war":
			claimer = {}
	var ac := int(rules.q["attack_cost"])
	for a in ar:
		if a["units"].is_empty() or not mil.can_move(a):
			continue
		var t: Array = best_attack(rules, p, a) if mil.can_act(a) else []
		if not t.is_empty() and p.energy >= ac:
			var ratio: float = t[1]
			var siege: bool = t[2]
			var storm: bool = siege and ratio >= 1.5 and ratio < 2.4 and p.energy >= ac + 1 and p.focus == "war"
			if storm or not siege or ratio >= 2.2 - 0.3 * int(p.focus == "war"):
				rules.order(p, "attack", a, t[0], storm)
				continue
		if not rules.wars_of(p.pid).is_empty() and p.energy >= int(rules.q["raid_cost"]):
			var foes: Array = Array(s.regions[a["reg"]]["adj"]).filter(func(n): return s.regions[n]["owner"] >= 0 and rules.at_war(p.pid, s.regions[n]["owner"]))
			var fd := rules.econ.food(p)
			var hungry: bool = p.front_short.get("Grain", 0.0) > 0 or fd[0] <= fd[1]
			if not foes.is_empty() and hungry and a["units"].size() <= 8:
				foes.sort_custom(func(x, y): return [s.regions[x]["level"], x] > [s.regions[y]["level"], y])
				if rules.order(p, "raid", a, foes[0]):
					continue
		if (p.focus == "war" or not rules.wars_of(p.pid).is_empty()) and p.energy >= ac + 1 and t.is_empty():
			var mine := power(a["units"])
			var landed := false
			for rn in mil.landing_targets(p, a):
				var h := mil.army_at(rn)
				var du: Array = h["units"] if not h.is_empty() else mil.defenders(s.regions[rn])
				if mine / (power(du) + 0.1) >= 2.0:
					rules.order(p, "attack", a, rn, false, true)
					landed = true
					break
			if landed:
				continue
		if rules.ter.on() and not rules.wars_of(p.pid).is_empty() and p.focus != "war":
			if defend_move(rules, p, a, ar):
				continue
		if a == claimer:
			var st := claim_step(rules, p, a)
			if st == "stay":
				continue
			if st != "":
				rules.order(p, "move", a, st)
				continue
		if p.focus == "war" or p.secondary.has("war") or not rules.wars_of(p.pid).is_empty() or p.memory.has("war_target"):
			if rules.ter.on():
				for _i in 6:
					var st2 := march_step(rules, p, a)
					if st2 == "" or not rules.order(p, "move", a, st2) or a["mp"] <= 0.0:
						break
				# still has legs and a target in reach: attack this turn
				if a["mp"] >= 1.0 and mil.can_act(a):
					var t2 := best_attack(rules, p, a)
					if not t2.is_empty() and p.energy >= ac and (not t2[2] or t2[1] >= 2.2 - 0.3 * int(p.focus == "war")):
						rules.order(p, "attack", a, t2[0], false)
						s.stat("march_attacks")
			else:
				var step := march_step(rules, p, a)
				if step != "":
					rules.order(p, "move", a, step)


static func claim_step(rules: Rules, p: PlayerState, a: Dictionary) -> String:
	var start: String = a["reg"]
	if rules.free_wild(start):
		return "stay"
	var prev := {start: ""}
	var fr: Array = [start]
	for i in 4:
		var nx: Array = []
		for x in fr:
			for n in rules.s.regions[x]["adj"]:
				if prev.has(n) or not (rules.s.regions[n]["owner"] == p.pid or rules.free_wild(n)):
					continue
				prev[n] = x
				if rules.free_wild(n):
					var cur: String = n
					while prev[cur] != start:
						cur = prev[cur]
					return cur if rules.mil.move_targets(a).has(cur) else ""
				nx.append(n)
		fr = nx
	return ""


static func is_target(rules: Rules, p: PlayerState, n: String) -> bool:
	var r: Dictionary = rules.s.regions[n]
	var o: int = r["owner"]
	if o >= 0 and o != p.pid:
		if rules.at_war(p.pid, o):
			return true
		if p.memory.has("war_target"):
			return int(p.memory["war_target"]) == o and not rules.mil.truce(p.pid, o)
		return p.focus == "war" and rules.s.turn >= 4 and not rules.mil.truce(p.pid, o)
	return o < 0 and r["kind"] in ["lordship", "kingdom", "militarist"] and p.focus == "war"


static func _adj(rules: Rules, n: String) -> PackedStringArray:
	var r: Dictionary = rules.s.regions[n]
	return r.get("padj", r["adj"]) if rules.ter.on() else r["adj"]


static func march_step(rules: Rules, p: PlayerState, a: Dictionary) -> String:
	var s := rules.s
	var start: String = a["reg"]
	for n in _adj(rules, start):
		if is_target(rules, p, n):
			return ""
	var prev := {start: ""}
	var fr: Array = [start]
	while not fr.is_empty():
		var nx: Array = []
		for x in fr:
			for n in _adj(rules, x):
				if prev.has(n):
					continue
				prev[n] = x
				if is_target(rules, p, n):
					var cur: String = x
					if cur == start:
						return ""
					while prev[cur] != start:
						cur = prev[cur]
					return cur if rules.mil.move_targets(a).has(cur) else ""
				if s.regions[n]["owner"] == p.pid or rules.free_wild(n):
					nx.append(n)
		fr = nx
	return ""


## How exposed each of our holdings is: enemy armies next door, its value, and whether its border with the
## enemy is a river or pass line (cheap to hold, so worth standing on).
static func threat_map(rules: Rules, p: PlayerState) -> Dictionary:
	var s := rules.s
	var foes: Array = s.armies.filter(func(b): return b["owner"] >= 0 and b["owner"] != p.pid and rules.at_war(p.pid, b["owner"]) and not b["units"].is_empty())
	var out := {}
	for r in s.owned(p.pid):
		var adj := _adj(rules, r["name"])
		var pw := 0.0
		for b in foes:
			if adj.has(b["reg"]):
				pw += power(b["units"])
		var hostile: Array = Array(adj).filter(func(n): return s.regions[n]["owner"] >= 0 and s.regions[n]["owner"] != p.pid and rules.at_war(p.pid, s.regions[n]["owner"]))
		if pw <= 0.0 and hostile.is_empty():
			continue
		var line := 0.0
		for t in r["terr"]:
			for u in s.T[t]["adj"]:
				if hostile.has(s.T[u]["h"]):
					var e := Terrain.ekey(t, u)
					if s.rivers.has(e) or s.passes.has(e):
						line += 0.5
		out[r["name"]] = pw + 2.0 * r["level"] + (4.0 if r["kind"] == "capital" else 0.0) + minf(2.0, line) + (1.0 if not hostile.is_empty() else 0.0)
	return out


## At war and not the attacker: stand where the threat is, preferring river lines and passes.
static func defend_move(rules: Rules, p: PlayerState, a: Dictionary, ar: Array) -> bool:
	var tm := threat_map(rules, p)
	if tm.is_empty():
		return false
	var held := {}
	for b in ar:
		if b != a:
			held[b["reg"]] = held.get(b["reg"], 0) + 1
	var score := func(n: String) -> float: return tm.get(n, 0.0) - 3.0 * held.get(n, 0)
	var names: Array = tm.keys()
	names.sort()
	var best: String = names[0]
	for n in names:
		if score.call(n) > score.call(best):
			best = n
	if best == a["reg"] or score.call(best) <= score.call(a["reg"]) + 1.0:
		return false
	for _i in 6:
		var step := route_step(rules, p, a, best)
		if step == "" or not rules.order(p, "move", a, step):
			break
		rules.s.stat("defend_moves")
		if a["reg"] == best or a["mp"] <= 0.0:
			break
	return true


## Next holding on the passable path through our own land toward dest.
static func route_step(rules: Rules, p: PlayerState, a: Dictionary, dest: String) -> String:
	var s := rules.s
	var start: String = a["reg"]
	if start == dest:
		return ""
	var prev := {start: ""}
	var fr: Array = [start]
	while not fr.is_empty():
		var nx: Array = []
		for x in fr:
			for n in _adj(rules, x):
				if prev.has(n) or s.regions[n]["owner"] != p.pid:
					continue
				prev[n] = x
				if n == dest:
					var cur: String = n
					while prev[cur] != start:
						cur = prev[cur]
					return cur
				nx.append(n)
		fr = nx
	return ""


static func fleet_phase(rules: Rules, p: PlayerState) -> void:
	var mil := rules.mil
	var s := rules.s
	for f in mil.fleets_of(p.pid):
		if not mil.fleet_can_act(f):
			continue
		var mine := mil.fleet_strength(f)
		if mine <= 0:
			continue
		var fought := false
		for t in mil.naval_targets(f):
			var need: float = 1.0 if t["owner"] == Military.PIRATE else 1.2
			if t["owner"] >= 0 and not mil.at_war(p.pid, t["owner"]):
				continue
			if mine >= need * mil.fleet_strength(t):
				rules.order(p, "fight", f, t)
				fought = true
				break
		if fought:
			continue
		var d := rules.sea_bfs([f["sea"]], 4)
		var goal := ""
		var gv := -99.0
		for g in s.fleets:
			if g["ships"].is_empty() or not d.has(g["sea"]) or g == f:
				continue
			var hostile: bool = g["owner"] == Military.PIRATE or mil.at_war(p.pid, g["owner"])
			if hostile and mine >= 1.1 * mil.fleet_strength(g):
				var v: float = 3.0 - d[g["sea"]] + (1.0 if g["owner"] == Military.PIRATE else 2.0)
				if v > gv:
					gv = v
					goal = g["sea"]
		if goal == "" and not rules.wars_of(p.pid).is_empty():
			for e in rules.wars_of(p.pid):
				for sz in mil.port_seas(s.players[e]):
					if d.has(sz) and 2.0 - d[sz] * 0.3 > gv:
						gv = 2.0 - d[sz] * 0.3
						goal = sz
		if goal == "":
			var busy := {}
			for rn in rules.overseas(p):
				for sz in s.regions[rn]["seas"]:
					busy[sz] = busy.get(sz, 0.0) + 1.0
			for rn in p.routes:
				if p.routes[rn] == "sea":
					for sz in s.regions[rn]["seas"]:
						busy[sz] = busy.get(sz, 0.0) + 1.0
			for sz in busy:
				if d.has(sz) and busy[sz] - d[sz] * 0.3 > gv:
					gv = busy[sz] - d[sz] * 0.3
					goal = sz
		if goal != "" and goal != f["sea"]:
			var step := sea_step(rules, f["sea"], goal)
			if step != "":
				rules.order(p, "sail", f, step)


static func sea_step(rules: Rules, start: String, goal: String) -> String:
	var prev := {start: ""}
	var fr: Array = [start]
	while not fr.is_empty():
		var nx: Array = []
		for x in fr:
			for n in rules.s.seas[x]["adj"]:
				if prev.has(n):
					continue
				prev[n] = x
				if n == goal:
					var cur: String = n
					while prev[cur] != start:
						cur = prev[cur]
					return cur
				nx.append(n)
		fr = nx
	return ""


# ================================================================== magic and the end of the round
static func magic_turn(rules: Rules, p: PlayerState, phase: String) -> void:
	var s := rules.s
	var mg := rules.mg
	var circ := mg.circles_of(p)
	if circ.is_empty():
		return
	for r in s.owned(p.pid):
		if r["landmark"] == "The Geometric Sealed Door" and not r.get("opened", false) and p.mages >= mg.door_cost(p):
			rules.order(p, "door", r)
	var pref: Array = {"war": ["warcraft", "ward", "raise", "hex", "ballistics", "blast", "assassinate"], "trade": ["foresee", "storm", "transmute"],
		"build": ["labour", "lecture", "transmute", "harvest"], "explore": ["vision", "lecture", "harvest"]}.get(p.focus, [])
	if phase == "pre":
		circ = circ.filter(func(r): return Magic.MIL_RITES.has(r["circle"]["rite"]))
	if circ.is_empty():
		return
	var issues := rules.issue_count(p)
	var atwar := not rules.wars_of(p.pid).is_empty()
	var fd := rules.econ.food(p)
	var val := func(r: Dictionary) -> float:
		var k: String = r["circle"]["rite"]
		var v: float = 2.0 + (2.0 if pref.has(k) else 0.0)
		if k == "cure":
			v += min(3, issues)
		if k == "harvest" and fd[0] <= fd[1]:
			v += 3
		if k in ["warcraft", "ward", "raise", "hex", "ballistics", "blast"] and not atwar and p.focus != "war":
			v -= 1.5
		if k in ["ballistics", "blast"] and not atwar:
			v -= 1
		if k == "mindtake" and p.plan == "subvert":
			v += 2
		if k in ["smuggle", "foresee"] and p.focus == "trade":
			v += 1
		if k == "glamour":
			v += s.owned(p.pid).filter(func(x): return x["restless"] or x["unrest"]).size()
		return v - s.turb / 15.0
	while p.mages >= 2:
		var best: Dictionary = circ[0]
		for r in circ:
			if val.call(r) > val.call(best):
				best = r
		if val.call(best) <= 0.5:
			break
		if not rules.order(p, "rite", best):
			break


static func demand_ok(rules: Rules, p: PlayerState, r: Dictionary) -> bool:
	var atwar := not rules.wars_of(p.pid).is_empty()
	var issues := rules.issue_count(p)
	match r["circle"]["demand"]:
		"gold_renown":
			return p.gold >= 8 and p.renown >= 1
		"tithe":
			return p.gold >= 7
		"morale":
			return not atwar
		"wild":
			return r["level"] <= 2 and p.focus != "build"
		"curse", "fey":
			return issues <= 2
		"luxury":
			return p.stock["Luxuries"] >= 3
		"renown":
			return p.renown >= 3
		"sacrifice":
			var n := 0
			for a in rules.mil.armies_of(p.pid):
				n += a["units"].size()
			return n >= 5
		"unrest":
			return not atwar
		"contract":
			return p.gold >= 9
		"bribe":
			return p.gold >= 5
	return false


static func end_of_round(rules: Rules, p: PlayerState) -> void:
	var s := rules.s
	var circles := rules.mg.circles_of(p, false)
	circles.sort_custom(func(a, b): return [-a["circle"]["favour"], -a["circle"]["size"], a["name"]] < [-b["circle"]["favour"], -b["circle"]["size"], b["name"]])
	for r in circles:
		if r["circle"]["favour"] >= 2:
			continue
		if demand_ok(rules, p, r) and rules.order(p, "court", r):
			break
	while p.renown >= 3:
		var has_issue := (p.deck + p.discard).any(func(c): return c.begins_with("I:"))
		if has_issue:
			if not rules.order(p, "renown_cure"):
				break
		elif p.renown >= 6 and not p.estates.is_empty():
			var low: String = p.estates[0]
			for e in p.estates:
				if p.est.get(e, 0.0) < p.est.get(low, 0.0):
					low = e
			rules.order(p, "renown_estate", low)
		else:
			break
	var atwar := not rules.wars_of(p.pid).is_empty()
	if atwar and p.mob == 0 and p.gold >= 4:
		rules.order(p, "callup")
	if p.gold >= 14 and (p.focus == "war" or atwar):
		rules.order(p, "merc", "Conscripts")
	if p.gold >= 10 and not s.wrow.is_empty() and not (p.focus == "war" or atwar):
		var wd := wonder_pick(rules, p)
		var amt := int(p.gold - 6) / 3
		rules.order(p, "fund", wd, amt)
	if p.gold >= float(rules.q["contract_at"]):
		var cands: Array = s.owned(p.pid).filter(func(r): return r["level"] < 3 and rules.dev_ok(p, r))
		if not cands.is_empty():
			cands.sort_custom(func(a, b): return [a["level"], a["name"]] > [b["level"], b["name"]])
			rules.order(p, "contract", cands[0])
	var want: int = 5 if p.plan == "subvert" else (1 if atwar else 0)
	var k := 0
	while p.spies < want and p.gold >= 7 and k < 2:
		if not rules.order(p, "spy"):
			break
		k += 1
