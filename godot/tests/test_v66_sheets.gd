## The V6.6 sheets against a stand-in table and stand-in facts shaped as context/docs/v66_build.md says: every sheet
## builds with no, normal and full data, its buttons send the right command, and a rival's hidden facts never show.
extends SceneTree

const SHEET_NAMES := ["dispatch", "trade", "deal", "nations", "armies", "deck", "report", "end"]
const CIVS := ["Kahedriya", "Aurebor", "Qolla", "Haus Rang de Fre"]
const SECRET := "SECRET"

var fails := 0


class Look extends RefCounted:
	var s: GameState
	var level := 1             # 0 nothing to say, 1 normal, 2 full

	func know(_pid: int, rn: String) -> int:
		return 0 if rn == "Hidden" else 3

	func region(pid: int, rn: String) -> Dictionary:
		var out := {"name": rn, "claims": [1] if rn == "Lumen" else [], "sites": []}
		if rn == "Taveno" and pid == 0 and level > 0:
			out["sites"] = [{"builds": [{"id": "arsenal", "name": "Arsenal", "state": "idle", "takes": {"Fuel": 2}}]}]
		return out

	func army(_pid: int, id: int) -> Dictionary:
		return {"id": id, "owner": 0, "general": {"name": "Marshal Vel Adessa", "spec": "Stalwart"}, "spec": "Stalwart", "units": [], "size": 3, "power": 6,
			"ready": id == 1, "supplied": id == 1, "order": {"kind": "march"} if id == 1 else {}, "aim": {"aim": "annex"} if id == 1 else {}}

	func store(_pid: int) -> Dictionary:
		if level == 0:
			return {"goods": {}, "stops": []}
		return {"goods": {"Grain": {"now": 4, "make": 6, "use": 4, "after": 6, "rounds": -1},
			"Fuel": {"now": 2, "make": 0, "use": 2, "after": 0, "rounds": 1}, "Materiel": {"now": 2, "make": 4, "use": 1, "after": 5, "rounds": -1}},
			"stops": [["Arsenal idle: no Fuel", "Taveno"]]}

	func nation(_pid: int, other: int) -> Dictionary:
		if level == 0:
			return {}
		return {"civ": s.players[other].civ, "trust": other - 2, "war": other == 3, "aim": {}, "score": 1,
			"contracts": [], "treaties": [{"kind": "nap", "until": 5}] if other == 1 else [], "standing": {}, "rising": {},
			"depends": {"you": ["Fuel"] if other == 1 else [], "them": []},
			"wants": {"Grain": 2} if other == 2 else {"Materiel": 1}, "spare": {"Fuel": 3} if other == 1 else {"Luxuries": 2}}

	func report(_pid: int) -> Dictionary:
		if level == 0:
			return {"you": [], "world": []}
		var you: Array = []
		var world: Array = []
		for i in (9 if level == 2 else 2):
			you.append({"words": "Taveno went hungry and lost a step of mood because no Grain reached it, line %d." % i, "rn": "Taveno", "icon": "hungry"})
		for i in (6 if level == 2 else 1):
			world.append({"words": "Aurebor declares war on Qolla, line %d." % i, "rn": "" if i == 1 else "Lumen", "icon": "war"})
		return {"you": you, "world": world}


class Pol extends RefCounted:
	var refuse := {}          # to pid -> why

	func price(good: String, _buyer: int) -> int:
		return {"Grain": 1, "Materiel": 2, "Fuel": 2, "Luxuries": 3, "Machines": 4, "Arms": 4}.get(good, 1)

	func contract_room(_pid: int) -> int:
		return 2

	func check_offer(o: Dictionary) -> String:
		return refuse.get(int(o["to"]), "")

	func trust(_a: int, _b: int) -> int:
		return 0

	func suggest(a: int, b: int) -> Dictionary:
		return {"from": a, "to": b, "give": [{"t": "contract", "good": "Grain", "n": 2, "price": 1, "rounds": 3}],
			"get": [{"t": "contract", "good": "Fuel", "n": 2, "price": 2, "rounds": 3}]}


