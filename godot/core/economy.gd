## The goods ledger, trade routes, the world market, warehousing, concessions and wonders
## (port of the economic parts of v8/game.py and navy.py).
class_name Economy
extends RefCounted

const CLASS := {"Provisions": ["Grain"], "Supplies": ["Grain", "Steel"]}

var s: GameState
var rules: Rules


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


# ------------------------------------------------------------------ income and demand
func income(p: PlayerState, track_loss: bool = false) -> Dictionary:
	var inc := {"Grain": 3.0, "Steel": 0.0, "Fuel": 0.0, "Luxuries": 0.0}
	var ENH: Dictionary = Content.table("ENH")
	var lost := 0.0
	for r in s.owned(p.pid):
		if r["unrest"] or r["cut_off"]:
			continue
		var lf := rules.link(p, r["name"])
		if lf <= 0:
			continue
		var pre := inc.duplicate()
		var gd: String = r["good"]
		if gd != "" and r["kind"] != "capital":
			var base: float = r["level"] if gd == "Grain" else 1 + int(r["level"] >= 3) + int(r["imps"].has("City"))
			if r["rtype"] == "Oil Seep" and r["level"] < 2:
				base = 0
			inc[gd] += (base + (1 if p.perks.has("foundry_supply") and r["tag"] == "Industrial" else 0) + (float(rules.q["colonial_bonus"]) if r["far"] else 0.0)) * rules.tm.yield_share(r)
			if rules.ter.on() and rules.ter.on_river(r):
				inc[gd] += float(rules.q.get("river_goods", 0.25)) * rules.tm.yield_share(r)
			for i in r["enh"].size():
				var e = ENH[r["enh"][i][0]][r["enh"][i][1]]
				if e != null and not r["dormant"].has(i):
					inc[gd] += float(e.get("output", 0))
		if r["level"] >= 2:
			for i in r["enh"].size():
				var e2 = ENH[r["enh"][i][0]][r["enh"][i][1]]
				if e2 != null and not r["dormant"].has(i):
					inc["Luxuries"] += float(e2.get("lux", 0))
		if rules.ter.on() and rules.ter.on_river(r):
			inc["Grain"] += float(rules.q.get("river_food", 0.5)) * rules.tm.yield_share(r)
		if p.policies.has("Nationalized Foundries") and r["tag"] == "Industrial":
			inc["Steel"] += 0.5
		if lf < 1:
			for g in inc:
				if inc[g] > pre[g]:
					lost += (inc[g] - pre[g]) * (1 - lf)
					inc[g] = pre[g] + (inc[g] - pre[g]) * lf
	for rn in p.routes:
		var g2: String = s.regions[rn]["good"]
		if g2 != "" and not rules.route_cut(p, rn):
			inc[g2] += float(p.route_f.get(rn, 1.0))
	if p.wonders.has("Philosopher's Foundry"):
		inc["Steel"] += 2
		inc["Fuel"] += 2
	if track_loss:
		s.stat("overseas_lost", lost)
	return inc


## Passive demand: [category, source, good, amount, ref]. The front is one category.
func demand(p: PlayerState) -> Array:
	var own := s.owned(p.pid)
	var items: Array = []
	var front := rules.mil.front_demand(p)
	var fk: Array = front.keys()
	fk.sort()
	for g in fk:
		if front[g] > 0:
			items.append(["front", "Armies and fleets", g, front[g], null])
	var popf := 0.0
	for r in own:
		popf += r["level"] * rules.ship_mult(p, r["name"])
	var pop := ceilf(popf / float(rules.q["food_per"]) - 0.000001)
	if p.ration_until == s.turn:
		pop = ceilf(pop / 2.0)
	items.append(["people", "Population", "Grain", pop, null])
	var suspend: bool = p.policies.has("Total War") and not rules.wars_of(p.pid).is_empty()
	var srt := own.duplicate()
	srt.sort_custom(func(a, b): return [-a["level"], a["name"]] < [-b["level"], b["name"]])
	if not suspend:
		for r in srt:
			var w := wants(r)
			var sm := rules.ship_mult(p, r["name"])
			for gd in w[0]:
				items.append(["regions", r["name"] + " improvements", gd, sm, [r["name"], -1]])
			for pair in w[1]:
				items.append(["regions", r["name"] + " enhancements", pair[1], sm, [r["name"], pair[0]]])
			if r["imps"].has("City"):
				items.append(["regions", r["name"] + " court", "Luxuries", 0.5 * sm, [r["name"], -1]])
	return items


