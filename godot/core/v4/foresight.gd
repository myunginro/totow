## What a play or an order would raise for its own nation, and what the estates would say to it: the speech notes
## under their portraits. Read-only: nothing is changed or rolled, and nothing hidden from the player is used.
##
## A deed is {"event", "info", "n", "sure", "later"}. `sure` is false when it hangs on a battle, a roll or another
## nation's consent; `later` when it comes in a later round (or, for Works flowing into a project, at Upkeep).
## Some events here are not the rules' own, only a change in something an objective counts: "gained" {key, n},
## "units_added" and "ships_added" {n}, "agent_placed", "wilds_made" {tid, type}, "route_standing".
extends RefCounted

const Voice := preload("res://core/v4/estate_voice.gd")
const RITE := "C:Rite: "

# ------------------------------------------------------------------ card plays
## Events an action would raise for its own player. [] if the play can't be made.
static func of_play(rules, p: PlayerState, card: String, action: String, arg: Dictionary) -> Array:
	var out: Array = []
	var c: Dictionary = rules.check_play(p, card, action, arg)
	if c["why"] != "":
		return out
	match action:
		"resolve":
			_paid(out, c["price"])
			_add(out, "issue_resolved", {"name": rules.iss.parts(card)[0]})
		"treaty":
			var t: Dictionary = rules.dip.treaty_by_id(int(card.substr(2)))
			if t["a"] == p.pid or t["b"] == p.pid:
				var gives: Dictionary = Content.table("DIPLOMACY")["treaties"][t["kind"]]["card"]
				_gained(out, "gold", int(gives.get("gold", 0)))
		"card":
			if card.begins_with(RITE):
				_rite(out, rules, p, card.trim_prefix(RITE), arg)
			else:
				_court_card(out, rules, p, card.substr(2), arg, c)
		_:
			var r: Dictionary = rules.s.regions[card.substr(2)]
			_region(out, rules, p, r, action, arg, c)
			_on_play(out, rules, r)
			# a Rail Junction lets one card take a second, different action
			var then: Dictionary = arg.get("then", {})
			if not then.is_empty() and then.get("action", action) != action and rules.dev.total(r, "two_actions") > 0:
				var second: Dictionary = rules.check_play(p, card, then["action"], then.get("arg", {}))
				if second["why"] in ["", "Not enough Energy."]:
					_region(out, rules, p, r, then["action"], then.get("arg", {}), second)
					_on_play(out, rules, r)
	return out


static func _region(out: Array, rules, p: PlayerState, r: Dictionary, action: String, arg: Dictionary, c: Dictionary) -> void:
	match action:
		"levy":
			var times := 2 if rules.dev.total(r, "levy_twice") > 0 else 1
			var yields: Dictionary = rules.dev.region_output(r)
			for k in yields:
				_gained(out, k, int(yields[k]) * times)
			if rules.won != null:
				_gained(out, "gold", int(rules.won.effect_in(p.pid, r["geo"], "levy_gold")))
		"muster":
			_paid(out, c["price"])
			var land := 0
			var ships := 0
			for t in arg.get("units", []):
				var u: Dictionary = rules.war.unit(t)
				if u.get("sea", false):
					ships += 1
					if float(u["guns"]) > 0.0:
						_add(out, "warship_built")
				else:
					land += 1
				_add(out, "mustered", {"unit": t})
			if land > 0:
				land += rules.dev.effects(r, "muster_extra").size()
				_add(out, "units_added", {"n": land})
			if ships > 0:
				_add(out, "ships_added", {"n": ships})
		"expand":
			_paid(out, c["price"])
			_settlers(out, rules, p, r, arg.get("target", ""))
		"voyage":
			_paid(out, c["price"])
			_add(out, "coast_landed", {}, false)
		"develop":
			_develop(out, rules, p, r, arg.get("id", ""), arg.get("tid", ""), c["price"], c["project"])
		"caravan":
			var dest: Dictionary = arg.get("dest", {})
			_paid(out, c["price"])
			_add(out, "route_opened", {"to": dest.get("to", ""), "sea": dest.get("sea", false)})
			_add(out, "route_standing", {}, false, true)


