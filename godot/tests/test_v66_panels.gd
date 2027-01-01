extends SceneTree
## V6.6 panels (ui/v66/hud.gd, panel.gd, tip.gd) against a stand-in table and stand-in view models with the shapes of
## context/docs/v66_build.md, over a real V6.6 state for the land and its outlines.
## godot --headless --path godot -s res://tests/test_v66_panels.gd

var failed := 0
var table
var m
var hud
var panel
var tip


class Cards:
	var checks := 0

	func targets(p, card: String) -> Array:
		match card:
			"C:Improve Works":
				return p.get_meta("tids").map(func(x): return {"tid": x})
			"C:Road Gang":
				return [{"link": p.get_meta("link")}]
			"C:Raise a Plant":
				return [{"tid": p.get_meta("tids")[0], "what": "power"}, {"tid": p.get_meta("tids")[0], "what": "arsenal"}]
		return []

	func data(card: String) -> Dictionary:
		return {"fx": "plant" if card == "C:Raise a Plant" else "deposit", "p": {}}

	func check(_p, card: String, _at: Dictionary) -> Dictionary:
		checks += 1
		return {"why": "" if card != "C:Road Gang" else "Not enough Works.", "price": {"works": 2, "Materiel": 1},
			"after": ["2 → 4 Fuel each round", "Uses 1 worker"], "uses": 1,
			"marks": [{"icon": "fuel", "text": "+2", "tone": 1, "tip": "2 → 4 Fuel each round"}]}


class Est:
	func reaction(_pid: int, kind: String, _d: Dictionary) -> Array:
		return [["Industrialists", 1, "A new chimney."]] if kind == "plant_built" else []


class Stand:
	func score(_pid: int) -> Dictionary:
		return {"Industry": 4, "Prosperity": 6, "Commerce": 0, "Dominion": 9, "Legacy": 5}

	func rising(pid: int) -> Dictionary:
		var d := score(pid)
		d["Industry"] = 8
		return d

	func shares(_pid: int, _m: String) -> Dictionary:
		return {"Somewhere": 3}

	func legacy_list(_pid: int) -> Array:
		return [{"id": "ashes", "name": "From the Ashes", "done": true}, {"id": "line", "name": "The Great Line", "done": false}]


class Deck:
	func orders_left(_p) -> int:
		return 2

	func policy(_pid: int, _id: String) -> bool:
		return false


