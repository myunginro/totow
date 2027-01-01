## The V6.6 foundation: the edition, the facade, clones, undo, order shapes and what a rival's view may hold.
## Checks that need a part which isn't there yet say "skipped".
extends SceneTree

const Snapshot := preload("res://core/snapshot.gd")
const View := preload("res://core/net/view.gd")
const Commands := preload("res://core/commands.gd")

const KINDS := ["card", "basic", "keep", "field", "undo", "favour", "supply", "project_first", "reserve", "aim",
	"occupy", "drop_claim", "buy", "sell", "end_contract", "offer", "answer", "petition", "exchange", "choice",
	"march", "hold", "entrench", "rename", "sail", "mission", "embark"]

var failures := 0


func _initialize() -> void:
	Content.load_all()
	_edition()
	var m := Match.from_setup({"edition": GameEdition.V66, "seats": 4, "seed": 5000, "rounds": 8, "world": {"size": 0.5},
		"seat_kinds": range(4).map(func(_i): return {"kind": "human"})})
	_match(m)
	_clone(m)
	_view(m)
	_undo(m)
	_shapes()
	_round(m)
	_memory(m)
	var rules := m.rules
	m.rules.dispose()
	check(rules.v66 == null, "disposing the rules disposes the facade")
	m = null
	_idle_seats()
	quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + what)


func skip(what: String) -> void:
	print("skipped " + what)


func _edition() -> void:
	check(GameEdition.DEFAULT == GameEdition.V66, "V6.6 is the default edition")
	check(GameEdition.normalize(GameEdition.V4) == GameEdition.V4 and GameEdition.normalize(GameEdition.V65) == GameEdition.V65 \
			and GameEdition.normalize("nonsense") == GameEdition.V66, "normalize keeps the older editions")
	var setup := {"edition": GameEdition.V66, "seats": 4}
	check(GameEdition.saved_edition({"version": GameEdition.format_for(GameEdition.V66), "setup": setup}) == GameEdition.V66,
		"a V6.6 save is read as V6.6")
	check(GameEdition.saved_edition({"version": 1, "setup": {}}) == GameEdition.V4 \
			and GameEdition.saved_edition({"version": GameEdition.V65_FORMAT, "setup": {}}) == GameEdition.V65,
		"older saves keep their edition")
	var dirs := {}
	var sims := {}
	for id: String in GameEdition.IDS:
		dirs[GameEdition.save_dir(id)] = true
		sims[GameEdition.sim_dir(id)] = true
	check(dirs.size() == 3 and sims.size() == 3, "each edition has its own folders")


func _match(m: Match) -> void:
	var r := m.rules
	check(r.has_v66_rules() and not r.has_v65_rules(), "the match runs V6.6")
	check(r.iss == null and r.est == null and r.morale == null and r.titles == null and r.score == null \
			and r.disp == null and r.settle == null and r.spy == null and r.war != null and r.dip != null,
		"the V4 modules V6.6 goes without are null")
	check(m.brain == null and m.state.turn == 1 and m.state.rounds == 8, "no computer player, round 1 of 8")
	check(m.state.v66.get("nations", []).size() == 4, "a record for each nation")
	check(m.state.players.all(func(p): return not m.state.owned(p.pid).is_empty()), "every nation has land")
	m.start_round()
	m.begin_plan(m.humans_waiting()[0])
	check(m.planning_pid >= 0 and m.rules.has_v66_rules(), "a planning copy has the facade too")


func _clone(m: Match) -> void:
	var real := m._real_rules
	var copy: Rules = Snapshot.clone_rules(real)
	check(copy.has_v66_rules() and copy.s.v66 == real.s.v66, "a clone holds an equal s.v66")
	copy.s.v66["trust"]["0|1"] = 1
	check(not real.s.v66["trust"].has("0|1"), "and its own copy of it")
	copy.dispose()


## Put marks in every hidden field of a rival, then look for them in another seat's view.
func _view(m: Match) -> void:
	var real := m._real_rules
	var copy: Rules = Snapshot.clone_rules(real)
	var s := copy.s
	var mine: int = m.planning_pid
	var rival: int = (mine + 1) % 4
	var rn: String = s.owned_names(rival)[0]
	var tid: String = s.regions[rn]["terr"].keys()[0]
	var v: Dictionary = s.v66
	var region: Dictionary = v["regions"].get(rn, {})
	region.merge({"stage": 3, "why": [["SECRET", -1]], "short": {"SECRET": 1}, "net": {"SECRET": 1}, "left": {"SECRET": 1},
		"idle": [[tid, "SECRET", "SECRET"]], "mods": {"SECRET": 1}}, true)
	v["regions"][rn] = region
	v["sites"][tid] = {"good": "Grain", "level": 1, "limit": 2, "slots": 1, "mods": {"SECRET": 1},
		"builds": [{"id": "power", "level": 1, "state": "idle", "why": "SECRET", "ran": 7}]}
	v["links"]["x|y"] = {"a": rn, "b": rn, "kind": "road", "used": 4, "goods": {"SECRET": 4}, "foreign": 1}
	var n: Dictionary = v["nations"][rival]
	for key: String in ["keep", "field", "favoured"]:
		n[key] = "SECRET"
	for key: String in ["orders", "legacy_private", "loans", "leads", "supply"]:
		n[key] = ["SECRET"]
	for key: String in ["stance", "petition", "ignored", "marks", "report"]:
		n[key] = {"SECRET": 1}
	n["mods"] = {"smuggle": {"good": "SECRET"}, "guard": [mine]}
	s.players[rival].hand.append("C:SECRET")
	s.players[rival].stock["SECRET"] = 1.0
	v["projects"].append({"id": 901, "pid": rival, "card": "C:SECRET", "what": "SECRET", "rn": rn, "tid": tid, "link": "",
		"arg": {"SECRET": 1}, "left": 3, "total": 4, "program": true})
	v["contracts"].append({"id": 902, "from": rival, "to": (mine + 2) % 4, "good": "SECRET", "n": 1})
	v["causes"]["%d|%d" % [rival, (mine + 2) % 4]] = 9
	v["agents"]["%d|SECRET" % rival] = 9
	var out := View.for_seat(s, mine, copy, {}, [], [])
	var seen: String = var_to_str(out["state"]["v66"]) + var_to_str(out["players"][rival])
	check(not seen.contains("SECRET"), "a rival's view holds no hidden field")
	if seen.contains("SECRET"):
		print(seen.substr(maxi(0, seen.find("SECRET") - 200), 260))
	check(out["state"]["v66"]["nations"][rival]["mods"] == {"guard": [mine]}, "but it keeps the public guarantee")
	v["agents"]["%d|%s" % [mine, rn]] = s.turn
	out = View.for_seat(s, mine, copy, {}, [], [])
	check(out["state"]["v66"]["regions"][rn]["why"] == [["SECRET", -1]], "an Agent sees inside a region")
	var back := View.to_state(out, View.statics(s))
	check(back.v66 == out["state"]["v66"], "a client's state takes the view's s.v66")
	copy.dispose()