## [improvement goods], [[enhancement index, good]]; stores the enhancement groups sharing one shipment.
func wants(r: Dictionary) -> Array:
	var IW: Dictionary = Content.table("IMP_WANT")
	var EI: Dictionary = Content.table("ENH_INPUT")
	var imp: Array = []
	var imps: Array = r["imps"].duplicate()
	imps.sort()
	for i in imps:
		if IW.has(i):
			imp.append(IW[i])
	if r["rail"]:
		imp.append("Fuel")
	var enh: Array = []
	var seen := {}
	for i in r["enh"].size():
		var f: String = r["enh"][i][0]
		var t: int = int(r["enh"][i][1])
		var gd = EI.get(f)
		if t >= 1 and gd != null:
			if seen.has(gd):
				seen[gd].append(i)
			else:
				seen[gd] = [i]
				enh.append([i, gd])
	r["_enh_groups"] = seen
	return [imp, enh]


func draw_goods(p: PlayerState, key: String, n: float, led: Dictionary, cat: String) -> float:
	if key == "Gold":
		var k: float = min(n, max(0.0, p.gold))
		p.gold -= k
		n -= k
		_log(led, "Gold", cat, k)
		if n > 0.000001:
			_log(led, "Gold", cat + " (short)", n)
			return n
		return 0.0
	for gd in CLASS.get(key, [key]):
		var k2: float = min(n, p.stock.get(gd, 0.0))
		p.stock[gd] = p.stock.get(gd, 0.0) - k2
		n -= k2
		_log(led, gd, cat, k2)
		if n <= 0.000001:
			return 0.0
	_log(led, CLASS.get(key, [key])[0], cat + " (short)", n)
	return n


func _log(led: Dictionary, gd: String, cat: String, k: float) -> void:
	if k <= 0:
		return
	if not led.has(gd):
		led[gd] = {}
	led[gd][cat] = led[gd].get(cat, 0.0) + k


func priority(p: PlayerState) -> Array:
	if p.focus == "war" or not rules.wars_of(p.pid).is_empty():
		return ["front", "people", "regions", "colonies"]
	if p.focus == "explore":
		return ["people", "colonies", "regions", "front"]
	return ["people", "regions", "front", "colonies"]


func economy_round(p: PlayerState) -> void:
	var own := s.owned(p.pid)
	refresh_routes(p)
	var inc := income(p, true)
	for g in inc:
		p.stock[g] = p.stock.get(g, 0.0) + inc[g]
	var items := demand(p)
	var order: Array = p.ledger.get("order_pref", priority(p)) if not p.is_cpu else priority(p)
	items.sort_custom(func(a, b): return order.find(a[0]) < order.find(b[0]))
	var short := {}
	var led := {}
	var front_need := {}
	var front_short := {}
	for r in own:
		r["dormant"] = {}
		r["content"] = true
	for it in items:
		var cat: String = it[0]
		var key: String = it[2]
		var amt: float = it[3]
		var sh := draw_goods(p, key, amt, led, cat)
		if cat == "front":
			front_need[key] = front_need.get(key, 0.0) + amt
		if sh > 0 and p.subs > 0:
			var u: float = min(sh, float(p.subs))
			p.subs -= int(ceil(u))
			sh -= u
		if sh <= 0:
			continue
		short[cat] = short.get(cat, 0.0) + sh
		s.stat("short_" + cat, sh)
		if cat == "front":
			front_short[key] = front_short.get(key, 0.0) + sh
		elif cat == "regions":
			var r: Dictionary = s.regions[it[4][0]]
			if it[4][1] < 0:
				r["content"] = false
			else:
				for i in r.get("_enh_groups", {}).get(key, [it[4][1]]):
					r["dormant"][i] = true
	if short.get("people", 0.0) > 0:
		s.stat("hungry")
		if short["people"] >= 2:
			rules.add_issue(p, "Bread Riots")
		if short["people"] >= 4:
			var cand: Array = own.filter(func(r): return r["kind"] != "capital" and not r["unrest"])
			cand.sort_custom(func(a, b): return [a["level"], a["name"]] < [b["level"], b["name"]])
			if not cand.is_empty():
				rules.set_unrest(cand[0], true)
	rules.mil.apply_front_shortage(p, front_need, front_short)
	var keep_pref = p.ledger.get("order_pref")
	p.ledger = {"income": inc, "demand": led, "short": short, "stock": p.stock.duplicate(), "order": order, "front_need": front_need, "front_short": front_short}
	if keep_pref != null:
		p.ledger["order_pref"] = keep_pref
	p.subs = 0
	# leanings strain loyalty in wartime
	for r in own:
		var ln = r["lean"]
		if ln == null:
			continue
		if ln is int and rules.at_war(p.pid, ln):
			s.dadd(r["name"], ln, 0.4)
			if not r["restless"] and s.rng.randf() < 0.2:
				r["restless"] = true
		elif ln is String and s.get_rel(p.pid, ln) <= 2 and not r["restless"] and s.rng.randf() < 0.2:
			r["restless"] = true


