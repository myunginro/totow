## V6.6 estates: stances from real events, previews, petitions (on a stand-in engine), then on real openings that
## no petition asks for something the nation cannot do.
extends SceneTree

const CIVS := ["Kahedriya", "Aurebor", "Qolla", "Haus Rang de Fre"]

var failed := 0
var checks := 0


class Deck:
	var on := {}
	func policy(pid: int, id: String) -> bool:
		return on.get(pid, "") == id


class Engine66:
	var s: GameState
	var rules
	var land
	var eco
	var deck
	var cards
	var pol
	var est
	func seat_order() -> Array:
		return range(s.players.size())


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func position() -> Engine66:
	var e := Engine66.new()
	var s := GameState.new()
	e.s = s
	s.secret_seed = 7
	e.deck = Deck.new()
	s.v66 = {"regions": {}, "sites": {}, "links": {}, "nations": [], "projects": [], "contracts": [], "aims": []}
	for pid in 4:
		s.players.append(PlayerState.new(pid, CIVS[pid], "build"))
		s.v66["nations"].append({"profile": CIVS[pid], "estates": [], "stance": {}, "petition": {}, "ignored": {},
			"marks": {}, "leads": []})
		var rn := "r%d" % pid
		s.regions[rn] = {"owner": pid, "npc": "", "terr": {rn + "t": true}}
		s.v66["regions"][rn] = {"stage": 3, "people": 12}
		s.v66["sites"][rn + "t"] = {"good": "Grain", "level": 1, "limit": 2, "builds": []}
	e.est = load("res://core/v66/estates.gd").new(e)
	e.est.setup()
	return e


func _init() -> void:
	load("res://core/content.gd").load_all()
	likes()
	petitions()
	on_real_openings()
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func likes() -> void:
	var q: Dictionary = Data66.table("estates")
	for name_: String in q["estates"]:
		var d: Dictionary = q["estates"][name_]
		for table_ in [["likes", 1], ["dislikes", -1]]:
			for key: String in d[table_[0]]:
				var e := position()
				var n: Dictionary = e.s.v66["nations"][0]
				n["estates"] = [name_]
				n["stance"] = {name_: 0}
				var kind := key
				var data := {}
				if key.begins_with("policy:"):
					kind = "policy"
					data = {"id": key.trim_prefix("policy:")}
				var seen: Array = e.est.reaction(0, kind, data)
				var untouched: bool = n["stance"][name_] == 0 and e.est.reaction(0, kind, data) == seen
				e.est.event(0, kind, data)
				ok(untouched and seen.size() == 1 and seen[0][1] == table_[1] and n["stance"][name_] == table_[1],
						"%s %s %s: preview equals result" % [name_, table_[0], key])
	var e := position()
	e.s.v66["nations"][0]["stance"]["Workers"] = 0
	e.est.event(0, "hunger", {})
	ok(e.est.reaction(0, "hunger", {}).is_empty(), "a second hunger in one round is not previewed")
	e.est.event(0, "hunger", {})
	ok(e.est.opposed(0, "workers") and e.s.v66["nations"][0]["stance"]["Workers"] == -1, "and moves nothing")
	e.s.turn += 1
	e.est.event(0, "fed_and_housed", {})
	ok(not e.est.opposed(0, "Workers"), "a kind act next round brings them back to Watching")
	e.s.v66["nations"][0]["stance"] = {"Workers": -1, "Clergy": -1, "Army": 0}
	e.deck.on[0] = "emergency"
	ok(not e.est.opposed(0, "Workers") and e.est.opposed(0, "Clergy"), "Emergency Powers silences one Opposed estate")
	e.est.tick()
	e.deck.on.clear()
	e.est.tick()
	ok(e.s.v66["nations"][0]["stance"]["Army"] == -1, "when it ends every estate drops a stance")


## Put a known petition to nation 0.
func put(e: Engine66, estate := "Workers") -> Dictionary:
	var n: Dictionary = e.s.v66["nations"][0]
	n["petition"] = {"estate": estate, "task": "growth", "goal": 13, "until": e.s.turn + 2, "state": "offered",
		"words": "", "reward": {"kind": "card", "card": "C:Granary"}}
	return n


func petitions() -> void:
	var e := position()
	var n := put(e)
	var p: PlayerState = e.s.players[0]
	ok(e.est.answer(p, true) and not e.est.answer(p, true), "a petition is answered once")
	e.s.v66["regions"]["r0"]["people"] = 13
	e.s.turn = 1
	e.est.tick()
	ok(n["stance"]["Workers"] == 1 and e.est.backing(0, "Workers"), "a kept petition wins their backing")
	ok(n["leads"].size() == 1 and n["leads"][0]["card"] == "C:Granary", "and pays the reward")
	ok(n["marks"]["met"] == ["Workers"], "and is remembered for the Social Compact")

	e = position()
	n = put(e)
	p = e.s.players[0]
	ok(e.est.answer(p, false) and n["petition"].is_empty(), "refusing is allowed")
	ok(n["stance"]["Workers"] == 0, "and costs nothing")

	e = position()
	n = put(e)
	e.est.answer(e.s.players[0], true)
	e.s.turn = 1
	e.est.tick()
	ok(n["petition"].get("state") == "accepted", "an accepted petition stays open for two rounds")
	e.s.turn = 2
	e.est.tick()
	ok(n["stance"]["Workers"] == -1, "a broken promise drops their stance")

	e = position()
	n = put(e)
	e.s.turn = 2
	e.est.tick()
	ok(n["ignored"]["Workers"] == 1 and n["stance"]["Workers"] == 0, "ignored once: no change")
	n = put(e)
	e.s.turn = 4
	e.est.tick()
	ok(n["stance"]["Workers"] == -1, "ignored twice in a row: Opposed")

	e = position()
	n = put(e)
	e.s.turn = 2
	e.est.tick()
	put(e)
	e.est.answer(e.s.players[0], false)
	put(e)
	e.s.turn += 2
	e.est.tick()
	ok(n["stance"]["Workers"] == 0, "an answer between breaks the run of silence")