func _undo(m: Match) -> void:
	var pid: int = m.planning_pid
	var p: PlayerState = m.state.players[pid]
	check(not Commands.apply(m, pid, {"type": "undo", "index": 0}), "nothing to undo at first")
	if m.rules.v66.deck == null:
		skip("undo: no deck part yet")
		return
	var tried: Array = []
	for card: String in p.hand:
		for what: String in ["labour", "militia", "repair", "scout"]:
			if tried.size() < 2 and not tried.has(card) and _basic(m, pid, card, what):
				tried.append(card)
	var orders: Array = m.state.v66["nations"][pid]["orders"]
	if orders.is_empty():
		var kept := p.hand.size() > 0 and Commands.apply(m, pid, {"type": "keep", "card": p.hand[0]})
		skip("undo: no Basic Order was legal at the opening%s" % ("" if kept else ", and keep failed"))
		return
	var count := orders.size()
	var real := var_to_str(m._real_rules.s.v66)
	check(Commands.apply(m, pid, {"type": "undo", "index": 0}), "the first order can be taken back")
	check(m.state.v66["nations"][pid]["orders"].size() == count - 1, "one order fewer on the planning copy")
	check(var_to_str(m._real_rules.s.v66) == real, "and the real game is untouched")
	check(m.state == m.rules.s and m.rules.planning, "the new copy is the planning copy")


func _basic(m: Match, pid: int, card: String, what: String) -> bool:
	var places: Array = m.rules.v66.deck.basic_targets(m.state.players[pid], what) if m.rules.v66.deck.has_method("basic_targets") \
			else m.state.owned_names(pid).map(func(rn): return {"rn": rn})
	for at: Dictionary in places:
		if Commands.apply(m, pid, {"type": "basic", "card": card, "what": what, "at": at}):
			return true
	return false


func _shapes() -> void:
	check(KINDS.all(func(k): return Commands.SHAPES.has(k)), "every order kind has a shape")
	var offer := {"offer": {"to": 1, "give": [{"t": "contract", "good": "Grain", "n": 2.0, "price": 1, "rounds": 3}],
		"get": [{"t": "region", "rn": "x"}]}}
	var cut := Commands.shaped("offer", offer)
	check(not cut.is_empty() and cut["ignored"] == 0, "a V6.6 offer passes whole")
	var card := Commands.shaped("card", {"card": "C:Housing", "at": {"rn": "x", "links": ["a|b"], "army": 3}})
	check(not card.is_empty() and card["ignored"] == 0, "a card's aim passes whole")
	check(Commands.shaped("reserve", {"army": 1}).is_empty(), "a missing key is refused")


## One round with nobody ordering anything.
func _round(m: Match) -> void:
	for i in 4:
		if m.state.turn == 1:
			m.next_turn()
	check(m.state.turn == 2 and m.planning_pid >= 0, "a round resolves and the next begins")


func _idle_seats() -> void:
	var m := Match.create(4, 5000, [0], {}, {"edition": GameEdition.V66})
	m.start_round()
	m.begin_plan(0)
	m.next_turn()
	check(m.brain == null and m.state.turn == 2, "a seat left to the computer sits still")
	m.rules.dispose()


## Upkeep leaves each seat with what it saw; only that seat is told.
func _memory(m: Match) -> void:
	var r := m._real_rules
	var s := r.s
	if r.v66.look == null:
		skip("remembered land: no look")
		return
	check(s.v66["nations"].all(func(n): return not n["marks"].get("look", {}).is_empty() and n["marks"].get("look_log", []).size() == 2),
		"the round's Upkeep had every seat remember its land")
	for n: Dictionary in s.v66["nations"]:
		n["marks"].erase("look")
	r.v66.upkeep()
	check(s.v66["nations"].all(func(n): return not n["marks"].get("look", {}).is_empty()), "every Upkeep does it")
	var copy: Rules = Snapshot.clone_rules(r)
	var out := View.for_seat(copy.s, 0, copy, {}, [], [])
	var nations: Array = out["state"]["v66"]["nations"]
	check(not nations[0]["marks"].get("look", {}).is_empty() and nations[0]["marks"].get("look_log", []).size() == 2,
		"a seat receives its own memory and log")
	check(range(1, 4).all(func(q): return nations[q]["marks"].is_empty()), "and never a rival's")
	copy.dispose()
