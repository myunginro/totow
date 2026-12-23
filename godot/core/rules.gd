## Rules core (port of v8/game.py and growth.py): setup, helpers, cards and effects, development and enhancements,
## growth and overseas logistics, round order and scoring. Sub-modules: Economy, Society, Magic, Intrigue, Military.
## No Node, no rendering: runs headless. Choices are routed through decide(): CPU players answer at once,
## human players get a pending choice the UI resolves.
class_name Rules
extends RefCounted

const GOODS := ["Grain", "Steel", "Fuel", "Luxuries"]
const MIL_UNITS := ["Levy", "Conscripts", "Veche Militia", "Askari"]

var s: GameState
var q: Dictionary
var mil: Military
var econ: Economy
var soc: Society
var mg: Magic
var intr: Intrigue
var tm: Territories
var ter: Terrain
var s3: Society3
var cpu_decider: Callable      # (rules, p, kind, options, ctx) -> chosen option (or null)


func _init(state: GameState) -> void:
	s = state
	Content.load_all()
	q = Content.table("RULES").duplicate(true)      # a game may override rules settings (setup "rules")
	mil = Military.new(state, self)
	econ = Economy.new(state, self)
	soc = Society.new(state, self)
	mg = Magic.new(state, self)
	intr = Intrigue.new(state, self)
	tm = Territories.new(state, self)
	ter = Terrain.new(state, self)
	s3 = Society3.new(state, self)


## Break the rules <-> sub-module reference cycles so a throwaway clone (CPU planning, lookahead) is freed.
func dispose() -> void:
	for m in [mil, econ, soc, mg, intr, tm, ter, s3]:
		if m != null:
			m.rules = null
	mil = null; econ = null; soc = null; mg = null; intr = null; tm = null; ter = null; s3 = null


