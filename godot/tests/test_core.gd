## Core tests for rulebook v4, every seat a person (no computer player is loaded):
## godot --headless --path . -s res://tests/test_core.gd
extends SceneTree

const SEATS := 4
const SEED := 5000

var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAIL: " + what)
	else:
		print("ok   " + what)


func _match() -> Match:
	return Match.create(SEATS, SEED, range(SEATS), {}, {"edition": GameEdition.V4})


## Everything the rules keep, as one string.
func _fingerprint(s: GameState) -> String:
	var parts: Array = []
	for prop in Snapshot.STATE_PROPS:
		parts.append(var_to_str(s.get(prop)))
	for p in s.players:
		for prop in p.get_property_list():
			if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and prop["name"] != "memory":
				parts.append(var_to_str(p.get(prop["name"])))
	return "\n".join(parts)


func _units(s: GameState) -> int:
	var n := 0
	for a in s.armies:
		n += a["units"].size()
	return n


func _init() -> void:
	Content.load_all()
	_test_setup()
	_test_cards()
	_test_battle()
	_test_treaty()
	_test_score()
	_test_clone()
	_test_orders()
	_test_replay()
	var om := OrganicMap.new()
	var m := _match()
	om.build(m.state, 3)
	check(om.missing_pairs(m.state).is_empty(), "every pair of neighbouring regions touches on the organic map")
	print("%d failed" % failed)
	quit(1 if failed else 0)


func _test_setup() -> void:
	var m := _match()
	var s := m.state
	check(_fingerprint(s) == _fingerprint(_match().state), "the same seed sets up the same game")
	check(s.turn == 1 and s.rounds == int(m.rules.q["max_round"]), "round 1 of the last round in the rules")
	check(s.veil > 0.0, "the Veil has a Reserve")
	for p in s.players:
		var held: int = s.owned(p.pid).size()
		var cards: int = held + m.rules.q["basic_cards"].size() + m.rules.q["national_cards"].get(p.focus, []).size()
		check(held == 2 and m.rules.capital_territory(p) != "", "%s starts with two regions and a capital" % p.civ)
		check(p.deck.size() == cards and p.hand.is_empty() and p.discard.is_empty(), "%s: region, basic and national cards in the deck" % p.civ)
		check(m.rules.war.armies_of(p.pid).reduce(func(n, a): return n + a["units"].size(), 0) == m.rules.q["start_army"].size(),
			"%s has the starting army" % p.civ)
		check(p.reputation == int(m.rules.q["start_reputation"]), "%s has the starting Reputation" % p.civ)


func _test_cards() -> void:
	var m := _match()
	var p: PlayerState = m.state.players[0]
	m.rules.start_turn(p)
	check(p.hand.size() == int(m.rules.q["hand"]), "draw up to five")
	check(p.energy == m.rules.energy_max(p) and p.energy == int(m.rules.q["energy"]), "three Energy")
	m.rules.end_turn(p)
	check(p.hand.is_empty() and p.discard.size() == 5, "the hand is discarded")
	p.discard.append_array(p.deck)
	p.deck.clear()
	m.rules.draw(p, 3)
	check(p.hand.size() == 3 and p.discard.is_empty(), "an empty deck reshuffles the discards")
	var land := "R:" + p.capital
	p.hand.assign([land, "C:Ministry", "C:Ministry", "C:Ministry"])
	p.energy = 3
	check(m.rules.order(p, "play", {"card": land, "action": "levy", "arg": {}}), "Levy the capital")
	check(p.energy == 2 and p.discard.has(land), "it costs 1 Energy and the card is discarded")
	var gold := p.gold
	check(m.rules.order(p, "play", {"card": "C:Ministry", "action": "card", "arg": {}}) and p.gold == gold + 2.0, "a court card takes effect")
	check(m.rules.order(p, "play", {"card": "C:Ministry", "action": "card", "arg": {}}) and p.energy == 0, "Energy runs out")
	check(not m.rules.order(p, "play", {"card": "C:Ministry", "action": "card", "arg": {}}) and p.hand.has("C:Ministry"),
		"nothing is played without Energy")


func _test_battle() -> void:
	var m := _match()
	var rules := m.rules
	var s := m.state
	var p: PlayerState = s.players[0]
	var a: Dictionary = rules.war.armies_of(0)[0]
	for i in 6:
		a["units"].append({"t": "Conscripts", "hp": 10.0})
	rules.dip.hostile_act(0, 1, "battle")
	check(rules.at_war(0, 1), "a hostile act starts a war")
	# an enemy two hexes off, inside this round's march
	var field: Dictionary = rules.ter.march_field(a)
	var mine: Array = s.mhex.footprint(a)
	var spots: Array = field["range"].keys().filter(func(k):
		return not mine.has(k) and not MiniHex.neighbours(k).any(func(n): return mine.has(n)))
	spots.sort()
	check(not spots.is_empty(), "there is somewhere to march to")
	if spots.is_empty():
		return
	var at: Vector2i = spots[0]
	var b: Dictionary = rules.war.new_army(1, rules.capital_territory(s.players[1]))
	b["units"].append({"t": "Levy", "hp": 10.0})
	b["hex"] = at
	b["ter"] = s.mhex.tid[s.mhex.index[at]]
	b["reg"] = s.T[b["ter"]]["h"]
	b["cover"] = [at]
	var before := _units(s)
	check(rules.order(p, "march", {"army": a["id"], "hex": [at.x, at.y]}), "march on the enemy")
	rules.war.resolve_movement()
	check(s.playback.any(func(e): return e["t"] == "battle"), "they fight")
	check(_units(s) < before, "the battle costs units")


