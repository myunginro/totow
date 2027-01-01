## V6.6 politics (§5, §10, §11): contracts and buy orders, deals, trust, transit permission, dependence and the
## independent peoples. Goods are carried by economy.gd; the money for them changes hands here. Numbers are in
## data/v66/politics.json.
extends RefCounted

const Names := preload("res://ui/names.gd")
const TRUST_WORDS := ["Wary", "Neutral", "Trusted"]
const TERM_WORDS := {"goods": "goods", "contract": "a contract", "transit": "transit", "nap": "a non-aggression pact",
	"guarantee": "a guarantee", "region": "a region", "claim": "a claim withdrawn", "peace": "peace", "map": "a shared map"}

var e


func _init(engine) -> void:
	e = engine


static func num(key: String) -> Variant:
	return Data66.table("politics")[key]


func setup() -> void:
	_people()
	_draft()


# ================================================================== reading
static func _pair(a: int, b: int) -> String:
	return "%d|%d" % [mini(a, b), maxi(a, b)]


func _owner(rn: String) -> int:
	return int(e.s.regions[rn]["owner"])


func _mine(pid: int) -> Array:
	return e.s.region_names.filter(func(rn): return _owner(rn) == pid)


func _nation(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid]


func _policy(pid: int, id: String) -> bool:
	return e.deck != null and e.deck.policy(pid, id)


func _event(pid: int, kind: String, data: Dictionary) -> void:
	if e.est != null:
		e.est.event(pid, kind, data)


func _name(pid: int) -> String:
	return e.s.players[pid].civ


func _seat(pid: int) -> bool:
	return pid >= 0 and pid < e.s.players.size()


func _rank() -> Dictionary:
	var out := {}
	var order: Array = e.seat_order()
	for i in order.size():
		out[order[i]] = i
	return out


static func word(good: String) -> String:
	return "Ore" if good == "Materiel" else good


## "At peace": not at war. War is the only thing that shuts trade between two nations.
func peace(a: int, b: int) -> bool:
	return not e.rules.at_war(a, b)


func trust(a: int, b: int) -> int:
	return int(e.s.v66["trust"].get(_pair(a, b), 0))


func trust_word(a: int, b: int) -> String:
	return TRUST_WORDS[trust(a, b) + 1]


func shift_trust(a: int, b: int, n: int, why: String) -> void:
	var was := trust(a, b)
	var now := clampi(was + n, -1, 1)
	if n < 0:
		e.s.v66["kept"].erase(_pair(a, b))
	if now == was:
		return
	e.s.v66["trust"][_pair(a, b)] = now
	e.s.emit("reputation", {"pid": a, "text": "%s and %s are now %s: %s" % [_name(a), _name(b), TRUST_WORDS[now + 1], why]})


## Who saw a word broken: the wronged, their neighbours, and whoever has a deal with either.
func witnesses(breaker: int, victim: int) -> Array:
	var near := {}
	for pid: int in [breaker, victim]:
		for rn: String in _mine(pid):
			for u: String in e.land.neighbours(rn):
				near[_owner(u)] = true
		for c: Dictionary in e.s.v66["contracts"]:
			if c["from"] == pid or c["to"] == pid:
				near[c["from"]] = true
				near[c["to"]] = true
		for t: Dictionary in e.s.treaties:
			if t["kind"] in ["nap", "guarantee"] and t["b"] is int and (t["a"] == pid or t["b"] == pid):
				near[t["a"]] = true
				near[t["b"]] = true
	near[victim] = true
	return e.seat_order().filter(func(pid): return pid != breaker and near.has(pid))


## A broken deal or a causeless attack: every witness turns Wary, and the wronged has a just cause.
func broke(breaker: int, victim: int, why: String) -> void:
	for w: int in witnesses(breaker, victim):
		shift_trust(breaker, w, -1 - trust(breaker, w), why)
	e.s.v66["causes"]["%d|%d" % [victim, breaker]] = maxi(int(e.s.v66["causes"].get("%d|%d" % [victim, breaker], -1)),
			e.s.turn + int(Data66.table("war")["broken_cause_rounds"]))
	_event(breaker, "treaty_broken" if why == "broke a pact" else "contract_broken", {"with": victim})