# ================================================================== setup
func setup(civs_override: Array = [], foci_override: Array = []) -> void:
	var rtypes: Dictionary = Content.table("RTYPES")
	var tags: Dictionary = Content.table("TAG")
	var wild_extra: Array = Content.table("WILD_EXTRA")
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["kind"] == "capital":
			r["rtype"] = "Residenz"
			r["level"] = 2
		elif r["kind"] == "wild" and r["far"] and s.rng.randf() < 0.7:
			r["rtype"] = s.pick(["Spice Coast", "Tea Hills", "Rubber Forest", "Spice Coast", "Tea Hills", "Vineyard Hills"])
		elif r["kind"] == "wild":
			r["rtype"] = s.pick(rtypes[r["feat"]] + wild_extra)
		else:
			r["rtype"] = s.pick(rtypes[r["feat"]])
		r["tag"] = tags.get(r["rtype"], "")
		if r["kind"] == "gp" or (r["kind"] in ["kingdom", "militarist"] and r["seat"]):
			r["level"] = 2
		_refresh_good(r)
	var mset := {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["kind"] in ["kingdom", "militarist"] and r["npc"] != "":
			mset[r["npc"]] = true
	s.minors = mset.keys()
	s.minors.sort()
	if tm.on():
		tm.init_territories()
		if ter.on():
			ter.init_terrain()
	# nations and foci
	var nations: Array = Content.table("NATIONS").keys()
	nations.sort()
	var civs: Array = civs_override.duplicate() if not civs_override.is_empty() else s.sample(nations, s.seats)
	var foci: Array = foci_override.duplicate()
	if foci.is_empty():
		var f3: Array = Content.table("FOCI") + Content.table("FOCI") + Content.table("FOCI")
		s.shuffle(f3)
		foci = f3
	for i in s.seats:
		var p := PlayerState.new(i, civs[i], foci[i])
		p.color = GameState.NATION_COLORS[i % GameState.NATION_COLORS.size()]
		s.players.append(p)
	var k := roundi(float(q["subvert_share"]) * s.seats)
	for p in s.sample(s.players, k):
		p.plan = "subvert"
	if bool(q.get("hybrid", false)):          # secondary plans only in the hybrid variant (off in the reference rules)
		for p in s.players:
			var others: Array = Content.table("FOCI").filter(func(f): return f != p.focus)
			p.secondary = s.sample(others, s.rng.randi_range(0, 3))
	# home lands
	for p in s.players:
		var seat := "P%d" % p.pid
		p.capital = seat + " Capital"
		s.regions[p.capital]["owner"] = p.pid
		var home: Array[String] = []
		for n in s.region_names:
			var r: Dictionary = s.regions[n]
			if r["owner"] == -1 and r["prov"] == seat and r["kind"] == "lordship":
				home.append(n)
		for h in home.slice(0, 2):
			s.regions[h]["owner"] = p.pid
		var ntags: Array = Content.table("NATIONS")[p.civ]["tags"]
		if not ntags.is_empty() and not home.is_empty():
			var r0: Dictionary = s.regions[home[0]]
			var opts: Array = []
			for rt in tags:
				if tags[rt] == ntags[0] and rt != "Residenz":
					opts.append(rt)
			opts.sort()
			if not opts.is_empty():
				r0["rtype"] = s.pick(opts)
				r0["tag"] = ntags[0]
				_refresh_good(r0)
		for n in s.owned_names(p.pid):
			p.deck.append("R:" + n)
		p.deck.append_array(["S:" + Content.table("NATIONS")[p.civ]["sig"], "C:Ministry", "C:Ministry", "C:Call-up"])
		s.shuffle(p.deck)
		for m in s.minors:
			s.set_rel(p.pid, m, 4)
	mil.init_garrisons()
	mg.init_circles()
	mil.init_pirates()
	# landmarks on empty home-continent land
	var wild: Array = s.region_names.filter(func(n): return s.regions[n]["owner"] == -1 and s.regions[n]["kind"] == "wild" and not s.regions[n]["far"])
	var lms: Array = Content.table("LANDMARKS").keys()
	lms.sort()
	var spots := s.sample(wild, min(wild.size(), lms.size()))
	for i in spots.size():
		s.regions[spots[i]]["landmark"] = lms[i]
		if lms[i] == "The Hole into the Dark" and s.regions[spots[i]]["circle"].is_empty():
			s.regions[spots[i]]["circle"] = mg.make_circle("Mind Takers")
	var wants: Dictionary = Content.table("WANTS")
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		var lst: Array = wants[r["tag"]].duplicate()
		s.shuffle(lst)
		r["want_order"] = lst
		r["lean"] = null
		if r["owner"] >= 0:
			var fo: Array = []
			for a in r["adj"]:
				var o: int = s.regions[a]["owner"]
				if o >= 0 and o != r["owner"] and not fo.has(o):
					fo.append(o)
				if o == -1 and s.regions[a]["kind"] in ["kingdom", "militarist"] and s.regions[a]["npc"] != "" and not fo.has(s.regions[a]["npc"]):
					fo.append(s.regions[a]["npc"])
			if not fo.is_empty():
				r["lean"] = s.pick(fo)
	s.wdeck = Content.table("WONDERS").duplicate(true)
	s.shuffle(s.wdeck)
	for i in 3:
		s.wrow.append(s.wdeck.pop_back())
	var ka: int = {4: 4, 5: 5, 6: 5, 7: 6, 8: 6}.get(s.seats, 5)
	var aw: Array = Content.table("AWARDS").keys()
	aw.sort()
	s.award_set = s.sample(aw, ka)
	var order := s.award_set.duplicate()
	s.shuffle(order)
	for i in s.players.size():
		s.players[i].known_awards = [order[i % ka]]
	s.price = Content.table("PRICE").duplicate()
	s.clearing = s.price.duplicate()
	init_hexes()
	if bool(q.get("veil_reserve", true)):
		s.veil = 40.0 + 6.0 * s.seats
	nation_setup()


func _refresh_good(r: Dictionary) -> void:
	r["good"] = Content.good_of(r["rtype"])


# ================================================================== helpers
func good(r: Dictionary) -> String:
	return r["good"]


func free_wild(rn: String) -> bool:
	var r: Dictionary = s.regions[rn]
	return r["owner"] == -1 and r["kind"] == "wild"


func foreign_adj(pid: int, rn: String) -> bool:
	for n in s.regions[rn]["adj"]:
		var x: Dictionary = s.regions[n]
		if x["owner"] != -1 and x["owner"] != pid:
			return true
		if x["owner"] == -1 and x["kind"] != "wild":
			return true
	return false


func adj_owned(pid: int) -> Array[String]:
	var seen := {}
	for r in s.owned(pid):
		for n in r["adj"]:
			if s.regions[n]["owner"] != pid:
				seen[n] = true
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out


func categories(p: PlayerState) -> Dictionary:
	var cats := {"Provisions": true}
	var C: Dictionary = Content.table("CATEGORY")
	var ENH: Dictionary = Content.table("ENH")
	for r in s.owned(p.pid):
		if r["good"] != "":
			for c in C[r["good"]]:
				cats[c] = true
		for e in r["enh"]:
			var eff = ENH[e[0]][e[1]]
			if eff != null and eff.get("second_cat", false):
				for c in (["Materiel", "Luxuries"] if r["tag"] in ["Industrial", "Mercantile"] else ["Provisions", "Luxuries"]):
					cats[c] = true
	for c in imports(p):
		cats[c] = true
	if p.wonders.has("Philosopher's Foundry"):
		for c in ["Materiel", "Fuel", "Provisions"]:
			cats[c] = true
	return cats


func imports(p: PlayerState) -> Dictionary:
	var c := {}
	var C: Dictionary = Content.table("CATEGORY")
	for rn in p.routes:
		var g: String = s.regions[rn]["good"]
		if g != "":
			for x in C[g]:
				c[x] = true
	return c


func security(pid: int, r: Dictionary = {}) -> int:
	var p: PlayerState = s.players[pid]
	var v := 1 + (1 if p.estates.has("Chancery") else 0) + (2 if p.t("Chancery") >= 3 else 0) + (1 if p.security_until >= s.turn else 0)
	if not r.is_empty():
		if not mil.army_at(r["name"], pid).is_empty():
			v += 1
		if r["imps"].has("Fort") or r["imps"].has("City"):
			v += 1
		if r["kind"] == "capital":
			v += 2
	return v


func spy_defence(pid: int, r: Dictionary = {}) -> int:
	return s.players[pid].spies / 2 + security(pid, r)


func vp(p: PlayerState, src: String, x: int) -> void:
	if x != 0:
		p.add_vp(src, x)
		s.stat("vp_" + src, x)


func est_add(p: PlayerState, e: String, x: float) -> void:
	if p.estates.has(e):
		p.est[e] = p.est.get(e, 0.0) + x
		if x > 0:
			p.stand[e] = p.stand.get(e, 0.0) + x


func add_issue(p: PlayerState, name: String, where: String = "") -> void:
	p.discard.append("I:" + name + ("@" + where if where != "" else ""))
	p.issue_log += 1
	s.stat("issues")
	s.stat("issue_" + name)
	if not p.is_cpu:
		s.emit("issue", {"pid": p.pid, "text": "%s gains the issue %s" % [p.civ, name]})


func remove_issue(p: PlayerState, prefix: String = "") -> bool:
	for pile in [p.hand, p.discard, p.deck]:
		for c in pile:
			if c.begins_with("I:") and (prefix == "" or c.substr(2).begins_with(prefix)):
				pile.erase(c)
				s.stat("issue_cured")
				return true
	return false


func issue_count(p: PlayerState) -> int:
	return p.all_cards().filter(func(c): return c.begins_with("I:")).size()


func has_issue(p: PlayerState, prefix: String) -> bool:
	return p.all_cards().any(func(c): return c.begins_with("I:" + prefix))


func wars_of(pid: int) -> Array[int]:
	return mil.wars_of(pid)


func at_war(a: int, b: int) -> bool:
	return mil.at_war(a, b)


func home_land(p: PlayerState) -> Dictionary:
	var own := {}
	for n in s.owned_names(p.pid):
		own[n] = true
	if own.is_empty():
		return {}
	var start := p.capital
	if not own.has(start):
		var best := ""
		for n in own:
			if best == "" or s.regions[n]["level"] > s.regions[best]["level"] or (s.regions[n]["level"] == s.regions[best]["level"] and n > best):
				best = n
		start = best
	var seen := {start: true}
	var fr: Array = [start]
	while not fr.is_empty():
		var nx: Array = []
		for x in fr:
			for n in s.regions[x]["adj"]:
				if own.has(n) and not seen.has(n):
					seen[n] = true
					nx.append(n)
		fr = nx
	return seen


func sea_bfs(src: Array, cap: int = 10, avoid: Dictionary = {}) -> Dictionary:
	var d := {}
	for x in src:
		if not avoid.has(x):
			d[x] = 0
	var fr: Array = d.keys()
	for k in range(1, cap + 1):
		var nx: Array = []
		for x in fr:
			for n in s.seas[x]["adj"]:
				if not d.has(n) and not avoid.has(n):
					d[n] = k
					nx.append(n)
		fr = nx
	return d


## {region: sea legs} for land not joined to the capital by your own land; -1 = cut off.
## Enemy warships at war close a sea; pirate bands of 3+ only harry (+2 legs).
func overseas(p: PlayerState) -> Dictionary:
	var key := "%d/%d/%d" % [s.turn, s.owned_names(p.pid).size(), s.epoch]
	if p._os_key == key:
		return p._os
	var home := home_land(p)
	var out := {}
	var rest := {}
	for n in s.owned_names(p.pid):
		if not home.has(n):
			rest[n] = true
	if not rest.is_empty():
		var hseas: Array = []
		for n in home:
			for sz in s.regions[n]["seas"]:
				if not hseas.has(sz):
					hseas.append(sz)
		var safe := sea_bfs(hseas, 10, mil.unsafe_seas(p))
		var harried := sea_bfs(hseas, 10, mil.unsafe_seas(p, false))
		var bad := mil.unsafe_regions(p)
		var seen := {}
		var names: Array = rest.keys()
		names.sort()
		# a colony is a connected cluster: its coast serves its inland regions too (as in the reference rules)
		for n in names:
			if seen.has(n):
				continue
			var comp := {n: true}
			seen[n] = true
			var fr: Array = [n]
			while not fr.is_empty():
				var nx: Array = []
				for x in fr:
					for m in s.regions[x]["adj"]:
						if rest.has(m) and not comp.has(m):
							comp[m] = true
							seen[m] = true
							nx.append(m)
				fr = nx
			var best := 99
			for m in comp:
				for sz in s.regions[m]["seas"]:
					if safe.has(sz):
						best = min(best, int(safe[sz]) + 1)
			if best == 99:
				for m in comp:
					for sz in s.regions[m]["seas"]:
						if harried.has(sz):
							best = min(best, int(harried[sz]) + 3)
			var gap := land_gap_comp(comp, home, bad)
			if gap > 0:
				best = min(best, gap)
			for m in comp:
				out[m] = min(best, 6) if best < 99 else -1
	p._os_key = key
	p._os = out
	return out


func land_gap_comp(comp: Dictionary, home: Dictionary, avoid: Dictionary) -> int:
	var seen := comp.duplicate()
	var fr: Array = comp.keys()
	for d in range(1, 5):
		var nx: Array = []
		for x in fr:
			for n in s.regions[x]["adj"]:
				if home.has(n):
					return d
				if not seen.has(n) and not avoid.has(n):
					seen[n] = true
					nx.append(n)
		fr = nx
	return -1


func land_gap(rn: String, home: Dictionary) -> int:
	return land_gap_comp({rn: true}, home, {})


func link(p: PlayerState, rn: String) -> float:
	var os := overseas(p)
	if not os.has(rn):
		return 1.0
	if s.regions[rn]["cut_off"] or int(os[rn]) < 0:
		return 0.0
	return max(0.4, 1.0 - float(q["leg_loss"]) * float(os[rn])) * (1.0 - mil.pirate_skim(p, rn))


func ship_mult(p: PlayerState, rn: String) -> float:
	var os := overseas(p)
	if not os.has(rn):
		return 1.0
	if int(os[rn]) < 0:
		return 1.6
	return 1.0 + float(q["leg_cost"]) * min(6, int(os[rn]))


func clusters(p: PlayerState) -> int:
	var os := overseas(p)
	var seen := {}
	var k := 0
	var names: Array = os.keys()
	names.sort()
	for n in names:
		if seen.has(n):
			continue
		k += 1
		seen[n] = true
		var fr: Array = [n]
		while not fr.is_empty():
			var nx: Array = []
			for x in fr:
				for m in s.regions[x]["adj"]:
					if os.has(m) and not seen.has(m):
						seen[m] = true
						nx.append(m)
			fr = nx
	return k


func dist(a: String, b: String, cap: int = 8) -> int:
	return mil.dist(a, b, cap)


# ================================================================== choices
## Route a decision to the CPU (answered now) or queue it for a human (returns null; resolved via resolve_choice).
func decide(p: PlayerState, kind: String, options: Array, ctx: Dictionary = {}):
	if options.is_empty():
		return null
	if p.is_cpu:
		return cpu_decider.call(self, p, kind, options, ctx)
	p.pending.append({"kind": kind, "options": options, "ctx": ctx})
	return null


func resolve_choice(p: PlayerState, idx: int) -> void:
	if p.pending.is_empty():
		return
	var ch: Dictionary = p.pending.pop_front()
	var opt = ch["options"][idx] if idx >= 0 and idx < ch["options"].size() else null
	apply_choice(p, ch["kind"], opt, ch["ctx"])


func apply_choice(p: PlayerState, kind: String, opt, ctx: Dictionary) -> void:
	match kind:
		"enhancement":
			if opt != null:
				_apply_enhancement(p, ctx["region"], opt)
		"alliance_offer":
			if opt == "Accept" and s3.can_ally(p.pid, int(ctx["from"])):
				s3.form(p.pid, int(ctx["from"]))
		"estate_card":
			if opt == null and ctx.get("draft", false):
				p.gold = maxf(0.0, p.gold + float(ctx.get("skip", 0)))
				s.stat("draft_skipped")
			if opt != null:
				p.discard.append("C:" + String(opt))
				s.stat("estate_offers")
		"war_measure":
			if opt != null:
				p.discard.append("C:" + String(opt))
				s.stat("war_measures_taken")
			else:
				s.stat("war_measures_declined")
		"cs_offer":
			soc.apply_cs_offer(p, ctx["minor"], String(opt) if opt != null else "quest")


# ================================================================== deck
func draw(p: PlayerState, k: int) -> void:
	for i in k:
		if p.deck.is_empty():
			if p.discard.is_empty():
				return
			p.deck = p.discard.duplicate()
			p.discard.clear()
			s.shuffle(p.deck)
		p.hand.append(p.deck.pop_back())


func recall(p: PlayerState) -> void:
	p.deck.append_array(p.discard)
	p.discard.clear()
	s.shuffle(p.deck)


## Discard k cards (issues first) and draw k.
func cycle(p: PlayerState, k: int) -> void:
	var order := p.hand.duplicate()
	order.sort_custom(func(a, b): return [0 if a.begins_with("I:") else 1, a] < [0 if b.begins_with("I:") else 1, b])
	for c in order.slice(0, k):
		p.hand.erase(c)
		p.discard.append(c)
	draw(p, k)


func card_cost(p: PlayerState, c: String, mode: String) -> int:
	if c.begins_with("R:"):
		var r: Dictionary = s.regions.get(c.substr(2), {})
		if r.is_empty() or r["owner"] != p.pid:
			return -1
		var cost := 1
		var ENH: Dictionary = Content.table("ENH")
		for e in r["enh"]:
			var eff = ENH[e[0]][e[1]]
			if eff != null and eff.get("free", false):
				cost = 0
		if r["restless"]:
			cost += 1
		if r["tag"] == "Industrial" and p.hand.any(func(h): return h.begins_with("I:Strike")):
			cost += 1
		if mode in ["envoy", "invest", "covert"] and p.hand.any(func(h): return h.begins_with("I:Scandal")):
			cost += 1
		return cost
	if c.begins_with("C:"):
		return int(Content.table("CARDS")[c.substr(2)][0])
	if c.begins_with("S:"):
		return 1
	if c.begins_with("I:"):
		if c.substr(2).split("@")[0] == "Debt Due":
			return 0 if p.gold >= 3 else -1
	return -1


# ================================================================== turns
func energy_max(p: PlayerState) -> int:
	var e := int(q["energy"]) + (1 if not p.fourth.is_empty() else 0)
	return min(int(q["max_energy"]), e)


func passive_works(p: PlayerState) -> int:
	var w := 0.0
	for r in s.owned(p.pid):
		if r["unrest"] or r["cut_off"]:
			continue
		w += (0.5 * r["level"] + (0.5 if r["content"] else 0.0)) * link(p, r["name"])
		if p.t("Industrialists") >= 3 and r["tag"] == "Industrial":
			w += 1
	if p.t("Workers") >= 3:
		w += 2
	return int(w)


func start_turn(p: PlayerState) -> void:
	if s.owned(p.pid).is_empty():
		return
	p.surged = false
	var n := int(q["hand"]) + p.prepare + (1 if p.t("Academy") >= (1 if p.perks.has("scholars") else 3) else 0) + (1 if p.wonders.has("Great Orrery") else 0)
	p.prepare = 0
	draw(p, max(0, n - p.hand.size()))
	p.energy = energy_max(p)
	if p.energy >= 4 and p.first_four < 0:
		p.first_four = s.turn
	p.mages = mg.mage_cap(p) + p.hedge
	p.hedge = 0
	p.wiz_discount = false
	p.ballistics = false
	p.works = passive_works(p) + p.bonus_works
	p.bonus_works = 0
	p.orders_turn.clear()
	p.expanded_this_turn = 0
	p.sailed_this_turn = false
	p.cur = {"conquered": false, "plays": 0, "provisions_played": false, "covert": 0, "ships": 0, "exp": 0, "rail_free": 0, "college_disc": 0}


## End of turn: issues that bite, discard (Retain stays), leftover Industry to Gold.
func end_turn(p: PlayerState) -> void:
	var keep: Array[String] = []
	var ISS: Dictionary = Content.table("ISSUES")
	var CARDS: Dictionary = Content.table("CARDS")
	for c in p.hand:
		if c.begins_with("I:"):
			var parts := c.substr(2).split("@")
			var nm: String = parts[0]
			var where: String = parts[1] if parts.size() > 1 else ""
			if nm == "Bread Riots" and (p.cur.get("provisions_played", false) or imports(p).has("Provisions")):
				s.stat("issue_cured")
				continue
			if nm == "Bread Riots":
				est_add(p, "Workers", -0.5)
			if nm == "Mutiny":
				for a in mil.armies_of(p.pid):
					a["morale"] = max(3.0, a["morale"] - 1)
			if nm == "Fey Debt":
				p.gold = max(0.0, p.gold - 1)
			if nm == "Agitators" and where != "" and s.regions[where]["owner"] == p.pid:
				set_unrest(s.regions[where], true)
			if nm == "Magical Incident" and where != "" and s.regions[where]["owner"] == p.pid:
				s.regions[where]["restless"] = true
			if nm == "Demonic Breach" and where != "":
				var rr: Dictionary = s.regions[where]
				if rr["owner"] != p.pid:
					s.stat("issue_cured")
					continue
				var banished := false
				for a in mil.armies_of(p.pid):
					if a["reg"] == where and a["units"].size() >= 3:
						a["units"].pop_back()
						banished = true
						break
				if banished:
					s.stat("breach_banished")
					continue
				set_unrest(rr, true)
			if ISS.get(nm, {}).get("retain", false):
				keep.append(c)
				continue
		if c.begins_with("C:") and CARDS.has(c.substr(2)) and CARDS[c.substr(2)][1].get("retain", false):
			keep.append(c)
			continue
		if p.ledger.get("keep", []).has(c):
			keep.append(c)
			s.stat("card_returned")
			continue
		p.discard.append(c)
	p.ledger.erase("keep")
	p.hand = keep
	if p.works > 0:
		var g := floorf(p.works / 3.0)
		p.gold = min(float(q["gold_cap"]), p.gold + g)
		s.stat("works_to_gold", g)
	p.works = 0


# ================================================================== plays
## Every legal play for p right now: {card, mode, arg, cost}.
func legal_plays(p: PlayerState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var budget := p.energy
	var seen := {}
	var v3 := bool(q.get("v3_actions", true))
	var spies_free := p.spies - int(p.cur.get("spies_used", 0))
	var intrigue_seen := {}
	for c in p.hand:
		if seen.has(c):
			continue
		seen[c] = true
		if c.begins_with("C:") or c.begins_with("S:"):
			var cc := card_cost(p, c, "card")
			if cc >= 0 and cc <= budget:
				out.append({"card": c, "mode": "card", "arg": null, "cost": cc})
			continue
		if c.begins_with("I:"):
			var ic := card_cost(p, c, "issue")
			if ic >= 0 and ic <= budget:
				out.append({"card": c, "mode": "issue", "arg": null, "cost": ic})
			continue
		var r: Dictionary = s.regions.get(c.substr(2), {})
		if r.is_empty() or r["owner"] != p.pid:
			continue
		var base := card_cost(p, c, "order")
		var add := func(mode: String, arg) -> void:
			var mc := card_cost(p, c, mode)
			if mc >= 0 and mc <= budget:
				out.append({"card": c, "mode": mode, "arg": arg, "cost": mc})
		if base < 0:
			continue
		add.call("order", null)
		if not v3:
			add.call("sig", null)
		if Content.table("SELLABLE").has(r["rtype"]) and r["good"] != "":
			add.call("sell", null)
		if (r["tag"] in ["Mercantile", "Maritime"] or r["imps"].has("Port") or r["kind"] == "capital") and p.routes.size() < econ.route_slots(p):
			add.call("route", null)
		if v3:
			for o in (intr.covert_options(p, r) if spies_free > 0 and p.cur.get("covert", 0) < 2 else []):
				if not intrigue_seen.has(str(o)):
					intrigue_seen[str(o)] = true
					out.append({"card": "INTRIGUE", "mode": "covert", "arg": o, "cost": 0, "region": r["name"]})
		elif p.spies >= 1 and (p.cur.get("covert", 0) == 0 or (p.plan == "subvert" and p.cur.get("covert", 0) < 2)):
			for o in intr.covert_options(p, r):
				add.call("covert", o)
		for t in mil.available_units(p):
			if mil.can_muster(p, r, t):
				add.call("muster", t)
		if not r["seas"].is_empty() and (r["imps"].has("Port") or r["kind"] == "capital") and p.cur.get("ships", 0) < 1:
			for t in mil.available_ships(p):
				if mil.can_commission(p, r, t):
					add.call("commission", t)
		if p.gold >= 4 and p.cur.get("exp", 0) < 1:
			add.call("expedition", null)
		if r["cut_off"]:          # a cut-off colony can't send settlers or ships out (reference rules gate these two only)
			pass
		elif p.expanded_this_turn < int(q["expand_per_turn"]) and expand_cost(p) <= p.works:
			for t2 in expand_targets(r):
				add.call("expand", t2)
		if not r["seas"].is_empty() and not p.sailed_this_turn:
			var inflight := s.voyages.filter(func(v): return v["pid"] == p.pid).size()
			if inflight < int(q["voyage_inflight"]):
				for site in voyage_sites(p, r):
					if can_afford_voyage(p, int(site["d"])):
						add.call("voyage", site)
		for m in s.minors:
			if s.get_rel(p.pid, m) < 9 or soc.annex_ready(p, m):
				if v3:
					if spies_free > 0 and not intrigue_seen.has("envoy:" + str(m)):
						intrigue_seen["envoy:" + str(m)] = true
						out.append({"card": "INTRIGUE", "mode": "envoy", "arg": m, "cost": 0, "region": r["name"]})
				else:
					add.call("envoy", m)
		if p.gold >= 3:
			for t3 in econ.invest_targets(p):
				add.call("invest", t3)
		if not s.wrow.is_empty() and r["level"] >= 2:
			for w in s.wrow:
				add.call("patronage", w[0])
	return out


func play(p: PlayerState, cmd: Dictionary) -> bool:
	var c: String = cmd["card"]
	if c == "INTRIGUE":
		return play_intrigue(p, cmd)
	if not p.hand.has(c):
		return false
	var mode: String = cmd["mode"]
	var cost := card_cost(p, c, mode)
	if cost < 0 or cost > p.energy:
		return false
	var arg = cmd.get("arg")
	p.hand.erase(c)
	p.energy -= cost
	var exhaust := false
	s.stat("play_" + mode)
	s.emit("play", {"pid": p.pid, "card": c, "mode": mode, "minor": true, "text": "%s plays %s as %s%s" % [p.civ, c.substr(2), mode,
		(" (" + (str(arg["label"]) if arg is Dictionary and arg.has("label") else (str(arg["target"]) if arg is Dictionary and arg.has("target") else str(arg))) + ")") if arg != null and str(arg) != "" else ""]})
	p.cur["plays"] = p.cur.get("plays", 0) + 1
	if c.begins_with("R:"):
		var r: Dictionary = s.regions[c.substr(2)]
		apply_enh(p, r, mode)
		for e in Content.table("TAG_ESTATES").get(r["tag"], []):
			if p.estates.has(e):
				est_add(p, e, 0.4)
				break
		match mode:
			"order":
				if bool(q.get("v3_actions", true)):
					if s.TTYPE.is_empty():
						do_sig(p, r)           # Produce: the region's works and its gift together
					else:
						produce_types(p, r)
				p.works += r["level"] + 1 + (2 if p.perks.has("ind_levelup") and r["tag"] == "Industrial" else 0)
				if not p.orders_turn.has(r["name"]):
					p.orders_turn.append(r["name"])
				if r["good"] != "" and Content.table("CATEGORY")[r["good"]].has("Provisions"):
					p.cur["provisions_played"] = true
			"sig":
				do_sig(p, r)
			"sell":
				econ.do_sell(p, r)
			"covert":
				p.cur["covert"] = p.cur.get("covert", 0) + 1
				intr.covert(p, r, arg)
			"muster":
				mil.muster(p, r, arg)
			"commission":
				p.cur["ships"] = p.cur.get("ships", 0) + 1
				mil.commission(p, r, arg)
			"expedition":
				p.cur["exp"] = p.cur.get("exp", 0) + 1
				var free := false
				for e in r["enh"]:
					var eff = Content.table("ENH")[e[0]][e[1]]
					if eff != null and eff.get("expedition_free", false):
						free = true
				soc.expedition(p, free)
			"envoy":
				soc.envoy(p, arg)
			"invest":
				econ.invest(p, arg)
			"patronage":
				econ.patronage(p, r, arg)
			"route":
				econ.open_route(p)
			"expand":
				if hex_rules():
					if p.works >= expand_cost(p):
						p.works -= expand_cost(p)
						p.stock["Grain"] = maxf(0.0, p.stock.get("Grain", 0.0) - 1.0)
						p.expanded_this_turn += 1
						expand_hexes(p, r, str(arg))
				else:
					expand(p, arg)
			"voyage":
				launch_voyage(p, r, arg)
	elif c.begins_with("C:"):
		var ce: Dictionary = Content.table("CARDS")[c.substr(2)][1]
		exhaust = do_effects(p, ce)
		if bool(q.get("court_spent", true)) and not ce.get("retain", false) and not ce.has("policy"):
			exhaust = true                 # v3: court cards are spent when played
	elif c.begins_with("S:"):
		do_effects(p, Content.table("SIGNATURE")[c.substr(2)])
	elif c.begins_with("I:"):
		if c.substr(2).begins_with("Debt Due"):
			p.gold -= 3
			s.stat("issue_cured")
		return true
	if not exhaust:
		p.discard.append(c)
	else:
		s.stat("exhausted")
	return true


func apply_enh(p: PlayerState, r: Dictionary, mode: String) -> void:
	var ENH: Dictionary = Content.table("ENH")
	var keys := ["works", "gold", "draw", "prepare", "cycle", "recall", "spies", "renown", "calm", "purge", "energy", "unit", "war_unit", "gold_per_route"]
	for i in r["enh"].size():
		var fam: String = r["enh"][i][0]
		var t: int = int(r["enh"][i][1])
		if r["dormant"].has(i):
			s.stat("enh_dormant_play")
			continue
		if fam in ["arcane", "free"] and t >= 1:
			if p.mages <= 0:
				continue
			p.mages -= 1
			mg.magic_use(p, "arcane", r["name"])
		var eff = ENH[fam][t]
		if eff == null:
			continue
		var sub := {}
		for k in keys:
			if eff.has(k):
				sub[k] = eff[k]
		do_effects(p, sub, r)
		if eff.get("entrench", 0) > 0:
			for a in mil.armies_of(p.pid):
				if a["reg"] == r["name"]:
					a["works"] = min(2, a.get("works", 0) + int(eff["entrench"]))
		if eff.get("free_callup", false) and not wars_of(p.pid).is_empty():
			callup(p, true)


func do_effects(p: PlayerState, e: Dictionary, region: Dictionary = {}) -> bool:
	var gc: float = q["gold_cap"]
	var atwar := not wars_of(p.pid).is_empty()
	if e.has("gold"):
		p.gold = clampf(p.gold + float(e["gold"]), 0.0, gc)
	if e.has("works"):
		p.works += float(e["works"])
	if e.has("gold_per_route"):
		p.gold = min(gc, p.gold + float(e["gold_per_route"]) * min(4, p.routes.size()))
	if e.has("peace_gold") and not atwar:
		p.gold = min(gc, p.gold + float(e["peace_gold"]))
	if e.has("war_unit") and atwar:
		add_unit(p, e["war_unit"])
	elif e.has("peace_unit") and not atwar:
		add_unit(p, e["peace_unit"])
	if e.has("unit"):
		add_unit(p, e["unit"], region)
	if e.has("unit2"):
		add_unit(p, e["unit2"])
		add_unit(p, e["unit2"])
	if e.has("draw"):
		draw(p, int(e["draw"]))
	if e.has("prepare"):
		p.prepare += int(e["prepare"])
	if e.has("cycle"):
		cycle(p, int(e["cycle"]))
	if e.has("recall"):
		recall(p)
	if e.has("spies"):
		p.spies = min(int(q["spy_cap"]), p.spies + int(e["spies"]))
		s.stat("spies_gained", e["spies"])
	if e.has("renown"):
		p.renown = clampi(p.renown + int(e["renown"]), 0, int(q["renown_cap"]))
	if e.has("calm"):
		calm(p, int(e["calm"]))
	if e.has("purge"):
		for i in int(e["purge"]):
			if remove_issue(p):
				s.stat("purged")
	if e.has("cure"):
		remove_issue(p, e["cure"])
	if e.has("energy") and not p.surged:
		p.surged = true
		p.energy += int(e["energy"])
		s.stat("surge")
	if e.has("est"):
		est_add(p, e["est"][0], float(e["est"][1]))
	if e.has("est_low") and not p.estates.is_empty():
		var low: String = p.estates[0]
		for x in p.estates:
			if p.est.get(x, 0.0) < p.est.get(low, 0.0):
				low = x
		est_add(p, low, 1.0)
	if e.has("envoy"):
		soc.envoy(p, null, int(e["envoy"]))
	if e.has("court"):
		soc.envoy(p, null, int(e["court"]))
	if e.has("settle"):
		settle(p)
	if e.has("route_slot"):
		p.extra_slots = min(2, p.extra_slots + int(e["route_slot"]))
	if e.has("route"):
		econ.open_route(p)
	if e.has("invest"):
		var ts := econ.invest_targets(p)
		if not ts.is_empty():
			econ.invest(p, ts[0])
	if e.has("pontoon"):
		p.pontoon_t = s.turn
		s.stat("pontoons")
	if e.has("alpine"):
		p.alpine_t = s.turn
		s.stat("alpine")
	if e.has("road") and ter.on():
		var mine: Array = s.owned(p.pid).filter(func(r): return not r["imps"].has("Road"))
		var need := func(r: Dictionary) -> Array:
			var border := 0
			for n in r["adj"]:
				var o: int = s.regions[n]["owner"]
				if o >= 0 and o != p.pid:
					border += 1
			var rough := 0
			for t in r["terr"]:
				if s.TT.get(t, "") in ["forest", "hills", "marsh", "jungle"]:
					rough += 1
			return [border, rough, r["name"]]
		mine.sort_custom(func(a, b): return need.call(a) > need.call(b))
		if s.mhex != null and not s.road.is_empty():
			mine = s.owned(p.pid).filter(func(r): return _road_gap(r))
			mine.sort_custom(func(a, b): return need.call(a) > need.call(b))
		for r in mine.slice(0, int(e["road"])):
			if s.mhex != null and not s.road.is_empty():
				ter.lay_road(r)
			else:
				r["imps"].append("Road")
			s.stat("roads")
	if e.has("rail"):
		p.cur["rail_free"] = p.cur.get("rail_free", 0) + 1
	if e.has("expedition"):
		soc.expedition(p, true)
	if e.has("college"):
		p.cur["college_disc"] = 2
	if e.has("drill"):
		for a in mil.armies_of(p.pid):
			a["morale"] = max(a["morale"], 8.0)
			for u in a["units"]:
				u["hp"] = min(10.0, u["hp"] + 2)
	if e.has("campaign"):
		cpu_decider.call(self, p, "campaign", [true], {})
	if e.has("callup"):
		callup(p)
	if e.has("minister"):
		s3.seat_minister(p)
	if e.has("claim_dispute") and hex_rules():
		s3.claim_dispute(p)
	if e.has("forced_march"):
		var best := {}
		for a in mil.armies_of(p.pid):
			if best.is_empty() or a["units"].size() > best["units"].size():
				best = a
		s3.double_time(p, best, true)
	if e.has("security"):
		p.security_until = s.turn + 2
	if e.has("levelup"):
		free_levelup(p)
	if e.has("subs"):
		p.subs += int(e["subs"])
	if e.has("seek_circle"):
		mg.seek_circle(p, 0.5)
	if e.has("mamluks"):
		add_unit(p, "Mamluks")
		add_unit(p, "Mamluks")
	if e.has("giant"):
		add_unit(p, "Giant")
	if e.has("policy") and not p.policies.has(e["policy"]):
		p.policies[e["policy"]] = true
		s.stat("policies")
	if e.has("market"):
		p.export_bonus += int(e["market"])
	if e.has("est2"):
		est_add(p, e["est2"][0], float(e["est2"][1]))
	if e.has("bonds"):
		p.bonds.append(s.turn + 4)
	if e.has("ration"):
		p.ration_until = s.turn
	if e.has("rally"):
		for a in mil.armies_of(p.pid):
			a["morale"] = min(10.0, a["morale"] + float(e["rally"]))
	if e.has("seize"):
		for gd in GOODS:
			if econ.unmet_count(p, gd) > 0:
				p.stock[gd] += float(e["seize"])
	if e.has("sullen"):
		for r in s.owned(p.pid):
			if r["kind"] != "capital" and not r["restless"]:
				r["restless"] = true
				break
	if e.has("stock"):
		for gd in e["stock"]:
			p.stock[gd] = p.stock.get(gd, 0.0) + float(e["stock"][gd])
	if e.has("sell_colony"):
		var far: Array = overseas(p).keys()
		far.sort_custom(func(a, b): return [s.regions[a]["level"], a] < [s.regions[b]["level"], b])
		if not far.is_empty():
			var r: Dictionary = s.regions[far[0]]
			r["owner"] = -1
			r["garrison"] = [{"t": "Levy", "hp": 10.0}]
			for pile in [p.deck, p.hand, p.discard]:
				pile.erase("R:" + r["name"])
			p.gold = min(gc, p.gold + 8 + 2 * r["level"])
			s.epoch += 1
	if e.has("temp_store"):
		p.temp_store += int(e["temp_store"])
	if e.has("requisition"):
		var holds := false
		for k in s.wars:
			var w: Dictionary = s.wars[k]
			if w.get("occ", {}).has(str(p.pid)):
				for n in w["occ"][str(p.pid)]:
					if s.regions[n]["owner"] == p.pid:
						holds = true
		if holds:
			p.subs += int(e["requisition"])
	if e.has("sell_best"):
		p.export_bonus += int(e["sell_best"])
	return bool(e.get("exhaust", false))


func add_unit(p: PlayerState, t: String, region: Dictionary = {}) -> void:
	var ar := mil.armies_of(p.pid)
	var a := {}
	if not region.is_empty():
		for x in ar:
			if x["reg"] == region["name"]:
				a = x
	if a.is_empty() and not ar.is_empty():
		a = ar[0]
		for x in ar:
			if x["units"].size() < a["units"].size():
				a = x
		if a["units"].size() >= Military.ARMY_CAP:
			a = {}
	if a.is_empty():
		var home := s.owned_names(p.pid)
		var at: String = p.capital if s.regions[p.capital]["owner"] == p.pid else (home[0] if not home.is_empty() else "")
		if at == "":
			return
		a = mil.new_army(p.pid, at)
	if a["units"].size() < Military.ARMY_CAP:
		a["units"].append({"t": t, "hp": 10.0, "xp": 0})
		s.stat("units_raised")


func calm(p: PlayerState, k: int) -> void:
	var rs: Array = s.owned(p.pid).filter(func(r): return r["unrest"] or r["restless"])
	rs.sort_custom(func(a, b): return a["level"] > b["level"] or (a["level"] == b["level"] and a["name"] < b["name"]))
	for r in rs.slice(0, k):
		r["unrest"] = false
		r["restless"] = false
		s.stat("calmed")


func set_unrest(r: Dictionary, on: bool) -> void:
	if on and not r["unrest"]:
		r["unrest"] = true
		r["unrest_t"] = s.turn
		s.stat("unrest_new")
		soc.check_defection(r)
	elif not on:
		r["unrest"] = false


func do_sig(p: PlayerState, r: Dictionary) -> void:
	var sg: Array = Content.table("SIG").get(r["rtype"], ["gold", 1])
	var kind: String = sg[0]
	var amt = sg[1]
	var gc: float = q["gold_cap"]
	match kind:
		"gold":
			p.gold = min(gc, p.gold + int(amt) + r["level"] - 1)
		"gold_rel":
			p.gold = min(gc, p.gold + int(amt))
			if not s.minors.is_empty():
				var best = null
				var bv := -99
				for k in s.minors:
					var v: int = s.get_rel(p.pid, k) if s.get_rel(p.pid, k) < 9 else -1
					if v > bv:
						bv = v
						best = k
				s.set_rel(p.pid, best, s.get_rel(p.pid, best) + 1)
		"draw":
			draw(p, int(amt))
		"unit":
			add_unit(p, String(amt), r)
		"recall":
			recall(p)
		"sell":
			econ.do_sell(p, r, int(amt))
		"renown":
			p.renown = min(int(q["renown_cap"]), p.renown + int(amt) + (1 if r["level"] >= 3 else 0))
		"works":
			p.works += int(amt) + r["level"]
		"calm":
			calm(p, int(amt))
		"settle":
			settle(p)
		"route":
			econ.open_route(p)
		"purge":
			if remove_issue(p):
				s.stat("purged")
			est_add(p, "Clergy", 0.5)


func callup(p: PlayerState, free: bool = false) -> void:
	if p.mob >= 3:
		return
	p.mob += 1
	s.stat("callups")
	if not free:
		add_issue(p, "Mobilization")


# ================================================================== development
func dev_need(r: Dictionary) -> String:
	if r["level"] < 2:
		if ter.on() and r["rtype"] == "Mountain Pass":
			return "Steel"                      # mountain regions need steel to build up
		return ""
	if r["druid_ward"]:
		return "Forbidden"
	var o: int = r["owner"]
	if o >= 0 and r["level"] == 2:
		var pk: Dictionary = s.players[o].perks
		if pk.has("ascetic") and r["tag"] in ["Pious", "Capital", "Frontier"]:
			return ""
		if pk.has("foundry_supply") and r["tag"] in ["Industrial", "Capital"]:
			return ""
	return r["want_order"][0 if r["level"] == 2 else 1]


func dev_ok(p: PlayerState, r: Dictionary) -> bool:
	if r["level"] < 3 and r["level"] >= tm.level_cap(r):
		return false
	var gd := dev_need(r)
	if gd == "Forbidden":
		return false
	return gd == "" or p.stock.get(gd, 0.0) > 0 or p.subs > 0


## Builds available at an Ordered region: [{what, cost, goods}].
func build_options(p: PlayerState, r: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if r["owner"] != p.pid or not p.orders_turn.has(r["name"]):
		return out
	var BC: Dictionary = Content.table("BUILD_COST")
	var cats := categories(p)
	var disc := 1 if (p.perks.has("ind_levelup") and r["tag"] == "Industrial") else 0
	var ok := dev_ok(p, r)
	if r["level"] == 1 and ok:
		out.append({"what": "level", "cost": float(BC["level2"][0]) - disc, "goods": {}})
	elif r["level"] == 2 and cats.size() >= 3 and ok:
		out.append({"what": "level", "cost": float(BC["level3"][0]) - disc, "goods": {}})
	if r["level"] >= 3 and not r["imps"].has("City") and cats.has("Materiel") and cats.has("Provisions") and ok and _afford(p, BC["city"][1]):
		out.append({"what": "city", "cost": float(BC["city"][0]), "goods": BC["city"][1]})
	if not r["imps"].has("Fort") and r["level"] >= 2 and _afford(p, BC["fort"][1]):
		out.append({"what": "fort", "cost": float(BC["fort"][0]), "goods": BC["fort"][1]})
	if not r["imps"].has("Port") and not r["seas"].is_empty() and r["level"] >= 2:
		out.append({"what": "port", "cost": float(BC["port"][0]), "goods": {}})
	if not r["imps"].has("Coastal Battery") and not r["seas"].is_empty() and _afford(p, {"Steel": 2}):
		out.append({"what": "battery", "cost": 3.0, "goods": {"Steel": 2}})
	if not r["rail"] and r["level"] >= 2 and (p.perks.has("rails") or p.t("Industrialists") >= 2 or p.cur.get("rail_free", 0) > 0) \
			and (p.cur.get("rail_free", 0) > 0 or _afford(p, BC["rail"][1])):
		out.append({"what": "rail", "cost": 0.0 if p.cur.get("rail_free", 0) > 0 else float(BC["rail"][0]), "goods": {} if p.cur.get("rail_free", 0) > 0 else BC["rail"][1]})
	if s.mhex != null and ter.on() and _road_gap(r):
		out.append({"what": "road", "cost": 2.0, "goods": {}})
	return out.filter(func(o): return o["cost"] <= p.works)


## A region whose territories are not all on a road, or whose roads are worn, can have roads built.
func _road_gap(r: Dictionary) -> bool:
	var mh: MiniHex = s.mhex
	for t in r["terr"]:
		var on := false
		for i in mh.hexes_of.get(t, []):
			if s.road.has(i):
				on = true
				if int(s.road[i]) > 0:
					return true
		if not on:
			return true
	return false


func _afford(p: PlayerState, goods: Dictionary) -> bool:
	for gd in goods:
		if p.stock.get(gd, 0.0) < float(goods[gd]):
			return false
	return true


func build(p: PlayerState, r: Dictionary, what: String) -> bool:
	var opt := {}
	for o in build_options(p, r):
		if o["what"] == what:
			opt = o
	if opt.is_empty():
		return false
	p.works -= opt["cost"]
	for gd in opt["goods"]:
		p.stock[gd] -= float(opt["goods"][gd])
	if what in ["level", "city"]:
		var gd := dev_need(r)
		if gd != "" and p.stock.get(gd, 0.0) >= 1:
			p.stock[gd] -= 1.0
		elif gd != "":
			p.subs -= 1
	match what:
		"level":
			r["level"] += 1
		"city":
			r["imps"].append("City")
		"fort":
			r["imps"].append("Fort")
		"port":
			r["imps"].append("Port")
		"battery":
			r["imps"].append("Coastal Battery")
		"rail":
			r["rail"] = true
			ter.lay_rail(r)
			if p.cur.get("rail_free", 0) > 0:
				p.cur["rail_free"] -= 1
		"road":
			ter.lay_road(r)
	develop(p, r, what)
	s.emit("develop", {"pid": p.pid, "region": r["name"], "text": "%s builds %s at %s" % [p.civ, {"level": "tier %d" % r["level"], "city": "a City", "fort": "a Fort", "port": "a Port", "rail": "a railway", "battery": "a Coastal Battery", "road": "roads"}[what], r["name"]]})
	return true


func free_levelup(p: PlayerState) -> void:
	var rs: Array = s.owned(p.pid).filter(func(r): return r["level"] < 3 and dev_ok(p, r))
	if rs.is_empty():
		return
	rs.sort_custom(func(a, b): return [a["level"], a["name"]] > [b["level"], b["name"]])
	rs[0]["level"] += 1
	develop(p, rs[0], "level")


func enh_slots(r: Dictionary) -> int:
	return int(r["level"] >= 2) + int(r["level"] >= 3) + int(r["imps"].has("City")) + int(r["imps"].has("Port")) \
		+ int(not r["circle"].is_empty() and r["circle"]["favour"] >= 2) + int(r["imps"].has("Fort"))


## A development opens an enhancement slot (drafted later, one draft per round).
func develop(p: PlayerState, r: Dictionary, what: String) -> void:
	var slots := enh_slots(r)
	if not tm.whole(r):
		slots = mini(slots, int(q.get("partial_enh", 5)))      # more enhancements need the whole region
	if r["enh"].size() < min(5, slots):
		p.draft_q.append(r["name"])
	s.stat("dev_" + what)
	if s.rng.randf() < 0.4:
		mg.reveal(r, "develop")


func draft_enhancement(p: PlayerState, rname: String, rare_only: bool = false) -> void:
	var r: Dictionary = s.regions[rname]
	if r["owner"] != p.pid:
		return
	var ENH: Dictionary = Content.table("ENH")
	var rar: Array = Content.table("RARITY")
	var fams: Array = Content.table("REGION_FAMILIES").get(r["tag"], ["works", "gold"]).duplicate()
	if not r["circle"].is_empty() and r["circle"]["favour"] >= 2:
		fams += ["arcane", "arcane"]
	fams += p.favoured
	if p.unique != "":
		fams.append(p.unique)
	if r["level"] >= 3:
		fams.append("free")
	if r["imps"].has("City"):
		fams.append("surge")
	var offers: Array = []
	for i in 3:
		for j in 10:
			var fam: String = s.pick(fams)
			var u := s.rng.randf()
			var t := 2 if (rare_only or u < float(rar[2])) else (1 if u < float(rar[2]) + float(rar[1]) else 0)
			if not ENH.has(fam) or ENH[fam][t] == null:
				continue
			if fam in ["free", "surge"] and t != 2:
				continue
			if not offers.has([fam, t]):
				offers.append([fam, t])
				break
	if offers.is_empty():
		return
	var pick = decide(p, "enhancement", offers, {"region": rname})
	if pick != null:
		_apply_enhancement(p, rname, pick)


func _apply_enhancement(p: PlayerState, rname: String, pick: Array) -> void:
	var r: Dictionary = s.regions[rname]
	if r["owner"] != p.pid:
		return
	if s.rng.randf() < 0.5:
		mg.reveal(r, "enhance")
	r["enh"].append([pick[0], int(pick[1])])
	s.stat("enh_drafted")
	var n_enh := 0
	for x in s.owned(p.pid):
		n_enh += x["enh"].size()
	var ms: int = min(int(q["enh_vp_cap"]), n_enh / int(q["enh_vp_every"]))
	if ms > p.enh_vp:
		vp(p, "Enhancements", ms - p.enh_vp)
		p.enh_vp = ms


func best_slot_region(p: PlayerState) -> String:
	var best := ""
	for r in s.owned(p.pid):
		if r["enh"].size() < min(5, max(1, enh_slots(r))):
			if best == "" or r["level"] > s.regions[best]["level"] or (r["level"] == s.regions[best]["level"] and r["name"] > best):
				best = r["name"]
	return best


# ================================================================== growth
func settle(p: PlayerState) -> bool:
	var cands: Array = adj_owned(p.pid).filter(func(n): return free_wild(n))
	if cands.is_empty():
		return false
	cands.sort_custom(func(a, b): return [s.regions[a]["good"] != "", a] > [s.regions[b]["good"] != "", b])
	take(p, cands[0], "settle")
	return true


func expand_cost(p: PlayerState) -> int:
	var n := tm.land(p.pid)
	var c := roundi(float(q["expand_base"]) + float(q["expand_per"]) * n) - (2 if p.perks.has("settlers") else 0)
	if tm.on():
		return maxi(1, roundi(c * float(q.get("expand_terr_mult", 0.5))))
	return maxi(2, c)


func expand_targets(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for n in r["adj"]:
		if free_wild(n):
			out.append(n)
	out.sort()
	return out


func expand(p: PlayerState, target: String) -> bool:
	var c := expand_cost(p)
	if not free_wild(target):
		return false
	var n_t: int = int(q.get("expand_terr", 2)) if tm.on() else 0
	if ter.on():
		while n_t > 1 and c + ter.expand_extra(p, target, n_t) > p.works:
			n_t -= 1
		var extra := ter.expand_extra(p, target, n_t)
		c += extra
		if c <= p.works:
			s.stat("expand_terrain_extra", extra)
	if c > p.works:
		return false
	p.works -= c
	p.expanded_this_turn += 1
	tm.take_n = n_t
	take(p, target, "settle")
	tm.take_n = 0
	s.stat("grow_expand")
	return true


func voyage_ok(pid: int, rn: String) -> bool:
	if not free_wild(rn) or s.regions[rn]["seas"].is_empty():
		return false
	for n in s.regions[rn]["adj"]:
		if s.regions[n]["owner"] == pid:
			return false
	return not foreign_adj(pid, rn)


var _vs_cache := {}


func voyage_sites(p: PlayerState, r: Dictionary) -> Array[Dictionary]:
	var key := "%d/%d/%s/%d/%d" % [s.turn, p.pid, ",".join(r["seas"]), s.voyages.size(), s.epoch]
	if _vs_cache.get("key", "") == key:
		return _vs_cache["out"]
	var d := sea_bfs(Array(r["seas"]), 10, mil.unsafe_seas(p))
	var aimed := {}
	for v in s.voyages:
		aimed[v["target"]] = true
	var out: Array[Dictionary] = []
	for rn in s.region_names:
		if aimed.has(rn) or not voyage_ok(p.pid, rn):
			continue
		var best := 99
		for sz in s.regions[rn]["seas"]:
			if d.has(sz):
				best = min(best, int(d[sz]))
		if best < 99:
			var nb := 0
			for n in s.regions[rn]["adj"]:
				if free_wild(n) and not foreign_adj(p.pid, n):
					nb += 1
			out.append({"target": rn, "d": best, "nb": nb})
	_vs_cache = {"key": key, "out": out}
	return out


func voyage_gold(d: int) -> float:
	return float(q["voyage_gold"]) + float(q["voyage_gold_per"]) * d


func can_afford_voyage(p: PlayerState, d: int) -> bool:
	return p.gold >= voyage_gold(d) and p.works >= float(q["voyage_works"]) and p.stock["Grain"] >= float(q["voyage_grain"])


func launch_voyage(p: PlayerState, r: Dictionary, site: Dictionary) -> bool:
	var d := int(site["d"])
	if not can_afford_voyage(p, d) or not voyage_ok(p.pid, site["target"]):
		return false
	var g := voyage_gold(d)
	p.gold -= g
	p.works -= float(q["voyage_works"])
	p.stock["Grain"] -= float(q["voyage_grain"])
	p.sailed_this_turn = true
	s.voyages.append({"pid": p.pid, "target": site["target"], "from": r["name"], "d": d, "arrive": s.turn + 1 + d / 3, "gold": g})
	s.stat("voyage_launched")
	s.emit("voyage", {"pid": p.pid, "from": r["name"], "target": site["target"], "text": "%s sets sail from %s toward %s" % [p.civ, r["name"], site["target"]]})
	return true


func voyages_round() -> void:
	for v in s.voyages.duplicate():
		if v["arrive"] > s.turn:
			continue
		s.voyages.erase(v)
		var p: PlayerState = s.players[v["pid"]]
		if s.owned(p.pid).is_empty():
			continue
		var t: String = v["target"]
		var goal := {}
		for sz in s.regions[t]["seas"]:
			goal[sz] = true
		var unsafe := mil.unsafe_seas(p)
		if not goal.is_empty() and goal.keys().all(func(sz): return unsafe.has(sz)) and s.rng.randf() < float(q["voyage_loss"]):
			s.stat("voyage_lost")
			s.emit("voyage_lost", {"pid": p.pid, "text": "%s's expedition is lost at sea" % p.civ})
			continue
		if bool(q.get("v3_voyages", true)) and p.civ != "Jubal Haikhor":
			# v3: the ship drifts; it lands on a random free coast within reach of its heading
			var vr := RandomNumberGenerator.new()
			vr.seed = hash([s.world_seed, s.turn, p.pid, t, "drift"])
			var pool: Array = []
			for sz in goal:
				for sz2 in [sz] + Array(s.seas[sz].get("adj", [])):
					if not s.seas.has(sz2):
						continue
					for rn in s.seas[sz2]["regions"]:
						if voyage_ok(p.pid, rn) and not pool.has(rn):
							pool.append(rn)
			pool.sort()
			if not pool.is_empty():
				t = pool[vr.randi_range(0, pool.size() - 1)]
				s.stat("voyage_drifted")
		if not voyage_ok(p.pid, t):
			var alt: Array = []
			for sz in goal:
				for rn in s.seas[sz]["regions"]:
					if voyage_ok(p.pid, rn) and not alt.has(rn):
						alt.append(rn)
			alt.sort()
			if alt.is_empty():
				p.gold = min(float(q["gold_cap"]), p.gold + v["gold"] / 2.0)
				s.stat("voyage_failed")
				s.emit("voyage_failed", {"pid": p.pid, "text": "%s's expedition finds %s already claimed" % [p.civ, t]})
				continue
			t = alt[0]
		tm.take_whole = true
		take(p, t, "settle")
		t = tm.resolve(t)
		if s.regions[t]["owner"] != p.pid:
			var h := tm.holding_of(s.regions[t]["geo"], p.pid) if tm.on() else {}
			if not h.is_empty():
				t = h["name"]
		s.stat("voyage_landed")
		p.v3["landings"] = int(p.v3.get("landings", 0)) + 1
		p.discovery += 2
		s.first("colony_landed")
		var nb: Array = Array(s.regions[t]["adj"]).filter(func(n): return free_wild(n) and not foreign_adj(p.pid, n))
		nb.sort_custom(func(a, b): return [s.regions[a]["good"] != "", s.regions[a]["landmark"] != "", b] > [s.regions[b]["good"] != "", s.regions[b]["landmark"] != "", a])
		if not nb.is_empty():
			take(p, nb[0], "settle")
		tm.take_whole = false


func colony_encounter(p: PlayerState) -> bool:
	var far: Array = s.region_names.filter(func(rn): return s.regions[rn]["far"] and voyage_ok(p.pid, rn))
	if far.is_empty():
		return false
	take(p, s.pick(far), "settle")
	s.stat("enc_colony")
	return true


func organic_growth(p: PlayerState) -> void:
	if p.ledger.is_empty() or p.ledger.get("short", {}).get("people", 0.0) > 0:
		return
	var spare: float = p.stock["Grain"] - float(q["grow_reserve"])
	if spare <= 0:
		return
	var ch: float = min(float(q["grow_cap"]), float(q["grow_rate"]) * spare)
	if p.policies.has("Homestead Act"):
		ch = min(0.8, ch * 1.6)
	if s.rng.randf() >= ch:
		return
	var cands := {}
	for r in s.owned(p.pid):
		if r["level"] >= 2 and r["content"] and not r["unrest"] and not r["cut_off"]:
			for n in r["adj"]:
				if free_wild(n):
					cands[n] = true
	if cands.is_empty():
		return
	var names: Array = cands.keys()
	names.sort()
	var best: String = names[0]
	for n in names:
		if [s.regions[n]["good"] == "Grain", s.regions[n]["good"] != ""] > [s.regions[best]["good"] == "Grain", s.regions[best]["good"] != ""]:
			best = n
	for _i in (int(q.get("terr_grow", 1)) if tm.on() else 1):
		var b := tm.resolve(best)
		if s.regions.has(b) and not s.regions[b].get("gone", false) and free_wild(b):
			take(p, b, "settle")
	p.stock["Grain"] -= 1.0
	s.stat("grow_organic")


## Taking land: whole regions, or territories of them when the territories rules are on.
func take(p: PlayerState, rname: String, how: String) -> void:
	if tm.on():
		tm.take(p, rname, how)
	else:
		_take_region(p, rname, how)


func _take_region(p: PlayerState, rname: String, how: String) -> void:
	var r: Dictionary = s.regions[rname]
	var old: int = r["owner"]
	if old >= 0:
		var po: PlayerState = s.players[old]
		for pile in [po.deck, po.hand, po.discard]:
			pile.erase("R:" + rname)
		po.routes.erase(rname)
		if how in ["conquest", "annex", "defect"]:
			po.claims[rname] = [p.pid, s.turn + 12]
			est_add(po, "Nobility", -1.5)
		for a in s.armies:
			if a["owner"] == old and a["reg"] == rname:
				var home := s.owned_names(old)
				home.erase(rname)
				a["reg"] = po.capital if (s.regions[po.capital]["owner"] == old and po.capital != rname) else (home[0] if not home.is_empty() else "")
		s.armies = s.armies.filter(func(a): return a["reg"] != "")
	if how == "settle" and p.perks.has("settlers"):
		add_unit(p, "Levy")
	if how == "settle" and r["kind"] == "wild" and s.rng.randf() < 0.12:
		s.stat("beasts")
		var ar := mil.armies_of(p.pid)
		if not ar.is_empty():
			ar[0]["units"].pop_back()
		else:
			p.renown = max(0, p.renown - 1)
		p.renown = min(int(q["renown_cap"]), p.renown + 1)
	if not r["circle"].is_empty():
		r["circle"]["favour"] = 0
		r["druid_ward"] = false
	if r["landmark"] in ["The Ruins of the Forgotten Empire", "Ruins of the Forgotten Empire"]:
		if not r.get("legacy_given", false):
			r["legacy_given"] = true
			p.renown = min(int(q["renown_cap"]), p.renown + 3)
			vp(p, "Landmarks", 1)
		for n in r["adj"]:
			var o2: int = s.regions[n]["owner"]
			if o2 >= 0 and o2 != p.pid:
				p.claims[n] = [o2, s.turn + 12]
	r["owner"] = p.pid
	r["garrison"] = []
	r["prev"] = old
	r["conq"] = s.turn if how == "conquest" else -1
	r["unrest"] = false
	if how == "conquest":
		r["restless"] = true
	if how in ["conquest", "defect"] and old >= 0:
		r["lean"] = old
	elif how in ["conquest", "defect"] and r["npc"] != "":
		r["lean"] = r["npc"]
	elif how == "settle":
		var fo: Array = []
		for n in r["adj"]:
			var o3: int = s.regions[n]["owner"]
			if o3 >= 0 and o3 != p.pid and not fo.has(o3):
				fo.append(o3)
		r["lean"] = s.pick(fo) if not fo.is_empty() and s.rng.randf() < 0.5 else null
	p.discard.append("R:" + rname)
	p.claims.erase(rname)
	for x in s.players:
		if x.routes.has(rname) and (x.pid == p.pid or at_war(x.pid, p.pid)):
			x.routes.erase(rname)
	s.disp.erase("%s|%d" % [rname, p.pid])
	s.epoch += 1
	s.stat("grow_" + how)
	s.emit("take", {"pid": p.pid, "region": rname, "how": how, "text": "%s takes %s (%s)" % [p.civ, rname, how]})


# ================================================================== round end
func end_round() -> void:
	var t := s.turn
	if hex_rules():
		sync_hexes()
	if bool(q.get("draft", true)):
		for pd in s.players:
			draft(pd)
	for a in s.armies:
		a["formation"] = a.get("formation_next", a.get("formation", "line"))
	coastal_round()
	if s3.on():
		if hex_rules():
			s3.disputes_round()
		s3.alliances_round()
		s3.bazaar_round()
	for pn in s.players:
		nation_round(pn)
	if t in [4, 8]:
		for k in ["grow_expand", "grow_organic", "grow_claim", "voyage_launched", "voyage_landed", "conquests", "cs_annexed"]:
			s.stats["probe_%s@%d" % [k, t]] = s.stats.get(k, 0.0)
	if t in [4, 8, 12]:                     # parity probe: army power, land and gold by plan
		for pp in s.players:
			var pw := 0.0
			for a in mil.armies_of(pp.pid):
				pw += Cpu.power(a["units"])
			s.stat("probe_pow%d_%s" % [t, pp.focus], pw)
			s.stat("probe_n%d_%s" % [t, pp.focus])
			s.stat("probe_land%d_%s" % [t, pp.focus], tm.land(pp.pid))
			s.stat("probe_gold%d_%s" % [t, pp.focus], pp.gold)
	if ter.on():
		ter.attrition_round()
	for p in s.players:
		if not wars_of(p.pid).is_empty():
			p.last_war = t
		econ.route_income(p)
		if p.mob >= 2:
			for a in mil.armies_of(p.pid):
				a["morale"] = max(a["morale"], 4.0 + p.mob)
		if wars_of(p.pid).is_empty() and p.mob > 0:
			p.mob -= 1
			remove_issue(p, "Mobilization")
		mil.army_claims(p)
		mil.field_works(p)
		if p.estates.has("Chancery") and t % 3 == 0:
			p.spies = min(int(q["spy_cap"]), p.spies + 1)
			s.stat("spies_gained")
		if p.t("Nobility") >= 3 and t % 2 == 0:
			p.renown = min(int(q["renown_cap"]), p.renown + 1)
		if p.t("Clergy") >= 3 and t % 3 == 0 and remove_issue(p):
			s.stat("purged")
		if p.wonders.has("Mirror of the Fey Court"):
			for e in p.estates:
				est_add(p, e, 0.3)
		var cities := s.owned(p.pid).filter(func(r): return r["imps"].has("City")).size()
		if cities >= 4 and not s3.on():
			p.fourth["bureaucracy"] = true
		soc.estates_round(p)
		if s3.on():
			s3.ministers_round(p)
			s3.roads_round(p)
		econ.concession_vp(p)
		econ.upkeep(p)
		econ.economy_round(p)
		organic_growth(p)
		mg.landmarks_round(p)
		soc.cs_quests_round(p)
		if p.perks.has("festivals") and t % 3 == 0 and categories(p).has("Luxuries"):
			p.renown = min(int(q["renown_cap"]), p.renown + 1)
		if s3.on():
			s3.petitions_round(p)
		else:
			soc.petitions_round(p)
		if p.is_cpu:
			cpu_decider.call(self, p, "end_of_round", [true], {})
	for p in s.players:
		if p.is_cpu or (p.orders.is_empty() and p.memory.get("auto_sell", true)):
			cpu_decider.call(self, p, "exports", [true], {})
	econ.market_clear()
	for p in s.players:
		econ.overflow(p)
	voyages_round()
	contact_round()
	mg.veil_round()
	mil.pirates_round()
	soc.unrest_round()
	soc.disposition_round()
	soc.war_measures_all()
	mil.war_round()
	for g in s.price:
		s.price[g] = min(float(Content.table("PRICE")[g]) + 2, s.price[g] + (1 if s.price[g] < float(Content.table("PRICE")[g]) else 0))
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] == -1 and r["kind"] in ["kingdom", "militarist", "gp"] and t % 4 == 0 and r["garrison"].size() < 4:
			r["garrison"].append({"t": "Conscripts", "hp": 10.0, "xp": 0})
	if t % int(q["award_reveal"]) == 0:
		for p in s.players:
			var unk: Array = s.award_set.filter(func(a): return not p.known_awards.has(a))
			if not unk.is_empty():
				var others: Array = unk.filter(func(a): return s.players.any(func(x): return x != p and x.known_awards.has(a)))
				p.known_awards.append(s.pick(others if not others.is_empty() else unk))
	mil.credit_conquests()
	if bool(q.get("v3_world", true)):
		world_round()
	if s.turn >= s.rounds:
		final_scoring()
		s.over = true


func contact_round() -> void:
	for p in s.players:
		if p.contact_t >= 0:
			continue
		for r in s.owned(p.pid):
			var hit := false
			for n in r["adj"]:
				var o: int = s.regions[n]["owner"]
				if o >= 0 and o != p.pid:
					hit = true
					break
			if hit:
				p.contact_t = s.turn
				s.first("land_contact")
				break


# ================================================================== scoring
func dev_points(p: PlayerState) -> int:
	var t := 0
	for r in s.owned(p.pid):
		t += r["level"] - 1 + int(r["imps"].has("City"))
	return t


func award_value(p: PlayerState, name: String) -> float:
	var own := s.owned(p.pid)
	match name:
		"Colonial Empire":
			return 2 * overseas(p).size() + p.routes.values().filter(func(m): return m == "sea").size()
		"Greatest Dominion":
			return tm.land(p.pid)
		"Grand Army":
			var hp := 0.0
			for a in mil.armies_of(p.pid):
				for u in a["units"]:
					hp += u["hp"]
			return snappedf(hp, 0.1)
		"Glory":
			return p.bwins
		"Conquests":
			return own.filter(func(r): return r["conq"] >= 0).size()
		"Workshop of the World":
			var v := 0
			for r in own:
				if r["tag"] == "Industrial":
					v += r["level"]
				if r["imps"].has("City"):
					v += 2
			return v
		"Grand Towns":
			return own.filter(func(r): return r["level"] >= 3).size()
		"Patron of the Arts":
			var v2 := 2 * p.wonders.size()
			for r in own:
				if Content.table("CULTURAL").has(r["rtype"]):
					v2 += r["level"]
			return v2
		"Contented Realm":
			var ce := 0.0
			for e in p.estates:
				ce += max(0.0, p.est.get(e, 0.0))
			return own.filter(func(r): return r["content"]).size() + snappedf(ce / 2.0, 0.1)
		"Merchant Princes":
			return p.routes.size()
		"Long Peace":
			return 0 if not wars_of(p.pid).is_empty() else s.turn - p.last_war
		"Kingmaker":
			return s.minors.filter(func(k): return s.get_rel(p.pid, k) >= 6).size()
		"Explorers' Society":
			return p.discovery
		"Curiosities":
			return p.legends + p.vp_src.get("Relics", 0)
		"Arcane Patronage":
			return 2 * mg.circles_of(p).size() + own.filter(func(r): return not r["circle"].is_empty() and r["circle"]["revealed"]).size()
		"Spymaster":
			return p.covert_log.get("wins", 0)
	return 0


func final_scoring() -> void:
	for p in s.players:
		var os := overseas(p)
		var nr := 0.0
		for r in s.owned(p.pid):
			if r["conq"] < 0 or s.turn - r["conq"] >= int(q["dom_hold"]):
				var share := 1.0
				if tm.on():
					share = float(r["terr"].size()) / float(tm.size_of(r)) + (float(q.get("whole_dom", 0.0)) if tm.whole(r) else 0.0)
				nr += (float(q["dom_overseas"]) if os.has(r["name"]) else 1.0) * share
		var d := 0
		for m in q["dominion_ms"]:
			if int(nr) >= int(m):
				d += 1
		vp(p, "Dominion", d)
		var dv := dev_points(p)
		var e := 0
		for m in q["dev_ms"]:
			if dv >= int(m):
				e += 1
		vp(p, "Development", e)
	var AW: Dictionary = Content.table("AWARDS")
	for a in s.award_set:
		var c: Array = AW[a].duplicate()
		if s.seats <= 4 and c.size() > 2:
			c.pop_back()
		if s.seats >= 8 and c.size() >= 3:
			c.append(1)
		var vals := {}
		for p in s.players:
			var v := award_value(p, a)
			if not vals.has(v):
				vals[v] = []
			vals[v].append(p)
		var keys: Array = vals.keys()
		keys.sort()
		keys.reverse()
		var place := 0
		for v in keys:
			if place >= c.size() or v <= 0:
				break
			var g: Array = vals[v]
			var tot := 0.0
			for i in range(place, place + g.size()):
				tot += float(c[i]) if i < c.size() else 0.0
			var share := roundi(tot / g.size())
			for p in g:
				if share > 0:
					vp(p, "Awards", share)
					p.vp_src["aw:" + a] = p.vp_src.get("aw:" + a, 0) + share
			place += g.size()
	s.emit("game_over", {"text": "Game over"})


# ================================================================== player actions outside card play
## Public works contract: Gold buys a development anywhere (2 Gold per Industry; goods still needed).
func econ_contract(p: PlayerState, r: Dictionary) -> bool:
	if r["owner"] != p.pid or r["level"] >= 3 or not dev_ok(p, r):
		return false
	var cost := 2.0 * (4 if r["level"] == 1 else 8)
	if p.gold - cost < (4.0 if p.is_cpu else 0.0):
		return false
	var gd := dev_need(r)
	if gd != "" and p.stock.get(gd, 0.0) > 0:
		p.stock[gd] -= 1.0
	p.gold -= cost
	r["level"] += 1
	develop(p, r, "level")
	s.stat("contracts")
	return true


func recruit_spy(p: PlayerState) -> bool:
	if p.gold < 3 or p.spies >= int(q["spy_cap"]) or p.cur.get("spies_bought", 0) >= 2:
		return false
	p.gold -= 3
	p.spies += 1
	p.cur["spies_bought"] = p.cur.get("spies_bought", 0) + 1
	return true


func renown_cure(p: PlayerState) -> bool:
	if p.renown < 3 or not (p.deck + p.discard + p.hand).any(func(c): return c.begins_with("I:")):
		return false
	p.renown -= 3
	remove_issue(p)
	return true


func renown_estate(p: PlayerState, e: String) -> bool:
	if p.renown < 3 or not p.estates.has(e):
		return false
	p.renown -= 3
	est_add(p, e, 1.5)
	return true

# ================================================================== orders (simultaneous turns)
## Every CPU action goes through order(). Played live it just acts; while planning (on a snapshot clone) it also
## logs a reference-free copy that resolve_round() replays on the real state in the fixed step order.
var planning := false
var plan_log: Array = []

const STEP_OF_MODE := {"expand": 2, "voyage": 2, "expedition": 2, "envoy": 3, "covert": 3, "invest": 3, "route": 3}


func order(p: PlayerState, kind: String, a = null, b = null, c = null, d = null) -> bool:
	var ok := false
	var entry := {"kind": kind, "pid": p.pid}
	match kind:
		"play":
			entry["cmd"] = {"card": a["card"], "mode": a["mode"], "arg": a.get("arg"), "region": a.get("region", "")}
			ok = play(p, entry["cmd"])
		"build":
			entry["region"] = a["name"]; entry["what"] = b
			ok = build(p, a, b)
		"contract":
			entry["region"] = a["name"]
			ok = econ_contract(p, a)
		"callup":
			if p.mob < 3:
				callup(p)
				ok = true
		"add_unit":
			entry["unit"] = a
			add_unit(p, a)
			ok = true
		"merc":
			entry["unit"] = a
			if p.gold >= 4:
				add_unit(p, a)
				p.gold -= 4
				ok = true
		"move":
			entry["army"] = a["id"]; entry["to"] = b
			ok = a["owner"] == p.pid and mil.move_army(a, b)
		"attack", "extra_attack":
			entry["army"] = a["id"]; entry["target"] = b
			entry["storm"] = c if c != null else false
			entry["landing"] = d if d != null else false
			if kind == "extra_attack":
				p.energy += int(q["attack_cost"])
				a["acted"] = -1
				a["rest"] = -1
			ok = a["owner"] == p.pid and not mil.attack(p, a, b, entry["storm"], entry["landing"]).is_empty()
		"raid":
			entry["army"] = a["id"]; entry["target"] = b
			ok = a["owner"] == p.pid and mil.raid(p, a, b)
		"sail":
			entry["fleet"] = a["id"]; entry["to"] = b
			ok = a["owner"] == p.pid and mil.sail(a, b)
		"fight":
			entry["fleet"] = a["id"]; entry["target"] = b["id"]
			ok = a["owner"] == p.pid and not mil.fight(p, a, b).is_empty()
		"court":
			entry["region"] = a["name"]
			ok = mg.court(p, a)
		"rite":
			entry["region"] = a["name"]
			ok = mg.rite(p, a)
		"door":
			entry["region"] = a["name"]
			if p.mages >= mg.door_cost(p):
				p.mages -= mg.door_cost(p)
				mg.open_door(p, a)
				ok = true
		"fund":
			entry["wonder"] = a[0]; entry["amount"] = b
			if p.gold >= 3 * b and b > 0:
				p.gold -= 3 * b
				econ.fund_wonder(p, a, b)
				ok = true
		"spy":
			ok = recruit_spy(p)
		"renown_cure":
			ok = renown_cure(p)
		"renown_estate":
			entry["estate"] = a
			ok = renown_estate(p, a)
		"set_orders":
			entry["orders"] = a
			p.orders = a.duplicate()
			ok = true
		"bazaar":
			entry["card"] = a
			ok = s3.buy(p, a)
		"ally":
			entry["target"] = a
			ok = s3.propose(p, int(a))
		"declare":
			entry["target"] = a
			var tgt := int(a)
			if tgt != p.pid and not at_war(p.pid, tgt) and not allied(p.pid, tgt) and not mil.truce(p.pid, tgt):
				mil.declare(p, tgt)
				ok = true
		"double_time":
			entry["army"] = a["id"]
			ok = s3.double_time(p, a)
		"formation":
			entry["army"] = a["id"]; entry["form"] = b
			if a["owner"] == p.pid and b in ["column", "line", "cordon", "massed", "entrenched"]:
				a["formation_next"] = b
				if _has_spec(a, "Drillmaster") or a["units"].all(func(u): return u["t"] in Terrain.CAV_BASE or u["t"] == "Light Infantry"):
					a["formation"] = b
				ok = true
		"choice":
			entry["index"] = a
			if not p.pending.is_empty():
				resolve_choice(p, int(a))
				ok = true
		"summit":
			entry["stance"] = a
			p.v3["summit"] = a.duplicate(true)
			ok = true
		"stance":
			entry["key"] = a; entry["value"] = b
			p.v3[a] = b
			ok = true
	if planning and ok:
		plan_log.append(entry)
	return ok


## The resolve step of a logged order: 1 Home, 2 Claims, 3 Influence, 4 Movement and battles, 5 Market.
static func step_of(e: Dictionary) -> int:
	match e["kind"]:
		"play":
			return STEP_OF_MODE.get(e["cmd"]["mode"], 1)
		"move", "attack", "extra_attack", "raid", "sail", "fight":
			return 4
		"set_orders":
			return 5
		"double_time", "formation":
			return 4
		"ally", "declare":
			return 3
	return 1


func _army_by_id(id: int, fleets: bool = false) -> Dictionary:
	for x in (s.fleets if fleets else s.armies):
		if x["id"] == id:
			return x
	return {}


## Replay a logged order on this (real) state. false = the order failed (its target is gone or illegal).
func replay(e: Dictionary) -> bool:
	var p: PlayerState = s.players[e["pid"]]
	match e["kind"]:
		"play":
			return order(p, "play", e["cmd"])
		"build", "contract", "court", "rite", "door":
			if not s.regions.has(e["region"]):
				return false
			var r: Dictionary = s.regions[e["region"]]
			if e["kind"] == "build":
				return order(p, "build", r, e["what"])
			return order(p, e["kind"], r)
		"add_unit", "merc":
			return order(p, e["kind"], e["unit"])
		"move":
			var a := _army_by_id(e["army"])
			return not a.is_empty() and order(p, "move", a, e["to"])
		"attack", "extra_attack":
			var a2 := _army_by_id(e["army"])
			return not a2.is_empty() and order(p, e["kind"], a2, e["target"], e["storm"], e["landing"])
		"raid":
			var a3 := _army_by_id(e["army"])
			return not a3.is_empty() and order(p, "raid", a3, e["target"])
		"sail":
			var f := _army_by_id(e["fleet"], true)
			return not f.is_empty() and order(p, "sail", f, e["to"])
		"fight":
			var f2 := _army_by_id(e["fleet"], true)
			var t := _army_by_id(e["target"], true)
			return not f2.is_empty() and not t.is_empty() and order(p, "fight", f2, t)
		"fund":
			for w in s.wrow:
				if w[0] == e["wonder"]:
					return order(p, "fund", w, e["amount"])
			return false
		"renown_estate":
			return order(p, "renown_estate", e["estate"])
		"bazaar", "ally", "declare":
			return order(p, e["kind"], e.get("card", e.get("target")))
		"double_time", "formation":
			var a4 := _army_by_id(e["army"])
			return not a4.is_empty() and order(p, e["kind"], a4, e.get("form"))
		"choice":
			return order(p, "choice", e["index"])
		"summit":
			return order(p, "summit", e["stance"])
		"stance":
			return order(p, "stance", e["key"], e["value"])
		"set_orders":
			return order(p, "set_orders", e["orders"])
	return order(p, e["kind"])


## The tie ladder as a sort key: lower Standing (VP at the round start) first, then fewer regions,
## then a stand-off broken by a rotation that no seat can plan around (logged as a stand-off).
func ladder_key(p: PlayerState) -> Array:
	return [int(p.ledger.get("standing", p.vp)), s.owned(p.pid).size(), posmod(p.pid - s.turn, s.seats)]


## Resolve every seat's plan together: orders are grouped by step; inside a step each seat's orders keep their
## planned order, and seats alternate by the tie ladder, which is the published rule for every collision.
func resolve_round(plans: Dictionary) -> void:
	var seats: Array = plans.keys()
	seats.sort_custom(func(x, y): return ladder_key(s.players[x]) < ladder_key(s.players[y]))
	for stp in [1, 2, 3, 4, 5]:
		if stp == 4 and bool(q.get("v3_peace", true)):
			for k in s.wars.keys():
				if s.wars.has(k):
					mil.peace_talks_v3(k, s.wars[k])
		var queues := {}
		var any := false
		for pid in seats:
			queues[pid] = plans[pid].filter(func(e): return step_of(e) == stp)
			any = any or not queues[pid].is_empty()
		if not any:
			continue
		var pass_i := 0
		while true:
			var moved := false
			for pid in seats:
				if pass_i < queues[pid].size():
					moved = true
					var e: Dictionary = queues[pid][pass_i]
					s.stat("orders")
					if not replay(e):
						s.stat("orders_failed")
						s.stat("failed_" + e["kind"])
						if e["kind"] == "play":
							var p: PlayerState = s.players[pid]
							if p.hand.has(e["cmd"]["card"]):
								p.ledger["keep"] = p.ledger.get("keep", []) + [e["cmd"]["card"]]
			if not moved:
				break
			pass_i += 1


# ================================================================== mini-hexes (rules v3)
## The map as small hexes. A territory belongs to whoever its holding belongs to; claimed hexes of wild
## territories are kept in s.hown, and a nation that holds more than half of a territory's hexes takes it.
func hex_rules() -> bool:
	return tm.on() and bool(q.get("minihex_rules", true)) and s.mhex != null


func init_hexes() -> void:
	if not tm.on() or not bool(q.get("minihex_rules", true)):
		return
	var om := OrganicMap.new()
	om.minihex = float(q.get("minihex", 0.19))
	om.build(s, s.world_seed)
	var mh := MiniHex.new()
	mh.build(om, s, om.minihex)
	mh.om = null                       # keep only the grid (the sample grid is large)
	s.mhex = mh
	s.hown = {}
	sync_hexes()
	if ter.on():
		ter.build_roads()


func t_owner(tid: String) -> int:
	if not s.T.has(tid):
		return -1
	var o = s.regions[s.T[tid]["h"]].get("owner")
	return int(o) if o != null else -1


## Rules changed who holds a territory (conquest, cession, defection): its hexes follow.
func sync_hexes() -> void:
	if s.mhex == null:
		return
	var mh: MiniHex = s.mhex
	for tid in mh.hexes_of:
		var o := t_owner(tid)
		if o < 0:
			continue
		for i in mh.hexes_of[tid]:
			s.hown[i] = o


## Expand by land: settlers claim 3-7 free mini-hexes outward from the region, in a random direction where
## land is free; finishing territories you already hold part of first, favouring the target region; a hex in
## a territory a rival also holds part of may be taken (a border dispute). Majority of a territory takes it.
func expand_hexes(p: PlayerState, from: Dictionary, bias: String) -> int:
	var mh: MiniHex = s.mhex
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, p.pid, from["name"], "expand"])
	var start := {}
	for tid in from["terr"]:
		for i in mh.hexes_of.get(tid, []):
			start[i] = true
	var n := 3 + rng.randi_range(0, 2) + mini(2, int(p.stock.get("Grain", 0.0)) / 3) + (1 if p.focus == "explore" else 0) + (1 if s.stats.has("measure_Colonial Charter") else 0)
	var claimed := {}
	var front := start.duplicate()
	var rough := {"forest": 1, "hills": 1, "marsh": 1, "jungle": 1, "mountains": 2}
	var pen := 0
	for _k in 16:
		if claimed.size() >= n - pen:
			break
		var cands: Array = []
		var wts: Array = []
		for i in front:
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j < 0 or mh.water[j] == 1 or s.hown.has(j) or claimed.has(j):
					continue
				var t: String = mh.tid[j]
				if t == "" or not s.T.has(t) or t_owner(t) >= 0:
					continue
				var w := 1.0
				var mine := 0
				var theirs := 0
				for k2 in mh.hexes_of[t]:
					if s.hown.get(k2, -1) == p.pid or claimed.has(k2):
						mine += 1
					elif s.hown.has(k2):
						theirs += 1
				if theirs > 0:
					w = 0.18                       # about 1 in 6: spill into a territory a rival also holds part of
				elif mine > 0:
					w = 3.0
				elif s.T[t]["geo"] == bias or s.T[t]["h"] == bias:
					w = 2.0
				cands.append(j)
				wts.append(w)
		if cands.is_empty():
			break
		var tot := 0.0
		for w in wts:
			tot += w
		var x := rng.randf() * tot
		var pick: int = cands[-1]
		for ci in cands.size():
			x -= wts[ci]
			if x <= 0.0:
				pick = cands[ci]
				break
		claimed[pick] = true
		front[pick] = true
		pen = maxi(pen, rough.get(s.TT.get(mh.tid[pick], "plains"), 0)) if claimed.size() == 1 else pen
	for j in claimed:
		s.hown[j] = p.pid
		s.hclaim[j] = [p.pid, s.turn]
	s.stat("hexes_claimed", claimed.size())
	# same-hex settling: a free hex another nation also reached this round is rolled for (odds by the dispute factors)
	if s3.on():
		for i in front:
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j < 0 or claimed.has(j) or not s.hclaim.has(j):
					continue
				var hc: Array = s.hclaim[j]
				if int(hc[1]) != s.turn or int(hc[0]) == p.pid or s.hown.get(j, -1) != int(hc[0]) or rng.randf() > 0.25:
					continue
				var t3: String = mh.tid[j]
				if t3 == "" or t_owner(t3) >= 0:
					continue
				s.stat("same_hex_contests")
				if rng.randf() < Society3.edge_odds(s3.dispute_edge(t3, p.pid, int(hc[0]))):
					s.hown[j] = p.pid
					claimed[j] = true
					s.stat("same_hex_won")
	var touched := {}
	for j in claimed:
		touched[mh.tid[j]] = true
	var took := 0
	for t in touched:
		var mine := 0
		var others := {}
		for k2 in mh.hexes_of[t]:
			var o: int = s.hown.get(k2, -1)
			if o == p.pid:
				mine += 1
			elif o >= 0:
				others[o] = true
		if mine * 2 > mh.hexes_of[t].size() and t_owner(t) < 0:
			tm.take_territory(p, t, "expand")
			took += 1
			if not others.is_empty():
				s.stat("border_disputes")
	sync_hexes()
	return took


## End-of-round draft: 3 random court cards (no issues); take one or skip. Skipping pays early, costs later.
func draft(p: PlayerState) -> void:
	if s.owned(p.pid).is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, p.pid, "draft"])
	var pool: Array = Content.table("CARDS").keys().filter(func(c): return c != "Appoint Minister")
	pool.sort()
	var offer: Array = []
	var n_offer := (4 if p.civ in ["Ascended Emperor", "Khasadar"] else 3) + (1 if p.ministers.has("Academy") else 0)
	while offer.size() < n_offer and offer.size() < pool.size():
		var c: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not offer.has(c):
			offer.append(c)
	if s3.on() and s3.minister_candidate(p) != "" and not p.hand.has("C:Appoint Minister") and not p.deck.has("C:Appoint Minister") and not p.discard.has("C:Appoint Minister"):
		offer.append("Appoint Minister")
	var deck_n := p.deck.size() + p.discard.size() + p.hand.size()
	var skip_gold := 2 if deck_n <= 14 else (1 if deck_n <= 18 else (0 if deck_n <= 22 else -(1 + (deck_n - 23) / 4)))
	var pick = decide(p, "estate_card", offer, {"draft": true, "skip": skip_gold})
	if not p.is_cpu:
		return                             # a person answers in the draft dialog (apply_choice)
	var take := pick != null
	if p.is_cpu and take:
		# a CPU skips when the deck is already big and skipping is cheap, or when skipping pays and the pick is weak
		var cd: Array = Content.table("CARDS")[pick]
		var v := Cpu.eff_value(self, p, cd[1]) - float(cd[0]) * 0.5
		if pick != "Appoint Minister" and ((skip_gold > 0 and v < 1.0) or (deck_n >= 22 and v < 1.5 and p.gold + skip_gold >= 0)):
			take = false
	if take:
		p.discard.append("C:" + str(pick))
		s.stat("draft_taken")
	else:
		p.gold = maxf(0.0, p.gold + skip_gold)
		s.stat("draft_skipped")