class Look:
	var views := {}          # region -> view model
	var knows := {}
	var armies := {}
	var links := {}

	func know(_pid: int, rn: String) -> int:
		return knows.get(rn, 0)

	func region(_pid: int, rn: String) -> Dictionary:
		return views.get(rn, {})

	func site(_pid: int, tid: String) -> Dictionary:
		for rn in views:
			for s in views[rn].get("sites", []):
				if s["tid"] == tid:
					return s
		return {}

	func link(_pid: int, key: String) -> Dictionary:
		return links.get(key, {})

	func army(_pid: int, id: int) -> Dictionary:
		return armies.get(id, {})

	func nation(_pid: int, _other: int) -> Dictionary:
		return {}

	func store(_pid: int) -> Dictionary:
		var line := func(now: int, after: int, rounds: int, grows := 0, red := false) -> Dictionary:
			return {"now": now, "make": 0, "use": 0, "in": 0, "out": 0, "after": after, "rounds": rounds, "grows": grows, "red": red}
		return {"supply": ["armies", "rail", "plants"], "exchange": {"give": 2, "get": 1, "used": false},
			"goods": {"Grain": line.call(4, 3, -1, 2), "Materiel": line.call(2, 5, -1), "Fuel": line.call(2, 0, 1, 0, true),
			"Luxuries": line.call(2, 4, -1), "Machines": line.call(2, 2, -1), "Arms": line.call(2, 2, -1)},
			"works": 6, "gold": 3, "stops": [["1 Ore left behind", views.keys()[0]]], "grow": [views.keys()[0]], "move": []}

	func slips(_pid: int) -> Array:
		var rn: String = views.keys()[0]
		return [{"icon": "hungry", "words": "Taveno goes hungry next Upkeep", "rn": rn, "tid": "", "weight": 9, "fix": [{"lens": "supply"}]},
			{"icon": "cutoff", "words": "The road to Kerin is full: 2 Fuel left behind", "rn": rn, "tid": "", "weight": 7, "fix": []},
			{"icon": "idle", "words": "Power House idle: no Fuel", "rn": rn, "tid": "", "weight": 5, "fix": []},
			{"icon": "threat", "words": "An army stands on your border", "rn": rn, "tid": "", "weight": 4, "fix": []},
			{"icon": "people", "words": "A fifth slip that must not show", "rn": rn, "tid": "", "weight": 1, "fix": []}]

	func lens(_pid: int, id: String) -> Dictionary:
		return {"regions": {}, "legend": [[Color("#3f5f86"), "Yours"], [Color("#b4453a"), "Rival"], [Color("#d9cfae"), "Free"]],
			"links": id == "supply", "arrows": []}

	func good_users(_pid: int, _good: String) -> Dictionary:
		return {"x#0": 2, "x#1": -1}

	var state              # the stand-in's own state, for the seals and estates

	func estates(_pid: int) -> Dictionary:
		var p := {"estate": "Workers", "words": "Raise your population by 1", "reward": "one card removed", "until": 2,
			"state": "offered", "progress": "0 of 1", "needs": {"Somewhere": "Room for 1"}}
		var list: Array = []
		for x in [["Industrialists", 1], ["Workers", -1], ["Army", 0]]:
			list.append({"name": x[0], "stance": x[1], "word": "", "wants": "", "needs": p["needs"] if x[0] == "Workers" else {}})
		return {"estates": list, "petition": p}

	func orders(_pid: int) -> Dictionary:
		return {"most": 3, "left": 2, "filled": [{"index": 0, "title": "Housing", "where": "Taveno", "card": "C:Housing"}]}

	func forecast_line(_pid: int) -> String:
		return "Next round: +3 Ore, −2 Fuel (1 round left), grows: Taveno (−2 Grain)."

	func warnings(_pid: int) -> Array:
		return ["2 orders unused"]

	func tip(_pid: int, kind: String, id) -> Array:
		if kind == "site" and id == "unseen":
			return []
		return ["North Pit, hills", "4 Ore", "Working", "Can reach level III.", "a fifth line that must not show"]


class Engine66:
	var s
	var look
	var cards := Cards.new()
	var est := Est.new()
	var stand := Stand.new()
	var deck := Deck.new()


class Table extends Control:
	var m
	var me := 0
	var e
	var look
	var lens := "realm"
	var sel := {"kind": "", "id": ""}
	var map3d = null
	var hand = null
	var sent: Array = []
	var placed: Array = []
	var picked_here: Array = []
	var lit: Dictionary = {}
	var opened := ""
	var focused := ""

	func send(cmd: Dictionary) -> void:
		sent.append(cmd)

	func select(kind: String, id) -> void:
		sel = {"kind": kind, "id": id}

	func set_lens(l: String) -> void:
		lens = l

	func focus(x: String) -> void:
		focused = x

	func pick_place(card: String, how: String) -> void:
		placed.append([card, how])

	func pick_here(card: String, options: Array) -> void:
		picked_here = [card, options]

	func light(what: Dictionary) -> void:
		lit = what

	func open_sheet(n: String, _arg = null) -> void:
		opened = n

	func my_turn() -> bool:
		return true


# ------------------------------------------------------------------ the stand-in facts
var own_rn := ""
var rival_rn := ""
var npc_rn := ""
var free_rn := ""
var occupied_rn := ""
var unseen_rn := ""
var link_key := ""


func _site(tid: String, name_: String, good: String, state: String, extra := {}) -> Dictionary:
	var d := {"tid": tid, "rn": "", "name": name_, "ground": "hills", "place": "", "good": good, "level": 2 if good != "" else 0,
		"limit": 3 if good != "" else 0, "slots": 1, "free": 1 if state == "empty" else 0, "builds": [], "gives": {good: 4} if good != "" else {},
		"state": state, "why": "no Fuel" if state == "idle" else "", "occupier": -1, "project": {}, "can": []}
	d.merge(extra, true)
	return d


