## The nations: one row each, and for the chosen one a head with its numbers and your treaties, then one section at a time
## under icon tabs: offers, your spies there, what a Dossier shows. The list stays; only the right side scrolls.
## Icons and numbers; the sentences are in the tooltips, whose first line is a short name.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")
const Offer := preload("res://ui/panels/offer.gd")
const Names := preload("res://ui/names.gd")
const Bits := preload("res://ui/bits.gd")

const LIST_W := 290.0
const TREATY_ICONS := {"Trade Pact": "trade", "Defensive Alliance": "alliance", "Non-Aggression Pact": "pact",
	"Embargo": "embargo", "Peace": "peace"}

static var chosen := {}       # viewer pid -> the nation opened
static var spying := {}       # "viewer>rival" -> {"tid", "what"}
static var used := {}         # viewer pid -> the tab last clicked
static var showing := {}      # viewer pid -> {"q", "tab"}: what is open now
static var at := {}           # "viewer>rival:tab" -> how far the right side was scrolled


static func fill(g, box: Control, p: PlayerState) -> void:
	var others: Array = g.m.state.players.filter(func(q): return q.pid != p.pid)
	if not chosen.has(p.pid) or chosen[p.pid] == p.pid:
		chosen[p.pid] = others[0].pid
	# a refresh leaves the last build in `box` until the frame ends: none there means the menu was just opened
	var fresh: bool = not box.get_children().any(func(c): return c.has_meta("nations"))
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 12)
	both.set_meta("nations", true)
	box.add_child(both)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	list.custom_minimum_size.x = LIST_W
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room := _room(g)
	var left := _column_view(list, room)
	var right := _column_view(detail, room)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.other = right
	right.other = left
	both.add_child(left)
	both.add_child(right)
	_home(g, list, p)
	if g.m.rules.dip.pariah(p.pid):
		list.add_child(Bits.count("broken", "Pariah", "Pariah\nYour Renown is %d: nobody will sign with you" % p.renown, FM.RED))
	for q in others:
		_row(g, list, p, q)
	var q: PlayerState = g.m.state.players[chosen[p.pid]]
	var tab := _tab(g, p, q, fresh)
	_detail(g, detail, p, q, tab)
	left.fit()
	right.fit()
	var key := "%d>%d:%s" % [p.pid, q.pid, tab]
	right.want = 1000000 if Offer.to_bottom else int(at.get(key, 0))
	Offer.to_bottom = false
	right.get_v_scroll_bar().value_changed.connect(func(v):
		if right.settling == 0:
			at[key] = int(v))


## The height the panel may take before the whole popup would scroll.
static func _room(g) -> float:
	var vp: Vector2 = g.get_viewport_rect().size
	var top: float = g.head_plate.position.y + g.head_plate.size.y + 6.0
	return minf(vp.y - 120.0, vp.y - top - 10.0) - g.menu_pop.get_combined_minimum_size().y - 12.0


static func _column_view(content: Control, room: float) -> Column:
	var c := Column.new()
	c.room = room
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [["left", 3], ["top", 3], ["bottom", 3], ["right", 6]]:
		pad.add_theme_constant_override("margin_" + side[0], side[1])
	pad.add_child(content)
	c.add_child(pad)
	return c


## A column that is as tall as the taller of the two, up to the room there is, and scrolls by itself beyond that.
class Column extends ScrollContainer:
	var room := 600.0
	var other: Column
	var want := 0           # where the last build was scrolled to
	var settling := 4       # frames until the new content is laid out and `want` can be trusted

	func tall() -> float:
		return (get_child(0) as Control).get_combined_minimum_size().y

	func fit() -> void:
		var h := minf(maxf(tall(), other.tall() if is_instance_valid(other) else 0.0), room)
		if absf(custom_minimum_size.y - h) > 0.5:
			custom_minimum_size.y = h

	func _process(_delta: float) -> void:
		fit()
		if settling > 0:
			scroll_vertical = want
			settling -= 1


static func _waiting(g, p: PlayerState, q: PlayerState) -> bool:
	return g.m.state.offers.any(func(o): return o["from"] == q.pid and o["to"] == p.pid and o["state"] == "open")