## Intrigue (v3): spying and influence are paid with spies, not Energy. A spy is busy until next round.
func play_intrigue(p: PlayerState, cmd: Dictionary) -> bool:
	if p.spies - int(p.cur.get("spies_used", 0)) <= 0:
		return false
	var rn: String = cmd.get("region", "")
	var mode: String = cmd["mode"]
	var arg = cmd.get("arg")
	if mode == "covert":
		if not s.regions.has(rn) or s.regions[rn]["owner"] != p.pid or p.cur.get("covert", 0) >= 2:
			return false
		p.cur["covert"] = p.cur.get("covert", 0) + 1
		intr.covert(p, s.regions[rn], arg)
	elif mode == "envoy":
		soc.envoy(p, arg)
	else:
		return false
	p.cur["spies_used"] = int(p.cur.get("spies_used", 0)) + 1
	s.stat("intrigue_" + mode)
	return true


# ================================================================== generals and formations (v3)
const GENERALS := ["Cavalier", "Drillmaster", "Quartermaster", "Sapper", "Stalwart", "Firebrand", "Pathfinder", "Marshal",
	"Raider", "Mountaineer", "Old Guard", "Logistician", "Diplomat", "Arcanist", "Gambler"]
const FORMATION_ATT := {"line": 0, "column": -1, "cordon": -2, "massed": 1, "entrenched": -3, "siege": 0}
const FORMATION_DEF := {"line": 0, "column": -1, "cordon": 1, "massed": -1, "entrenched": 1, "siege": 0}