class Cards extends RefCounted:
	func data(card: String) -> Dictionary:
		var name := card.trim_prefix("C:")
		for table_ in ["cards", "policies"]:
			for d: Dictionary in Data66.table(table_).get(table_, []):
				if d["name"] == name:
					return d.duplicate(true)
		return {}

	func data_for(p: PlayerState, card: String) -> Dictionary:
		var d := data(card)
		if p.upgrades.get(card, "") == "plus" and d.get("plus", {}).has("price"):
			d["price"] = d["plus"]["price"]
		return d


class Stand extends RefCounted:
	func score(pid: int) -> Dictionary:
		return {"Industry": 7 + pid, "Prosperity": 10, "Commerce": 3, "Dominion": 12 - pid, "Legacy": 5 if pid == 1 else 0}

	func rising(pid: int, _viewer: int = -1) -> Dictionary:
		var out := score(pid)
		out["Industry"] += 3
		return out

	func legacy_list(pid: int) -> Array:
		var out: Array = []
		var t: Dictionary = Data66.table("standing")
		var mine: Array = ["lamp", "door"] if pid == 0 else ["keeper", "truce"]
		for id in t["open_legacy"] + mine:
			var done: bool = id == "province" or (pid != 0 and id == "keeper")
			out.append({"id": id, "name": t["legacy"][id]["name"] + ("" if pid == 0 or done else " " + "SECRET"),
				"text": t["legacy"][id]["text"], "done": done, "progress": "Done in round 3" if done else "1 of 2"})
		return out


class Est extends RefCounted:
	func opposed(_pid: int, _estate: String) -> bool:
		return false


class Eng extends RefCounted:
	var s: GameState
	var look: Look
	var pol: Pol
	var cards: Cards
	var stand: Stand
	var est: Est
	var rules: Rule


class Rule extends RefCounted:
	func at_war(a: int, b: int) -> bool:
		return mini(a, b) == 0 and maxi(a, b) == 3


class Table extends RefCounted:
	var me := 0
	var e: Eng
	var mine := true
	var sent: Array = []
	var went: Array = []

	func my_turn() -> bool:
		return mine

	func send(cmd: Dictionary) -> void:
		sent.append(cmd)

	func focus(id: String) -> void:
		went.append(["focus", id])

	func select(kind: String, id: Variant) -> void:
		went.append(["select", kind, id])