func food(p: PlayerState) -> Array:
	var inc := income(p)
	var sup: float = inc["Grain"] + p.stock.get("Grain", 0.0)
	var dem := 0.0
	for it in demand(p):
		if it[2] == "Grain" and it[0] == "people":
			dem += it[3]
	return [sup, dem]


func upkeep(p: PlayerState) -> void:
	var own := s.owned(p.pid)
	var cats := rules.categories(p)
	var x: int = max(0, own.size() - 4)
	var admin: float = (float(rules.q["admin"]) * x + float(rules.q["admin_sq"]) * x * x) * (0.75 if cats.has("Luxuries") else 1.0)
	if p.gold >= admin:
		p.gold -= admin
	else:
		p.gold = 0.0
		s.stat("admin_unpaid")
		var cand: Array = own.filter(func(r): return r["kind"] != "capital" and not r["unrest"])
		cand.sort_custom(func(a, b): return [a["conq"] >= 0, -a["level"], a["name"]] > [b["conq"] >= 0, -b["level"], b["name"]])
		if not cand.is_empty():
			rules.set_unrest(cand[0], true)
	overseas_upkeep(p)


func overseas_upkeep(p: PlayerState) -> void:
	var os := rules.overseas(p)
	for r in s.owned(p.pid):
		if not os.has(r["name"]):
			r["cut_off"] = false
	if os.is_empty():
		return
	var cost_r: float = rules.q["overseas_gold"]
	var cl := rules.clusters(p)
	s.stat("overseas_rounds", os.size())
	var need: float = cost_r * os.size() + float(rules.q["cluster_gold"]) * cl
	var paid := os.size()
	if p.gold >= need:
		p.gold -= need
	else:
		var avail: float = max(0.0, p.gold - float(rules.q["cluster_gold"]) * cl)
		paid = int(avail / cost_r)
		p.gold = max(0.0, p.gold - float(rules.q["cluster_gold"]) * cl - paid * cost_r)
	var names: Array = os.keys()
	names.sort_custom(func(a, b): return [int(os[a]) < 0, int(os[a]), -s.regions[a]["level"], a] < [int(os[b]) < 0, int(os[b]), -s.regions[b]["level"], b])
	for i in names.size():
		var r: Dictionary = s.regions[names[i]]
		r["cut_off"] = int(os[names[i]]) < 0 or i >= paid
		if r["cut_off"]:
			s.stat("colony_cut_off")
			s.stat("cut_unsafe" if int(os[names[i]]) < 0 else "cut_unpaid")
			if not r["restless"] and s.rng.randf() < 0.25:
				r["restless"] = true


func unmet_total(p: PlayerState) -> float:
	var inc := income(p)
	var need := {}
	for it in demand(p):
		if it[0] == "regions":
			need[it[2]] = need.get(it[2], 0.0) + it[3]
	var t := 0.0
	for k in need:
		t += max(0.0, need[k] - inc.get(k, 0.0) - p.stock.get(k, 0.0))
	return t