## A new army's general: 3 random specialties offered, the owner picks one (CPU: by its plan).
func pick_general(pid: int, id: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, pid, id, "general"])
	var offer: Array = []
	while offer.size() < 3:
		var g: String = GENERALS[rng.randi_range(0, GENERALS.size() - 1)]
		if not offer.has(g):
			offer.append(g)
	var pref := {"war": ["Firebrand", "Cavalier", "Marshal", "Raider"], "build": ["Stalwart", "Sapper", "Quartermaster"],
		"trade": ["Logistician", "Diplomat", "Stalwart"], "explore": ["Pathfinder", "Mountaineer", "Logistician"]}
	var focus: String = s.players[pid].focus if pid >= 0 and pid < s.players.size() else ""
	var pick: String = offer[0]
	for g in offer:
		if pref.get(focus, []).has(g):
			pick = g
			break
	return {"spec": pick, "wins": 0, "vet": ""}


func _has_spec(a: Dictionary, sp: String) -> bool:
	var g: Dictionary = a.get("general", {})
	return g.get("spec", "") == sp or g.get("vet", "") == sp


## Battle edge from formation and general.
func army_edge(a: Dictionary, attacking: bool) -> int:
	var f: String = a.get("formation", "line")
	var e: int = FORMATION_ATT.get(f, 0) if attacking else FORMATION_DEF.get(f, 0)
	if a["owner"] >= 0 and s.players[a["owner"]].civ == "Qolla" and a["units"].any(func(u): return Terrain.HEAVY.has(u["t"])):
		e += 1
	if attacking and _has_spec(a, "Firebrand"):
		e += 1
	if not attacking and _has_spec(a, "Stalwart") and f in ["entrenched", "cordon"]:
		e += 1
	if attacking and _has_spec(a, "Cavalier") and a["units"].any(func(u): return u["t"] in Terrain.CAV_BASE):
		e += 1
	if _has_spec(a, "Gambler"):
		e += 2 if s.rng.randf() < 0.5 else -1
	return e


