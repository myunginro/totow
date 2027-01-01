## The V6.6 game screen, headless: it opens for four people, selects every kind of thing, plays a card by its drop path,
## gives a Basic Order, undoes it, plots a march, seals four seats and reaches round 2 with no script error.
extends SceneTree

var failures := 0
var errors: Catcher


class Catcher extends Logger:
	var list: Array = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _traces: Array) -> void:
		if error_type != ERROR_TYPE_WARNING:
			list.append("%s:%d %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	errors = Catcher.new()
	OS.add_logger(errors)
	call_deferred("_run")


func _run() -> void:
	var app = root.get_node("App")
	app.dry_window = true
	app.settings["map_view"] = "3d"
	app.settings["game_edition"] = GameEdition.V66
	app.settings["autosave"] = false
	app.settings["confirm_alerts"] = true
	app.new_game({"seats": 4, "seed": 5000, "seat_kinds": range(4).map(func(_i): return {"kind": "human"})}, range(4))
	var until := Time.get_ticks_msec() + 45000
	while (current_scene == null or not current_scene.has_method("open_orders")) and Time.get_ticks_msec() < until:
		await process_frame
	var t = current_scene
	if t == null or not t.has_method("open_orders"):
		check(false, "the V6.6 table opened")
		_end()
		return
	await _frames(4)
	check(t.map3d != null and t.map3d.realm != null, "the map is up with its plaques")
	check(t.hand.cards.size() == 5, "five cards in hand (%d)" % t.hand.cards.size())
	await _close(t)
	await _selects(t)
	await _lenses(t)
	await _card(t)
	await _basic(t)
	await _popup(t)
	await _march(t)
	await _aim(t)
	await _seals(t)
	await _sheets(t)
	_end()


## The round's report, then the Dispatch and its second step; and a deal with an independent people.
func _sheets(t) -> void:
	if t.handover != null and t.handover.visible:
		t.open_orders()
	var until := Time.get_ticks_msec() + 20000
	while t.sheets.sheet != "report" and Time.get_ticks_msec() < until:
		await process_frame
	check(t.sheets.sheet == "report", "after the round the report opens (%s)" % t.sheets.sheet)
	t.sheets.close()
	await _frames(4)
	check(t.sheets.sheet == "dispatch", "then the Dispatch (%s)" % t.sheets.sheet)
	t.sheets.send({"type": "choice", "index": -1, "picks": []})
	await _frames(4)
	check(t.sheets.body.find_child("Fields", true, false) != null, "and the direction step")
	t.sheets.close()
	await _frames(4)
	check(not t._sheet_open(), "and then planning")
	var free: Dictionary = t.m.state.v66.get("free", {})
	if not free.is_empty():
		var who: String = free.keys()[0]
		t.open_sheet("deal", who)
		await _frames(3)
		check(t.sheets.body.find_child("Protect", true, false) != null, "the deal sheet shows an independent people")
		t.sheets.body.find_child("sellMore", true, false).pressed.emit()
		await _frames(3)
		check(t.sheets.foot.find_child("Confirm", true, false) != null, "with its deal to be made")
		t.open_sheet("nations")
		await _frames(3)
		check(t.sheets.body.find_child("Deal", true, false) != null, "and the nations sheet leads to it")
		t.sheets.close()


func _end() -> void:
	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for e in errors.list.slice(0, 12):
		print("     ", e)
	print("%d failures" % failures)
	quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + what)


func _frames(n := 2) -> void:
	for i in n:
		await process_frame


## Whatever opened on its own (the report, the Dispatch) is put away.
func _close(t) -> void:
	await _frames(2)
	for i in 4:
		if t._sheet_open():
			t.close_sheet()
			await _frames(2)


func _home(t) -> Array:
	return t.m.state.region_names.filter(func(rn): return int(t.m.state.regions[rn]["owner"]) == t.me)


func _screen(t, id: String) -> Vector2:
	var at = t._screen_of(id)
	return at if at != null else Vector2.ZERO