func unmet_count(p: PlayerState, gd: String) -> float:
	if gd == "":
		return 0.0
	var inc := income(p)
	var need := 0.0
	for pt in p.petitions:
		if pt["kind"] == "deliver" and pt["good"] == gd:
			need += pt["need"]
	for it in demand(p):
		if it[2] == gd or CLASS.get(it[2], []).has(gd):
			need += it[3]
	return max(0.0, need - inc.get(gd, 0.0) - p.stock.get(gd, 0.0))


func concession_vp(p: PlayerState) -> void:
	for t in p.conc_t.keys():
		if s.turn - int(p.conc_t[t]) >= 4 and s.regions[t]["owner"] != p.pid and p.conc_vp < int(rules.q["conc_cap"]):
			rules.vp(p, "Concessions", 1)
			p.conc_vp += 1
			p.conc_t.erase(t)


# ------------------------------------------------------------------ trade routes
func route_slots(p: PlayerState) -> int:
	var ports := s.owned(p.pid).filter(func(r): return r["imps"].has("Port")).size()
	var merc := s.owned(p.pid).filter(func(r): return r["tag"] in ["Mercantile", "Maritime"]).size()
	var v := 2 + (ports + merc) / 3 + int(p.perks.has("route_slot")) + int(p.t("Merchants") >= 2) + p.extra_slots
	v += 1 if p.t("Admiralty") >= 3 else 0
	v += 1 if p.wonders.has("Sky Lighthouse") else 0
	return min(7, v)


func open_route(p: PlayerState) -> bool:
	if p.routes.size() >= route_slots(p):
		return false
	var mine := {}
	for n in s.owned_names(p.pid):
		mine[n] = true
	var seas := {}
	for n in mine:
		for sz in s.regions[n]["seas"]:
			seas[sz] = true
	var reach := {}
	var frontier: Array = mine.keys()
	var rails := s.owned(p.pid).filter(func(r): return r["rail"]).size()
	for i in 3 + 2 * int(p.perks.has("caravans")) + rails / 2:
		var nxt := {}
		for x in frontier:
			for n in s.regions[x]["adj"]:
				nxt[n] = true
		for n in nxt:
			reach[n] = true
		frontier = nxt.keys()
	var cats := rules.categories(p)
	var fd := food(p)
	var best := []
	var bv := -1.0
	var C: Dictionary = Content.table("CATEGORY")
	for rn in s.region_names:
		var r: Dictionary = s.regions[rn]
		var o: int = r["owner"]
		if p.routes.has(rn) or mine.has(rn) or r["good"] == "":
			continue
		if o >= 0 and (o == p.pid or rules.at_war(p.pid, o)):
			continue
		if o < 0 and not r["kind"] in ["kingdom", "militarist", "gp"]:
			continue
		var sea := false
		for sz in r["seas"]:
			if seas.has(sz):
				sea = true
		if reach.has(rn) or sea:
			var nc := 0
			for c in C[r["good"]]:
				if not cats.has(c):
					nc += 1
			if C[r["good"]].has("Provisions") and fd[0] < fd[1] + 1:
				nc += 1
			var v: float = nc * 2 + min(3.0, unmet_count(p, r["good"])) * 1.5 + float(s.price[r["good"]]) / 3.0 + (1.0 if sea else 0.0) + s.rng.randf() * 0.1
			if v > bv:
				bv = v
				best = [rn, "sea" if sea and not reach.has(rn) else "land"]
	if best.is_empty():
		return false
	p.routes[best[0]] = best[1]
	s.stat("routes_opened")
	s.epoch += 1
	var n := p.routes.size()
	if n in [3, 5, 7] and not p.trade_ms.has(n):
		p.trade_ms[n] = true
		rules.vp(p, "Trade network", 1)
	rules.est_add(p, "Merchants", 1)
	rules.est_add(p, "Admiralty", 0.5 if best[1] == "sea" else 0.0)
	var newc := 0
	for c in imports(p):
		if not p.imports_seen.has(c):
			p.imports_seen[c] = true
			newc += 1
	var k: int = min(newc, int(rules.q["import_vp_cap"]) - p.import_vp)
	if k > 0:
		rules.vp(p, "Imports", k)
		p.import_vp += k
	s.emit("route", {"pid": p.pid, "text": "%s opens a %s route to %s" % [p.civ, best[1], best[0]]})
	return true