## level 0: nothing anywhere; 1: a normal round 3; 2: everything at once, long names and many rows.
func make(level: int, seats := 4) -> Table:
	var s := GameState.new()
	s.turn = 3
	s.rounds = 8
	s.seats = seats
	s.world_seed = 1
	var civs: Array = CIVS + ["Savona", "Vask", "Amoridad", "Mari Dorion"]
	for i in seats:
		var p := PlayerState.new(i, civs[i], "trade")
		p.gold = 6.0
		p.works = 6.0
		p.stock = {"Grain": 4, "Materiel": 2, "Fuel": 2, "Luxuries": 2, "Machines": 2, "Arms": 2}
		s.players.append(p)
		if i > 0:      # what only the rival knows
			p.hand = ["C:%s HAND" % SECRET]
			p.deck = ["C:%s DECK" % SECRET]
			p.gold = 987.0
			p.works = 988.0
	s.v66 = {"regions": {}, "sites": {}, "links": {}, "nations": [], "projects": [], "contracts": [], "buy": {}, "free": {},
		"aims": [], "occupy": {}, "trust": {}, "kept": {}, "transit": {}, "causes": {}, "agents": {}, "claimed": [], "depend": {}}
	for i in seats:
		s.v66["nations"].append({"field": "Industry", "orders": []})
	var owners := {"Taveno": 0, "Zlatna": 0, "Kerin": 1, "Lumen": 2, "Orsa": 3, "Hidden": 1}
	for rn in owners:
		s.v66["regions"][rn] = {"stage": 3}
		s.regions[rn] = {"owner": owners[rn], "terr": {}, "padj": []}
		s.T[rn + "#1"] = {"h": rn, "adj": {}}
		s.TT[rn + "#1"] = "hills"
	var me: PlayerState = s.players[0]
	if level > 0:
		s.regions["Varnholm"] = {"owner": -1, "npc": "The Reed Folk", "terr": {}, "padj": []}
		s.v66["regions"]["Varnholm"] = {"stage": 0}
		me.hand = ["C:Improve Works", "C:Housing", "C:Road Gang", "C:Trade Mission", "C:Raise Regiment"]
		me.deck = ["C:Raise a Plant", "C:Improve Works", "C:Settlement Charter"]
		me.discard = ["C:Harvest Fair", "C:Survey Expedition"]
		me.upgrades = {"C:Housing": "plus"}
		me.policies = {"Trade": "free_trade"}
		me.pending = [{"kind": "dispatch66", "options": [
			{"card": "C:Public Works", "slot": "direction", "why": "Because you chose Industry"},
			{"card": "C:Granary", "slot": "situation", "why": "Because Taveno is hungry"},
			{"card": "C:Depot", "slot": "wildcard", "why": "Usable within two rounds"}]}]
		s.v66["contracts"] = [
			{"id": 7, "from": 1, "to": 0, "good": "Fuel", "n": 2, "price": 2, "until": 5, "extra": 0, "sent": 2, "used": 1, "notice": false},
			{"id": 8, "from": 2, "to": 3, "good": "Arms", "n": 4, "price": 77, "until": 6, "extra": 0, "sent": 4, "used": 4, "notice": false}]
		s.v66["depend"] = {"0|1|Fuel": 2}
		s.v66["buy"] = {2: {"good": "Grain", "n": 2, "price": 1}}
		s.v66["aims"] = [{"by": 3, "on": 0, "aim": "annex", "at": "Taveno", "held": 1, "done": false}]
		s.v66["projects"] = [
			{"id": 1, "pid": 0, "card": "C:Raise a Plant", "rn": "Taveno", "tid": "Taveno#1", "left": 3, "total": 6, "program": true},
			{"id": 2, "pid": 0, "card": "C:Port Works", "rn": "Zlatna", "tid": "", "left": 4, "total": 4, "program": true},
			{"id": 3, "pid": 1, "card": "C:%s PROJECT" % SECRET, "rn": "Kerin", "left": 1, "total": 2, "program": true}]
		s.v66["free"] = {"The Reed Folk": {"want": "Grain", "offer": "transit", "gold": 3, "infl": [1, 0, 2, 0], "prot": -1, "character": "wary traders"}}
		s.armies = [
			{"id": 1, "owner": 0, "ter": "Taveno#1", "units": [{"t": "Conscripts", "hp": 10.0}, {"t": "Conscripts", "hp": 5.0}], "general": {"spec": "Stalwart"}, "order": {}},
			{"id": 2, "owner": 0, "ter": "Zlatna#1", "units": [{"t": "Artillery", "hp": 10.0}], "general": {"spec": ""}, "order": {}, "reserve": true},
			{"id": 3, "owner": 1, "ter": "Kerin#1", "units": [{"t": "Conscripts", "hp": 10.0}], "general": {"name": SECRET + " GENERAL"}, "order": {}}]
		s.offers = [
			{"id": 41, "from": 1, "to": 0, "state": "open", "give": [{"t": "goods", "good": "Fuel", "n": 2}], "get": [{"t": "goods", "good": "gold", "n": 3}]},
			{"id": 42, "from": 2, "to": 3, "state": "open", "give": [{"t": "goods", "good": "Arms", "n": 9}], "get": []}]
	if level == 2:
		me.pending[0]["options"].append({"card": "C:Factory Act", "slot": "wildcard", "why": "Because the Academy backs you, and your people in Taveno work long days"})
		for d in Data66.table("cards")["cards"]:
			me.discard.append("C:" + d["name"])
		me.policies = {"Labour": "long_hours", "Trade": "free_trade", "Army": "professional", "Realm": "central_control"}
		for i in 6:
			s.v66["contracts"].append({"id": 20 + i, "from": 0, "to": 1 + i % 3, "good": "Materiel", "n": 4, "price": 3, "until": 8, "sent": 4, "used": 0, "notice": i == 0})
		s.v66["buy"][1] = {"good": "Machines", "n": 4, "price": 9}
		s.v66["buy"][3] = {"good": "Luxuries", "n": 3, "price": 4}
		for i in 3:
			s.v66["free"]["The Very Long Named Free Cities of the Upper Marsh %d" % i] = {"want": "Luxuries", "offer": "Machines", "infl": [3, 1, 0, 2], "prot": 0, "character": "proud"}
			s.v66["aims"].append({"by": 0, "on": 1 + i, "aim": "reparations", "at": "Kerin", "held": 2, "done": i == 0})
			s.armies.append({"id": 10 + i, "owner": 0, "ter": "Taveno#1", "units": [], "general": {}, "order": {}})
			for k in 8:
				s.armies[-1]["units"].append({"t": "Conscripts", "hp": 10.0})
	var eng := Eng.new()
	eng.s = s
	eng.look = Look.new()
	eng.look.s = s
	eng.look.level = level
	eng.pol = Pol.new()
	eng.cards = Cards.new()
	eng.stand = Stand.new()
	eng.est = Est.new()
	eng.rules = Rule.new()
	var t := Table.new()
	t.e = eng
	return t


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _init() -> void:
	_run.call_deferred()