func army_def_morale(a: Dictionary) -> float:
	return 1.0 if _has_spec(a, "Old Guard") else 0.0


## CPU standing formation orders for next round (a change takes a round; Drillmasters and all-light armies at once).
func cpu_formations(p: PlayerState) -> void:
	for a in mil.armies_of(p.pid):
		var want := "line"
		var threatened := false
		for w in wars_of(p.pid):
			for e in mil.armies_of(w):
				if dist(e["reg"], a["reg"], 2) <= 1:
					threatened = true
		if p.focus == "war" and not wars_of(p.pid).is_empty():
			want = "massed"
		elif threatened:
			want = "entrenched" if a["units"].size() >= 3 else "cordon"
		a["formation_next"] = want
		if _has_spec(a, "Drillmaster") or a["units"].all(func(u): return u["t"] in Terrain.CAV_BASE):
			a["formation"] = want


# ================================================================== world: types, race, unrest, summits, old kingdoms (v3)
const TYPE_YIELD := {"Farmland": {"Grain": 2}, "Pasture": {"Grain": 1}, "Fishery": {"Grain": 1}, "Plantation": {"Luxuries": 1},
	"Vineyard": {"Luxuries": 1}, "Forest": {"Steel": 1}, "Mine": {"Steel": 2}, "Quarry": {"Steel": 1}, "Prospect": {"gold": 2},
	"Mill Town": {"works": 2}, "Foundry": {"works": 1, "Steel": 1}, "Market Town": {"gold": 1}, "Harbour": {"gold": 1},
	"University Town": {"works": 1}, "Cathedral Town": {"gold": 1}, "Post Town": {"gold": 1}, "Capital": {"works": 2, "gold": 1}}