func imports(p: PlayerState) -> Dictionary:
	return rules.imports(p)


func route_income(p: PlayerState) -> void:
	var inc := 0.0
	for rn in p.routes:
		var f_: float = p.route_f.get(rn, 1.0)
		var g: String = s.regions[rn]["good"]
		inc += f_ * (0.5 + float(s.price.get(g, 3)) / 4.0 + (1.0 if p.routes[rn] == "sea" and (p.perks.has("sea_yield") or p.perks.has("navy")) else 0.0))
		var o: int = s.regions[rn]["owner"]
		if o >= 0 and o != p.pid:
			s.players[o].gold = min(float(rules.q["gold_cap"]), s.players[o].gold + 0.5)
			s.dadd(rn, p.pid, 0.3)
	var yb := 0.0
	var ENH: Dictionary = Content.table("ENH")
	for r in s.owned(p.pid):
		for e in r["enh"]:
			var eff = ENH[e[0]][e[1]]
			if eff != null:
				yb += float(eff.get("route_yield", 0))
	inc += min(yb, 2.0 * p.routes.size())
	inc += p.concessions.filter(func(c): return s.regions[c]["owner"] != p.pid).size()
	if p.t("Merchants") >= 3:
		inc += p.routes.size()
	if p.perks.has("silver"):
		inc += 2
	if p.perks.has("neutrality") and rules.wars_of(p.pid).is_empty():
		inc += 1
	if p.perks.has("ind_levelup"):
		inc += 0.5 * s.owned(p.pid).filter(func(r): return r["tag"] == "Industrial" and r["level"] >= 2).size()
	p.gold = min(float(rules.q["gold_cap"]), p.gold + inc)
	s.stat("route_gold", inc)


func refresh_routes(p: PlayerState) -> void:
	p.route_f = {}
	var any_sea := false
	var all_zero := true
	for rn in p.routes:
		var f := route_factor(p, rn, p.routes[rn])
		p.route_f[rn] = f
		if p.routes[rn] == "sea":
			any_sea = true
			if f > 0:
				all_zero = false
	p.blockaded = any_sea and all_zero
	if p.blockaded:
		s.stat("blockaded_rounds")


func route_factor(p: PlayerState, rn: String, mode: String) -> float:
	var base := -1
	var now := -1
	if mode == "sea":
		base = sea_path(p, rn, {})
		if base < 0:
			return 1.0
		now = sea_path(p, rn, rules.mil.unsafe_seas(p))
	else:
		base = land_path(p, rn, {})
		if base < 0:
			return 1.0
		now = land_path(p, rn, rules.mil.unsafe_regions(p))
	if now < 0:
		s.stat("route_blocked")
		return 0.0
	if now > base:
		s.stat("route_rerouted")
	var f: float = max(0.25, 1.0 - 0.15 * (now - base))
	if mode == "sea":
		var sk := rules.mil.pirate_skim(p, rn)
		f *= 1.0 - sk
		s.stat("pirate_skim", sk)
	return f


func land_path(p: PlayerState, rn: String, avoid: Dictionary) -> int:
	var own := {}
	for n in s.owned_names(p.pid):
		own[n] = true
	if own.has(rn):
		return 0
	var seen := own.duplicate()
	var fr: Array = own.keys()
	for d in range(1, 7):
		var nx: Array = []
		for x in fr:
			for n in s.regions[x]["adj"]:
				if seen.has(n) or (avoid.has(n) and n != rn):
					continue
				if n == rn:
					return d
				seen[n] = true
				nx.append(n)
		fr = nx
	return -1


func sea_path(p: PlayerState, rn: String, avoid: Dictionary) -> int:
	var starts: Array = rules.mil.port_seas(p).filter(func(x): return not avoid.has(x))
	if starts.is_empty():
		return -1
	var d := rules.sea_bfs(starts, 12, avoid)
	var best := -1
	for sz in s.regions[rn]["seas"]:
		if d.has(sz) and (best < 0 or int(d[sz]) < best):
			best = int(d[sz])
	return best