## What a region card's buildings give whenever it is played.
static func _on_play(out: Array, rules, r: Dictionary) -> void:
	_gained(out, "gold", rules.dev.total(r, "gold"))


## Settlers may win a territory when the most they can claim would give over half of it.
static func _settlers(out: Array, rules, p: PlayerState, r: Dictionary, target: String) -> void:
	var most: int = rules.settle.range_of(p, r, target, rules.expand_bonus(p, r))[1]
	var aims: Array = [target] if target != "" else rules.settle.targets(p, r)
	var within: Array = aims.filter(func(tid): return (int(rules.settle._held(tid, p.pid)) + most) * 2 \
		> rules.s.mhex.hexes_of.get(tid, []).size())
	if within.is_empty():
		return
	# which territory it would be is only known when there is just one
	_add(out, "territory_gained", {"tid": within[0], "how": "expand"} if within.size() == 1 else {"how": "expand"}, false)


## A development, paid now or opened as a project.
static func _develop(out: Array, rules, p: PlayerState, r: Dictionary, id: String, tid: String, price: Dictionary,
		project: bool) -> void:
	if project:
		_project(out, rules, p, tid, price)
	else:
		_paid(out, price)
	_built(out, rules, id, tid, project)


static func _built(out: Array, rules, id: String, tid: String, later: bool) -> void:
	_add(out, "built", {"id": id, "tid": tid, "family": rules.dev.data(id).get("family", ""),
		"type": rules.s.TTYPE.get(tid, "")}, true, later)


## A project takes its goods now; this round's spare labour flows in at Upkeep.
static func _project(out: Array, rules, p: PlayerState, tid: String, price: Dictionary) -> void:
	var goods: Dictionary = price.duplicate()
	goods.erase("works")
	_paid(out, goods)
	var put := mini(int(price.get("works", 0)), int(rules.ppl.labour(p, tid)))
	if put > 0:
		_add(out, "paid", {"key": "works", "n": put}, false, true)


static func _court_card(out: Array, rules, p: PlayerState, name: String, arg: Dictionary, c: Dictionary) -> void:
	var e: Dictionary = rules.card_effect(p, name)
	if e.has("survey"):
		for k in e.get("gain", {}):
			_gained(out, k, int(e["gain"][k]))
		var r: Dictionary = rules.s.regions.get(arg.get("region", ""), {})
		_develop(out, rules, p, r, arg.get("id", ""), arg.get("tid", ""), c["price"], c["project"])
		return
	if e.has("op") or (e.has("spymaster") and arg.has("op")):
		# only what success would bring: how it goes is not known
		_add(out, "operation_won", {"op": e.get("op", arg.get("op", "")), "rival": arg.get("pid", -1)}, false)
		if e.get("op", arg.get("op", "")) == "Steal":
			_add(out, "gained", {"key": arg.get("what", ""), "n": int(Content.table("OPERATIONS")["steal"])}, false)
	elif e.has("spymaster"):
		_add(out, "agent_placed", {"pid": arg.get("pid", -1)})
	_paid(out, e.get("cost", {}))
	for k in e.get("gain", {}):
		_gained(out, k, int(e["gain"][k]))
	for k in e.get("per_route", {}):
		_gained(out, k, int(e["per_route"][k]) * rules.active_routes(p).size())
	_gained(out, "renown", int(e.get("renown", 0)))
	var units: int = e.get("units", []).size() + int(e.get("merc", 0))
	if units > 0:
		_add(out, "units_added", {"n": units})
	if e.has("cure"):
		var cured: String = rules._cure_target(p, e["cure"], arg)
		if cured != "":
			_add(out, "issue_resolved", {"name": rules.iss.parts(cured)[0]})