## Produce: every territory of the holding yields by its type (tier 1 base, +1 per tier above).
func produce_types(p: PlayerState, r: Dictionary) -> void:
	for tid in r["terr"]:
		var y: Dictionary = TYPE_YIELD.get(s.TTYPE.get(tid, ""), {}).duplicate()
		var ty0: String = s.TTYPE.get(tid, "")
		if p.civ == "Kahedriya" and ty0 in ["Farmland", "Pasture"]:
			y["Grain"] = y.get("Grain", 0) + 1
		if p.civ == "Mari Dorion" and ty0 == "Forest":
			y["Grain"] = y.get("Grain", 0) + 2
		var tier := maxi(1, int(r["level"]))
		for k in y:
			var v := float(y[k]) + float(tier - 1) * (1.0 if y[k] > 0 else 0.0) * 0.5
			if k == "works":
				p.works += v
			elif k == "gold":
				p.gold = minf(float(q["gold_cap"]), p.gold + v)
			else:
				p.stock[k] = p.stock.get(k, 0.0) + v
		s.stat("produce_" + s.TTYPE.get(tid, "none"))


func type_storage(p: PlayerState, gd: String) -> float:
	var add := 0.0
	for r in s.owned(p.pid):
		for tid in r["terr"]:
			var ty: String = s.TTYPE.get(tid, "")
			if ty in ["Market Town", "Harbour"]:
				add += 2.0
			elif ty in ["Farmland", "Pasture"] and gd == "Grain" and r["level"] >= 2:
				add += 1.0
			elif ty in ["Mine", "Foundry"] and gd == "Steel":
				add += 1.0
		if r.get("city", false) or r["level"] >= 3:
			add += 1.0
	return add