## War stops everything between the two.
func cut_off(a: int, b: int) -> void:
	e.s.v66["contracts"] = e.s.v66["contracts"].filter(func(c): return _pair(c["from"], c["to"]) != _pair(a, b))
	e.s.v66["transit"].erase("%d|%d" % [a, b])
	e.s.v66["transit"].erase("%d|%d" % [b, a])
	# a shared map is taken back
	for t: Dictionary in e.s.treaties:
		if t["kind"] == "map" and _pair(t["a"], t["b"]) == _pair(a, b):
			for key: String in t["data"]["granted"]:
				if int(e.s.v66["agents"].get(key, -1)) == int(t["data"]["granted"][key]):
					e.s.v66["agents"].erase(key)
	e.s.treaties = e.s.treaties.filter(func(t): return not (t["kind"] in ["nap", "guarantee", "map", "Open Border", "Peace"] \
			and t["b"] is int and _pair(int(t["a"]), int(t["b"])) == _pair(a, b)))
	for o: Dictionary in e.s.offers:
		if o["state"] == "open" and o["to"] is int and _pair(o["from"], o["to"]) == _pair(a, b):
			o["state"] = "refused"
			o["why"] = "War"


## Has `owner` opened its map to pid?
func shares_map(pid: int, owner: int) -> bool:
	return e.s.treaties.any(func(t): return t["kind"] == "map" and t["a"] == owner and t["b"] == pid \
			and int(t["until"]) >= e.s.turn)


# ================================================================== passage
## May guest's goods cross rn? Its own land, unclaimed land, a Protectorate's, and whoever lets it through.
func may_cross(guest: int, rn: String) -> bool:
	if not e.s.regions.has(rn):
		return false
	var host := _owner(rn)
	if host == guest:
		return true
	if host < 0:
		var npc := String(e.s.regions[rn]["npc"])
		return npc == "" or int(e.s.v66["free"].get(npc, {}).get("prot", -1)) == guest
	var tids: Array = e.s.regions[rn]["terr"].keys()
	if tids.all(func(t): return int(e.s.occ.get(t, -1)) == guest):
		return true
	if e.rules.at_war(host, guest):
		return false
	# "host|guest" from a deal; "region|guest" is a way opened by war
	return int(e.s.v66["transit"].get("%d|%d" % [host, guest], -1)) >= e.s.turn \
			or int(e.s.v66["transit"].get("%s|%d" % [rn, guest], -1)) >= e.s.turn or _policy(host, "free_trade")


## Is there a way for goods from seller a to buyer b's store?
func linked(a: int, b: int) -> bool:
	if e.eco == null:
		return true
	var from: Array = e.eco._entrances(a)
	var to := {}
	for rn: String in e.eco._entrances(b):
		to[rn] = true
	e.eco._adj = e.eco._adjacency()
	return e.eco._find(from, to, a, b, true, false) != null


# ================================================================== contracts
## Contract places a nation has, used or not.
func slots(pid: int) -> int:
	var q: Dictionary = num("contract")
	var n := int(q["slots"])
	for rn: String in _mine(pid):
		for tid: String in e.s.regions[rn]["terr"]:
			for b: Dictionary in e.s.v66["sites"].get(tid, {}).get("builds", []):
				if b["id"] in ["market", "port"] and b.get("state", "ok") != "damaged" and int(e.s.occ.get(tid, pid)) == pid:
					n += int(q[b["id"]])
	if _policy(pid, "free_trade"):
		n += 1
	if _policy(pid, "tariffs"):
		n -= 1
	if e.est != null and e.est.backing(pid, "Merchants"):
		n += 1
	return maxi(0, n)


## Running contracts of a nation, either way.
func contracts_of(pid: int) -> Array:
	return e.s.v66["contracts"].filter(func(c): return (c["from"] == pid or c["to"] == pid) and int(c["until"]) >= e.s.turn)


## Free contract places.
func contract_room(pid: int) -> int:
	return maxi(0, slots(pid) - contracts_of(pid).size())


func contract(id: int) -> Dictionary:
	for c: Dictionary in e.s.v66["contracts"]:
		if c["id"] == id:
			return c
	return {}


## The suggested price of a good for this buyer: one more if it is short of it.
func price(good: String, buyer: int) -> int:
	var n := int(num("price").get(good, 1))
	if _seat(buyer) and _mine(buyer).any(func(rn): return int(e.s.v66["regions"][rn].get("short", {}).get(good, 0)) > 0):
		n += int(num("price_short"))
	return n