# ------------------------------------------------------------------ the world market
func do_sell(p: PlayerState, r: Dictionary, mult: int = 1) -> void:
	p.export_bonus += 1 + int(r["level"] >= 3) + int(mult >= 2)
	s.stat("sales")
	rules.est_add(p, "Merchants", 0.3)


func export_capacity(p: PlayerState) -> int:
	var cap := 0.0
	for rn in p.routes:
		cap += float(p.route_f.get(rn, 1.0))
	var c := int(cap + 0.5) + p.export_bonus
	if p.t("Merchants") >= 3:
		c += 2
	if p.perks.has("silver"):
		c += 1
	return c


func market_clear() -> void:
	var offered := {}
	var wanted := {}
	var PRICE: Dictionary = Content.table("PRICE")
	for p in s.players:
		for gd in p.orders:
			offered[gd] = offered.get(gd, 0.0) + p.orders[gd]
		if not p.ledger.is_empty():
			var wgt := 0.5 + 0.25 * p.routes.size()
			for gd in p.ledger["demand"]:
				if PRICE.has(gd):
					var tot := 0.0
					for c in p.ledger["demand"][gd]:
						tot += p.ledger["demand"][gd][c]
					wanted[gd] = wanted.get(gd, 0.0) + wgt * tot
		for pt in p.petitions:
			if pt["kind"] == "deliver":
				wanted[pt["good"]] = wanted.get(pt["good"], 0.0) + 0.5 * pt["need"]
	for gd in PRICE:
		var ratio: float = (wanted.get(gd, 0.0) / s.seats + 1) / (offered.get(gd, 0.0) / s.seats + 1)
		s.clearing[gd] = max(0.5, snappedf(float(rules.q["export_factor"]) * float(PRICE[gd]) * min(2.0, max(0.4, sqrt(ratio))), 0.1))
	for p in s.players:
		for gd in p.orders:
			var k: float = min(float(p.orders[gd]), p.stock.get(gd, 0.0))
			if k <= 0:
				continue
			var gold: float = k * s.clearing[gd] + (k if p.perks.has("silver") and gd in ["Fuel", "Steel"] else 0.0)
			if p.foresee:
				gold *= 1.25
			p.gold = min(float(rules.q["gold_cap"]), p.gold + gold)
			p.stock[gd] -= k
			s.stat("export_gold", gold)
			s.stat("exports", k)
			rules.est_add(p, "Merchants", 0.1 * k)
		p.orders = {}
		p.export_bonus = 0
		p.foresee = false
		p.seen_price = s.clearing.duplicate()


## Goods the nation can spare for export: stock above next round's demand and its plans.
func spare_goods(p: PlayerState) -> Dictionary:
	var inc := income(p)
	var need := {}
	for it in demand(p):
		var gd: String = CLASS.get(it[2], [it[2]])[0]
		need[gd] = need.get(gd, 0.0) + it[3]
	for pt in p.petitions:
		if pt["kind"] == "deliver":
			need[pt["good"]] = need.get(pt["good"], 0.0) + pt["need"]
	for r in s.owned(p.pid):
		var gd2 := rules.dev_need(r)
		if gd2 != "" and gd2 != "Forbidden":
			need[gd2] = need.get(gd2, 0.0) + 1
	var out := {}
	for gd in Content.table("PRICE"):
		out[gd] = int(max(0.0, p.stock.get(gd, 0.0) + inc.get(gd, 0.0) - need.get(gd, 0.0) - 1))
	return out


func set_order(p: PlayerState, gd: String, k: int) -> void:
	var tot := 0
	for g in p.orders:
		if g != gd:
			tot += int(p.orders[g])
	k = clampi(k, 0, min(int(p.stock.get(gd, 0.0)), export_capacity(p) - tot))
	if k <= 0:
		p.orders.erase(gd)
	else:
		p.orders[gd] = k