static func _known(g, p: PlayerState, q: PlayerState) -> bool:
	return int(p.dossiers.get(q.pid, -9)) >= g.m.state.turn - 1


## The section to show: on opening a nation, Offer if theirs waits, else the one last used (Intrigue at first).
static func _tab(g, p: PlayerState, q: PlayerState, fresh: bool) -> String:
	var now: Dictionary = showing.get(p.pid, {})
	if now.get("q", -1) != q.pid or (fresh and not Offer.keep):
		now = {"q": q.pid, "tab": "offer" if _waiting(g, p, q) else used.get(p.pid, "intrigue")}
		showing[p.pid] = now
	Offer.keep = false
	return "intrigue" if now["tab"] == "dossier" and not _known(g, p, q) else now["tab"]


static func _tabs(g, box: Control, p: PlayerState, q: PlayerState, tab: String) -> void:
	var row := FM.row([], 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in [["offer", "Offer", "Treaties and trades with them"], ["agent", "Intrigue", "Your agents there and what they can do"],
			["dossier", "Dossier", "What your spies found"]]:
		var key: String = t[1].to_lower()
		if key == "dossier" and not _known(g, p, q):
			continue
		var b := FM.button(t[1], func():
			used[p.pid] = key
			showing[p.pid] = {"q": q.pid, "tab": key}
			g.refresh(), "btn", 14)
		b.name = t[1] + " tab"
		b.icon = FM.icon(t[0])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 24)
		b.custom_minimum_size = Vector2(132, 34)
		b.toggle_mode = true
		b.button_pressed = key == tab
		b.tooltip_text = "%s\n%s" % [t[1], t[2]]
		if key == "offer" and _waiting(g, p, q):
			Bits.marked(b, "short", "Offer waiting\nAn offer of theirs waits for your answer", 16)
			b.tooltip_text = "Offer\nAn offer of theirs waits for your answer"
		row.add_child(b)
	box.add_child(row)


## Matters at home: agents you host, and rebels you stirred up and may take.
static func _home(g, box: Control, p: PlayerState) -> void:
	var rules = g.m.rules
	var s: GameState = g.m.state
	var tiles: Array = []
	var hosted := 0
	for q in s.players:
		if q != p:
			hosted += rules.spy.agents(q, p.pid)
	if hosted > 0:
		var why := "" if p.hand.has("C:Sweep") else "Needs a Sweep card in hand"
		if why == "":
			why = rules.check_play(p, "C:Sweep", "card", {})["why"]
		var sweep := {"type": "play", "card": "C:Sweep", "action": "card", "arg": {}}
		var said := "You host %d foreign agent%s; whose, you don't know." % [hosted, "" if hosted == 1 else "s"]
		var b := Bits.act("sweep", "Sweep", func(): g.send(sweep), {"why": _turn(g, why), "tip": "Sweep\nExpel every foreign agent.\n" + said,
			"cost": rules.card_cost(p, "C:Sweep", "card"), "px": 34, "sure": true})
		g.foresee_cmd(b, sweep)
		var mark := Bits.marked(FM.icon_rect("agent", 36), "short", "", 16)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tiles.append(Bits.still(FM.row([mark, FM.label(str(hosted), 22, FM.RED, "strong"), b], 8), "Foreign agents\n" + said))
		tiles[-1].mouse_filter = Control.MOUSE_FILTER_PASS
		b.mouse_filter = Control.MOUSE_FILTER_STOP
	for tid in rules.claimable(p):
		var cost := int(Content.table("OPERATIONS")["annex_rebel_gold"])
		var claim := {"type": "claim_rebel", "tid": tid}
		var b := Bits.act("land", "Take", func(): g.send(claim), {"why": _turn(g, "" if p.gold >= cost else "Not enough Gold"),
			"tip": "Take rebel land\n%s, before anyone else can (%d Gold)" % [Words.land(s, tid), cost],
			"price": {"gold": cost}, "have": {"gold": p.gold}, "sure": true, "pic": _pic(FM.place(s.TTYPE.get(tid, "")), 38), "px": 38})
		b.name = "Take " + tid
		g.foresee_cmd(b, claim)
		var flame := FM.icon_rect("restless", 28)
		flame.tooltip_text = "Rebels\n%s has risen against its owner" % Words.land(s, tid)
		var cap := FM.row([flame,
			FM.label(Names.place(s.T[tid]["h"]), 14, FM.INK, "strong"), b], 8)
		tiles.append(cap)
	if not tiles.is_empty():
		var flow := Bits.flow(tiles.map(func(t):
			return Bits.tile(t)), 6)
		box.add_child(flow)