## Why `from` can't sell to `to` on these terms ("" = it can). `taken`: places this same deal already uses.
func why_contract(from: int, to: int, good: String, n: int, gold: int, rounds: int, taken := 0) -> String:
	var q: Dictionary = num("contract")
	if not _seat(from) or not _seat(to) or from == to:
		return "Choose another nation"
	if not num("goods").has(good) or n < int(q["min"]) or n > int(q["max"]):
		return "A contract moves %d to %d of one good" % [q["min"], q["max"]]
	if gold < 0 or gold > int(num("price_max")):
		return "That price is out of bounds"
	if rounds < int(q["rounds_min"]) or rounds > int(q["rounds_max"]):
		return "A contract runs %d to %d rounds" % [q["rounds_min"], q["rounds_max"]]
	if not peace(from, to):
		return "You are at war"
	for pid: int in [from, to]:
		if contract_room(pid) <= taken:
			return "%s has no contract place free" % _name(pid)
	if e.s.v66["contracts"].any(func(c): return c["from"] == from and c["good"] == good and c["to"] != to \
			and int(c.get("exclusive", -1)) >= e.s.turn):
		return "That good is promised to one buyer"
	if not linked(from, to):
		return "No linked route you may both use"
	return ""


func _make(from: int, to: int, good: String, n: int, gold: int, rounds: int) -> Dictionary:
	var corner: Dictionary = _nation(from)["mods"].get("corner", {})
	if corner.get("good", "") == good and int(corner.get("until", -1)) >= e.s.turn:
		gold += 1
	var c := {"id": e.s.next_id, "from": from, "to": to, "good": good, "n": n, "price": gold,
		"until": e.s.turn + rounds - 1, "extra": 0, "sent": 0, "used": 0, "notice": false}
	e.s.next_id += 1
	e.s.v66["contracts"].append(c)
	e.s.emit("treaty", {"pid": from, "to": [to], "private": true, "text": "%s will sell %d %s a round to %s at %d Gold" % [
			_name(from), n, word(good), _name(to), gold]})
	return c


func set_buy(p: PlayerState, good: String, n: int, gold: int) -> bool:
	if n == 0:
		return e.s.v66["buy"].erase(p.pid)
	if not num("goods").has(good) or n < 0 or n > int(num("contract")["max"]) or gold < 0 or gold > int(num("price_max")):
		return false
	e.s.v66["buy"][p.pid] = {"good": good, "n": n, "price": gold}
	return true


## Take up another nation's buy order, as the shortest contract.
func sell(p: PlayerState, to: int) -> bool:
	var o: Dictionary = e.s.v66["buy"].get(to, {})
	var rounds := int(num("contract")["sell_rounds"])
	if o.is_empty() or why_contract(p.pid, to, o["good"], int(o["n"]), int(o["price"]), rounds) != "":
		return false
	_make(p.pid, to, o["good"], int(o["n"]), int(o["price"]), rounds)
	e.s.v66["buy"].erase(to)
	return true


## With notice it still delivers at this Upkeep. At once it is a broken word.
func end_contract(p: PlayerState, id, now: bool) -> bool:
	var c := contract(int(id))
	if c.is_empty() or (c["from"] != p.pid and c["to"] != p.pid) or int(c["until"]) < e.s.turn:
		return false
	var other: int = c["to"] if c["from"] == p.pid else c["from"]
	if now:
		e.s.v66["contracts"].erase(c)
		broke(p.pid, other, "broke a contract")
		return true
	if c["notice"] or int(c["until"]) == e.s.turn:
		return false
	c["notice"] = true
	c["until"] = e.s.turn
	e.s.emit("treaty", {"pid": p.pid, "to": [other], "private": true,
			"text": "%s gives notice on its %s contract with %s" % [_name(p.pid), word(c["good"]), _name(other)]})
	return true


## Called by the Upkeep (and by forecasts, on a copy): last round's counts are cleared and every contract that can
## run is offered to the economy, as far as the buyer's Gold goes. A Wary seller wants the whole sum up front.
func deliveries() -> Array:
	var rank := _rank()
	var live: Array = e.s.v66["contracts"].filter(func(c): return int(c["until"]) >= e.s.turn)
	e.s.v66["contracts"] = live
	for c: Dictionary in live:
		c["sent"] = 0
		c["used"] = 0
	var order := live.duplicate()
	order.sort_custom(func(x, y): return [rank[x["to"]], rank[x["from"]], hash([e.s.secret_seed, e.s.turn, x["id"]])] \
			< [rank[y["to"]], rank[y["from"]], hash([e.s.secret_seed, e.s.turn, y["id"]])])
	var purse := {}
	var out: Array = []
	for c: Dictionary in order:
		var to: int = c["to"]
		if not peace(c["from"], to):
			continue
		var want := int(c["n"]) + int(c["extra"])
		var gold := int(c["price"])
		if gold > 0:
			var has: int = purse.get(to, int(e.s.players[to].gold))
			var afford := has / gold
			if afford < want:
				want = 0 if trust(c["from"], to) < 0 else afford
			purse[to] = has - want * gold
		if want > 0:
			out.append({"contract": c, "want": want})
	return out