func _selects(t) -> void:
	var s: GameState = t.m.state
	var rn: String = _home(t)[0]
	var tid: String = s.regions[rn]["terr"].keys()[0]
	t.select("region", rn)
	await _frames()
	check(t.sel == {"kind": "region", "id": rn} and (t.panel == null or t.panel.visible), "a region is selected and the panel shows it")
	t.select("site", tid)
	await _frames()
	check(t.sel["kind"] == "site" and t.map3d._chosen == tid, "a territory is selected")
	var links: Array = s.v66["links"].keys().filter(func(k): return int(s.regions[s.v66["links"][k]["a"]]["owner"]) == t.me)
	if not links.is_empty():
		t.select("link", links[0])
		await _frames()
		check(t.sel["kind"] == "link", "a link is selected")
	# an army: the nation's own, or one raised on this planning copy
	if s.armies.filter(func(a): return a["owner"] == t.me and not a["units"].is_empty()).is_empty():
		var a: Dictionary = t.m.rules.war.new_army(t.me, tid)
		a["units"].append({"t": "Conscripts", "hp": 10.0})
		t.refresh()
		await _frames()
	var army: Dictionary = s.armies.filter(func(a): return a["owner"] == t.me and not a["units"].is_empty())[0]
	t.select("army", army["id"])
	await _frames()
	check(t.sel["kind"] == "army" and t.lens == "war" and t.march.plate.visible, "an army is selected, the war lens lent, its plate up")
	t.select("", "")
	await _frames()
	check(t.lens == "realm" and (t.panel == null or not t.panel.visible), "the lens is given back and the panel hidden")
	# the click on the map itself
	t.focus(tid)
	await _frames(3)
	var at := _screen(t, tid)
	t.click_at(at, t.map3d.peek_hex(at, false))
	await _frames()
	check(t.sel["kind"] in ["site", "region", "army"], "a click on home land selects something (%s)" % t.sel["kind"])
	t.select("", "")


func _lenses(t) -> void:
	for name_ in t.LENSES:
		t.set_lens(name_)
		await _frames()
		check(t.lens == name_, "lens %s" % name_)
	t.set_lens("realm")
	t.light({_home(t)[0]: "+2"})
	await _frames()
	t.light({})
	t.next_slip()
	await _frames()
	t.select("", "")


## A card of the hand that has a place to go, played by dragging it there; else by its picker.
func _card(t) -> void:
	await _close(t)
	var p: PlayerState = t.m.state.players[t.me]
	var card := ""
	for c in p.hand:
		var targets: Array = t.e.cards.targets(p, c)
		if not targets.is_empty() and not t._places_in(targets[0]).is_empty() and not targets[0].has("army"):
			card = c
			break
	if card == "":
		for c in p.hand:
			if not t.e.cards.targets(p, c).is_empty():
				card = c
				break
	if card == "":
		check(false, "a card that can be played")
		return
	var before: int = t._nation()["orders"].size()
	var i: int = p.hand.find(card)
	t._start_drag(i, card)
	await _frames(3)
	check(t.drag_layer != null and t.picked == card, "dragging %s lights its places (%d)" % [card, t._places().size()])
	var at := Vector2(t.size.x * 0.5, t.size.y * 0.4)
	if not t._places().is_empty():
		var place: String = t._places().keys()[0]
		if t.m.state.v66["links"].has(place):
			at = t._link_screen(place)
		else:
			t.focus(place)
			await _frames(3)
			at = _screen(t, place)
	t._update_drag(at)
	await _frames()
	check(t.preview.get_child_count() > 0 or t._places().is_empty(), "the preview says what it costs there")
	t._release(at)
	await _frames(2)
	if t.picker != null:
		t.confirm_picker()
		await _frames(2)
	check(t.drag_layer == null and t._nation()["orders"].size() == before + 1, "the drop gave an order (%d)" % t._nation()["orders"].size())
	# a drop on nothing goes home
	await _close(t)
	p = t.m.state.players[t.me]
	for c in p.hand:
		if not t.e.cards.targets(p, c).is_empty():
			var n: int = p.hand.size()
			t._start_drag(p.hand.find(c), c)
			await _frames()
			t._release(Vector2(t.size.x * 0.5, t.size.y - 30.0))
			await _frames()
			check(t.drag_layer == null and t.picked == "" and t.m.state.players[t.me].hand.size() == n, "a card let go over the hand goes home")
			break


