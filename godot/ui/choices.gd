## The popups that offer a choice: generals, an estate's rewards and their second picks, the Market, and a region
## card's three developments. Each option is a ui/choice_box.gd; the choice is sent as before (game._choose).
extends RefCounted

const Box := preload("res://ui/choice_box.gd")
const Portrait := preload("res://ui/general_portrait.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const Names := preload("res://ui/names.gd")
const Feel := preload("res://ui/feel.gd")
const Bits := preload("res://ui/bits.gd")
const CARD_PIC_H := 236.0
const LOW_PIC_H := 112.0               # pictures in a popup of two rows, so that both fit under the top plates

var g                                 # ui/game.gd
var sheet: Control                    # the developments popup
var _sheet_sig := ""
var _from_region := false             # the developments were opened from the region's details, not from the card
var _of := ""                         # the pending choice the two below belong to
var _card := ""                       # upgrading: the card picked, its upgrades are shown
var _dev := ""                        # a building with sites that the map can't show: its sites are shown
var _kept := {}                       # popup -> the box chosen in it, kept while it is redrawn
var _picker: Picker                   # of the pending choice
var _sheet_picker: Picker             # of the developments


## A click chooses a box, the button below commits it; a double click does both. With "confirm choices" off a click
## commits at once and there is no button.
class Picker extends RefCounted:
	var kept: Dictionary
	var key: String
	var boxes: Array = []
	var chosen: Button
	var button: Button                   # the confirm button, if there is one

	func _init(memory: Dictionary, name: String) -> void:
		kept = memory
		key = name

	static func asks() -> bool:
		return App.settings.get("confirm_choices", true)

	func add(b: Button, id: Variant, verb: String, run: Callable, deeds := Callable()) -> Button:
		b.set_meta("sel", id)
		b.set_meta("verb", verb)
		b.set_meta("run", run)
		if deeds.is_valid():
			b.set_meta("deeds", deeds)
		b.pressed.connect(press.bind(b))
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and ev.double_click:
				b.set_meta("twice", true))
		boxes.append(b)
		return b

	func press(b: Button) -> void:
		var twice: bool = b.has_meta("twice")
		b.remove_meta("twice")
		select(b)
		if twice or not asks():
			commit()

	func select(b: Button) -> void:
		chosen = b
		kept[key] = b.get_meta("sel")
		for x in boxes:
			x.set_chosen(x == b and asks())
		if button != null:
			button.text = b.get_meta("verb")
			button.disabled = b.disabled

	func commit() -> void:
		if chosen == null or chosen.disabled:
			return
		var run: Callable = chosen.get_meta("run")
		chosen = null                  # sent once
		kept.erase(key)
		if button != null:
			button.disabled = true
		run.call()

	## The confirm button into `row`; then what was chosen before this redraw, or the only answer there is.
	func finish(g, row: Control, verb: String, others := 0) -> void:
		if boxes.is_empty():
			return
		if asks():
			button = FM.button(verb, commit, "btn_red", 18)
			button.name = "Confirm"
			button.disabled = true
			button.custom_minimum_size.x = 150
			g.foresee(button, func(): return chosen.get_meta("deeds").call() if chosen != null and chosen.has_meta("deeds") else [])
			row.add_child(button)
			var was: Array = boxes.filter(func(b): return not b.disabled and kept.has(key) and b.get_meta("sel") == kept[key])
			var open: Array = boxes.filter(func(b): return not b.disabled)
			if was.is_empty() and others == 0 and open.size() == 1:
				was = open
			if not was.is_empty():
				select(was[0])


func _init(game) -> void:
	g = game