func _view(rn: String, owner: int, stage: int, extra: Dictionary) -> Dictionary:
	var tids: Array = m.state.regions[rn]["terr"].keys()
	tids.sort()
	var d := {"rn": rn, "name": rn, "owner": owner, "npc": "", "who": "", "know": 3, "stage": stage,
		"stage_name": ["Unclaimed", "Claimed", "Secured", "Integrated"][stage], "identity": "coalfield", "icon": "fuel",
		"sites": [], "links": [], "claims": [], "occupied": {}, "projects": []}
	d.merge(extra, true)
	for i in tids.size():
		if not d.has("nosites") and i >= d["sites"].size():
			d["sites"].append(_site(tids[i], ["North Pit", "Old Town", "Riverside", "Low Fields"][i % 4], "", "empty"))
	for s in d["sites"]:
		s["rn"] = rn
	return d


func _facts(look) -> void:
	var s = m.state
	var names: Array = s.region_names.duplicate()
	var mine: Array = names.filter(func(rn): return int(s.regions[rn]["owner"]) == 0)
	own_rn = mine[0]
	occupied_rn = mine[1]
	rival_rn = names.filter(func(rn): return int(s.regions[rn]["owner"]) == 1)[0]
	var others: Array = names.filter(func(rn): return int(s.regions[rn]["owner"]) < 0)
	npc_rn = others[0]
	free_rn = others[1]
	unseen_rn = others[2]
	var tids: Array = s.regions[own_rn]["terr"].keys()
	tids.sort()
	link_key = "%s|%s" % ([own_rn, rival_rn] if own_rn < rival_rn else [rival_rn, own_rn])
	var p = s.players[0]
	p.set_meta("tids", tids)
	p.set_meta("link", link_key)
	p.hand.assign(["C:Improve Works", "C:Road Gang", "C:Raise a Plant"])
	var link := {"key": link_key, "a": own_rn, "b": rival_rn, "kind": "road", "used": 4, "cap": 4, "goods": {"Fuel": 4},
		"left": {"Fuel": 2}, "full": true, "cut": false, "why": "Full: rail would carry 8."}
	look.links[link_key] = link
	var plant := {"id": "power", "name": "Power House", "level": 1, "state": "idle", "why": "no Fuel", "takes": {"Fuel": 1},
		"makes": {"works": 4}, "staff": 1}
	look.views[own_rn] = _view(own_rn, 0, 2, {"name": "Taveno", "next": "Integrates in 1 round if Steady.", "need": ["one more Upkeep"],
		"people": 5, "room": 6, "mood": 2, "mood_name": "Steady", "why": [["Luxuries", 1], ["Crowding", -1]],
		"jobs": {"deposits": 2, "plants": 1, "soldiers": 1, "free": 1, "works": 1}, "makes": {"Fuel": 6, "works": 1},
		"needs": {"Grain": 2}, "net": {"Fuel": 4, "Grain": -2},
		"alert": {"icon": "cutoff", "words": "Road full: 2 Fuel left behind", "short": "road full",
			"fix": [{"label": "Build rail", "card": "C:Road Gang"}, {"label": "Set priority", "cmd": {"type": "favour", "rn": own_rn}},
				{"label": "Show supply", "lens": "supply"}]},
		"alerts": [{"icon": "cutoff", "words": "Road full: 2 Fuel left behind"}, {"icon": "idle", "words": "Power House idle"}],
		"sites": [_site(tids[0], "North Pit", "Fuel", "working"), _site(tids[1], "Old Town", "", "idle", {"builds": [plant]})],
		"links": [link], "could": ["A coalfield of level III.", "A second plant once Integrated."],
		"projects": [{"id": 7, "what": "arsenal", "left": 3, "total": 6}]})
	var occ: Dictionary = {}
	occ[s.regions[occupied_rn]["terr"].keys()[0]] = 0
	look.views[occupied_rn] = _view(occupied_rn, 1, 3, {"who": "Aurebor's land", "occupied": occ, "round_seen": 3, "know": 3})
	# a rival in sight: no people, goods or mood in the view
	look.views[rival_rn] = _view(rival_rn, 1, 3, {"name": "Zlatna", "who": "Aurebor", "know": 2, "round_seen": 2, "nosites": true})
	look.views[npc_rn] = _view(npc_rn, -1, 1, {"name": "Kerin", "who": "Kerin, an independent people", "npc": "Kerin", "know": 2,
		"want": "Grain", "offer": "Fuel", "influence": 2, "budget": 8, "nosites": true})
	look.views[free_rn] = _view(free_rn, -1, 0, {"name": "Ostra", "who": "Free land", "know": 1, "round_seen": 1, "nosites": true})
	for rn in look.views:
		look.knows[rn] = look.views[rn]["know"]
	look.armies[1] = {"id": 1, "owner": 0, "general": "Casimir Marchetti", "spec": "Quartermaster",
		"units": [{"unit": "Conscripts", "hp": 10.0}, {"unit": "Conscripts", "hp": 6.0}], "size": 2, "power": 4, "ready": true,
		"supplied": false, "order": "hold", "aim": {"aim": "annex", "at": rival_rn}}
	look.armies[2] = {"id": 2, "owner": 1, "general": "Vera Kost", "spec": "", "units": 3, "size": 3, "power": [4, 7]}