static func _pic(t: Texture2D, px: int) -> Control:
	return FM.figure(t, Vector2(px, px))


static func _turn(g, why: String) -> String:
	if not g._my_turn():
		return "Not your turn"
	return why if why != "" else g.host_busy(["play"])


## How the two stand: [[icon, words], ...]; several may hold at once.
static func _relations(g, p: PlayerState, q: PlayerState) -> Array:
	var out: Array = []
	if g.m.rules.at_war(p.pid, q.pid):
		out.append(["war", "At war"])
	for kind in ["Defensive Alliance", "Non-Aggression Pact", "Trade Pact", "Embargo"]:
		if not g.m.rules.dip.treaty(p.pid, q.pid, kind).is_empty():
			out.append([TREATY_ICONS[kind], kind])
	if out.is_empty():
		out.append(["peace", "At peace"])
	return out


static func _pacted(g, p: PlayerState, q: PlayerState) -> bool:
	return ["Defensive Alliance", "Non-Aggression Pact", "Trade Pact"].any(
		func(k): return not g.m.rules.dip.treaty(p.pid, q.pid, k).is_empty())


## Cause for war either way: a small war icon, the mark saying whose (up: yours against them).
static func _causes(g, p: PlayerState, q: PlayerState, px: int) -> Array:
	var dip = g.m.rules.dip
	var out: Array = []
	for side in [[p, q, "up", "You have cause for war against them"], [q, p, "down", "They have cause for war against you"]]:
		if not dip.grievance(side[0].pid, side[1].pid):
			continue
		var held: Dictionary = g.m.state.grievances.get("%d|%d" % [side[0].pid, side[1].pid], {})
		var said := "Cause for war\n%s: %s." % [side[3], held.get("why", "a Pariah")]
		if held.get("spy", false) and not dip.pariah(side[1].pid):
			said += "\nA war over spying can't take land or Honours."
		var pic := Bits.marked(FM.icon_rect("war", px), side[2], "", roundi(px * 0.62))
		out.append(Bits.still(pic, said))
		pic.mouse_filter = Control.MOUSE_FILTER_PASS
		out[-1].set_meta("said", said)
	return out