# ------------------------------------------------------------------ pending choices
func build(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	if str(ch) != _of:
		_of = str(ch)
		_card = ""
		_dev = ""
	_picker = Picker.new(_kept, "choice|" + _card + "|" + _dev)
	var mine := str(ch)          # a selection belongs to one choice and no other
	if _kept.get("of", "") != mine:
		for k in _kept.keys():
			if String(k).begins_with("choice"):
				_kept.erase(k)
		_kept["of"] = mine
	var ctx: Dictionary = ch["ctx"]
	match ch["kind"]:
		"dispatch":
			_dispatch(v, p, ch)
		"market":
			_market(v, p, ch)
		"general":
			_generals(v, p, ch)
		"reward":
			if ctx.get("act", "") == "develop":
				_buildings(v, p, ch, "Choose a free development")
			else:
				_rewards(v, p, ch)
		_:
			match ctx.get("act", ctx.get("then", "")):
				"remove":
					_cards(v, p, ch, "Which card leaves your deck?")
				"upgrade":
					if _card == "":
						_cards(v, p, ch, "Which card is improved?")
					else:
						_upgrades(v, p, ch)
				"dev":
					_buildings(v, p, ch, "Which development?")
				"merc":
					_mercs(v, p, ch)
				_:
					_plain(v, p, ch)


func _head(v: VBoxContainer, title: String, line: String, left: Control = null) -> void:
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var t: Label = g._centred(words, FM.title(title, 30))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 520
	if line != "":
		g._centred(words, FM.italic(line, 16, FM.INK_SOFT))
	if left == null:
		v.add_child(words)
	else:
		var row := FM.row([left, words], 16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(row)
	v.add_child(FM.rule())


func _room(head: float) -> float:
	return g.get_viewport_rect().size.y - head - 100.0


## A box that answers the pending choice with option i.
func _box(d: Dictionary, i: int, verb := "Take") -> Button:
	var b := Box.make(d)
	var cmd := {"type": "choice", "index": i}
	g.foresee_cmd(b, cmd)
	return _picker.add(b, i, verb, func(): g._choose(i), func(): return g._cmd_deeds(cmd))


## The bottom row: the quiet way out (the null option if there is one, and for an estate's reward declining in any case)
## and the button that commits the chosen box.
func _way_out(v: VBoxContainer, ch: Dictionary, verb: String, back := Callable(), others := 0) -> void:
	var none: int = ch["options"].find(null)
	var row := _bottom(v)
	if back.is_valid():
		row.add_child(FM.button("‹ Back", back, "btn", 16))
	if none >= 0:
		row.add_child(FM.button("Cancel", g._choose.bind(none), "btn_slate", 16))
	elif ch["kind"] == "reward":
		_given_up(row, "Decline", -1)
	_picker.finish(g, row, verb, others)


func _bottom(v: VBoxContainer) -> HBoxContainer:
	var row := FM.row([], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	return row


## A way out that gives something up for good: asked twice.
func _given_up(row: Control, label: String, index: int) -> void:
	var b := FM.button(label, func(): pass, "btn_slate", 16)
	b.pressed.connect(func():
		if not Bits.asked(b):
			return
		g._choose(index))
	g.foresee_cmd(b, {"type": "choice", "index": index})
	row.add_child(b)


## The round's news: a box for each item, and a way to pass them all by.
func _dispatch(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_head(v, "THE DISPATCH", "Round %d. Take one, or pass them by." % g.m.state.turn)
	var boxes: Array = []
	for i in ch["options"].size():
		var o: Dictionary = ch["options"][i]
		var news: String = o.get("news", "")
		if o.has("card"):
			var card := "C:" + String(o["card"])
			boxes.append(_box({"pic": _still(g.make_card(card, 0.5)), "bare": true, "width": 210.0, "note": news,
				"badge": Box.rarity_badge(o.get("rarity", "")), "tip": "%s\n%s" % [news, g._card_tooltip(p, card)]}, i, "Take"))
		else:
			boxes.append(_box({"pic": FM.icon_rect("goods", 130), "pic_h": CARD_PIC_H, "width": 210.0, "title": "A Market", "note": news,
				"tip": "Buy what you like."}, i, "Visit"))
	v.add_child(Box.row(boxes, _room(150)))
	var row := _bottom(v)
	_given_up(row, "Skip: take %d Gold" % int(g.m.rules.q["skip_gold"]), -1)
	_picker.finish(g, row, "Take")


## Turn to another page of the same choice.
func _turn(card: String, dev: String) -> void:
	_card = card
	_dev = dev
	g._choice_sig = ""
	g.refresh()


func _figure(set_name: String, name: String, sz := Vector2(160, 140)) -> Control:
	return FM.figure(ArtMap.tex(set_name, name), sz)


## The painting of development `id`; until there is one, its building as it stands on the map.
func _building(id: String, px := 148) -> Control:
	var painted := ArtMap.tex("buildings", id)
	if painted != null:
		return FM.figure(painted, Vector2(px, px))
	var model: String = Content.table("DEVELOPMENTS").get(id, {}).get("model", "")
	if model != "" and ResourceLoader.exists("res://ui/model_pic.gd"):
		return load("res://ui/model_pic.gd").of(model, px)
	return _figure("actions", "construction", Vector2(px, px))


func _still(c: Control) -> Control:      # a card shown in a box takes no clicks of its own
	Box._ignore(c)
	return c


func _generals(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	var ctx: Dictionary = ch["ctx"]
	var a: Dictionary = g.m.rules.war.army(int(ctx["army"]))
	var army: String = g._army_name(a) if not a.is_empty() else "your army"
	_head(v, "A veteran of the %s learns more" % army if ctx.get("vet", false) else "A general takes command of the %s" % army, "Choose one.")
	var boxes: Array = []
	for i in ch["options"].size():
		if ch["options"][i] == null:
			continue
		var spec := String(ch["options"][i])
		var d: Dictionary = Content.table("GENERALS4").get(spec, {})
		boxes.append(_box({"title": spec if ctx.get("vet", false) or a.is_empty() else "%s, %s" % [g.m.rules.war.general_name(p.pid, int(a["general"].get("nth", 0)), spec), spec], "pic": Portrait.make(spec, int(ctx["army"]) * 3 + i, p.color, Vector2(120, 144)),
			"chips": [Box.chip([d.get("icon", "infantry")])], "note": d.get("text", ""), "tip": "%s: %s" % [spec, d.get("text", "")]}, i, "Appoint"))
	v.add_child(Box.row(boxes, _room(130)))
	_way_out(v, ch, "Appoint")


func _rewards(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	var estate: String = ch["ctx"].get("estate", "estates")
	_head(v, "The %s reward you" % estate, "Take one, or decline.", FM.figure(ArtMap.estate(estate), Vector2(80, 92)))
	var cards: bool = ch["options"].any(func(o): return o != null and o.get("type", "") == "card")
	var boxes: Array = []
	for i in ch["options"].size():
		if ch["options"][i] == null:
			continue
		var d := _reward(p, ch["options"][i])
		if cards:       # the pictures of one row are as tall as a card
			d["pic_h"] = CARD_PIC_H
		boxes.append(_box(d, i))
	v.add_child(Box.row(boxes, _room(190)))
	_way_out(v, ch, "Take")


## What one estate reward shows.
func _reward(p: PlayerState, o: Dictionary) -> Dictionary:
	var tip: String = o.get("text", "")
	match o.get("type", ""):
		"res":
			var keys: Array = o["res"].keys()
			var one: String = {"gold": "Gold", "works": "Works", "renown": "Renown"}.get(keys[0], keys[0])
			return {"title": one if keys.size() == 1 else "Goods", "pic": Box.big_goods(o["res"]), "tip": tip}
		"card":
			var card := "C:" + String(o["card"])
			return {"title": "New card", "pic": _still(g.make_card(card, 0.5)), "note": "Into your discard pile.",
				"tip": g._card_tooltip(p, card)}
		"upgrade":
			var n := int(o.get("n", 1))
			return {"title": "Improve a card" if n == 1 else "Improve %d cards" % n, "pic": _figure("actions", "academy"),
				"chips": [Box.chip(["card"], "×%d" % n)], "tip": tip}
		"remove":
			return {"title": "Remove a card", "pic": _figure("actions", "letters"), "chips": [Box.chip(["card"], "−1", true)], "tip": tip}
		"develop":
			var first := ""
			for r in g.m.state.owned(p.pid):
				if first == "" and not r.get("offer", []).is_empty():
					first = r["offer"][0]
			return {"title": "Free building", "pic": _building(first), "note": "Choose which next.", "tip": tip}
		"energy":
			return {"title": "More Energy", "pic": FM.icon_rect("energy", 110), "chips": [Box.chip(["energy"], "+1")],
				"note": "Every round.", "tip": tip}
		"unlock":
			var dev: Dictionary = Content.table("DEVELOPMENTS").get(o["id"], {})
			var c := Box.chips_of(dev)
			return {"title": o["id"], "pic": _building(o["id"]), "chips": c["chips"],
				"note": c["note"] if c["note"] != "" else "New on your region cards.", "tip": "%s\n%s" % [tip, dev.get("text", "")]}
	return {"title": tip, "tip": tip}


## Real cards to click: the one that goes, or the one to be improved.
func _cards(v: VBoxContainer, p: PlayerState, ch: Dictionary, title: String) -> void:
	var upgrade: bool = ch["ctx"].get("act", ch["ctx"].get("then", "")) == "upgrade"
	_head(v, title, "")
	var seen: Array = []
	var boxes: Array = []
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o == null or seen.has(o["card"]):
			continue
		var card: String = o["card"]
		seen.append(card)
		var d := {"pic": _still(g.make_card(card, 0.45)), "bare": true, "width": 168.0, "height": 230.0, "tip": g._card_tooltip(p, card)}
		if upgrade:
			var b := Box.make(d)
			b.pressed.connect(_turn.bind(card, ""))
			boxes.append(b)
		else:
			boxes.append(_box(d, i, "Remove"))
	var grid := GridContainer.new()
	grid.columns = clampi(int((g.get_viewport_rect().size.x - 160.0) / 180.0), 1, mini(6, maxi(boxes.size(), 1)))
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for b in boxes:
		grid.add_child(b)
	v.add_child(Box.scroll(grid, _room(130)))
	_way_out(v, ch, "Remove")


func _upgrades(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_head(v, "How is it improved?", g._card_title(_card), _still(g.make_card(_card, 0.36)))
	var boxes: Array = []
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o == null or o["card"] != _card:
			continue
		var u: String = o["upgrade"]
		var title: String = g.UPGRADES.get(u, u)
		var d := {"title": title, "tip": "%s: %s" % [g._card_title(_card), title]}
		match u:
			"draw":
				d.merge({"pic": FM.icon_rect("card", 110), "chips": [Box.chip(["card"], "+1 on play")]})
			"cheaper":
				d.merge({"pic": FM.icon_rect("energy", 110), "chips": [Box.chip(["energy"], "−1")]})
			"plus":
				var better: Dictionary = Content.table("CARDS4").get(_card.substr(2), {}).get("plus", {})
				var words: String = "One more support building on the card." if _card.begins_with("R:") else better.get("text", "")
				d.merge({"pic": FM.icon_rect("upgrade", 110), "note": words, "tip": "%s\n%s" % [d["tip"], words]}, true)
		boxes.append(_box(d, i, "Improve"))
	v.add_child(Box.row(boxes, _room(200)))
	_way_out(v, ch, "Improve", _turn.bind("", ""))


## Developments given or bought: one box for each building, then where it goes.
func _buildings(v: VBoxContainer, p: PlayerState, ch: Dictionary, title: String) -> void:
	var by := {}       # id -> [option index]
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o != null:
			if not by.has(o["id"]):
				by[o["id"]] = []
			by[o["id"]].append(i)
	if not by.has(_dev):
		_dev = ""
	_head(v, title, "" if _dev == "" else "Where does the %s go?" % _dev)
	var boxes: Array = []
	if _dev != "":
		for i in by[_dev]:
			var o: Dictionary = ch["options"][i]
			var tid: String = o["tid"]
			boxes.append(_box({"title": Names.place(o["region"]), "pic": _building(_dev),
				"note": "On the region card." if tid == "" else g._tname(tid), "tip": "%s in %s" % [_dev, Names.place(o["region"])]}, i, "Build here"))
	else:
		var low: bool = by.size() > Box.PER_ROW
		for id in by:
			var list: Array = by[id]
			var first: Dictionary = ch["options"][list[0]]
			var data: Dictionary = Content.table("DEVELOPMENTS").get(id, {})
			var c := Box.chips_of(data)
			var where: String = "in %s" % Names.place(first["region"]) if list.size() == 1 else "%d places" % list.size()
			var d := {"title": id, "pic": _building(id, 110 if low else 148), "pic_h": LOW_PIC_H if low else Box.PIC_H, "height": 200.0 if low else Box.H, "chips": c["chips"], "note": c["note"] if c["note"] != "" else where,
				"badge": Box.rarity_badge(data.get("rarity", "")), "tip": "%s: %s\n%s" % [id, data.get("text", ""), where]}
			if list.size() == 1:
				boxes.append(_box(d, list[0], "Build"))
				continue
			var b := Box.make(d)
			b.pressed.connect(_place.bind(ch, id, list))
			g.foresee_cmd(b, {"type": "choice", "index": list[0]})
			boxes.append(b)
	v.add_child(Box.row(boxes, _room(140)))
	_way_out(v, ch, "Build here" if _dev != "" else "Build", _turn.bind("", "") if _dev != "" else Callable(),
		boxes.size() - _picker.boxes.size())


## One building, several places: on the map if every one of them is a territory, else as a second row.
func _place(ch: Dictionary, id: String, list: Array) -> void:
	var by := {}       # territory -> option index
	for i in list:
		by[ch["options"][i]["tid"]] = i
	if by.has("") or g.map3d == null and g.map2d == null:
		_turn("", id)
		return
	g.pick_place("Choose where to build the %s" % id, func(t): return by.has(t), func(t): g._choose(by[t]), id)
	g.picking["choice"] = str(ch)       # the popup steps aside until this is done or called off
	g.refresh()


func _mercs(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_head(v, "Whom do you hire?", "Red is paid at every Upkeep.")
	var boxes: Array = []
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o == null:
			continue
		var t: String = o["unit"]
		var d: Dictionary = UnitCard.data(t)
		var list: Array = []
		if d.has("power"):
			list.append(Box.chip(["strength"], str(int(d["power"]))))
		if d.has("move"):
			list.append(Box.chip(["move"], str(int(d["move"]))))
		var upkeep: Dictionary = d.get("upkeep", {})
		for k in upkeep:
			list.append(Box.chip([Box.GOODS.get(k, "works")], "−%d" % int(upkeep[k]), true))
		list.append(Box.chip(["gold"], "−1", true))
		var tags: Array = [d.get("title", t), d.get("role", "")]
		for tag in d.get("tags", []):
			if UnitCard.TRAITS.has(tag):
				tags.append("%s: %s" % [UnitCard.TRAITS[tag][1], UnitCard.TRAITS[tag][2]])
		tags.append("Mercenary: costs 1 Gold each Upkeep and deserts if unpaid.")
		boxes.append(_box({"title": d.get("title", t), "pic": FM.figure(UnitCard.picture(t), Vector2(160, 140)), "chips": list,
			"tip": "\n".join(tags)}, i, "Hire"))
	v.add_child(Box.row(boxes, _room(140)))
	_way_out(v, ch, "Hire")


func _plain(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_head(v, "Choose", "")
	var boxes: Array = []
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o != null:
			var text: String = o if o is String else o.get("text", str(o))
			boxes.append(_box({"note": text, "tip": text}, i, "Choose"))
	v.add_child(Box.row(boxes, _room(130)))
	_way_out(v, ch, "Choose")


func _market(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	g._centred(v, FM.title("The Market", 30))
	var purse := FM.row([FM.italic("You have", 16), Box.price({"gold": maxi(int(p.gold), 0)}) if int(p.gold) > 0 else FM.italic("no Gold", 16),
		FM.italic("to spend.", 16)], 8)
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(purse)
	v.add_child(FM.rule())
	var items: Array = []
	var close := -1
	var low: bool = ch["options"].size() - 1 > Box.PER_ROW
	var pic := Vector2(150, 104 if low else 140)
	for i in ch["options"].size():
		var o: Dictionary = ch["options"][i]
		if o["ware"] == "close":
			close = i
			continue
		var price := int(o["price"])
		var why := "You can't pay for it." if p.gold < price else ""
		var label: String = g.WARES.get(o["ware"], "Buy")
		var verb := "Buy · %d Gold" % price
		if o["ware"] == "card":
			var card := "C:" + String(o["card"])
			items.append(_box({"pic": _still(g.make_card(card, 0.48 if low else 0.55)), "bare": true, "why": why, "width": 196.0,
				"badge": Box.price_badge({"gold": price}), "tip": "%s for %d Gold.\n%s" % [label, price, g._card_tooltip(p, card)]}, i, verb))
			continue
		var d := {"pic_h": LOW_PIC_H if low else Box.PIC_H, "height": 200.0 if low else Box.H, "why": why, "badge": Box.price_badge({"gold": price}), "tip": "%s for %d Gold." % [label, price]}
		match o["ware"]:
			"upgrade":
				d.merge({"title": "Improve a card", "pic": _figure("actions", "academy", pic), "chips": [Box.chip(["card"], "×1")]})
			"dev":
				var first := ""
				for r in g.m.state.owned(p.pid):
					if first == "" and not r.get("offer", []).is_empty():
						first = r["offer"][0]
				d.merge({"title": "A building", "pic": _building(first, 110 if low else 148), "note": "Built at once."})
			"merc":
				var roster: Array = g.m.rules.war.roster(p, false)
				d.merge({"title": "Mercenaries", "pic": FM.figure(UnitCard.picture(roster[0] if not roster.is_empty() else ""), pic),
					"chips": [Box.chip(["infantry"], "+1")]})
			"remove":
				d.merge({"title": "Thin the deck", "pic": _figure("actions", "letters", pic), "chips": [Box.chip(["card"], "−1", true)]})
			_:
				d.merge({"title": label})
		items.append(_box(d, i, verb))
	v.add_child(Box.row(items, _room(150)))
	var row := _bottom(v)
	row.add_child(FM.button("Leave the Market", g._choose.bind(close), "btn_slate", 18))
	_picker.finish(g, row, "Buy")


# ------------------------------------------------------------------ a region card's developments
## Opened from the region's details: closing goes back to them.
func open_from_region(card: String) -> void:
	g.picked = card
	g.picked_i = g._held_cards(g.m.state.players[g.me]).find(card)
	g.card_group = "develop"
	_from_region = true
	g.refresh()


## The popup is up while the picked region card's "develop" group is open; it steps aside for the map and for choices.
func refresh_sheet(p: PlayerState) -> void:
	if g.card_group != "develop":
		_from_region = false
	var c: String = g.picked
	var r: Dictionary = g.m.state.regions.get(c.substr(2), {}) if c.begins_with("R:") else {}
	if g.card_group != "develop" or r.is_empty() or not g._held_cards(p).has(c) or not g.picking.is_empty() or g.overlay != null \
			or g.drag_layer != null or g._held or not g._my_turn() or g.m.active().pid != g.me:
		drop_sheet()
		return
	var entries: Array = r.get("offer", []).map(func(id): return g._develop_entry(p, c, "develop", r, id))
	var cost: Dictionary = g.m.rules.dev.cost(r)
	var sig := str([c, g.m.state.turn, cost, entries.map(func(o): return [o["label"], o["why"], o["cost"], o["price"], o["site"], o["sites"]])])
	if sheet != null and sig == _sheet_sig:
		return
	if sheet != null:
		sheet.queue_free()
	_sheet_sig = sig
	var made: Array = g._sheet("develop")
	sheet = made[0]
	var v: VBoxContainer = made[1]
	sheet.get_child(0).gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_sheet())
	g._centred(v, FM.title(g.nice(r["name"]), 30))
	var energy: int = entries[0]["cost"] if not entries.is_empty() else -1
	var head := FM.row([FM.italic("The next one costs", 16), Box.price(cost, 24, 18)], 8)
	if energy > 0:
		head.add_child(FM.italic("and", 16))
		head.add_child(Box.price({"energy": energy}, 24, 18))
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)
	v.add_child(FM.rule())
	_sheet_picker = Picker.new(_kept, "sheet|%s|%d" % [c, g.m.state.turn])
	var boxes: Array = []
	for o in entries:
		boxes.append(_dev_box(o, cost))
	v.add_child(Box.row(boxes, _room(130)))
	var row := _bottom(v)
	row.add_child(FM.button("Close", close_sheet, "btn_slate", 16))
	_sheet_picker.finish(g, row, "Build", boxes.size() - _sheet_picker.boxes.size())


func _dev_box(o: Dictionary, cost: Dictionary) -> Button:
	var id: String = o["dev"]
	var data: Dictionary = Content.table("DEVELOPMENTS")[id]
	var c := Box.chips_of(data)
	var project: bool = o["project"] and o["act"].is_valid()
	var words: Array = g._price_words(o["price"], o["project"])
	var note: String = c["note"]
	if note == "":
		note = "A project: paid over rounds." if project else String(o["site"])
	var tip: String = "%s: %s" % [id, data.get("text", "")]
	for x in ([o["site"]] if o["site"] != "" else []) + (words if o["act"].is_valid() else []):
		tip += "\n" + String(x)
	var why: String = "" if o["act"].is_valid() else (o["why"] if o["why"] != "" else "It can't be built now.")
	var own: bool = o["price"] != cost and not o["price"].is_empty()       # a ruin makes this one cheaper
	var b := Box.make({"title": id, "pic": _building(id), "chips": c["chips"], "note": note, "why": why, "tip": tip,
		"badge": Box.price_badge(o["price"]) if own else Box.rarity_badge(data.get("rarity", ""))})
	if why == "" and o["sites"].size() > 1:       # the click on the map that follows is the confirmation
		b.pressed.connect(func(): o["act"].call())
	else:
		_sheet_picker.add(b, id, "Build", func(): o["act"].call(), func(): return g._play_deeds(o))
	g.foresee(b, func(): return g._play_deeds(o))
	if g.map3d and why == "" and not o["sites"].is_empty():      # where it could stand, before it is chosen
		b.mouse_entered.connect(func(): g.map3d.show_sites(o["sites"], id))
		b.mouse_exited.connect(g._show_sites)
	return b


func drop_sheet() -> void:
	if sheet == null:
		return
	sheet.queue_free()
	sheet = null
	if g.map3d:
		g._show_sites()


## Back to where it was opened from, with nothing spent.
func close_sheet() -> void:
	for k in _kept.keys():
		if String(k).begins_with("sheet"):
			_kept.erase(k)
	if _from_region:
		g.picked = ""
		g.picked_i = -1
	g.card_group = ""
	g.refresh()


## The developments of a region in its details: each one's picture, name and numbers, and the way into the popup.
func offer_list(box: Control, p: PlayerState, r: Dictionary) -> void:
	g._h(box, "Developments", 18)
	var cost: Dictionary = g.m.rules.dev.cost(r)
	var head := FM.row([FM.icon_rect("develop", 26), Box.price(cost, 20, 15)], 8)
	box.add_child(Bits.still(head, "What the next development in this region costs."))
	for key in ["charter", "extra"]:
		if r.get(key, "") != "":
			var on := FM.row([_building(r[key], 36), FM.label(r[key], 15, FM.INK, "strong"), FM.icon_rect("card", 20)], 8)
			box.add_child(Bits.still(on, "On the region card: %s" % r[key]))
	for id in r["offer"]:
		var data: Dictionary = Content.table("DEVELOPMENTS")[id]
		var c := Box.chips_of(data)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(FM.label(id, 15, FM.INK, "strong"))
		var line := Box.chip_row(c["chips"], 0)
		line.alignment = FlowContainer.ALIGNMENT_BEGIN
		words.add_child(line)
		if c["note"] != "":
			g._line(words, c["note"], 13, FM.INK_SOFT, "italic")
		var one := FM.row([_building(id, 52), words], 8)
		box.add_child(Bits.still(one, Box.wrapped("%s: %s" % [id, data.get("text", "")])))
	var card: String = "R:" + String(r["name"])
	var why := ""
	var energy := -1
	if not g._held_cards(p).has(card) or not g._my_turn():
		why = "Play this region's card to build one."
	else:
		var entries: Array = r["offer"].map(func(id): return g._develop_entry(p, card, "develop", r, id))
		if not entries.is_empty():
			energy = entries[0]["cost"]
			if not entries.any(func(o): return o["act"].is_valid()):
				why = entries[0]["why"]
	box.add_child(Bits.act("develop", "Develop", open_from_region.bind(card), {"why": why, "cost": energy, "tip": "Choose one to build."}))


# ------------------------------------------------------------------ keys
## 1 to 9 picks box n; Escape or a right click goes back a page or closes the developments. True if `ev` was used.
func input(ev: InputEvent) -> bool:
	var top: Control = g.overlay if g.overlay != null else sheet
	if top == null or not top.visible or g.menu != "" or (g.handover != null and g.handover.visible):
		return false
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if (key and ev.keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
		if top == sheet:
			close_sheet()
			return true
		if _card != "" or _dev != "":
			_turn("", "")
			return true
		return false
	if not key:
		return false
	if ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		return _say_yes(_sheet_picker if top == sheet else _picker, top)
	var n: int = ev.keycode - KEY_1
	if n < 0 or n > 8:
		n = ev.keycode - KEY_KP_1
	if n < 0 or n > 8:
		return false
	var boxes: Array = top.find_children("*", "BaseButton", true, false).filter(func(b): return b.has_meta("pick") and not b.is_queued_for_deletion())
	if n >= boxes.size():
		return false
	var b: BaseButton = boxes[n]
	if b.disabled:
		if b.has_meta("feel"):
			Feel.refuse(b, b.get_meta("feel"))
	else:
		b.pressed.emit()
	return true


## Enter or Space: the focused box, or the chosen one, is committed. Other focused buttons keep their own press.
func _say_yes(picker: Picker, top: Control) -> bool:
	if picker == null or not Picker.asks():
		return false
	var focus: Control = g.get_viewport().gui_get_focus_owner()
	if focus != null and top.is_ancestor_of(focus) and focus != picker.button:
		if not picker.boxes.has(focus):
			return false
		picker.select(focus)
	if picker.chosen == null:
		return false
	picker.commit()
	return true