func world_round() -> void:
	var t := s.turn
	# Global Unrest: wars, rebellions, Rifts, exposed spies, famine
	var u: float = s.stats.get("unrest", 0.0)
	u += float(s.wars.size()) + float(s.stats.get("defections", 0.0) - s.stats.get("_def_seen", 0.0))
	s.stats["_def_seen"] = s.stats.get("defections", 0.0)
	u += 2.0 * float(s.stats.get("rifts_open", 0.0))
	u += float(s.stats.get("exposed", 0.0) - s.stats.get("_exp_seen", 0.0))
	s.stats["_exp_seen"] = s.stats.get("exposed", 0.0)
	if t >= 3:
		var ev := RandomNumberGenerator.new()
		ev.seed = hash([s.world_seed, t, "event"])
		u += float(ev.randi_range(0, 2))
	s.stats["unrest"] = u
	if s3.on() and not s.summit_call.is_empty():
		if int(s.summit_call["round"]) <= t:
			summit(s.summit_call["measures"])
			s.summit_call = {}
	elif u >= 8.0 + s.seats:
		if s3.on():
			s3.call_summit()
		else:
			summit()
		s.stats["unrest"] = (8.0 + s.seats) / 3.0
	# old kingdoms decline: outlying provinces break free from round 6
	if t >= 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([s.world_seed, t, "decline"])
		for n in s.region_names.duplicate():
			var r: Dictionary = s.regions[n]
			if r["owner"] == -1 and r["kind"] in ["kingdom", "militarist", "gp"] and not r.get("seat", false) and rng.randf() < 0.05:
				r["kind"] = "wild"
				r["npc"] = ""
				r["garrison"] = []
				s.stat("provinces_broke_free")
				s.stats["unrest"] = s.stats.get("unrest", 0.0) + 1.0
	# race: a nation at the target starts a 3-round countdown
	var target := int(q.get("race_target", 42))
	if not s.stats.has("countdown_from"):
		for p in s.players:
			if p.vp >= target:
				s.stats["countdown_from"] = t
				s.rounds = mini(s.rounds, t + 3)
				s.emit("countdown", {"text": "%s reaches %d VP: 3 rounds remain." % [p.civ, target]})
				break
	# timed measures run out
	for k in s.stats.keys():
		if str(k).begins_with("measure_") and s.stats[k] <= t:
			s.stats.erase(k)