static func _row(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var dip = g.m.rules.dip
	var war: bool = g.m.rules.at_war(p.pid, q.pid)
	var pid: int = q.pid
	var b := FM.button("", func():
		chosen[p.pid] = pid
		g.refresh(), "btn", 14)
	b.name = q.civ
	b.toggle_mode = true
	b.button_pressed = chosen[p.pid] == q.pid
	var said: Array = [q.civ]
	var h := FM.row([], 8)
	var crest := FM.figure(g._emblem(q.civ), Vector2(36, 42))
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(crest)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.label(q.civ, 14, FM.INK, "strong")
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	var top := FM.row([name], 4)
	if dip.pariah(q.pid):
		top.add_child(FM.icon_rect("broken", 18))
		said.append("A Pariah")
	if g.m.state.offers.any(func(o): return o["from"] == q.pid and o["to"] == p.pid and o["state"] == "open"):
		top.add_child(FM.icon_rect("offer", 20))
		said.append("An offer of theirs waits for your answer")
	for c in _causes(g, p, q, 19):
		top.add_child(c)
		said.append(c.get_meta("said"))
	var spies: int = g.m.rules.spy.agents(p, q.pid)
	if spies > 0:
		var most := int(Content.table("OPERATIONS")["agents_max"])
		top.add_child(Bits.pips("agent", spies, most, "", 16))
		said.append("Your agents there: %d of %d" % [spies, most])
	v.add_child(top)
	var low := FM.row([], 3)
	for r in _relations(g, p, q):
		low.add_child(FM.icon_rect(r[0], 22))
		said.append(r[1])
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(gap)
	low.add_child(Bits.count("vp", str(q.vp), "", FM.INK, 20))
	low.add_child(Bits.count("renown", str(q.renown), "", FM.INK, 20))
	said.append("%d point%s, Renown %d" % [q.vp, "" if q.vp == 1 else "s", q.renown])
	v.add_child(low)
	if war:
		var mine: int = dip.war_score(p.pid, q.pid)
		var theirs: int = dip.war_score(q.pid, p.pid)
		v.add_child(_score(mine, theirs, Vector2(150, 14)))
		said.append("War score: you %d, them %d" % [mine, theirs])
	h.add_child(v)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	b.add_child(h)
	Bits.still(h)
	b.tooltip_text = "\n".join(said)
	var fit := func(): b.custom_minimum_size = Vector2(LIST_W, h.get_combined_minimum_size().y + 12.0)
	h.minimum_size_changed.connect(fit)
	fit.call()
	box.add_child(b)


## War score as a bar with two sides: yours grows leftwards from the middle, theirs rightwards.
static func _score(mine: int, theirs: int, size: Vector2) -> Control:
	var c := Score.new()
	c.mine = mine
	c.theirs = theirs
	c.custom_minimum_size = size
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.tooltip_text = "War score\nYou %d, them %d" % [mine, theirs]
	return c


class Score extends Control:
	var mine := 0
	var theirs := 0

	func _draw() -> void:
		var f := FM.font("strong")
		var mid := roundf(size.x * 0.5)
		var half := mid - 20.0
		var full := float(maxi(10, maxi(mine, theirs)))
		var h := size.y - 4.0
		draw_rect(Rect2(20, 2, half * 2.0, h), FM.SHADE)
		var a := half * mine / full
		var b := half * theirs / full
		draw_rect(Rect2(mid - a, 2, a, h), Color(FM.GREEN, 0.85))
		draw_rect(Rect2(mid, 2, b, h), Color(FM.RED, 0.85))
		FM.Ink.poly(get_canvas_item(), PackedVector2Array([Vector2(20, 2), Vector2(mid + half, 1.6), Vector2(mid + half - 0.3, 2 + h),
			Vector2(20.4, 2.4 + h), Vector2(20, 2)]), FM.INK, 1.1)
		draw_line(Vector2(mid, 0), Vector2(mid, size.y), FM.INK, 1.6)
		var base := size.y * 0.5 + 4.5
		draw_string(f, Vector2(0, base), str(mine), HORIZONTAL_ALIGNMENT_RIGHT, 16, 13, FM.GREEN.darkened(0.25))
		draw_string(f, Vector2(mid + half + 4, base), str(theirs), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FM.RED)


static func _detail(g, box: Control, p: PlayerState, q: PlayerState, tab: String) -> void:
	_head(g, box, p, q)
	_treaties(g, box, p, q)
	_tabs(g, box, p, q, tab)
	match tab:
		"offer":
			Offer.incoming(g, box, p, q)
			Offer.fill(g, box, p, q)
		"dossier":
			_dossier(g, box, p, q)
		_:
			_intrigue(g, box, p, q)


## Their leader and crest, their numbers, how you stand, and the act of war.
static func _head(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var dip = g.m.rules.dip
	var h := FM.row([], 10)
	var face := ArtMap.leader(q.civ)
	if face != null:
		var pic := FM.figure(face, Vector2(58, 70))
		pic.tooltip_text = "%s\nTheir leader" % q.civ
		h.add_child(pic)
	var crest := FM.figure(g._emblem(q.civ), Vector2(48, 56))
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest.tooltip_text = q.civ
	h.add_child(crest)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.title(q.civ, 24)
	name.clip_text = true
	v.add_child(name)
	var nums := FM.row([Bits.count("vp", str(q.vp), "Points\nThey have %d" % q.vp, FM.INK, 26),
		Bits.count("renown", str(q.renown), "Renown\nTheirs is %d" % q.renown, FM.INK, 26), FM.divider(24)], 12)
	for r in _relations(g, p, q):
		var i := FM.icon_rect(r[0], 28)
		i.tooltip_text = "%s\nBetween you and %s" % [r[1], q.civ]
		nums.add_child(i)
	for c in _causes(g, p, q, 27):
		nums.add_child(c)
	if dip.pariah(q.pid):
		var i := FM.icon_rect("broken", 28)
		i.tooltip_text = "Pariah\nThey can sign nothing but peace, and anyone has cause for war on them"
		nums.add_child(i)
	v.add_child(nums)
	if g.m.rules.at_war(p.pid, q.pid):
		v.add_child(_score(dip.war_score(p.pid, q.pid), dip.war_score(q.pid, p.pid), Vector2(220, 16)))
	h.add_child(v)
	_war(g, h, p, q)
	box.add_child(h)


## An act that can't be undone: it asks once more ("Sure?") before the order goes.
static func _confirm(g, icon: String, word: String, cmd: Dictionary, d: Dictionary) -> Button:
	d["danger"] = true
	d["sure"] = true
	d["why"] = _turn(g, "")
	var b := Bits.act(icon, word, func(): g.send(cmd), d)
	g.foresee_cmd(b, cmd)
	return b


## Declare war, or at war take what you occupy.
static func _war(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	if g.m.rules.at_war(p.pid, q.pid):
		for tid in s.occ:
			if s.occ[tid] != p.pid or g.m.rules.owner_of(tid) != q.pid or dip.annex_check(p, tid) != "":
				continue
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 0)
			var b := _confirm(g, "land", "Annex", {"type": "annex", "tid": tid},
				{"pic": _pic(FM.place(s.TTYPE.get(tid, "")), 40), "px": 40, "tip": "Annex\n%s, which you occupy, without their consent" % Words.land(s, tid)})
			b.name = "Annex " + Words.land(s, tid)
			col.add_child(b)
			var cap := FM.caption(Names.place(s.T[tid]["h"]), 12)
			cap.custom_minimum_size.x = 80
			cap.clip_text = true
			col.add_child(cap)
			box.add_child(col)
		return
	var costs: Dictionary = Content.table("DIPLOMACY")["renown"]
	var said: Array = ["Declare war", "On %s" % q.civ]
	var lose := 0
	if dip.grievance(p.pid, q.pid):
		var held: Dictionary = s.grievances.get("%d|%d" % [p.pid, q.pid], {})
		said.append("You have cause for war: %s." % held.get("why", "they are a Pariah"))
		if held.get("spy", false) and not dip.pariah(q.pid):
			said.append("A war over spying can't take land or Honours.")
	else:
		lose += int(costs["unjust"])
		said.append("No cause: %d Renown." % costs["unjust"])
	if _pacted(g, p, q):
		lose += int(costs["break"])
		said.append("Breaks your pacts: %d Renown." % costs["break"])
	var b := _confirm(g, "war", "War", {"type": "declare", "on": q.pid},
		{"tip": "\n".join(said), "price": {"renown": lose} if lose != 0 else {}, "px": 40})
	b.name = "Declare war"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(b)


## Your treaties with them as tiles; theirs with others, those made in the open, as icon and crest.
static func _treaties(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var cost := int(Content.table("DIPLOMACY")["renown"]["break"])
	var tiles: Array = []
	for t in s.treaties:
		if not ([t["a"], t["b"]].has(p.pid) and [t["a"], t["b"]].has(q.pid)) or t["kind"] == "Peace":
			continue
		var left: int = int(t["until"]) - s.turn
		var mine: bool = t["a"] == p.pid
		var giver: PlayerState = p if mine else q
		if t["kind"] == "Spare":
			tiles.append(_promise(g, "raze", giver, null, "",
				"No razing\n%s not to raze while this war lasts." % ("You have promised" if mine else "They have promised")))
			continue
		if t["kind"] == "Embargoed":
			var on: PlayerState = s.players[int(t["data"]["against"])]
			tiles.append(_promise(g, "embargo", giver, on, str(maxi(0, left)),
				"Embargo\n%s an embargo on %s, %d rounds left." % ["You keep" if mine else "They keep", on.civ, maxi(0, left)]))
			continue
		var bond: Dictionary = t["surety"].get(p.pid, {})
		var other: Dictionary = t["surety"].get(q.pid, {})
		var until := "ends at this Upkeep" if left <= 0 else "%d rounds left" % left
		var said := "%s\n%s, %s" % [t["kind"], "public" if t["public"] else "secret", until]
		var icon := FM.icon_rect(TREATY_ICONS.get(t["kind"], "offer"), 40)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not t["public"]:
			Bits.marked(icon, "secret", "", 17)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(FM.label(t["kind"], 13, FM.INK, "strong"))
		var nums := FM.row([Bits.count("timer", str(maxi(0, left)), "", FM.INK, 19)], 6)
		if t["data"].has("against"):
			nums.add_child(FM.figure(g._emblem(s.players[int(t["data"]["against"])].civ), Vector2(20, 22)))
			said += "\nAgainst %s" % s.players[int(t["data"]["against"])].civ
		v.add_child(nums)
		if not other.is_empty():
			said += "\nTheir bond, paid to you if they break it: " + Words.terms(s, other)
			var theirs := Bits.goods(other, false, 17)
			theirs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			theirs.custom_minimum_size.x = 30 * other.size()
			v.add_child(FM.row([FM.icon_rect("broken", 18), theirs], 3))
		if not bond.is_empty():
			said += "\nYour bond, forfeit if you break it: " + Words.terms(s, bond)
		var price := {"renown": cost}
		for k in bond:
			if Words.GOODS.has(k):
				price[k] = -int(bond[k])
		var tip := "Break treaty\n%d Renown, a Broken Seal%s" % [cost, "" if bond.is_empty() else ", forfeit " + Words.terms(s, bond)]
		var break_it := _confirm(g, "broken", "Break", {"type": "break", "treaty": t["id"]},
			{"tip": tip, "price": price, "px": 28, "width": maxf(74.0, 34.0 * price.size())})
		break_it.name = "Break " + t["kind"]
		var h := FM.row([icon, v, break_it], 7)
		Bits.still(v, said)
		v.mouse_filter = Control.MOUSE_FILTER_PASS
		icon.tooltip_text = said
		tiles.append(h)
	# what others have signed in the open
	for t in s.treaties:
		if t["public"] and [t["a"], t["b"]].has(q.pid) and not [t["a"], t["b"]].has(p.pid) and t["kind"] in Content.table("DIPLOMACY")["treaties"]:
			var third: int = t["a"] if t["b"] == q.pid else t["b"]
			var pair := FM.row([FM.icon_rect(TREATY_ICONS.get(t["kind"], "offer"), 26),
				FM.figure(g._emblem(s.players[third].civ), Vector2(28, 32))], 2)
			tiles.append(Bits.still(pair, "%s\nTheirs, signed in the open, with %s" % [t["kind"], s.players[third].civ]))
	if tiles.is_empty():
		return
	box.add_child(Bits.flow(tiles.map(func(c):
		var tile := Bits.tile(c)
		tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return tile), 8))


## A one-sided promise: who keeps it (crest), what (icon), against whom, how long.
static func _promise(g, icon: String, giver: PlayerState, on: PlayerState, left: String, said: String) -> Control:
	var h := FM.row([FM.figure(g._emblem(giver.civ), Vector2(30, 34)), FM.icon_rect(icon, 30)], 3)
	if on != null:
		h.add_child(FM.figure(g._emblem(on.civ), Vector2(30, 34)))
	if left != "":
		h.add_child(Bits.count("timer", left, "", FM.INK, 19))
	return Bits.still(h, said)


## What a fresh Dossier on them shows.
static func _dossier(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	if not _known(g, p, q):
		return
	var cards: Array = []
	for c in q.hand:
		var name: String = Words.card(s, g.m.rules, c)
		cards.append(_chip([FM.icon_rect("card", 20), FM.label(name, 13)], name + "\nIn their hand"))
	if cards.is_empty():
		cards.append(Bits.count("card", "0", "Their hand\nIt is empty"))
	box.add_child(Bits.flow(cards, 4))
	var ledger: Dictionary = g.m.rules.ledger(q)
	var stores := FM.row([], 16)
	for k in Words.GOODS:
		var have: int = int(q.gold if k == "gold" else q.stock.get(k, 0.0))
		var sure: int = ledger[k]["sure"]
		var one := FM.row([FM.icon_rect(Bits.Box.GOODS.get(k, k), 24), FM.label(str(have), 17, FM.INK, "strong"),
			FM.label("%+d" % sure, 13, FM.RED if sure < 0 else (FM.GREEN if sure > 0 else FM.INK_SOFT), "strong")], 3)
		stores.add_child(Bits.still(one, "%s\n%d in their store, %+d a round" % [Words.goods_name(k), have, sure]))
	box.add_child(stores)
	var rest: Array = []
	for t in s.treaties:
		if not t["public"] and [t["a"], t["b"]].has(q.pid) and t["kind"] != "Peace":
			var third: PlayerState = s.players[t["a"] if t["b"] == q.pid else t["b"]]
			var icon := Bits.marked(FM.icon_rect(TREATY_ICONS.get(t["kind"], "offer"), 28), "secret", "", 14)
			rest.append(_chip([icon, FM.figure(g._emblem(third.civ), Vector2(28, 32))], "Secret treaty\n%s with %s" % [t["kind"], third.civ]))
	var sent: Array = []
	for o in s.offers:
		if o["from"] == q.pid and o["round"] == s.turn and not sent.has(s.players[o["to"]].civ):
			sent.append(s.players[o["to"]].civ)
	var out: Array = [FM.icon_rect("offer", 28)]
	for civ in sent:
		out.append(FM.figure(g._emblem(civ), Vector2(28, 32)))
	if sent.is_empty():
		out.append(FM.label("0", 16, FM.INK_SOFT, "strong"))
	rest.append(_chip(out, "Offers sent\nBy them this round, to: " + (", ".join(sent) if not sent.is_empty() else "none")))
	box.add_child(Bits.flow(rest, 6))


static func _chip(items: Array, tip: String) -> Control:
	var tile := Bits.tile(FM.row(items, 4))
	tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return Bits.still(tile, tip)


# ------------------------------------------------------------------ intrigue
## The card in hand that can do this: the operation's own, else a Spymaster.
static func _card_for(p: PlayerState, op: String) -> String:
	for c in (["C:Spymaster"] if op == "" else ["C:" + op, "C:Spymaster"]):
		if p.hand.has(c):
			return c
	return ""


## Why this can't be played now ("" if it can), the card it takes and the order it sends.
static func _order(g, p: PlayerState, op: String, arg: Dictionary) -> Dictionary:
	var card := _card_for(p, op)
	var why := ""
	if card == "":
		why = "Needs a %sSpymaster card in hand" % ("" if op == "" else op + " or ")
	else:
		why = g.m.rules.check_play(p, card, "card", arg)["why"]
	return {"card": card, "why": _turn(g, why), "cmd": {"type": "play", "card": card, "action": "card", "arg": arg}}


static func _run(g, p: PlayerState, o: Dictionary, icon: String, word: String, name: String, tip: String, shut := "") -> Button:
	var card: String = o["card"]
	var d := {"why": shut if shut != "" else o["why"], "tip": tip + ("\nPlays your %s card." % card.substr(2) if card != "" else ""), "px": 36, "sure": true}
	if card != "":
		d["cost"] = g.m.rules.card_cost(p, card, "card")
	var b := Bits.act(icon, word, func(): g.send(o["cmd"]), d)
	b.name = name
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if card != "":
		g.foresee_cmd(b, o["cmd"])
	return b


static func _column(items: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	for i in items:
		v.add_child(i)
	return v


static func _intrigue(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var spy = g.m.rules.spy
	var rules: Dictionary = Content.table("OPERATIONS")
	var here: int = spy.agents(p, q.pid)
	var most := int(rules["agents_max"])
	var key := "%d>%d" % [p.pid, q.pid]
	if not spying.has(key):
		spying[key] = {"tid": "", "what": "gold"}
	var aim: Dictionary = spying[key]
	if aim["tid"] != "" and g.m.rules.owner_of(aim["tid"]) != q.pid:
		aim["tid"] = ""

	var place := _order(g, p, "", {"pid": q.pid})
	var pips := Bits.pips("agent", here, most, "Your agents there\n%d of %d" % [here, most], 22)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mine := _column([_run(g, p, place, "agent", "Place", "Place an agent", "Place an agent\nIn their lands."), pips])

	var cards: Array = []
	var aimed: Array = []       # the operations that strike a territory
	var whys: Array = []
	for op in rules["ops"]:
		var arg := {"pid": q.pid, "op": op}
		if op == "Steal":
			arg["what"] = aim["what"]
		var on_land: bool = rules["ops"][op] == "territory"
		var shut := ""
		if on_land:
			if aim["tid"] == "":
				shut = "Choose a territory first"
			else:
				arg["tid"] = aim["tid"]
		var o := _order(g, p, op, arg)
		var icon: String = op.to_lower() if FM.icon(op.to_lower()) != null else "agent"
		var parts: Array = [_run(g, p, o, icon, op, "Run " + op, op + "\n" + g._card_body("C:" + op), shut)]
		if shut == "":
			whys.append(o["why"])
			var odds: Dictionary = spy.odds(p, op, arg)
			var bar := Bits.odds(odds["success"], odds["quiet"], odds["exposed"], Vector2(104 if on_land else 132, 18))
			bar.tooltip_text = "Odds\n%d%% success\n%d%% quiet failure\n%d%% your agent is exposed" % [
				roundi(100 * odds["success"]), roundi(100 * odds["quiet"]), roundi(100 * odds["exposed"])]
			bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			parts.append(bar)
		if op == "Steal":
			var picks: HFlowContainer = Bits.pick(Words.GOODS.map(func(k): return [k, Bits.Box.GOODS.get(k, k), Words.goods_name(k)]),
				aim["what"], func(k):
					aim["what"] = k
					g.refresh(), 22)
			picks.custom_minimum_size.x = 5 * 36 + 4 * 4
			picks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			for b in picks.get_children():
				b.name = "steal " + b.name
			parts.append(picks)
		var col := _column(parts)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(aimed if on_land else cards).append(col)

	var row := FM.row([], 6)
	var own := Bits.tile(mine)
	own.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(own)
	for c in cards:
		row.add_child(Bits.tile(c))
	if not aimed.is_empty():
		var shared := _column([_target(g, q, aim)])
		var both := FM.row(aimed, 6)
		shared.add_child(both)
		row.add_child(Bits.tile(shared))
	box.add_child(row)

	if not whys.is_empty() and whys[0] != "" and whys.all(func(w): return w == whys[0]):
		var text: String = "Place an agent first" if here == 0 and whys[0] != "Not your turn" else whys[0]
		var line := FM.row([FM.icon_rect("agent" if here == 0 else "locked", 20), FM.italic(text, 13)], 6)
		box.add_child(Bits.still(line, "Why they are shut\n" + whys[0]))


## The territory Sabotage and Incite strike at: its picture and name, chosen on the map.
static func _target(g, q: PlayerState, aim: Dictionary) -> Control:
	var s: GameState = g.m.state
	var tid: String = aim["tid"]
	var b := FM.button("", func():
		g.pick_place("Click one of their territories", func(t): return g.m.rules.owner_of(t) == q.pid, func(t):
			Offer.keep = true
			aim["tid"] = t
			g._open_menu("Nations")), "btn", 13)
	b.name = "Choose territory"
	var pic := FM.icon_rect("pin", 26)
	if tid != "":
		pic.texture = FM.place(s.TTYPE.get(tid, ""))
	var h := FM.row([pic], 5)
	if tid != "":
		var l := FM.label(Names.place(s.T[tid]["h"]), 14, FM.INK, "strong")
		h.add_child(l)
		h.add_child(FM.icon_rect("pin", 18))
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	b.add_child(h)
	Bits.still(h)
	b.tooltip_text = "Target\nWhere Sabotage and Incite strike: %s\nClick to choose on the map." % ("nowhere yet" if tid == "" else Words.land(s, tid))
	b.custom_minimum_size = Vector2(maxf(90.0, h.get_combined_minimum_size().x + 16.0), 36)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b