## A circle's rite, checked as Veil.rite() checks it.
static func _rite(out: Array, rules, p: PlayerState, where: String, arg: Dictionary) -> void:
	var veil = rules.veil
	var over: bool = arg.get("over", false)
	var target = arg.get("target")
	var tid: String = veil._locate(where)
	if tid == "" or not veil.can_use_magic(p) or not veil.allied_circles(p).has(tid) or rules.s.veil < veil.rite_veil(over):
		return
	var limit := int(veil._q()["rites_per_round"].get(veil.stance(p), 0))
	if limit > 0 and rules.s.stats.get("rites_%d_%d" % [p.pid, rules.s.turn], 0.0) >= limit:
		return
	var effects: Dictionary = Content.table("CIRCLES4")[rules.s.T[tid]["circle"]["name"]]["over" if over else "rite"]
	for k in effects:
		if not veil._can(p, tid, k, int(effects[k]) if k != "gain" else 0, target):
			return
	if rules.owner_of(tid) == p.pid:
		_add(out, "rite_cast_in", {"tid": tid, "by": p.pid})
	for k in effects:
		match k:
			"gain":
				for g in effects[k]:
					_gained(out, g, int(effects[k][g]))
			"resolve_issue":
				_add(out, "issue_resolved", {"name": rules.iss.parts(target)[0]})
			"close_rift":
				_add(out, "rift_closed", {"tid": target})
			"raise":
				_add(out, "units_added", {"n": int(effects[k])})


# ------------------------------------------------------------------ other orders
## The same for any order, with the args the game sends (a command without its "type").
static func of_order(rules, p: PlayerState, kind: String, args: Dictionary) -> Array:
	var out: Array = []
	match kind:
		"play":
			return of_play(rules, p, args.get("card", ""), args.get("action", ""), args.get("arg", {}))
		"build":
			_build(out, rules, p, args.get("what", ""), args.get("tid", ""), args.get("into", ""))
		"march":
			_march(out, rules, p, args)
		"embark":
			_embark(out, rules, p, args)
		"declare":
			_declare(out, rules, p, args.get("on"), true)
		"break":
			_break(out, rules, p, int(args.get("treaty", -1)))
		"offer":
			_offer(out, rules, p, args.get("offer", {}))
		"answer":
			_answer(out, rules, p, args)
		"annex":
			_annex(out, rules, p, args)
		"claim_rebel":
			var tid: String = args.get("tid", "")
			var cost := {"gold": int(Content.table("OPERATIONS")["annex_rebel_gold"])}
			if rules.claimable(p).has(tid) and rules.spy.inciter(tid) == p.pid and not rules.ter.holder(tid) is int \
					and rules.can_pay(p, cost):
				_paid(out, cost)
				_add(out, "territory_gained", {"tid": tid, "how": "annex"})
		"arrears":
			var k: String = args.get("kingdom", "")
			if rules.king != null and rules.king.why_arrears(p, k) == "":
				var q: Dictionary = rules.king._q()
				_paid(out, {"gold": int(q["arrears_gold"])})
				_gained(out, "renown", int(q["arrears_renown"]))
		"court":
			var at: String = args.get("tid", "")
			if rules.veil != null and rules.veil.why_court(p, at) == "":
				_paid(out, rules.veil.court_cost(rules.s.T[rules.veil._locate(at)]["circle"]["name"]))
		"restore":
			var site: String = args.get("tid", "")
			if rules.won != null:
				var check: Dictionary = rules.won.check_restore(p, site)
				if check["why"] == "" and check["project"]:
					_project(out, rules, p, site, check["price"])
				elif check["why"] == "":
					_paid(out, check["price"])
		"choice":
			_choice(out, rules, p, args)
	return out


static func _build(out: Array, rules, p: PlayerState, what: String, tid: String, into: String) -> void:
	var c: Dictionary = rules.check_build(p, what, tid, into)
	if c["why"] != "":
		return
	var later: bool = c["project"]
	if later:
		_project(out, rules, p, tid, c["price"])
	else:
		_paid(out, c["price"])
	if what == "rail":
		_add(out, "rail_built", {"tid": tid}, true, later)
	elif what == "wilds":
		_add(out, "wilds_made", {"tid": tid, "type": into}, true, later)


