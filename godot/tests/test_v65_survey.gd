## A paid survey travels through the planning log to a private report and the normal Dispatch.
extends SceneTree

const CARD := "C:Survey Expedition"
const ALMANAC := "C:Old Surveyors’ Almanac"
const View := preload("res://core/net/view.gd")
var failures := 0


func _initialize() -> void:
	var m := Match.create(4, 5001, range(4), {}, {"rules": {"political_world": "established"}})
	var rules := m.rules
	var p: PlayerState = m.state.players[0]
	var tid := rules.capital_territory(p)
	p.deck.erase(CARD)
	p.hand.append(CARD)
	p.stock["Grain"] = 1
	p.works = 1
	m.begin_plan(0)
	var planned: PlayerState = m.state.players[0]
	var play := {"type": "play", "card": CARD, "action": "card", "arg": {"tid": tid}}
	check(Commands.apply(m, 0, play), "survey is affordable on home ground in the established world")
	check(planned.surveys.has(tid) and planned.surveys[tid].is_empty() and planned.works == 0, "plan reserves its cost without revealing a result")
	check(not Commands.apply(m, 0, play), "same site and card cannot be used twice")
	var order: Dictionary = m.rules.plan_log[0].duplicate(true)
	m.submit_plan()
	check(p.surveys.is_empty() and p.works == 1, "survey does not change shared state while planning")
	check(rules.replay(order), "survey resolves from the plan")
	var reward: String = p.surveys[tid]["card"]
	check(p.works == 0 and p.stock["Grain"] == 0 and not (reward.is_empty()), "survey pays in Works and food and reports a lead")
	p.pending.clear()  # the opening general choice is covered by the campaign fixture
	rules.disp.offer(p)
	var options: Array = p.pending[0]["options"]
	var chosen := options.find_custom(func(o): return o.get("card", "") == reward)
	check(chosen >= 0 and options.filter(func(o): return o.get("card", "") == reward).size() == 1, "report yields one distinct Dispatch offer")
	if chosen >= 0:
		rules.resolve_choice(p, chosen)
	check(p.discard.has("C:" + reward) and Rules.Survey.next_report(p) == "", "chosen capability enters circulation once")
	var own := View.for_seat(m.state, 0, rules, {}, [], [])
	var rival := View.for_seat(m.state, 1, rules, {}, [], [])
	check(own["players"][0]["surveys"].has(tid) and not rival["players"][0].has("surveys"), "survey history is private")
	_test_almanac(rules, p)
	rules.dispose()
	quit(0 if failures == 0 else 1)


func _test_almanac(rules: Rules, p: PlayerState) -> void:
	var caster := rules.s.players.find_custom(func(player): return rules.veil.can_use_magic(player))
	if caster < 0:
		check(false, "fixture includes a nation that can use the Veil")
		return
	p = rules.s.players[caster]
	var hidden := rules.s.wonders.values().filter(func(w): return not w["found"]).size()
	var reserve := rules.s.veil
	p.works = 1
	p.hand.append(ALMANAC)
	var view := View.for_seat(rules.s, caster, rules, {}, [], [])
	check(view["state"]["stats"]["almanac_lead"] and view["state"]["wonders"].values().all(func(w): return w["found"]),
		"online Almanac quote exposes availability without hidden locations")
	check(rules.order(p, "play", {"card": ALMANAC, "action": "card", "arg": {}}), "Almanac reveals through the ordinary card command")
	check(rules.s.veil == reserve - 1 and p.works == 0 and not p.all_cards().has(ALMANAC), "Almanac consumes shared Veil and retires")
	check(rules.s.wonders.values().filter(func(w): return not w["found"]).size() == hidden - 1, "exactly one hidden site is revealed")


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