## The economy moved n units (and `used` bought units were consumed). The buyer pays for what arrived.
func delivered(c: Variant, n: int, used: int) -> void:
	var live := contract(int(c["id"] if c is Dictionary else c))
	if live.is_empty():
		return
	var to: PlayerState = e.s.players[live["to"]]
	var from: PlayerState = e.s.players[live["from"]]
	var first: bool = int(live["sent"]) == 0
	live["sent"] = int(live["sent"]) + n
	live["used"] = int(live["used"]) + used
	if n <= 0:
		return
	var pay := minf(to.gold, float(n * int(live["price"])))
	to.gold -= pay
	if e.est != null and e.est.opposed(from.pid, "Merchants"):
		pay = maxf(0.0, pay - 1.0)
	from.gold += pay
	if first and _policy(to.pid, "tariffs"):
		to.gold += 1.0


# ================================================================== deals
static func _has(terms: Array, t: String) -> bool:
	return terms.any(func(x): return x.get("t", "") == t)


func _rounds(x: Dictionary) -> int:
	var n := int(x.get("rounds", 0))
	return int(num("rounds")[x["t"]]) if n <= 0 else mini(n, int(num("rounds_max")))


## The open offer between two nations, or {}.
func open_offer(a: int, b: int) -> Dictionary:
	for o: Dictionary in e.s.offers:
		if o["state"] == "open" and o["to"] is int and ((o["from"] == a and o["to"] == b) or (o["from"] == b and o["to"] == a)):
			return o
	return {}


## "" when the deal can be made and carried out. Until it is `accepted`, only the proposer's purse is looked at:
## stores are secret.
func check_offer(o: Dictionary, accepted := false) -> String:
	if o.get("to") is String:
		return _check_free(o)
	var a := int(o.get("from", -1))
	var b := int(o.get("to", -1))
	if not _seat(a) or not _seat(b) or a == b:
		return "Choose another nation"
	var give: Array = o.get("give", [])
	var get_: Array = o.get("get", [])
	if give.is_empty() and get_.is_empty():
		return "The offer is empty"
	if give.size() > int(num("terms_max")) or get_.size() > int(num("terms_max")):
		return "At most %d terms a side" % int(num("terms_max"))
	var all: Array = give + get_
	if all.any(func(x): return not x is Dictionary or not num("terms").has(x.get("t", ""))):
		return "Unknown term"
	var war := not peace(a, b)
	var ends := _has(all, "peace")
	if ends and not war:
		return "You are not at war"
	if war and not ends:
		return "You are at war: offer peace in the same deal"
	var places := 0
	for side: Array in [[give, a, b], [get_, b, a]]:
		var giver: int = side[1]
		var taker: int = side[2]
		var goods := {}
		var seen := {}
		var lost := 0
		for x: Dictionary in side[0]:
			var t: String = x["t"]
			var tag := "%s|%s|%s" % [t, x.get("good", ""), x.get("rn", "")]
			if seen.has(tag):
				return "The same term twice"
			seen[tag] = true
			match t:
				"goods":
					var good := String(x.get("good", ""))
					if (good != "gold" and not num("goods").has(good)) or int(x.get("n", 0)) <= 0:
						return "Name a good and an amount"
					goods[good] = int(goods.get(good, 0)) + int(x["n"])
				"contract":
					# at war the peace in this deal comes first, so only the rest of the rules apply
					var why := why_contract(giver, taker, String(x.get("good", "")), int(x.get("n", 0)), int(x.get("price", -1)),
							int(x.get("rounds", 0)), places)
					if why != "" and not (war and why == "You are at war"):
						return why
					places += 1
				"guarantee":
					if trust(a, b) < 0:
						return "Wary nations cannot sign a guarantee"
				"region":
					var rn := String(x.get("rn", ""))
					if not e.s.regions.has(rn) or _owner(rn) != giver:
						return "%s does not own that region" % _name(giver)
					if rn == e.s.players[giver].capital:
						return "A capital cannot be given away"
					if e.s.regions[rn]["terr"].keys().any(func(tid): return int(e.s.occ.get(tid, taker)) != taker):
						return "That region is in other hands"
					lost += 1
				"claim":
					var rn := String(x.get("rn", ""))
					if not e.s.v66["regions"].get(rn, {}).get("claims", []).has(giver):
						return "%s has no claim there" % _name(giver)
		if lost > 0 and _mine(giver).size() - lost < 1:
			return "A nation cannot give away its last region"
		if accepted or giver == a:
			var p: PlayerState = e.s.players[giver]
			for good: String in goods:
				var have: float = p.gold if good == "gold" else float(p.stock.get(good, 0.0))
				if have < goods[good]:
					return "%s cannot pay that" % p.civ
	return ""