# ------------------------------------------------------------------ the checks
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failed += 1


## Everything written or said anywhere under a node.
func words(n: Node) -> String:
	var out: Array = []
	for c in [n] + n.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion():
			continue
		if c is Label or c is Button:
			out.append(c.text)
		out.append(c.tooltip_text)
	return "\n".join(out)


func find(n: Node, node_name: String) -> Node:
	return n.find_child(node_name.validate_node_name(), true, false)


func press(n: Node, node_name: String) -> bool:
	var b := find(n, node_name) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


func show_region(rn: String) -> String:
	table.select("region", rn)
	panel.refresh()
	return words(panel)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://core/content.gd").load_all()
	m = load("res://core/match.gd").create(4, 5000, [0, 1, 2, 3], {}, {"edition": "v66"})
	var e := Engine66.new()
	e.s = m.state
	var look := Look.new()
	e.look = look
	_facts(look)
	root.size = Vector2i(1600, 900)
	table = Table.new()
	table.m = m
	table.e = e
	table.look = look
	table.theme = FM.theme()
	table.size = Vector2(1600, 900)
	root.add_child(table)
	hud = load("res://ui/v66/hud.gd").new(table)
	table.add_child(hud)
	panel = load("res://ui/v66/panel.gd").new(table)
	table.add_child(panel)
	tip = load("res://ui/v66/tip.gd").new(table)
	table.add_child(tip)
	await process_frame
	await process_frame
	_hud()
	_regions()
	_others()
	_tips()
	await _sizes()
	if ResourceLoader.exists("res://core/v66/look.gd") and m.rules.v66.look != null:
		await _real()
		_speed()
	else:
		print("     (core/v66/look.gd is not there: the real view models were not tried)")
	print("%d failed" % failed)
	quit(1 if failed > 0 else 0)


func _hud() -> void:
	hud.refresh()
	var text := words(hud)
	check(text.contains("Round 1 of 8") and text.contains("24 points"), "hud: round and points")
	check(find(hud, "Industry") != null and find(hud, "Dominion") != null, "hud: four standing bars")
	check(text.contains("▲") and text.contains("▼") and text.contains("●") and not text.contains("Backing"), "hud: stances by shape, the word in the tip")
	check(words(find(find(hud, "Store"), "Fuel")).split("\n").has("1") and text.contains("−2"), "hud: a good running out says in how many rounds")
	check(words(find(find(hud, "Store"), "Grain")).split("\n").has("−2") and not words(find(find(hud, "Store"), "Grain")).split("\n").has("3"), "hud: what growth takes is said as growth")
	check(press(hud, "Supply rail") and table.sent.back() == {"type": "supply", "order": ["rail", "armies", "plants"]},
		"hud: the supply order")
	check(press(hud, "Trade goods") and table.sent.back()["type"] == "exchange", "hud: the Commodity Exchange")
	find(hud, "Workers").mouse_entered.emit()
	check(table.lit == {"Somewhere": "Room for 1"}, "hud: an estate lights what it needs")
	find(hud, "Workers").mouse_exited.emit()
	check(find(hud, "Seal0") != null and find(hud, "Seal2") != null and find(hud, "Seal3") == null, "hud: three seals")
	check(text.contains("Next round:") and text.contains("2 orders unused") and text.contains("1 round left"), "hud: forecast line")
	check(press(hud, "Accept") and table.sent.back() == {"type": "petition", "yes": true}, "hud: accept the petition")
	check(press(hud, "Refuse") and table.sent.back() == {"type": "petition", "yes": false}, "hud: refuse the petition")
	check(press(hud, "Seal0") and table.sent.back() == {"type": "undo", "index": 0}, "hud: a filled seal undoes its order")
	check(press(hud, "war") and table.lens == "war", "hud: a lens button")
	check(press(hud, "Slip0") and table.sel == {"kind": "region", "id": own_rn} and table.focused == own_rn and table.lens == "supply",
		"hud: a slip goes to the place and opens the fix")
	for id in ["trade", "nations", "armies", "deck"]:
		check(press(hud, "Sheet " + id) and table.opened == id, "hud: opens " + id)
	hud.refresh()
	find(hud, "Fuel").mouse_entered.emit()
	check(table.lit == {"x#0": "+2", "x#1": "−1"}, "hud: a good lights its makers and users")
	find(hud, "Fuel").mouse_exited.emit()
	check(table.lit.is_empty(), "hud: the lights go out")