func _test_treaty() -> void:
	var m := _match()
	var rules := m.rules
	var s := m.state
	rules.dip.hostile_act(2, 3, "battle")
	var give := [{"t": "end_war"}, {"t": "nap", "rounds": 3}]
	var id: int = rules.dip.propose(s.players[2], {"to": 3, "give": give})
	check(id > 0 and rules.at_war(2, 3), "a peace offer to a person waits for consent")
	check(rules.order(s.players[3], "answer", {"id": id, "yes": true}), "the deal is accepted")
	var t: Dictionary = rules.dip.treaty(2, 3, "Non-aggression")
	check(not rules.at_war(2, 3) and not t.is_empty(), "peace and Non-aggression take effect")
	var reputation: int = s.players[2].reputation
	rules.dip.hostile_act(2, 3, "battle")
	check(rules.at_war(2, 3) and rules.dip.treaty(2, 3, "Non-aggression").is_empty(), "hostility breaks the agreement")
	check(rules.dip.grievance(3, 2) and s.players[2].reputation < reputation, "a breach costs Reputation and creates a grievance")


func _test_score() -> void:
	var m := _match()
	var rules := m.rules
	var s := m.state
	var p: PlayerState = s.players[0]
	rules.score.refresh()
	var sum := 0
	for v in p.vp_src.values():
		sum += v
	check(p.vp == sum and p.vp == rules.score.total(p), "the score is the sum of its sources")
	var built := int(rules.score.breakdown(p).get("Development", 0))
	s.people[rules.capital_territory(p)] += int(rules.q["score"]["people_per"])
	check(int(rules.score.breakdown(p).get("Development", 0)) == built + 1, "inhabited land adds Prosperity")
	p.reputation = 9
	check(int(rules.score.breakdown(p).get("Reputation", 0)) == 2, "high Reputation scores")
	p.kept["Honours"] = 50
	rules.score.check_race()
	check(s.stats.has("countdown_from") and s.rounds == s.turn + int(rules.q["countdown"]) and not s.over,
		"reaching the target starts the countdown")
	s.turn = s.rounds
	rules.score.check_race()
	check(s.over and s.stats["winner"] == 0, "the highest score wins when it runs out")


func _test_clone() -> void:
	var m := _match()
	var s := m.state
	var known: Array = Snapshot.STATE_PROPS + Snapshot.STATIC_PROPS + ["rng", "seas", "players", "log_lines", "log_who", "wprog"]
	var lost: Array = s.get_property_list().filter(func(x):
		return x["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not known.has(x["name"])).map(func(x): return x["name"])
	check(lost.is_empty(), "every state field is cloned (missing: %s)" % str(lost))
	var before := _fingerprint(s)
	var c := Snapshot.clone_rules(m.rules)
	check(_fingerprint(c.s) == before, "a clone is equal")
	c.s.players[0].gold += 5.0
	c.s.players[0].deck.pop_back()
	c.s.armies[0]["units"].clear()
	c.s.regions[c.s.players[0].capital]["imps"].append("City")
	check(_fingerprint(s) == before, "changing a clone leaves the game alone")
	c.dispose()


## What a person plans on their copy does the same when replayed on another.
func _test_orders() -> void:
	var m := _match()
	var p: PlayerState = m.state.players[0]
	m.rules.start_turn(p)
	var one := Snapshot.clone_rules(m.rules)
	one.planning = true
	var q: PlayerState = one.s.players[0]
	q.works += 20.0
	p.works += 20.0
	# no Expand: settlers only move when the round resolves
	var played := 0
	for card in q.hand.duplicate():
		var plays: Array = one.plays_for(q, card).filter(func(x): return x["ok"] and x["action"] in ["levy", "card", "muster"])
		if not plays.is_empty() and q.hand.has(card):
			var x: Dictionary = plays[0]
			played += int(one.order(q, "play", {"card": card, "action": x["action"], "arg": x["arg"]}))
	check(played > 0, "cards can be planned")
	var two := Snapshot.clone_rules(m.rules)
	two.planning = true
	var all := true
	for e in one.plan_log:
		all = two.replay(e) and all
	check(all and _fingerprint(one.s) == _fingerprint(two.s), "replayed orders give the same state")
	one.dispose()
	two.dispose()


## Two games given the same commands, round by round, stay equal (a save is its setup and commands).
func _test_replay() -> void:
	var games: Array = [_match(), _match()]
	for m in games:
		m.start_round()
		m.begin_plan(m.humans_waiting()[0])
		# ending the last seat's turn resolves the round and deals the next one
		for turn in SEATS * 2:
			var pid: int = m.planning_pid
			var p: PlayerState = m.state.players[pid]
			for card in p.hand.duplicate():
				if card.begins_with("R:") and p.hand.has(card):
					Commands.apply(m, pid, {"type": "play", "card": card, "action": "levy", "arg": {}})
			Commands.apply(m, pid, {"type": "end_turn"})
		m.submit_plan()
	check(games[0].state.turn == 3, "two rounds resolve with every seat planning")
	check(_fingerprint(games[0].state) == _fingerprint(games[1].state), "the same commands give the same game")