## An offer to a nation waits for its answer; a new one between the same two replaces it. An offer to an
## independent people is answered on the spot.
func offer(p: PlayerState, o: Dictionary) -> bool:
	var d := o.duplicate(true)
	d["from"] = p.pid
	if not d.has("give"):
		d["give"] = []
	if not d.has("get"):
		d["get"] = []
	if check_offer(d) != "":
		return false
	if d["to"] is String:
		_deal_free(p, d)
		return true
	d["to"] = int(d["to"])
	var old := open_offer(p.pid, d["to"])
	if not old.is_empty():
		e.s.offers.erase(old)
	_post(d)
	return true


func _post(d: Dictionary) -> void:
	d.merge({"threat": "", "why": ""})
	d["id"] = e.s.next_id
	d["state"] = "open"
	d["round"] = maxi(1, e.s.turn)
	e.s.next_id += 1
	e.s.offers.append(d)


## Checked again here, and applied whole or not at all.
func answer(p: PlayerState, id: int, yes: bool) -> bool:
	var o := {}
	for x: Dictionary in e.s.offers:
		if x["id"] == id:
			o = x
	if o.is_empty() or o["state"] != "open" or not o["to"] is int or o["to"] != p.pid:
		return false
	if not yes:
		o["state"] = "refused"
		return true
	if check_offer(o, true) != "":
		return false
	o["state"] = "accepted"
	_execute(o)
	return true


func _execute(o: Dictionary) -> void:
	var a := int(o["from"])
	var b := int(o["to"])
	var sides := [[o["give"], a, b], [o["get"], b, a]]
	if _has(o["give"] + o["get"], "peace") and e.war != null:
		e.war.end_war(a, b)
	for side: Array in sides:
		for x: Dictionary in side[0]:
			_apply(x, side[1], side[2])
	if o.get("congress", false):
		for q: PlayerState in e.s.players:
			if q.pid != a:
				shift_trust(a, q.pid, 1, "the Great Congress")
	e.s.emit("treaty", {"pid": a, "to": [b], "private": true, "text": "%s and %s agree on %s" % [_name(a), _name(b),
			", ".join((o["give"] + o["get"]).map(func(x): return TERM_WORDS[x["t"]]))]})


func _apply(x: Dictionary, giver: int, taker: int) -> void:
	match x["t"]:
		"goods":
			var from: PlayerState = e.s.players[giver]
			var to: PlayerState = e.s.players[taker]
			var good := String(x["good"])
			var n := float(x["n"])
			if good == "gold":
				from.gold -= n
				to.gold += n
			else:
				from.stock[good] = float(from.stock.get(good, 0.0)) - n
				to.stock[good] = float(to.stock.get(good, 0.0)) + n
		"contract":
			_make(giver, taker, x["good"], int(x["n"]), int(x["price"]), int(x["rounds"]))
		"transit":
			var key := "%d|%d" % [giver, taker]
			e.s.v66["transit"][key] = maxi(int(e.s.v66["transit"].get(key, -1)), e.s.turn + _rounds(x) - 1)
		"nap", "guarantee":
			e.s.treaties.append({"id": e.s.next_id, "kind": x["t"], "a": giver, "b": taker, "from": e.s.turn,
				"until": e.s.turn + _rounds(x) - 1, "data": {}})
			e.s.next_id += 1
			if x["t"] == "guarantee":
				var mods: Dictionary = _nation(giver)["mods"]
				var guard: Array = mods.get("guard", []).duplicate()
				guard.append(taker)
				mods["guard"] = guard
		"region":
			if e.war != null:
				e.war.transfer(x["rn"], taker, 1, 2)
			else:
				e.land.give(x["rn"], taker, 1, 2)
		"claim":
			e.s.v66["regions"][x["rn"]]["claims"].erase(giver)
		"map":
			# seen from inside, as Agents would; the treaty covers what the giver gains later
			var until: int = e.s.turn + _rounds(x) - 1
			var granted := {}
			for rn: String in _mine(giver):
				var key := "%d|%s" % [taker, rn]
				if int(e.s.v66["agents"].get(key, -1)) < until:
					e.s.v66["agents"][key] = until
					granted[key] = until
			e.s.treaties.append({"id": e.s.next_id, "kind": "map", "a": giver, "b": taker, "from": e.s.turn,
				"until": until, "data": {"granted": granted}})
			e.s.next_id += 1