func _regions() -> void:
	table.select("", "")
	panel.refresh()
	check(not panel.visible, "panel: hidden without a selection")
	var own := show_region(own_rn)
	check(panel.visible and own.contains("Taveno") and own.contains("coalfield · Secured") and own.contains("5/6"), "own: head and people")
	check(own.contains("Road full") and own.contains("Sends out") and own.contains("Takes in"), "own: trouble and balance")
	check(find(panel, "RegionMap") != null and own.contains("North Pit") and own.contains("II of III"), "own: map and territory rows")
	check(own.contains("Cards in hand that fit") and own.contains("What it could become"), "own: cards and what it could be")
	check(own.find("Cards in hand that fit") < own.find("Makes"), "own: the cards stand under the worst problem")
	check(press(panel, "Fix Build rail") and table.placed.back() == ["C:Road Gang", "card"], "own: a card fix is placed")
	check(press(panel, "Fix Set priority") and table.sent.back() == {"type": "favour", "rn": own_rn}, "own: a command fix is sent")
	check(press(panel, "Fix Show supply") and table.lens == "supply", "own: a lens fix")
	check(press(panel, "Favour") and table.sent.back() == {"type": "favour", "rn": own_rn}, "own: priority")
	check(press(panel, "First") and table.sent.back() == {"type": "project_first", "id": 7}, "own: project first")
	check(press(panel, "Card Improve Works") and table.placed.back() == ["C:Improve Works", "card"], "own: a fitting card")
	check(press(panel, "Link " + link_key) and table.sel == {"kind": "link", "id": link_key}, "own: a link row")
	var tids: Array = m.state.players[0].get_meta("tids")
	show_region(own_rn)
	check(press(panel, "Site " + tids[0]), "own: a territory row opens")
	panel.refresh()
	var opened := words(find(panel, "Open " + tids[0]))
	check(opened.contains("2 → 4 Fuel each round") and opened.contains("Fuel, level II of III") and opened.contains("Choose here: Power House, Arsenal."),
		"own: opened row shows limits and actions with what they change")
	check(find(panel, "Play Raise a Plant: Arsenal") == null and press(panel, "Play Raise a Plant")
		and table.picked_here == ["C:Raise a Plant", [{"tid": tids[0], "what": "power"}, {"tid": tids[0], "what": "arsenal"}]],
		"own: a card with several choices is one button, which opens the popup for this place")
	check(opened.contains("A new chimney."), "own: the estates' reaction stands by the order")
	check(press(panel, "Play Improve Works") and table.sent.back() == {"type": "card", "card": "C:Improve Works", "at": {"tid": tids[0]}},
		"own: an order goes with its place")
	table.select("site", tids[1])
	panel.refresh()
	var at_site := words(find(panel, "Open " + tids[1]))
	check(at_site.contains("Power House") and at_site.contains("no Fuel") and at_site.contains("1 people work it"), "site: inputs, output, staff, cause")

	# hidden facts in the state must not reach a rival's panel
	var secret: Dictionary = m.state.v66["regions"][rival_rn] if m.state.v66["regions"].has(rival_rn) else {}
	secret["people"] = 97
	secret["mood"] = 0
	secret["net"] = {"Fuel": 93}
	for tid in m.state.regions[rival_rn]["terr"]:
		if m.state.v66["sites"].has(tid):
			m.state.v66["sites"][tid].merge({"good": "Fuel", "level": 3, "limit": 3}, true)
	var rival := show_region(rival_rn)
	check(panel.visible and rival.contains("Zlatna") and rival.contains("Last seen round 2"), "rival: name and the round seen")
	check(not rival.contains("97") and not rival.contains("93") and not rival.contains("Mutinous"), "rival: no hidden number or mood")
	check(not rival.contains("III") or not rival.contains("Fuel"), "rival: no deposit the view does not give")
	check(find(panel, "Favour") == null and find(panel, "First") == null, "rival: no orders of one's own region")
	check(find(panel, "People") != null and words(find(panel, "People")).contains("—") and words(find(panel, "Makes")).contains("—"),
		"rival: unknown rows are blank")

	var npc := show_region(npc_rn)
	check(npc.contains("Wants: Grain") and npc.contains("Offers: Fuel") and npc.contains("2/3"), "independent: want, offer and Influence")
	var free := show_region(free_rn)
	check(free.contains("Ostra") and free.contains("Unclaimed") and free.contains("Last seen round 1"), "free land")
	var unseen := show_region(unseen_rn)
	check(unseen.contains("Unexplored") and find(panel, "RegionMap") == null and not unseen.contains(unseen_rn), "unexplored: nothing but that")
	show_region(occupied_rn)
	check(press(panel, "Requisition") and table.sent.back() == {"type": "occupy", "rn": occupied_rn, "how": "requisition"}, "occupied: requisition")
	check(press(panel, "Administer") and table.sent.back() == {"type": "occupy", "rn": occupied_rn, "how": "administer"}, "occupied: administer")