func _boot() -> void:
	await process_frame
	load("res://core/content.gd").load_all()
	Data66.load_all()
	if DisplayServer.get_name() == "headless":       # a window keeps the size it was started with
		root.size = Vector2i(1600, 900)


func _sheets(t: Table) -> Control:
	var sh: Control = load("res://ui/v66/sheets.gd").new(t)
	root.add_child(sh)
	return sh


## What is on the screen without hovering: labels and button words.
func shown(n: Node) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	var out := ""
	if n.get("text") is String:
		out += n.get("text") + "\n"
	for c in n.get_children():
		out += shown(c)
	return out


## Everything a player could read: labels, button words, tooltips and card faces.
func said(n: Node) -> String:
	var out := ""
	if n.get("text") is String:      # labels, buttons and the ruled headings
		out += n.get("text") + "\n"
	if n is Control:
		out += n.tooltip_text + "\n"
	if n.get("title_text") != null:       # a card face; naming FMCard here would load App before it exists
		out += n.title_text + " " + n.body_text + "\n"
	for c in n.get_children():
		out += said(c)
	return out


func button(n: Node, name_: String) -> BaseButton:
	for c in n.find_children(name_, "BaseButton", true, false):
		return c
	return null


func press(sh: Control, name_: String) -> bool:
	var b := button(sh, name_)
	if b == null or b.disabled:
		print("      (no button to press: %s%s)" % [name_, "" if b == null else " is shut: " + b.tooltip_text])
		return false
	if b.toggle_mode:
		b.button_pressed = true
	b.pressed.emit()
	return true


func click_card(sh: Control, name_: String) -> void:
	var face: Node = sh.find_child(name_, true, false)
	for c in face.find_children("*", "Control", true, false):
		if c.get("title_text") != null:
			c.pressed.emit()
			return


func _run() -> void:
	await _boot()
	await _builds()
	await _buttons()
	await _gold()
	print("\n%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _builds() -> void:
	for level in 3:
		for mine in [true, false]:
			var t := make(level, 8 if level == 2 else 4)
			t.mine = mine
			var sh := _sheets(t)
			for name_ in SHEET_NAMES:
				var args: Array = [null]
				if name_ == "deal":
					args = [null, 1]
				for a in args:
					sh.open(name_, a)
					await process_frame
					var ok: bool = sh.is_open() and sh.body != null and sh.body.get_child_count() > 0
					var words := said(sh)
					ok = ok and not SECRET in words and not "987" in words and not "988" in words and not "77 Gold" in words
					var small := sh.find_children("*", "Label", true, false).filter(func(l): return l.has_theme_font_size_override("font_size") and l.get_theme_font_size("font_size") < 13)
					ok = ok and small.is_empty()
					if not mine:
						var live := sh.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("order") and not b.disabled)
						ok = ok and live.is_empty()
					check(ok, "%s%s builds, data %d, %s, no hidden facts, text 13 px or more" % [name_, "" if a == null else " %s" % str(a), level, "my turn" if mine else "sealed"])
			sh.close()
			check(not sh.is_open() and sh.get_child_count() == 0, "close() leaves nothing (data %d)" % level)
			sh.queue_free()
	var t := make(1)
	t.e.s.over = true
	t.e.s.stats["winners"] = [0, 1]
	var sh := _sheets(t)
	sh.open("end")
	check("Shared victory: Kahedriya and Aurebor." in said(sh), "end names a shared victory")
	t.e.s.stats["winners"] = [2]
	sh.open("end")
	check("Qolla wins." in said(sh), "end names the winner")
	sh.queue_free()