func _basic(t) -> void:
	await _close(t)
	var p: PlayerState = t.m.state.players[t.me]
	var card := ""
	var how := ""
	for c in p.hand:
		for b in t.BASICS:
			if how == "" and not t._targets_of(c, b[0]).is_empty():
				card = c
				how = b[0]
	if how == "":
		check(false, "a Basic Order that has somewhere to go")
		return
	var before: int = t._nation()["orders"].size()
	t.ask_basic(card)
	await _frames()
	check(t.picker != null and t.picker_rows.size() == 4, "the four Basic Orders are offered")
	await _frames(4)
	var rows: Array = t.picker.find_children("Row*", "Button", true, false)
	check(rows.size() == 4 and rows.all(func(b): return b.size.y >= b.get_child(0).get_combined_minimum_size().y + 8.0),
		"each row of the box holds its words (%s)" % ", ".join(rows.map(func(b): return "%d/%d" % [b.size.y, b.get_child(0).get_combined_minimum_size().y])))
	t._close_picker()
	t.pick_place(card, how)
	await _frames(2)
	if t.picker == null:
		var place: String = t._places().keys()[0]
		t._use_place({"rn" if t.m.state.regions.has(place) else ("tid" if t.m.state.T.has(place) else "link"): place}, _screen(t, place))
	if t.picker != null:
		t.confirm_picker()
	await _frames(2)
	check(t._nation()["orders"].size() == before + 1, "the Basic Order %s was given" % how)
	var mine: int = t._nation()["orders"].size()
	t.send({"type": "undo", "index": mine - 1})
	await _frames(3)
	check(t._nation()["orders"].size() == mine - 1, "and taken back (%d)" % t._nation()["orders"].size())
	var held: Array = t.m.state.players[t.me].hand
	if not held.is_empty():
		t._keep(held[0])
		await _frames()
		check(str(t._nation()["keep"]) == held[0], "a card is kept for next round")


## The popup of picture cards: three plants, then a choice of kind and place in two steps. Nothing is left ordered.
func _popup(t) -> void:
	await _close(t)
	var p: PlayerState = t.m.state.players[t.me]
	var held: Array = p.hand.duplicate()
	var purse := [p.gold, p.works, p.stock.duplicate()]
	p.gold = 30.0
	p.works = 30.0
	for good in ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]:
		p.stock[good] = 9.0
	p.hand.assign(["C:Raise a Plant", "C:Raise Regiment"])
	var plants: Array = t.e.cards.targets(p, "C:Raise a Plant")
	if plants.is_empty():
		check(false, "a place for a plant")
	else:
		var here: Array = plants.filter(func(x): return x["tid"] == plants[0]["tid"])
		var orders: int = t._nation()["orders"].size()
		t.pick_here("C:Raise a Plant", here)
		await _frames(4)
		check(t.picker != null and t.picker.boxes.size() == 3, "three plants, three cards")
		var pictures := {}
		var square := true
		for b in t.picker.boxes:
			for r in b.find_children("*", "TextureRect", true, false):
				if r.custom_minimum_size.y >= 54.0:
					pictures[r.texture.resource_path] = true
			square = square and is_equal_approx(b.size.x, b.size.y)
		check(pictures.size() == 3, "each plant has its own picture (%s)" % ", ".join(pictures.keys()))
		check(square, "the cards are square")
		check(t.picker.boxes.all(func(b): return b.find_child("Result", true, false) != null), "each card shows its marks")
		check(t.picker.boxes[0].tooltip_text.contains("Works each round in"), "the sentences are in the tooltip")
		var second: Button = t.picker.boxes[1]
		second.pressed.emit()
		check(t.picker != null and t.picker_sel == 1, "a click selects")
		(t.picker.find_child("Confirm", true, false) as Button).pressed.emit()
		await _frames(3)
		var given: Array = t._nation()["orders"]
		check(t.picker == null and t.picked == "" and given.size() == orders + 1, "confirm plays it")
		check(t.m.state.v66["projects"].any(func(j): return int(j["pid"]) == t.me and str(j.get("what", "")) == here[1]["what"]),
			"and plays the chosen one (%s)" % here[1]["what"])
		t.send({"type": "undo", "index": t._nation()["orders"].size() - 1})
		await _frames(3)
	# two kinds over several places: the kinds first, then the places
	p = t.m.state.players[t.me]
	p.hand.assign(["C:Raise Regiment"])
	var all: Array = t.e.cards.targets(p, "C:Raise Regiment")
	if all.map(func(x): return x["rn"]).reduce(func(a, x): return a if a.has(x) else a + [x], []).size() < 2:
		check(false, "two regions to raise in")
	else:
		var orders: int = t._nation()["orders"].size()
		t.pick_here("C:Raise Regiment", all)
		await _frames(4)
		var kinds: Array = t.picker.find_children("Kind*", "Button", true, false)
		check(kinds.size() == 2, "first the two kinds (%d)" % kinds.size())
		kinds[1].pressed.emit()
		t.confirm_picker()
		await _frames(4)
		var rows: Array = t.picker.find_children("Row*", "Button", true, false)
		check(t.picker != null and rows.size() == all.size() / 2, "then the places of that kind (%d)" % rows.size())
		check(t.picker.find_child("Back", true, false) != null and t.picker.back(), "with a way back")
		await _frames(2)
		check(t.picker.find_children("Kind*", "Button", true, false).size() == 2, "to the kinds")
		t.picker.find_children("Kind*", "Button", true, false)[1].pressed.emit()
		t.confirm_picker()
		await _frames(3)
		var last: Button = t.picker.find_children("Row*", "Button", true, false).back()
		last.pressed.emit()
		var want: Dictionary = t.picker_rows[t.picker_sel]["at"]
		var before: int = _units(t, want)
		t.confirm_picker()
		await _frames(3)
		check(want["unit"] == all[-1]["unit"] and t.picker == null and t._nation()["orders"].size() == orders + 1
			and _units(t, want) == before + 1, "the chosen kind is raised in the chosen place %s" % want)
		t.send({"type": "undo", "index": t._nation()["orders"].size() - 1})
		await _frames(3)
	p = t.m.state.players[t.me]
	p.hand.assign(held)
	p.gold = purse[0]
	p.works = purse[1]
	p.stock = purse[2]
	t.refresh()