# ------------------------------------------------------------------ on real openings
## The improvement and removal rewards are taken through the real deck.
func rewards() -> void:
	var m = load("res://core/match.gd").create(4, 5000, [0, 1, 2, 3], {}, {"edition": "v66"})
	var e = m.rules.v66
	var p: PlayerState = m.state.players[0]
	for kind in ["improve", "remove"]:
		p.pending = []
		e.est._grant(p, {"estate": "Workers", "reward": {"kind": kind}})
		var card: String = "C:Housing"
		var before: int = p.all_cards().size()
		var taken: bool = e.deck.choose(p, -2, [kind, card])
		ok(taken and (p.upgrades.get(card) == "plus" if kind == "improve" else p.all_cards().size() == before - 1),
				"the %s reward can be taken" % kind)



## Carry the petition out on a copy, by the plainest route, and see that the task counts as done.
func carry_out(m, pid: int, petition: Dictionary) -> bool:
	var clone = Snapshot.clone_rules(m.rules)
	var e = clone.v66
	var p: PlayerState = clone.s.players[pid]
	var task: String = petition["task"]
	var card: String = Data66.table("estates")["tasks"][task].get("card", "")
	if task == "contract":
		var orders: Array = e.est.open_orders(pid)
		if orders.is_empty() or not e.pol.sell(p, int(orders[0])):
			clone.dispose()
			return false
	elif card != "":
		if not p.hand.has("C:" + card):
			p.hand.append("C:" + card)
		p.works = 12.0
		var at: Array = e.est.targets_for(p, task)
		if at.is_empty() or not e.cards.play(p, "C:" + card, at[0]):
			clone.dispose()
			return false
		e.after_step(3)
	# the tick looks every round and takes the task as soon as it is met
	var done := false
	for i in int(Data66.table("estates")["open_rounds"]):
		p.works = 12.0
		e.eco.run()
		e.land.stages()
		done = done or e.est.count(pid, task) >= int(petition["goal"])
		clone.s.turn += 1
	if not done:
		print("     %s: %s, have %d of %d" % [p.civ, task, e.est.count(pid, task), petition["goal"]])
	clone.dispose()
	return done


func buy_orders() -> void:
	var m = load("res://core/match.gd").create(4, 5000, [0, 1, 2, 3], {}, {"edition": "v66"})
	var e = m.rules.v66
	ok(not e.est.possible(0, "contract"), "no contract is asked for while nobody is buying")
	var filled := false
	for pid in range(1, 4):
		for good in ["Grain", "Materiel", "Fuel", "Luxuries"]:
			m.state.v66["buy"] = {pid: {"good": good, "n": 1, "price": 1}}
			for seller: PlayerState in m.state.players:
				if not filled and seller.pid != pid and e.est.possible(seller.pid, "contract"):
					filled = true
					ok(carry_out(m, seller.pid, {"task": "contract", "goal": e.est.count(seller.pid, "contract") + 1}),
							"a buy order makes the contract task, and it can be met")
	ok(filled, "some buy order can be filled")


func on_real_openings() -> void:
	var seen := {}
	var offered := 0
	var impossible: Array = []
	var zero := true
	var seeds := 0
	for world_seed in [5000, 5001, 5002]:
		var m = load("res://core/match.gd").create(4, world_seed, [0, 1, 2, 3], {}, {"edition": "v66"})
		var e = m.rules.v66
		if e == null or e.est == null or e.stand == null or e.cards == null or e.eco == null or e.land == null:
			ok(false, "the V6.6 parts load")
			return
		for p: PlayerState in m.state.players:
			zero = zero and e.stand.metrics(p.pid) == [0, 12, 0.0, 9] and p.vp == 0
		for k in 10:
			m.state.secret_seed = 1000 * world_seed + k
			seeds += 1
			for p: PlayerState in m.state.players:
				e.est._offer(p, "")
				var petition: Dictionary = m.state.v66["nations"][p.pid]["petition"]
				if petition.is_empty():
					continue
				offered += 1
				var key := "%s|%s|%s" % [world_seed, p.civ, petition["task"]]
				if not seen.has(key):
					seen[key] = carry_out(m, p.pid, petition)
				if not seen[key]:
					impossible.append(key)
	rewards()
	buy_orders()
	ok(zero, "every profile opens at 0 on three real maps")
	ok(seeds == 30 and offered >= seeds * 3, "%d petitions offered over %d seeds" % [offered, seeds])
	var tried := {}
	for key: String in seen:
		tried[key.get_slice("|", 2)] = true
	ok(tried.size() >= 4, "several kinds of task are asked: %s" % [tried.keys()])
	ok(impossible.is_empty(), "every petition can be fulfilled (%d distinct tried) %s" % [seen.size(), impossible.slice(0, 6)])