func _buttons() -> void:
	var t := make(1)
	var sh := _sheets(t)
	var sent := func() -> Variant: return t.sent[-1] if not t.sent.is_empty() else null

	sh.open("dispatch")
	check(button(sh, "Confirm").disabled and "Because Taveno is hungry" in said(sh), "dispatch: says why, nothing taken before a card is chosen")
	click_card(sh, "Option1")
	await process_frame
	check(t.sent.is_empty(), "dispatch: choosing alone sends nothing")
	press(sh, "Confirm")
	check(sent.call() == {"type": "choice", "index": 1, "picks": []}, "dispatch: take")
	press(sh, "improve")
	await process_frame
	check(button(sh, "Housing").disabled == false if button(sh, "Housing") != null else true, "dispatch: an improved card is not offered again")
	check(button(sh, "Housing") == null, "dispatch: Housing, already improved, is left out")
	press(sh, "Improve Works")
	await process_frame
	check(sh.find_child("BeforeAfter", true, false) != null and "Costs 1W" in said(sh), "dispatch: improve shows before and after")
	press(sh, "Confirm")
	check(sent.call() == {"type": "choice", "index": -2, "picks": ["improve", "C:Improve Works"]}, "dispatch: improve")
	press(sh, "remove")
	await process_frame
	check("You have 10 cards. Removing one leaves 9." in said(sh), "dispatch: remove says how many are left")
	press(sh, "Road Gang")
	await process_frame
	press(sh, "Confirm")
	check(sent.call() == {"type": "choice", "index": -2, "picks": ["remove", "C:Road Gang"]}, "dispatch: remove")
	t.e.s.players[0].discard = []
	press(sh, "remove")
	await process_frame
	check(button(sh, "Confirm").disabled and "never goes below 8" in said(sh), "dispatch: remove stops at 8")
	press(sh, "decline")
	await process_frame
	press(sh, "Confirm")
	check(sent.call() == {"type": "choice", "index": -1, "picks": []}, "dispatch: decline")
	t.e.s.players[0].pending = [{"kind": "dispatch66", "options": [], "only": "remove", "why": "The Workers keep their promise"}]
	sh.open("dispatch")
	check(button(sh, "take") == null and button(sh, "improve") == null and button(sh, "remove") != null and button(sh, "decline") != null,
		"dispatch: a petition's reward offers that change or nothing")
	t.e.s.players[0].pending = []
	sh.open("dispatch")
	var before: int = t.sent.size()
	press(sh, "Confirm")
	check(t.sent.size() == before and not sh.is_open(), "dispatch: the direction already set needs no order")
	sh.open("dispatch")
	press(sh, "War")
	await process_frame
	press(sh, "Confirm")
	check(sent.call() == {"type": "field", "field": "War"}, "dispatch: direction")

	sh.open("trade")
	await process_frame
	var words := said(sh)
	check("runs your idle Arsenal in Taveno" in words, "trade: says what a purchase would allow")
	check("You depend on them for Fuel." in words, "trade: says who depends on whom")
	check(not "You depend" in shown(sh) and not "runs your idle" in shown(sh) and "1/2" in shown(sh), "trade: sentences on hover, last round as used of sent")
	press(sh, "Notice7")
	check(sent.call() == {"type": "end_contract", "id": 7, "now": false}, "trade: give notice")
	var n := t.sent.size()
	press(sh, "Break7")
	check(t.sent.size() == n, "trade: breaking asks first")
	press(sh, "Sell2")
	check(sent.call() == {"type": "sell", "to": 2}, "trade: sell into a buy order")
	press(sh, "BuyMateriel")
	await process_frame
	press(sh, "Post")
	check(sent.call() == {"type": "buy", "good": "Materiel", "n": 1, "price": 2}, "trade: post a buy order")
	press(sh, "Buy_1_Fuel")
	await process_frame
	check(sh.sheet == "deal" and sh.ui["draft"]["get"] == [{"t": "contract", "good": "Fuel", "n": 3, "price": 2, "rounds": 3}], "trade: one click drafts the deal it needs")
	press(sh, "Confirm")
	check(sent.call() == {"type": "offer", "offer": {"to": 1, "give": [], "get": [{"t": "contract", "good": "Fuel", "n": 3, "price": 2, "rounds": 3}]}}
		and not sh.is_open(), "deal: sends the offer and closes")
	t.e.pol.refuse = {1: "No route: Qolla's land is in the way."}
	sh.open("trade")
	await process_frame
	check("No route: Qolla's land is in the way." in said(sh) and button(sh, "Buy_1_Fuel").disabled, "trade: says why a trade is impossible")
	t.e.pol.refuse = {}

	sh.open("deal", 1)
	await process_frame
	check(button(sh, "Confirm").disabled, "deal: nothing to send at first")
	press(sh, "Draft")
	await process_frame
	words = said(sh)
	check("You give: sells 2 Grain a round at 1 Gold each for 3 rounds" in words and "For you next Upkeep" in words and "What breaks it:" in words, "deal: draft, and the three lines")
	check(not "You give:" in shown(sh) and not "sells 2 Grain" in shown(sh) and "What breaks it" in shown(sh), "deal: the terms are icons, the sentences on hover")
	press(sh, "goods")
	await process_frame
	check(button(sh, "goods") != null and sh.ui["draft"]["give"].size() == 2 and button(sh.find_child("Tray_give", true, false), "goods") == null, "deal: two terms a side at most")
	for kind in ["transit", "nap", "guarantee", "region", "claim", "map", "goods", "contract", "peace"]:
		sh.open("deal", 1)
		await process_frame
		var b := button(sh.find_child("Tray_get", true, false), kind)
		if kind == "peace":
			check(b.disabled, "deal: no peace to make when at peace")
			continue
		b.pressed.emit()
		await process_frame
		if kind in ["region", "claim"]:
			var lands: Node = sh.find_child("Regions", true, false)
			check(lands != null and not "Hidden" in said(lands), "deal: %s lists only regions heard of" % kind)
			lands.get_child(0).pressed.emit()
			await process_frame
		press(sh, "Confirm")
		check(sent.call()["offer"]["get"].size() == 1 and sent.call()["offer"]["get"][0]["t"] == kind, "deal: term %s" % kind)
	sh.open("deal", 3)
	await process_frame
	var give: Node = sh.find_child("Tray_give", true, false)
	check(button(give, "contract").disabled and not button(give, "peace").disabled, "deal: at war only peace opens the way")
	sh.open("deal", 1)
	await process_frame
	press(sh, "Accept41")
	check(sent.call() == {"type": "answer", "id": 41, "yes": true}, "deal: accept")
	press(sh, "Refuse41")
	check(sent.call() == {"type": "answer", "id": 41, "yes": false}, "deal: refuse")
	press(sh, "Change41")
	await process_frame
	n = t.sent.size()
	press(sh, "Confirm")
	check(t.sent.size() == n + 2 and t.sent[-2] == {"type": "answer", "id": 41, "yes": false}
		and t.sent[-1]["offer"]["give"] == [{"t": "goods", "good": "gold", "n": 3}], "deal: change refuses theirs and sends mine back")

	sh.open("nations")
	await process_frame
	words = said(sh)
	check("War on Kahedriya: Annex Taveno (held 1 of 2 Upkeeps)" in words and "The Reed Folk" in words and "Standing 32 → 35" in words, "nations: wars, standing, independents")
	check("32→35" in shown(sh) and not "Upkeeps" in shown(sh) and not "protectorate" in shown(sh) and not "Treaty" in shown(sh), "nations: no sentences on the screen")

	sh.open("armies")
	await process_frame
	press(sh, "Reserve2")
	check(sent.call() == {"type": "reserve", "army": 2, "on": false}, "armies: call up")
	press(sh, "Go1")
	check(t.went == [["focus", "Taveno#1"], ["select", "army", 1]] and not sh.is_open(), "armies: click goes there")

	sh.open("deck")
	await process_frame
	words = said(sh)
	check("UNDER CONSTRUCTION: 2/2" in words and "2 of 2 Programs" in words and "3 of 6" in words and "3/6" in shown(sh)
		and "The Lamp Relit" in words and "Free Trade" in words, "deck: programs, turning points, policies")
	var works: Dictionary = Data66.table("cards")["cards"].filter(func(d): return d["name"] == "Improve Works")[0]
	check(works["text"] in words and not works["text"] in shown(sh), "deck: a card's rule is read on hover")
	var pile: Array = sh.find_child("Draw", true, false).get_children().map(func(c): return String(c.name))
	check(pile == ["Improve Works", "Raise a Plant", "Settlement Charter"], "deck: the draw pile is shown by name, not in order")
	press(sh, "First2")
	check(sent.call() == {"type": "project_first", "id": 2}, "deck: build first")

	sh.open("report")
	await process_frame
	press(sh, "you0")
	check(t.went[-2] == ["focus", "Taveno"] and t.went[-1] == ["select", "region", "Taveno"] and not sh.is_open(), "report: a line leads to its place")
	t.e.look.level = 2
	sh.open("report")
	check(sh.body.find_children("you*", "Button", true, false).size() == 5 and sh.body.find_children("world*", "Button", true, false).size() == 3, "report: five lines about you, three about the world")

	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	sh._input(esc)
	check(not sh.is_open(), "Esc closes")
	sh.open("report")
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(8, 8)
	sh._gui_input(click)
	check(not sh.is_open(), "a click outside closes")
	sh.open("report")
	press(sh, "Close")
	check(not sh.is_open(), "the close button closes")
	t.mine = false
	sh.open("armies")
	n = t.sent.size()
	sh.send({"type": "reserve", "army": 2, "on": false})
	check(t.sent.size() == n, "nothing is sent when it is not the player's turn")


