## Live scoring: a player's score is always what they would get if the game ended now. Numbers: V4.score.
extends RefCounted

const Standing := preload("res://core/v65/standing.gd")
const AWARDS := ["Grand Army", "Grand Fleet", "Grand Railway"]

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


## {source: points} for every source that gives p something.
func breakdown(p: PlayerState) -> Dictionary:
	if rules.has_v65_rules():
		return Standing.score(rules, p)
	var q: Dictionary = rules.q["score"]
	var out := {}
	var mine: Array = rules.territories_of(p.pid)
	_put(out, "Realm", mine.size() / int(q["realm_per"]))
	_put(out, "Development", rules.ppl.total(p.pid) / int(q["people_per"]))      # Prosperity
	var routes: int = rules.active_routes(p).filter(func(t):
		var to: int = rules.owner_of(t["to"])
		return to >= 0 and to != p.pid).size()
	_put(out, "Commerce", int(q["route"]) * mini(routes, int(q["route_max"])))
	_put(out, "Conquest", int(q["conquest"]) * mine.filter(func(t): return _conquered(p.pid, t)).size())
	_put(out, "Honours", int(p.kept.get("Honours", 0)))
	var towns: int = s.cities.keys().filter(func(t): return rules.owner_of(t) == p.pid and not s.occ.has(t)).size()
	_put(out, "City-states", int(q["city"]) * towns)
	var wonder := 0
	for tid in s.wonders:
		if rules.owner_of(tid) == p.pid and not s.occ.has(tid):
			wonder += int(q["wonder_restored" if s.wonders[tid].get("restored", false) else "wonder"])
	_put(out, "Wonders", wonder)
	_put(out, "Estates", int(p.kept.get("Estates", 0)))
	_put(out, "Discovery", mini(int(p.kept.get("Discovery", 0)), int(q["discovery_max"])) + int(q["relic"]) * p.relics.size())
	_put(out, "Rifts", int(p.kept.get("Rifts", 0)))
	for step in q["reputation"]:
		if p.reputation >= int(step[0]):
			_put(out, "Reputation", int(step[1]))
			break
	if rules.titles != null:
		_put(out, "Titles", rules.titles.points(p))
	for award in AWARDS:
		if _leader(award) == p.pid:
			out[award] = int(q["award"])
	var from := 0
	for source in rules.q["plan_sources"].get(p.focus, []):
		from += int(out.get(source, 0))
	_put(out, "Plan bonus", mini(from / int(q["plan_per"]), int(q["plan_max"])))
	var debts := p.all_cards().filter(func(c): return c.begins_with("I:Debt Due")).size()
	_put(out, "Debt", int(q["debt"]) * debts)
	return out


## Land p Claimed and has held for enough Upkeeps since.
func _conquered(pid: int, tid: String) -> bool:
	var c: Dictionary = s.T[tid].get("claimed", {})
	return c.get("by", -1) == pid and s.turn - int(c["round"]) >= int(rules.q["score"]["conquest_after"])


static func _put(out: Dictionary, source: String, n: int) -> void:
	if n != 0:
		out[source] = n


## What p counts for an award.
func measure(pid: int, award: String) -> int:
	var n := 0
	match award:
		"Grand Army":
			for a in s.armies:
				if a["owner"] == pid:
					n += a["units"].size()
		"Grand Fleet":
			for f in s.fleets:
				if f["owner"] == pid:
					n += f["ships"].filter(func(x): return float(Content.table("UNITS4").get(x["t"], {}).get("guns", 0)) > 0.0).size()
		"Grand Railway":
			n = rules.rail_count(pid)
	return n


## The single leader of an award, or -1 while it is tied or empty.
func _leader(award: String) -> int:
	var best := 0
	var who := -1
	for p in s.players:
		var n := measure(p.pid, award)
		if n < int(rules.q["score"]["award_least"][award]):
			continue
		if n > best:
			best = n
			who = p.pid
		elif n == best:
			who = -1
	return who


func total(p: PlayerState) -> int:
	var n := 0
	for v in breakdown(p).values():
		n += v
	return n


## Bring everyone's score up to date.
func refresh() -> void:
	for p in s.players:
		p.vp_src = breakdown(p)
		p.vp = p.vp_src.values().reduce(func(sum, value): return sum + int(value), 0)


## At Upkeep: reaching the target starts the countdown; the game ends when the last round is done.
func check_race() -> void:
	# a Claim lapses once the land is someone else's
	for tid in s.T:
		if s.T[tid].has("claimed") and rules.owner_of(tid) != s.T[tid]["claimed"]["by"]:
			s.T[tid].erase("claimed")
	if rules.has_v65_rules():
		for p: PlayerState in s.players:
			Standing.update(rules, p)
		refresh()
		_close_campaign()
		return
	refresh()
	var target := int(rules.q["targets"].get(str(s.seats), 18))
	if not s.stats.has("countdown_from"):
		for p in s.players:
			if p.vp >= target:
				s.stats["countdown_from"] = s.turn
				s.rounds = mini(s.rounds, s.turn + int(rules.q["countdown"]))
				s.emit("countdown", {"text": "%s reaches %d points: %d rounds remain." % [p.civ, target, int(rules.q["countdown"])]})
				break
	if s.turn >= s.rounds:
		s.over = true
		s.stats["winner"] = winner()


## The final two rounds are shared. A long game can enter them once a nation reaches 65 at round seven or later.
func _close_campaign() -> void:
	var threshold: bool = s.turn >= 7 and s.players.any(func(p): return p.vp >= 65)
	if not s.stats.has("countdown_from") and (threshold or s.turn >= s.rounds - 2):
		s.rounds = mini(s.rounds, s.turn + 2)
		s.stats["countdown_from"] = s.turn
		if s.turn < s.rounds:
			s.emit("countdown", {"text": "The final session begins. %d rounds remain." % (s.rounds - s.turn)})
	if s.turn >= s.rounds:
		s.over = true
		var highest: int = s.players.map(func(p): return p.vp).max()
		s.stats["winners"] = s.players.filter(func(p): return p.vp == highest).map(func(p): return p.pid)
		s.stats["winner"] = s.stats["winners"][0]


## Highest score; ties in Classic go to the higher Reputation.
func winner() -> int:
	var best: PlayerState = s.players[0]
	for p in s.players:
		if [p.vp, p.reputation] > [best.vp, best.reputation]:
			best = p
	return best.pid