## Great Congress: peace on the present lines to every war. Independents take it at once.
func congress(pid: int) -> void:
	for key: String in e.s.wars.keys():
		var w: Dictionary = e.s.wars[key]
		if w["b"] is String:
			if int(w["a"]) == pid and e.war != null:
				e.war.end_war(pid, w["b"])
			continue
		if int(w["a"]) != pid and int(w["b"]) != pid:
			continue
		var other: int = int(w["b"]) if int(w["a"]) == pid else int(w["a"])
		var old := open_offer(pid, other)
		if not old.is_empty():
			e.s.offers.erase(old)
		# orders resolve after the planning is over, so this one waits through the next round
		_post({"from": pid, "to": other, "give": [{"t": "peace"}], "get": [], "congress": true})
		e.s.offers[-1]["round"] = e.s.turn + 1


# ================================================================== the diplomat's draft
## What a nation has over, or is without, of each good: from the levels on its land.
func _balance(pid: int) -> Dictionary:
	var out := {}
	for good: String in num("goods"):
		out[good] = 0
	for rn: String in _mine(pid):
		for tid: String in e.s.regions[rn]["terr"]:
			var st: Dictionary = e.s.v66["sites"].get(tid, {})
			if String(st.get("good", "")) != "":
				out[st["good"]] = int(out.get(st["good"], 0)) + 2 * int(st["level"])
	out["Grain"] -= ceili(_mine(pid).reduce(func(n, rn): return n + int(e.s.v66["regions"][rn]["people"]), 0) / 4.0)
	return out


func _neighbours_of(a: int, b: int) -> bool:
	for rn: String in _mine(a):
		for u: String in e.land.neighbours(rn):
			if _owner(u) == b or e.land.neighbours(u).any(func(v): return _owner(v) == b):
				return true
	return false


## One sensible contract from a to b: something a has over that b is without. {} if there is none.
func suggest(a: int, b: int) -> Dictionary:
	if not _seat(a) or not _seat(b) or a == b or not _neighbours_of(a, b):
		return {}
	var mine := _balance(a)
	var theirs := _balance(b)
	var best := ""
	var most := 0
	for good: String in num("goods"):
		var fit := mini(int(mine[good]), 2 - int(theirs[good]))
		if int(mine[good]) > 0 and int(theirs[good]) <= 0 and fit > most:
			most = fit
			best = good
	if best == "":
		return {}
	var q: Dictionary = num("draft")
	var x := {"t": "contract", "good": best, "n": mini(int(q["n"]), int(mine[best])), "price": price(best, b),
		"rounds": int(q["rounds"])}
	var out := {"from": a, "to": b, "give": [x], "get": []}
	return out if why_contract(a, b, best, x["n"], x["price"], x["rounds"]) == "" else {}


## Round 1: at most one draft for each pair, offered by the seller.
func _draft() -> void:
	# setup runs as round 0, when an uncut link (cut: 0) would still read as cut: judge as of round 1
	var was: int = e.s.turn
	e.s.turn = maxi(1, was)
	var done := {}
	for a: int in e.seat_order():
		if done.has(a):
			continue
		for b: int in e.seat_order():
			if done.has(b):
				continue
			var o := suggest(a, b)
			if not o.is_empty():
				o["drafted"] = true
				_post(o)
				done[a] = true
				done[b] = true
				break
	e.s.turn = was


# ================================================================== independent peoples
func _free_regions(name: String) -> Array:
	return e.s.region_names.filter(func(rn): return _owner(rn) < 0 and String(e.s.regions[rn]["npc"]) == name)


## The opening usually fills these; whatever it left out is filled here.
func _people() -> void:
	var q: Dictionary = num("free")
	var names := {}
	for rn: String in e.s.region_names:
		var npc := String(e.s.regions[rn]["npc"])
		if npc != "" and _owner(rn) < 0:
			names[npc] = true
	for name: String in names:
		var f: Dictionary = e.s.v66["free"].get(name, {})
		var infl: Array = []
		infl.resize(e.s.players.size())
		infl.fill(0)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([e.s.secret_seed, e.s.turn, "free", name])
		var goods: Array = num("goods")
		var i := rng.randi_range(0, goods.size() - 1)
		f.merge({"want": goods[i], "offer": goods[(i + 1 + rng.randi_range(0, goods.size() - 2)) % goods.size()],
			"gold": int(q["gold"]), "infl": infl, "prot": -1, "since": 0,
			"character": q["characters"][rng.randi_range(0, q["characters"].size() - 1)]})
		e.s.v66["free"][name] = f


func _near(pid: int, name: String) -> bool:
	for rn: String in _free_regions(name):
		for u: String in e.land.neighbours(rn):
			if _owner(u) == pid or e.land.neighbours(u).any(func(v): return _owner(v) == pid):
				return true
	return false