## An army ordered across a border declares war on the way; ending on a foe's land means a fight.
static func _march(out: Array, rules, p: PlayerState, args: Dictionary) -> void:
	var a: Dictionary = rules.war.army(int(args.get("army", -1)))
	var at: Variant = args.get("hex")
	if a.is_empty() or a["owner"] != p.pid or a["units"].is_empty() or not (at is Array or at is Vector2i):
		return
	var to := Vector2i(int(at[0]), int(at[1])) if at is Array else at as Vector2i
	var mh: MiniHex = rules.s.mhex
	var path: Array = rules.ter.march_path(rules.ter.march_field(a), to)["path"]
	if path.is_empty() or not mh.index.has(to):
		return
	var sight: PackedByteArray = rules.war.sight(p.pid)
	var known: Dictionary = rules.s.explored.get(p.pid, {})
	var met := {}
	for i in range(1, path.size()):
		var k: Vector2i = path[i]
		if not mh.index.has(k) or not (known.has(k) or sight[mh.index[k]] == 2):
			continue
		var tid: String = mh.tid[mh.index[k]]
		if rules.veil != null and rules.veil.is_rift(tid):
			continue
		var h: Variant = rules.ter.holder(tid)
		if h == null or rules.war.allied(p.pid, h) or met.has(h):
			continue
		if not rules.war.hostile(p.pid, h):
			if h is int and not rules.dip.treaty(p.pid, h, "Peace").is_empty():
				return          # a peace stops the march at the border
			_declare(out, rules, p, h, false)
		met[h] = true
	var last: String = mh.tid[mh.index[to]]
	var holder: Variant = rules.ter.holder(last) if known.has(to) or sight[mh.index[to]] == 2 else null
	var foe: bool = holder != null and not rules.war.allied(p.pid, holder) and (rules.war.hostile(p.pid, holder) or met.has(holder))
	# or an enemy army in plain sight stands there
	var seen: Array = rules.s.armies.filter(func(b): return rules.war.hostile(p.pid, b["owner"]) \
		and rules.ter.army_seen(p.pid, sight, b) and mh.footprint(b).has(to))
	if foe or not seen.is_empty():
		_add(out, "battle_won", {"against": holder if foe else seen[0]["owner"]}, false)
	if foe and holder is String:
		_add(out, "territory_gained", {"tid": last, "how": "conquest"}, false)


## A landing on another's land declares war and is fought.
static func _embark(out: Array, rules, p: PlayerState, args: Dictionary) -> void:
	var a: Dictionary = rules.war.army(int(args.get("army", -1)))
	var tid: String = args.get("to", "")
	if a.is_empty() or a["owner"] != p.pid or not rules.s.T.has(tid):
		return
	var h: Variant = rules.ter.holder(tid)
	if h == null or rules.war.allied(p.pid, h):
		return
	if not rules.war.hostile(p.pid, h):
		if h is int and not rules.dip.treaty(p.pid, h, "Peace").is_empty():
			return
		_declare(out, rules, p, h, false)
	_add(out, "battle_won", {"against": h}, false)
	if h is String:
		_add(out, "territory_gained", {"tid": tid, "how": "conquest"}, false)


static func _declare(out: Array, rules, p: PlayerState, q: Variant, sure: bool) -> void:
	if q == null or rules.s.wars.has(rules.war.war_key(p.pid, q)) or (q is int and (q == p.pid or q < 0)):
		return
	if not q is int:
		return
	for t in rules.dip._pacts(p.pid, q):
		_broken(out, rules, p, t, sure)
	if rules.dip._trades_with(p.pid, q):
		_add(out, "war_with_partner", {"on": q}, sure)
	# merchants on their way across the new enemy's land are taken
	for r in rules.s.trade:
		if r["owner"] == p.pid and r["state"] == "journey" and rules.trade._crossing(r, [q]) >= 0:
			_add(out, "route_cut", {}, sure)


## Tearing up a treaty: the word broken, and whatever was pledged.
static func _broken(out: Array, rules, p: PlayerState, t: Dictionary, sure: bool) -> void:
	var bond: Dictionary = t["surety"].get(p.pid, {})
	for k in Content.table("DIPLOMACY")["goods"]:
		var n := mini(int(bond.get(k, 0)), int(rules._have(p, k)))
		if n > 0:
			_add(out, "paid", {"key": k, "n": n}, sure)
	for tid in bond.get("cede", []):
		if rules.owner_of(tid) == p.pid:
			_add(out, "territory_lost", {"tid": tid, "how": "ceded"}, sure)
	_add(out, "word_broken", {"against": t["b"] if t["a"] == p.pid else t["a"]}, sure)


