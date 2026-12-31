## Paid operation cards, ordinary recruitment, and standing on the same campaign state.
extends SceneTree

const Standing := preload("res://core/v65/standing.gd")
var failures := 0


func _initialize() -> void:
	var m := Match.create(4, 5000, range(4))
	var rules := m.rules
	var s := m.state
	var p: PlayerState = s.players[0]
	rules.start_turn(p)
	check(p.hand.size() == 5 and p.energy == 0, "opening uses a five-order hand and zero Energy")
	check(p.all_cards().size() == 12 and p.all_cards().all(func(c): return c.begins_with("C:") and Content.table("CARDS4")[c.substr(2)]["v65_only"]), "twelve edition-specific cards replace regions and Classic staples")
	var c := "C:Ports Act"
	p.hand.append(c)
	p.deck.append(c)
	var gold := p.gold
	var slots: int = rules.trade.slots(p)
	check(rules.order(p, "play", {"card": c, "action": "card", "arg": {}}), "paid Ports Act enacts through the ordinary card command")
	check(p.gold == gold - 2 and p.policies.has("Ports Act") and not p.all_cards().has(c) and rules.law(p, "route_slot") == 1 and rules.trade.slots(p) >= slots,
		"policy spends treasury and becomes a permanent capability")
	var old_card_count := p.all_cards().size()
	var new_land: String = s.T.keys().filter(func(t): return rules.ter.holder(t) == null)[0]
	rules.tm.take_territory(p, new_land, "expand")
	check(p.all_cards().size() == old_card_count and rules.owner_of(new_land) == p.pid, "owning new land does not add a card")
	p.works = 10
	p.gold = 20
	p.stock["Materiel"] = 10
	check(rules.order(p, "emergency_muster"), "basic recruitment is paid and available without a card")
	check(not rules.order(p, "emergency_muster"), "ordinary capital recruitment has a per-round limit")
	var capital := rules.capital_territory(p)
	p.industry = [{"tid": capital, "works": 3, "used": {"Fuel": 1, "Materiel": 1}, "reason": ""}]
	Standing.update(rules, p)
	Standing.update(rules, p)
	check(not p.legacy.has("machine_age"), "rechecking one round does not grant an industrial legacy")
	s.turn += 1
	Standing.update(rules, p)
	check(p.legacy.has("machine_age") and Standing.score(rules, p)["Industry"] > 0, "sustained powered output earns permanent legacy")
	s.occ[capital] = 1
	check(Standing.score(rules, p)["Industry"] == 0 and Standing.score(rules, p)["Legacy"] >= 5,
		"occupation denies operating power while legacy survives")
	rules.dispose()
	quit(0 if failures == 0 else 1)


func check(ok: bool, explanation: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + explanation)