## Give them what they want (Influence), buy their one offer, or promise to protect them.
func _check_free(o: Dictionary) -> String:
	var name := String(o["to"])
	var pid := int(o.get("from", -1))
	var f: Dictionary = e.s.v66["free"].get(name, {})
	if f.is_empty() or not _seat(pid) or _free_regions(name).is_empty():
		return "There is no such people"
	if e.s.wars.has("%d|%s" % [pid, name]):
		return "You are at war with them"
	if not _near(pid, name):
		return "They are out of your reach"
	var give: Array = o.get("give", [])
	var get_: Array = o.get("get", [])
	if give.size() + get_.size() == 0 or give.size() > 1 or get_.size() > 1:
		return "One thing each way"
	var q: Dictionary = num("free")
	for x: Dictionary in give:
		if x.get("t", "") == "guarantee":
			if _nation(pid)["mods"].get("guard", []).has(name):
				return "You protect them already"
		elif x.get("t", "") != "goods" or x.get("good", "") != f["want"] or int(x.get("n", 0)) < 1 \
				or int(x.get("n", 0)) > int(q["want_n"]):
			return "They want %s" % word(f["want"])
		elif float(e.s.players[pid].stock.get(f["want"], 0.0)) < int(x["n"]):
			return "You do not have it"
		elif int(f["prot"]) >= 0 and int(f["prot"]) != pid:
			return "They buy from their protector first"
		elif int(f.get("filled", {}).get(pid, -1)) == e.s.turn:
			return "Once a round"
		elif int(f["gold"]) < int(x["n"]) * int(num("price")[f["want"]]):
			return "They cannot pay for that"
	for x: Dictionary in get_:
		if f["offer"] == "" or x.get("t", "") != "goods" or x.get("good", "") != f["offer"] or int(x.get("n", 0)) < 1 \
				or int(x.get("n", 0)) > int(q["offer_n"]):
			return "They have nothing of that to sell"
		if int(f.get("sold", -1)) == e.s.turn:
			return "Sold for this round"
		if e.s.players[pid].gold < int(x["n"]) * int(num("price")[f["offer"]]):
			return "You cannot pay for that"
	return ""


func _deal_free(p: PlayerState, o: Dictionary) -> void:
	var name := String(o["to"])
	var f: Dictionary = e.s.v66["free"][name]
	for x: Dictionary in o["give"]:
		if x["t"] == "guarantee":
			var mods: Dictionary = _nation(p.pid)["mods"]
			var guard: Array = mods.get("guard", []).duplicate()
			guard.append(name)
			mods["guard"] = guard
			add_influence(name, p.pid, 1)
			continue
		var cost := int(x["n"]) * int(num("price")[f["want"]])
		p.stock[f["want"]] -= float(x["n"])
		p.gold += cost
		f["gold"] = int(f["gold"]) - cost
		var filled: Dictionary = f.get("filled", {})
		filled[p.pid] = e.s.turn
		f["filled"] = filled
		if int(x["n"]) >= int(num("free")["want_n"]):
			add_influence(name, p.pid, 1)
	for x: Dictionary in o["get"]:
		var cost := int(x["n"]) * int(num("price")[f["offer"]])
		p.gold -= cost
		p.stock[f["offer"]] = float(p.stock.get(f["offer"], 0.0)) + float(x["n"])
		f["gold"] = int(f["gold"]) + cost
		f["sold"] = e.s.turn


func add_influence(name: String, pid: int, n: int) -> void:
	var f: Dictionary = e.s.v66["free"].get(name, {})
	if f.is_empty():
		return
	f["infl"][pid] = clampi(int(f["infl"][pid]) + n, 0, int(num("free")["protect_at"]))
	_protect(name)


## 3 Influence, and more than anyone else.
func _protect(name: String) -> void:
	var f: Dictionary = e.s.v66["free"][name]
	var top := -1
	var best := int(num("free")["protect_at"]) - 1
	for pid in f["infl"].size():
		var v := int(f["infl"][pid])
		if v > best:
			best = v
			top = pid
		elif v == best:
			top = -1
	if top == int(f["prot"]):
		return
	f["prot"] = top
	f["since"] = e.s.turn
	f["content"] = 0
	if top >= 0:
		e.s.emit("treaty", {"pid": top, "text": "%s becomes the Protectorate of %s" % [Names.kingdom(name), _name(top)]})


## Whoever has Influence there turns Wary of the attacker and may answer it.
func attacked(by: int, name: String) -> void:
	var f: Dictionary = e.s.v66["free"].get(name, {})
	if f.is_empty():
		return
	f["infl"][by] = 0
	for pid: int in e.seat_order():
		if pid != by and int(f["infl"][pid]) > 0:
			shift_trust(by, pid, -1 - trust(by, pid), "attacked %s" % Names.kingdom(name))
			e.s.v66["causes"]["%d|%d" % [pid, by]] = e.s.turn + int(num("free")["attacked_cause_rounds"])
	_protect(name)