static func _break(out: Array, rules, p: PlayerState, id: int) -> void:
	var t: Dictionary = rules.dip.treaty_by_id(id)
	if t.is_empty() or (t["a"] != p.pid and t["b"] != p.pid) or (not rules.dip._has_card(t["kind"]) and t["kind"] != "Embargo"):
		return
	_broken(out, rules, p, t, true)


## An offer of our own: all of it waits on the other side.
static func _offer(out: Array, rules, p: PlayerState, offer: Dictionary) -> void:
	var o := offer.duplicate(true)
	o["from"] = p.pid
	if o.has("to") and rules.dip.check(o) == "":
		_deal(out, rules, o, o.get("give", {}), o.get("get", {}), false, int(o["to"]))


static func _answer(out: Array, rules, p: PlayerState, args: Dictionary) -> void:
	var o: Dictionary = rules.dip.offer_by_id(int(args.get("id", -1)))
	if o.is_empty() or o["to"] != p.pid or o["state"] != "open":
		return
	var counter: Dictionary = args.get("counter", {})
	if not counter.is_empty():
		var back := counter.duplicate(true)
		back["to"] = o["from"]
		_offer(out, rules, p, back)
		return
	# only our own purse is looked at: the other side's stores are secret
	var mine: Dictionary = o.get("get", {})
	if args.get("yes", false) and (int(mine.get("rounds", 0)) > 0 or rules.can_pay(p, rules.dip._goods(mine))):
		_deal(out, rules, o, mine, o.get("give", {}), true, int(o["from"]))


## A deal carried out: `mine` is what we give, `theirs` what we get.
static func _deal(out: Array, rules, o: Dictionary, mine: Dictionary, theirs: Dictionary, sure: bool,
		rival: int) -> void:
	var goods: Dictionary = rules.dip._goods(mine)
	for k in goods:
		_add(out, "paid", {"key": k, "n": int(goods[k])}, sure, int(mine.get("rounds", 0)) > 0)
	goods = rules.dip._goods(theirs)
	for k in goods:
		_add(out, "gained", {"key": k, "n": int(goods[k])}, sure, int(theirs.get("rounds", 0)) > 0)
	for tid in mine.get("cede", []):
		_add(out, "territory_lost", {"tid": tid, "how": "ceded"}, sure)
	for tid in theirs.get("cede", []):
		_add(out, "territory_gained", {"tid": tid, "how": "ceded"}, sure)
	if theirs.has("settle"):
		_add(out, "territory_gained", {"tid": theirs["settle"], "how": "expand"}, false)
	var kind: String = o.get("treaty", {}).get("kind", "")
	if kind == "Peace":
		_add(out, "peace_signed", {"rival": rival}, sure)
	elif kind != "":
		_add(out, "treaty_signed", {"kind": kind, "rival": rival}, sure)


static func _annex(out: Array, rules, p: PlayerState, args: Dictionary) -> void:
	if args.has("tid"):
		if rules.dip.annex_check(p, args["tid"]) == "":
			_add(out, "territory_gained", {"tid": args["tid"], "how": "ceded"})
		return
	var k: String = args.get("kingdom", "")
	if rules.king == null or rules.king.why_annex(p, k) != "":
		return
	_paid(out, {"gold": int(rules.king.annex_cost(k))})
	for tid in rules.king.territories(k):
		_add(out, "territory_gained", {"tid": tid, "how": "annex"})


## A pending choice: the Dispatch, a Market, an estate's reward or the supply of buildings.
static func _choice(out: Array, rules, p: PlayerState, args: Dictionary) -> void:
	if p.pending.is_empty():
		return
	var ch: Dictionary = p.pending[0]
	var idx := int(args.get("index", -1))
	var opt: Variant = ch["options"][idx] if idx >= 0 and idx < ch["options"].size() else null
	var ctx: Dictionary = ch.get("ctx", {})
	match ch["kind"]:
		"dispatch":
			if opt == null:
				_gained(out, "gold", int(rules.q["skip_gold"]))
		"market":
			# other wares are paid for at the second pick
			if opt != null and opt.get("ware", "") == "card" and p.gold >= int(opt["price"]):
				_paid(out, {"gold": int(opt["price"])})
		"card":
			if opt != null and ctx.get("module", "") == "disp" and p.gold >= int(ctx.get("price", 0)):
				_paid(out, {"gold": int(ctx["price"])})
				if ctx["then"] == "dev":
					_built(out, rules, opt["id"], opt["tid"], false)
				elif ctx["then"] == "merc":
					_add(out, "units_added", {"n": 1})
		"reward":
			if opt == null:
				return
			if ctx.get("act", "") == "develop":
				_built(out, rules, opt["id"], opt["tid"], false)
			elif opt.get("type", "") == "res":
				for k in opt["res"]:
					_gained(out, k, int(opt["res"][k]))
		"supply":
			var picks = args.get("picks", [])
			if idx < 0 or not picks is Array or not rules.ppl.valid_picks(ch["options"], picks):
				return
			var paid: Array = rules.ppl.payable(p, ch["options"], picks)
			var bag := {}
			for x in ch["options"]:
				if paid.has(x["key"]):
					for k in x["need"]:
						bag[k] = int(bag.get(k, 0)) + int(x["need"][k])
			_paid(out, bag)


