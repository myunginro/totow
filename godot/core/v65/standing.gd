## The trial's four operating measures and permanent accomplishments, all at resolved checkpoints.
extends RefCounted

const BENCHMARKS := {"Industry": 8.0, "Prosperity": 30.0, "Commerce": 6.0, "Sovereignty": 14.0}
const LEGACIES := {
	"machine_age": "Produce at least 2 Works from powered plants in two consecutive rounds.",
	"trading_houses": "Deliver locally produced goods to two different nations within two rounds.",
	"growing_towns": "Sustain 24 effective residents for two consecutive rounds.",
	"ancient_site": "Hold a secure, restored Wonder at Upkeep.",
}


static func secure(rules, tid: String, pid: int) -> bool:
	return rules.owner_of(tid) == pid and not (rules.s.occ.has(tid) or rules.s.restless.has(tid) or rules.ppl.besieged(tid))


static func connected(rules, p: PlayerState) -> Array:
	var home: String = rules.capital_territory(p)
	if home == "" or not secure(rules, home, p.pid):
		return []
	var seen := {home: true}
	var queue := [home]
	var next := 0
	while next < queue.size():
		var tid: String = queue[next]
		next += 1
		for other: String in rules.settle._beside(tid):
			if not seen.has(other) and secure(rules, other, p.pid):
				seen[other] = true
				queue.append(other)
	return queue


static func metrics(rules, p: PlayerState) -> Dictionary:
	var s: GameState = rules.s
	var production := 0
	for report: Dictionary in p.industry:
		if secure(rules, report["tid"], p.pid):
			production += int(report["works"])
	var residents := 0.0
	for tid: String in rules.territories_of(p.pid):
		if secure(rules, tid, p.pid):
			residents += rules.ppl.count(tid) * rules.morale.factor(s.T[tid]["h"])
	if p.hunger > 0:
		residents *= 0.75
	var commerce := 0.0
	for receipt: Dictionary in p.freight_history:
		commerce += float(receipt["value"]) * 0.5
	var land := 0
	for tid: String in connected(rules, p):
		land += 2 if s.cities.has(tid) or s.wonders.get(tid, {}).get("restored", false) else 1
	return {"Industry": production, "Prosperity": residents, "Commerce": commerce, "Sovereignty": land}


static func score(rules, p: PlayerState) -> Dictionary:
	var value := metrics(rules, p)
	var result := {}
	for key: String in BENCHMARKS:
		result[key] = roundi(20.0 * clampf(float(value[key]) / float(BENCHMARKS[key]), 0.0, 1.0))
	result["Legacy"] = 5 * p.legacy.size()
	return result


static func update(rules, p: PlayerState) -> void:
	if p.legacy_progress.get("turn", -1) == rules.s.turn:
		return
	p.legacy_progress["turn"] = rules.s.turn
	var value := metrics(rules, p)
	_streak(p, "machine_age", value["Industry"] >= 2)
	_streak(p, "growing_towns", value["Prosperity"] >= 24)
	var buyers := {}
	for record: Dictionary in p.freight_history:
		for buyer: int in record["buyers"]:
			buyers[buyer] = true
	if buyers.size() >= 2:
		p.legacy["trading_houses"] = true
	for tid: String in rules.s.wonders:
		if secure(rules, tid, p.pid) and rules.s.wonders[tid].get("restored", false):
			p.legacy["ancient_site"] = true
			break


static func _streak(p: PlayerState, id: String, qualifies: bool) -> void:
	p.legacy_progress[id] = int(p.legacy_progress.get(id, 0)) + 1 if qualifies else 0
	if p.legacy_progress[id] >= 2:
		p.legacy[id] = true