func _free_tick() -> void:
	var q: Dictionary = num("free")
	var names: Array = e.s.v66["free"].keys()
	names.sort()
	for name: String in names:
		var f: Dictionary = e.s.v66["free"][name]
		var land := _free_regions(name)
		if land.is_empty():
			e.s.v66["free"].erase(name)
			continue
		f["gold"] = mini(int(q["gold_max"]), int(f["gold"]) + int(q["gold_back"]))
		_protect(name)
		if f.get("filled", {}).values().has(e.s.turn):
			for rn: String in land:
				e.land.mood(rn, 1, "Their want was met")
		var prot := int(f["prot"])
		var content: bool = prot >= 0 and land.all(func(rn): return int(e.s.v66["regions"][rn]["mood"]) >= int(q["content_mood"]))
		f["content"] = int(f.get("content", 0)) + 1 if content else 0
		if int(f["content"]) >= int(q["join_rounds"]):
			for rn: String in land:
				e.land.give(rn, prot, int(q["join_stage"]), int(e.s.v66["regions"][rn]["mood"]))
			e.s.v66["free"].erase(name)
			e.s.minors.erase(name)
			e.s.emit("annex", {"pid": prot, "text": "%s joins %s" % [Names.kingdom(name), _name(prot)]})


# ================================================================== the Upkeep
## "buyer|seller|good": rounds in a row the seller has supplied at least half of what the buyer used of it.
func _dependence() -> void:
	var got := {}
	for c: Dictionary in e.s.v66["contracts"]:
		if int(c["used"]) <= 0:
			continue
		var key := "%d|%d|%s" % [c["to"], c["from"], c["good"]]
		got[key] = int(got.get(key, 0)) + int(c["used"])
	var now := {}
	for key: String in got:
		var buyer := int(key.get_slice("|", 0))
		var good := key.get_slice("|", 2)
		var use := int(_nation(buyer)["report"].get("goods", {}).get(good, {}).get("used", got[key]))
		if got[key] >= float(num("depend_share")) * maxi(use, 1):
			now[key] = int(e.s.v66["depend"].get(key, 0)) + 1
	e.s.v66["depend"] = now


## Two rounds of kept terms raise trust a step.
func _kept() -> void:
	var fed := {}
	for c: Dictionary in e.s.v66["contracts"]:
		if int(c["sent"]) > 0:
			fed[_pair(c["from"], c["to"])] = true
	for t: Dictionary in e.s.treaties:
		if t["kind"] in ["nap", "guarantee"] and t["b"] is int and int(t["until"]) >= e.s.turn:
			fed[_pair(t["a"], t["b"])] = true
	for p: PlayerState in e.s.players:
		for q: PlayerState in e.s.players:
			if q.pid <= p.pid:
				continue
			var key := _pair(p.pid, q.pid)
			if not fed.has(key) or not peace(p.pid, q.pid):
				e.s.v66["kept"].erase(key)
				continue
			e.s.v66["kept"][key] = int(e.s.v66["kept"].get(key, 0)) + 1
			if e.s.v66["kept"][key] >= int(num("kept_rounds")):
				e.s.v66["kept"].erase(key)
				shift_trust(p.pid, q.pid, 1, "terms kept")


func tick() -> void:
	_dependence()
	_kept()
	# contracts that ran their course stay listed until the next Upkeep, for standing to read what they moved
	for c: Dictionary in e.s.v66["contracts"]:
		if int(c["until"]) == e.s.turn and not c["notice"]:
			_event(c["from"], "contract_kept", {"with": c["to"]})
			_event(c["to"], "contract_kept", {"with": c["from"]})
	var left: Array = []
	for t: Dictionary in e.s.treaties:
		if int(t["until"]) > e.s.turn:
			left.append(t)
		elif t["kind"] in ["nap", "guarantee"]:
			# a promise to a people without a seat has no estates on the other side
			var people: bool = not t["b"] is int
			_event(t["a"], "treaty_kept", {"with": -1 if people else t["b"]})
			if not people:
				_event(t["b"], "treaty_kept", {"with": t["a"]})
			if t["kind"] == "guarantee":
				_nation(t["a"])["mods"].get("guard", []).erase(t["b"])
	e.s.treaties = left
	for key: String in e.s.v66["transit"].keys():
		if int(e.s.v66["transit"][key]) < e.s.turn:
			e.s.v66["transit"].erase(key)
	e.s.offers = e.s.offers.filter(func(o): return o["state"] == "open" and int(o["round"]) > e.s.turn)
	_free_tick()