# ------------------------------------------------------------------ deeds
static func _add(out: Array, event: String, info: Dictionary = {}, sure := true, later := false) -> void:
	out.append({"event": event, "info": info, "n": 1, "sure": sure, "later": later})


## One "paid" per resource, as Rules.pay raises them.
static func _paid(out: Array, cost: Dictionary) -> void:
	for k in cost:
		if cost[k] > 0:
			_add(out, "paid", {"key": k, "n": int(cost[k])})


static func _gained(out: Array, key: String, n: int) -> void:
	if n > 0:
		_add(out, "gained", {"key": key, "n": n})


# ------------------------------------------------------------------ what the estates say
## At most one entry per estate of p: a hate, else a like (with any progress), else progress on its objective.
## "text" is the estate's line for "key" (data/v4/estate_lines.json); "hedged" says the line already speaks of a
## chance, and "vars" filled it, for the "after." line later.
static func reactions(rules, p: PlayerState, deeds: Array) -> Array:
	var out: Array = []
	var est = rules.est
	if est == null or deeds.is_empty():
		return out
	var top := int(Content.table("ESTATES")["max"])
	for e in p.estates:
		if not p.favour.has(e):
			continue
		var d: Dictionary = est.data(e)
		var hate := _first(est, d["hate"], deeds)
		if not hate.is_empty():
			out.append(_entry(rules, p, e, -1, -1 if p.favour[e] > 0 else 0, {}, "before.hate." + hate["event"], hate))
			continue
		var like := _first(est, d["like"], deeds)
		var raises: bool = not like.is_empty() and p.estate_log[e]["liked"] != rules.s.turn and p.favour[e] < top
		var g := _goal(rules, p, e, deeds)
		# an entry has one `sure` and `later`: progress that comes otherwise is left out beside a like
		if raises and not g.is_empty() and (g["sure"] != like["sure"] or g["later"] != like["later"]):
			g = {}
		if g.is_empty():
			if raises:
				out.append(_entry(rules, p, e, 1, 1, {}, "before.like." + like["event"], like))
			continue
		var met: bool = g["met"] and p.estate_log[e]["done"] != rules.s.turn and p.favour[e] < top
		var key: String = "before.like." + like["event"] if raises \
			else "before.%s.%s" % ["goal_met" if g["met"] else "goal", p.objectives[e]["id"]]
		out.append(_entry(rules, p, e, 1, 1 if raises or met else 0, g, key, like if raises else g))
	return out


## `from` is the deed (or goal) the note speaks of.
static func _entry(rules, p: PlayerState, e: String, sign: int, favour: int, g: Dictionary, key: String,
		from: Dictionary) -> Dictionary:
	if from["later"]:
		key += ".later"
	elif not from["sure"]:
		key += ".maybe"
	var info: Dictionary = from.get("info", {}).duplicate()
	if not g.is_empty():
		info["progress"] = g["progress"]
		info["need"] = g["need"]
	var vars := Voice.vars_of(rules, p, e, info)
	var said := Voice.line(e, key, vars, Voice.salt(rules, p))
	return {"estate": e, "sign": sign, "favour": favour, "goal": not g.is_empty(), "progress": g.get("progress", 0),
		"need": g.get("need", 0), "text": said["text"], "sure": from["sure"], "later": from["later"], "key": key,
		"hedged": said["key"].ends_with(".maybe"), "vars": vars}