const MEASURES := ["Ceasefire", "Trade Pact", "Colonial Charter", "Arms Limitation", "Recognition", "Sanctions"]


## A Summit: everyone attends or boycotts, then two random measures are voted on.
func summit(measures: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, "summit"])
	s.stat("summits")
	var leader := s.players[0]
	for p in s.players:
		if p.vp > leader.vp:
			leader = p
	var attend: Array = []
	for p in s.players:
		var boycott := (p == leader and not wars_of(p.pid).is_empty()) or (p.focus == "war" and rng.randf() < 0.4)
		if not p.is_cpu and p.v3.has("summit"):
			boycott = not bool(p.v3["summit"].get("attend", true))
		if boycott:
			p.renown = maxi(0, p.renown - 1)
			s.stat("boycotts")
		else:
			attend.append(p)
	var picks: Array = MEASURES.duplicate()
	s.shuffle(picks)
	if not measures.is_empty():
		picks = measures
	for m in picks.slice(0, 2):
		var aye := 0
		var nay := 0
		for p in attend:
			var w := 1 + mini(3, p.renown / 3) + (1 if p.ministers.has("Crown") or s3.support(p, "Crown") >= 4 else 0) + (2 if p.civ == "Abnite Kingdom" else 0)
			var yes := true
			match m:
				"Ceasefire": yes = p.focus != "war" or wars_of(p.pid).is_empty()
				"Arms Limitation": yes = p.focus != "war"
				"Sanctions", "Recognition": yes = p != leader
				"Colonial Charter": yes = p.focus in ["explore", "build"]
				"Trade Pact": yes = p.focus != "war"
			if not p.is_cpu and p.v3.has("summit"):
				var st: Dictionary = p.v3["summit"]
				yes = bool(st.get("votes", {}).get(m, yes))
				var spend := mini(int(st.get("renown", 0)), p.renown)
				if spend > 0:
					w += mini(3, spend)
			if yes:
				aye += w
			else:
				nay += w
		if aye <= nay:
			continue
		s.stat("measure_passed_" + m)
		for p in attend:
			if not p.is_cpu and p.v3.has("summit"):
				p.renown = maxi(0, p.renown - mini(3, int(p.v3["summit"].get("renown", 0))))
		for p in attend:
			p.renown = mini(10, p.renown + 1)
		match m:
			"Ceasefire":
				for k in s.wars.keys():
					mil.make_peace(k, s.wars[k], 0, 0)
			"Recognition":
				var best: PlayerState = attend[0] if not attend.is_empty() else leader
				for p in attend:
					if p != leader and p.renown > best.renown:
						best = p
				vp(best, "summit", 2)
			_:
				s.stats["measure_" + m] = s.turn + 4
				if m == "Sanctions":
					s.stats["sanctioned"] = leader.pid


## v3: a route pays nothing if an enemy army's footprint covers its far end (Cordon: also the neighbours).
func route_cut(p: PlayerState, rn: String) -> bool:
	if not hex_rules() or not s.regions.has(rn):
		return false
	var terr: Dictionary = s.regions[rn]["terr"]
	for b in s.armies:
		if b["units"].is_empty() or b["owner"] < 0 or b["owner"] == p.pid or not at_war(p.pid, b["owner"]):
			continue
		var bt: String = b.get("ter", "")
		if terr.has(bt):
			s.stat("routes_cut")
			return true
		if b.get("formation", "") == "cordon" and s.T.has(bt):
			for t in terr:
				if s.T[bt]["adj"].has(t):
					s.stat("routes_cut")
					return true
	return false


# ================================================================== v3: finite Veil, coastal batteries, war by marching, nations
## Spend Veil for magic. Below half a rite costs a mage more; at 0 magic is gone.
## The bible's magic stances: casts, sparing (one rite a round), rationed; none / suppress / relics / brokers never cast.
func can_cast(p: PlayerState) -> bool:
	var mg: String = Content.table("NATIONS").get(p.civ, {}).get("magic", "casts")
	return mg in ["casts", "sparing", "rationed"]


func veil_spend(p: PlayerState, n: float) -> bool:
	if s.veil < 0.0:
		return true
	if s.veil < n:
		s.stat("veil_blocked")
		return false
	if s.veil < (40.0 + 6.0 * s.seats) / 2.0:
		if p.mages < 3:
			return false
		p.mages -= 1
	if not can_cast(p):
		return false                       # nations that never cast
	s.veil -= n
	s.stat("veil_spent", n)
	if s.veil <= 0.0:
		s.veil = 0.0
		s.emit("veil_gone", {"text": "The Veil is gone. Magic has left the world."})
	return true


## Coastal Batteries (a unit that never moves, kept on its territory): each round they shell enemy fleets at war
## in the seas next to them; a fleet sitting off an enemy harbour blockades it.
func coastal_round() -> void:
	for r in s.region_names:
		var reg: Dictionary = s.regions[r]
		if reg["owner"] < 0 or not reg["imps"].has("Coastal Battery"):
			continue
		for f in s.fleets:
			if f["owner"] < 0 or f["owner"] == reg["owner"] or not at_war(reg["owner"], f["owner"]):
				continue
			if reg["seas"].has(f.get("sea", "")) and not f["ships"].is_empty():
				var sh: Dictionary = f["ships"][0]
				sh["hp"] = float(sh.get("hp", 3.0)) - 1.0
				s.stat("battery_hits")
				if sh["hp"] <= 0.0:
					f["ships"].remove_at(0)
					s.stat("battery_sinks")


## March in: an army ordered into a nation's land declares war on it (never on a Defensive Ally).
func march_declares(p: PlayerState, target: String) -> bool:
	if not s.regions.has(target):
		return false
	var o: int = s.regions[target]["owner"]
	if o < 0 or o == p.pid or at_war(p.pid, o):
		return true
	if allied(p.pid, o):
		s.stat("ally_attack_blocked")
		return false
	s.stat("war_by_marching")
	return true


## Defensive Alliance (relations 9+ stand for a pact until alliances get their own record).
func allied(a: int, b: int) -> bool:
	if s3 != null and s3.on():
		return s3.allied(a, b)
	return a >= 0 and b >= 0 and a != b and s.get_rel(a, b) >= 9


## Nation powers that are not plain perks.
func nation_setup() -> void:
	for p in s.players:
		match p.civ:
			"Adrora Coalition":
				for m in s.minors:
					s.set_rel(p.pid, m, mini(10, s.get_rel(p.pid, m) + 2))
			"Abnite Kingdom":
				p.renown = mini(10, p.renown + 2)


func nation_round(p: PlayerState) -> void:
	match p.civ:
		"Abnite Kingdom":
			if not s.owned(p.pid).filter(func(r): return r["kind"] == "capital").is_empty():
				p.renown = mini(10, p.renown + 1)
		"Amoridad":
			p.works += 2.0 + (1.0 if s.veil >= 0.0 and s.veil < (40.0 + 6.0 * s.seats) / 2.0 else 0.0)
		"Aurebor":
			p.stock["Grain"] = p.stock.get("Grain", 0.0) + float(p.routes.size())
		"Khasadar":
			if s.veil >= 0.0 and s.veil < (40.0 + 6.0 * s.seats) / 4.0:
				p.works += 2.0