## How many of the ordered kind stand in the ordered region.
func _units(t, at: Dictionary) -> int:
	var n := 0
	for a in t.m.state.armies:
		if a["owner"] == t.me and t.m.state.T[a["ter"]]["h"] == at["rn"]:
			n += a["units"].filter(func(u): return u["t"] == t.e.cards._v4(at["unit"])).size()
	return n


func _march(t) -> void:
	await _close(t)
	var s: GameState = t.m.state
	var armies: Array = s.armies.filter(func(a): return a["owner"] == t.me and not a["units"].is_empty())
	if armies.is_empty():
		var tid: String = s.regions[_home(t)[0]]["terr"].keys()[0]
		var a: Dictionary = t.m.rules.war.new_army(t.me, tid)
		a["units"].append({"t": "Conscripts", "hp": 10.0})
		armies = [a]
		t.refresh()
	t.select("army", armies[0]["id"])
	await _frames()
	var field: Dictionary = t.march.field
	check(not field.get("range", {}).is_empty(), "the army's reach is shown")
	if field.get("range", {}).is_empty():
		return
	var goal: Vector2i = Terrain.NO_HEX
	for k in field["range"]:
		if k == field["from"]:
			continue
		if not t.m.rules.ter.march_path(field, k)["path"].is_empty():
			goal = k
			t.march.pin = {}
			t.march.click(k, {})
			if t.march.targets().is_empty():
				break
	check(not t.march.pin.is_empty(), "a march is plotted")
	t.march.confirm()
	await _frames(2)
	if t.picker != null:
		t.confirm_picker()
		await _frames(2)
	var a: Dictionary = t.march.army()
	check(a.get("order", {}).get("kind", "") == "march", "the march is ordered")
	t.select("", "")


## The box asked before the first hostile order: one aim, then the march goes on.
func _aim(t) -> void:
	await _close(t)
	var other: int = (t.me + 1) % 4
	if t.e.war.aim_targets(t.me, other).is_empty():
		check(false, "an aim to name against a rival")
		return
	var went := [false]
	t.ask_aim(other, func(): went[0] = true)
	await _frames()
	check(t.picker != null and t.picker_rows[0]["lines"].size() >= 1, "the aim box says what is held and won")
	t.confirm_picker()
	await _frames()
	check(went[0] and not t.e.war.aims_against(t.me, other).is_empty(), "the aim is named")


func _seals(t) -> void:
	var turn: int = t.m.state.turn
	for seat in 4:
		await _close(t)
		if t.handover != null and t.handover.visible:
			t.open_orders()
			await _close(t)
		check(t.my_turn(), "seat %d plans" % t.me)
		t._seal()
		await _frames()
		if t.confirm_box != null:
			t._end_turn()
		await _frames(3)
		if t.m.state.turn != turn:
			break
	check(t.m.state.turn == turn + 1, "round %d has begun (%d)" % [turn + 1, t.m.state.turn])
	if t.handover != null and t.handover.visible:
		t.open_orders()
	await _frames(20)
	await _close(t)