func _others() -> void:
	table.select("army", 1)
	panel.refresh()
	var text := words(panel)
	check(text.contains("Casimir Marchetti") and text.contains("✓ Ready") and text.contains("Not supplied") and text.contains("Order: Hold"),
		"army: general, readiness, supply, order")
	check(find(panel, "Units") != null and find(panel, "Units").get_child_count() == 2, "army: its units")
	check(press(panel, "Hold") and table.sent.back() == {"type": "hold", "army": 1}, "army: hold")
	check(press(panel, "Entrench") and table.sent.back() == {"type": "entrench", "army": 1}, "army: entrench")
	check(press(panel, "To reserve") and table.sent.back() == {"type": "reserve", "army": 1, "on": true}, "army: to reserve")
	find(panel, "Rename").text = "Old Casimir"
	check(press(panel, "RenameGo") and table.sent.back() == {"type": "rename", "army": 1, "name": "Old Casimir"}, "army: rename")
	table.select("army", 2)
	panel.refresh()
	text = words(panel)
	check(text.contains("Vera Kost") and text.contains("4–7") and text.contains("scouts can't tell") and find(panel, "Hold") == null
		and find(panel, "Units") == null, "rival army: size and estimate only, no orders")
	table.select("army", 99)
	panel.refresh()
	check(not panel.visible, "army unseen: no panel")
	table.select("link", link_key)
	panel.refresh()
	text = words(panel)
	check(text.contains("Road") and text.contains("4 of 4 used") and find(panel, "Carries") != null and find(panel, "Behind") != null,
		"link: type, load, goods and what was left")
	check(text.contains("What would raise it") and text.contains("Road Gang") and text.contains("Not enough Works."), "link: what would raise it, with why not")


func _tips() -> void:
	var card = tip.make("site", "x")
	var said := words(card)
	check(said.contains("North Pit") and said.contains("Can reach level III.") and not said.contains("fifth"), "tip: at most four lines")
	card.free()
	check(tip.make("site", "unseen") == null, "tip: nothing for the unexplored")
	var chip = find(hud, "Fuel")
	check(tip.spot_at(Vector2.ZERO, chip) == ["good", "Fuel"], "tip: a good on the HUD")
	check(tip.spot_at(Vector2.ZERO, find(hud, "Industry")) == ["measure", "Industry"], "tip: a measure")
	check(tip.spot_at(Vector2.ZERO, find(hud, "Workers")) == ["estate", "Workers"], "tip: an estate")
	tip.step(0.1, Vector2(100, 100), chip, false, false)
	check(tip.card == null, "tip: waits")
	tip.step(0.25, Vector2(100, 100), chip, false, false)
	check(tip.card != null, "tip: comes after 0.3 s")
	var was = tip.card
	tip.step(0.1, Vector2(400, 400), null, true, false)
	check(tip.card == was and tip.pinned, "tip: Alt pins")
	tip.step(0.1, Vector2(400, 400), null, false, false)
	check(tip.card == null, "tip: goes when the pointer leaves")