# ------------------------------------------------------------------ warehousing
func warehouse(p: PlayerState, gd: String) -> float:
	var cap: float = float(rules.q["stock_cap"]) + p.temp_store
	var POL: Dictionary = Content.table("POLICIES")
	var ENH: Dictionary = Content.table("ENH")
	for pol in p.policies:
		var eff: Dictionary = POL.get(pol, {})
		cap += float(eff.get("all", 0)) + float(eff.get(gd, 0))
	for r in s.owned(p.pid):
		for e in r["enh"]:
			var x = ENH[e[0]][e[1]]
			if x == null:
				continue
			cap += float(x.get("store_all", 0))
			if x.get("store", 0) and (r["good"] if r["good"] != "" else "Grain") == gd:
				cap += float(x["store"])
		if r["imps"].has("Port") and r["good"] == gd:
			cap += 1
	if not s.TTYPE.is_empty():
		cap += rules.type_storage(p, gd)
	return cap


func overflow(p: PlayerState) -> void:
	p.overflow_last = 0.0
	for gd in p.stock:
		var cap := warehouse(p, gd)
		if p.stock[gd] > cap:
			p.overflow_last += p.stock[gd] - cap
			s.stat("overflow", p.stock[gd] - cap)
			p.stock[gd] = cap
	p.temp_store = 0


# ------------------------------------------------------------------ concessions and wonders
func invest_targets(p: PlayerState) -> Array:
	var c := {}
	for n in rules.adj_owned(p.pid):
		var o: int = s.regions[n]["owner"]
		if o >= 0 and o != p.pid and not p.concessions.has(n) and not rules.at_war(p.pid, o):
			c[n] = true
	for n in p.routes:
		var o2: int = s.regions[n]["owner"]
		if o2 >= 0 and not p.concessions.has(n):
			c[n] = true
	var out: Array = c.keys()
	out.sort()
	return out


func invest(p: PlayerState, t) -> void:
	if p.gold < 3 or t == null:
		return
	p.gold -= 3
	p.concessions.append(t)
	p.conc_t[t] = s.turn
	s.dadd(t, p.pid, 1.0)
	s.stat("concessions")


func patronage(p: PlayerState, r: Dictionary, wname) -> void:
	if s.wrow.is_empty():
		return
	var mult := 1.0
	for e in r["enh"]:
		var eff = Content.table("ENH")[e[0]][e[1]]
		if eff != null:
			mult += float(eff.get("patronage", 0))
	var wd: Array = []
	for w in s.wrow:
		if w[0] == wname:
			wd = w
	if wd.is_empty():
		wd = s.wrow[0]
	fund_wonder(p, wd, r["level"] * mult)


func fund_wonder(p: PlayerState, wd: Array, amount: float) -> void:
	var cats := rules.categories(p)
	var eff: float = (1.0 if not rules.mg.circles_of(p).is_empty() else 0.6) * (1.0 if cats.has(wd[2]) else 0.75)
	if not s.wprog.has(wd[0]):
		s.wprog[wd[0]] = {}
	s.wprog[wd[0]][p.pid] = s.wprog[wd[0]].get(p.pid, 0.0) + amount * eff
	var need: float = float(wd[1]) - (6.0 if wd[0] == "Cloud Dreadnought" and p.policies.has("Hyperbaric Calculus") else 0.0)
	if s.wprog[wd[0]][p.pid] >= need:
		p.wonders.append(wd[0])
		rules.vp(p, "Wonders", int(rules.q["wonder_vp"]))
		p.renown = min(int(rules.q["renown_cap"]), p.renown + 2)
		s.stat("wonders_built")
		for qid in s.wprog[wd[0]]:
			if qid != p.pid:
				s.players[qid].gold = min(float(rules.q["gold_cap"]), s.players[qid].gold + int(s.wprog[wd[0]][qid] * 0.6))
		s.wprog.erase(wd[0])
		s.wrow.erase(wd)
		if not s.wdeck.is_empty():
			s.wrow.append(s.wdeck.pop_back())
		if wd[0] == "Grand Difference Engine":
			p.fourth["engine"] = true
		if wd[0] == "Clockwork Legion":
			rules.add_unit(p, "Landship")
			rules.add_unit(p, "Landship")
		s.emit("wonder", {"pid": p.pid, "text": "%s completes the wonder %s" % [p.civ, wd[0]]})