## A contract's Gold stands on the side that pays it, whichever way the goods go.
func _gold() -> void:
	var t := make(1)
	var sh := _sheets(t)
	var grain := {"t": "contract", "good": "Grain", "n": 2, "price": 1, "rounds": 4}
	var fuel := {"t": "contract", "good": "Fuel", "n": 2, "price": 3, "rounds": 3}
	t.e.s.offers.assign([{"id": 901, "from": 1, "to": 0, "state": "open", "give": [grain], "get": []},
		{"id": 902, "from": 1, "to": 0, "state": "open", "give": [], "get": [fuel]}])
	sh.open("trade")
	await process_frame
	var buy: Node = sh.find_child("Offer901", true, false)
	var sell: Node = sh.find_child("Offer902", true, false)
	var side := func(n: Node, name_: String) -> Node: return n.find_child(name_, true, false)
	var gold := func(n: Node) -> String:
		var g: Node = n.find_child("Gold", true, false)
		return "" if g == null else shown(g).strip_edges()
	check(gold.call(side.call(buy, "Give")) == "2" and gold.call(side.call(buy, "Get")) == "", "offer: they sell to you, so you give the Gold")
	check(gold.call(side.call(sell, "Get")) == "6" and gold.call(side.call(sell, "Give")) == "", "offer: you sell to them, so you get the Gold")
	check(shown(buy).split("\n").count("4") == 1 and shown(sell).split("\n").count("3") == 1, "offer: the rounds are said once")
	var listed := said(sh)
	for c: Dictionary in t.e.s.v66.get("contracts", []):
		var buying: bool = int(c["to"]) == 0
		var n := (int(c["n"]) + int(c.get("extra", 0))) * int(c.get("price", 0))
		var word := "You give %d Gold a round" % n if buying else "You get %d Gold a round" % n
		if int(c["to"]) == 0 or int(c["from"]) == 0:
			var goods := "%s %d %s a round" % ["You get" if buying else "You give", int(c["n"]) + int(c.get("extra", 0)), c["good"]]
			check(word in listed and goods.replace("Materiel", "Ore") in listed, "trade: contracts list, %s and %s" % [goods, word])
	for way in [["give", "Tray_get", "Tray_give"], ["get", "Tray_give", "Tray_get"]]:
		sh.open("deal", {"pid": 1, way[0]: [grain.duplicate()]})
		await process_frame
		var pays: Node = sh.find_child(way[1], true, false)
		var sends: Node = sh.find_child(way[2], true, false)
		check(pays.find_child("Pay0", true, false) != null and gold.call(pays) == "2" and gold.call(sends) == "" and button(sends, "priceMore") == null,
			"deal: a contract you %s has its Gold on the other side" % way[0])
	sh.queue_free()