## At both sizes the plates round the map stay on the screen and off one another.
func _sizes() -> void:
	table.select("region", own_rn)
	for size in [Vector2(1600, 900), Vector2(1280, 720)]:
		table.size = size
		panel.refresh()
		hud.refresh()
		for i in 3:
			await process_frame
		var boxes := {"standing": hud.standing_box, "estates": hud.estate_box, "store": hud.store_box, "left": hud.left_col,
			"seals": hud.bottom_col, "sheets": hud.sheet_row}
		var bad: Array = []
		var names: Array = boxes.keys()
		for i in names.size():
			var a: Rect2 = boxes[names[i]].get_rect()
			if not Rect2(Vector2.ZERO, size).encloses(a):
				bad.append("%s off the screen %s" % [names[i], a])
			for j in range(i + 1, names.size()):
				if a.intersects(boxes[names[j]].get_rect()):
					bad.append("%s over %s" % [names[i], names[j]])
		check(bad.is_empty(), "layout at %s %s" % [size, ", ".join(bad)])
		# the table gives the panel 316 at the small size
		var need: float = panel.get_combined_minimum_size().x
		check(need <= 316.0, "panel no wider than %d needs" % need)


## A refresh with five cards in hand, over the real cards and view models.
func _speed() -> void:
	var real = m.rules.v66
	var p: PlayerState = m.state.players[0]
	p.hand.assign(["C:Improve Works", "C:Raise a Plant", "C:Road Gang", "C:Housing", "C:Harvest Fair"])
	p.works = 20.0
	p.gold = 20.0
	for good in ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]:
		p.stock[good] = 9.0
	var worst := {"region": 0.0, "site": 0.0}
	var again := 0.0
	for rn in m.state.owned_names(0):
		for kind in ["region", "site"]:
			table.select(kind, rn if kind == "region" else m.state.regions[rn]["terr"].keys()[0])
			panel._asked_at = 0
			var t := Time.get_ticks_usec()
			panel.refresh()
			worst[kind] = maxf(worst[kind], (Time.get_ticks_usec() - t) / 1000.0)
			t = Time.get_ticks_usec()
			panel.refresh()
			again = maxf(again, (Time.get_ticks_usec() - t) / 1000.0)
	print("     panel with five cards: region %.1f ms, open territory %.1f ms, redraw %.1f ms" % [worst["region"], worst["site"], again])
	check(maxf(maxf(worst["region"], worst["site"]), again) < 60.0, "real: a panel refresh stays under 60 ms")


## The same parts over the real engine and view models.
func _real() -> void:
	var real = m.rules.v66
	table.e = real
	table.look = real.look
	table.select("", "")
	hud.refresh()
	await process_frame
	check(find(hud, "Industry") != null and find(hud, "Seal0") != null, "real: hud builds")
	var made := 0
	var asked := 0
	for rn in m.state.region_names:
		table.select("region", rn)
		panel.refresh()
		asked += 1
		made += int(panel.visible)
		if panel.visible and panel.get_combined_minimum_size().x > 316.0:
			check(false, "real: panel of %s is %d wide" % [rn, panel.get_combined_minimum_size().x])
	check(made == asked, "real: a panel for every region (%d of %d)" % [made, asked])
	for tid in m.state.regions[own_rn]["terr"]:
		table.select("site", tid)
		panel.refresh()
		check(find(panel, "Open " + tid) != null, "real: site %s opens" % tid)
	for a in m.state.armies:
		table.select("army", a["id"])
		panel.refresh()
		if a["owner"] == 0:
			check(panel.visible and words(panel).contains(String(a["general"]["name"])), "real: own army")
	for key in real.s.v66["links"]:
		if key.split("|").has(own_rn):
			table.select("link", key)
			panel.refresh()
			check(panel.visible, "real: link " + key)
			break
	var card = tip.make("region", own_rn)
	check(card != null, "real: a tip for a region")
	if card != null:
		card.free()