## The surest, soonest deed a like or hate would hear, or {}.
static func _first(est, spec: Dictionary, deeds: Array) -> Dictionary:
	var best := {}
	for x in deeds:
		if est._hears(spec, x["event"], x["info"]) and (best.is_empty() or _rank(x) < _rank(best)):
			best = x
	return best


static func _rank(x: Dictionary) -> int:
	return (2 if x["later"] else 0) + (0 if x["sure"] else 1)


## {"progress", "need", "met", "sure", "later"} when the deeds move the objective forward, else {}.
static func _goal(rules, p: PlayerState, e: String, deeds: Array) -> Dictionary:
	var obj: Dictionary = p.objectives[e]
	if obj["id"] == "":
		return {}
	var node: Dictionary = rules.est.data(e)["tree"]["nodes"][obj["id"]]
	var need: Dictionary = node["need"]
	var want: int = rules.est.goal(obj, node)
	var have: int = rules.est.progress(p, obj, need)
	if have >= want:
		return {}
	# what happens this round counts first; only if that moves nothing, what comes later
	for later in [false, true]:
		var some: Array = deeds.filter(func(x): return x["later"] == later)
		var moved := _moved(rules, p, need, have, some)
		if moved[0] > 0:
			return {"progress": mini(have + moved[0], want), "need": want, "met": have + moved[0] >= want,
				"sure": moved[1], "later": later}
	return {}


## [how far these deeds move an objective, whether all that moved it is sure].
static func _moved(rules, p: PlayerState, need: Dictionary, have: int, deeds: Array) -> Array:
	var s: GameState = rules.s
	var n := 0
	var sure := true
	var seen := {}
	for x in deeds:
		var info: Dictionary = x["info"]
		var kind: String = x["event"]
		var tid: String = info.get("tid", "") if info.get("tid", "") is String else ""
		var add := 0
		match need["check"]:
			"event":
				if kind == need["event"] and rules.est._matches(need.get("match", {}), info):
					add = int(info.get(need["sum"], 0)) if need.has("sum") else 1
			"territories":
				add = 1 if kind == "territory_gained" else (-1 if kind == "territory_lost" else 0)
			"regions":
				if kind == "territory_gained" and tid != "":
					var geo: String = s.T[tid]["geo"]
					if not seen.has(geo) and rules.tm.holding_of(geo, p.pid).is_empty():
						seen[geo] = true
						add = 1
			"own_type":
				if kind in ["territory_gained", "territory_lost"] and need["types"].has(s.TTYPE.get(tid, "")):
					add = 1 if kind == "territory_gained" else -1
				elif kind == "wilds_made" and need["types"].has(info.get("type", "")):
					add = 1
			"developed":
				var types: Array = need["types"]
				if tid != "" and not seen.has(tid) and (types.is_empty() or types.has(s.TTYPE.get(tid, ""))):
					if (kind == "built" and not rules.est._developed(tid)) or (kind == "territory_gained" and rules.est._developed(tid)):
						seen[tid] = true
						add = 1
			"coast":
				if kind == "territory_gained" and tid != "" and rules.est._coastal(tid):
					add = 1
			"routes":
				add = 1 if kind == "route_standing" else 0
			"treaties":
				add = 1 if kind == "treaty_signed" and info.get("kind", "") in ["Trade Pact", "Defensive Alliance",
					"Non-Aggression Pact", "Embargo"] else 0
			"agents":
				add = 1 if kind == "agent_placed" else 0
			"units":
				add = int(info["n"]) if kind == "units_added" else 0
			"ships":
				add = int(info["n"]) if kind == "ships_added" else 0
			"have":
				if info.get("key", "") == need["key"]:
					add = int(info["n"]) if kind == "gained" else (-int(info["n"]) if kind == "paid" else 0)
		add *= int(x["n"])
		n += add
		if add > 0 and not x["sure"]:
			sure = false
	# stores are kept in fractions, and Renown has a ceiling
	if need["check"] == "have" and n > 0:
		var key: String = need["key"]
		var after: float = float(rules._have(p, key)) + n
		if key == "renown":
			after = minf(after, float(rules.q["renown_max"]))
		n = int(after) - have
	return [n, sure]
