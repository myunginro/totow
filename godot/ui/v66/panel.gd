## V6.6: the one panel on the right, no tabs: a region (with its territories opening in place), an army or a link. It
## shows what e.look says about it, and unknown rows stay blank. Orders offered here carry their price and what they
## change, out of e.cards.check(). context/V66_DESIGN.md, section 18.
extends PanelContainer

const Kit := preload("res://ui/v66/kit.gd")
const Bits := preload("res://ui/bits.gd")
const Feel := preload("res://ui/feel.gd")
const Names := preload("res://ui/names.gd")
const RegionMap := preload("res://ui/region_map.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const WIDE := 380.0
## card effect -> the event the estates answer to
const EVENTS := {"plant": "plant_built", "shift": "second_shift", "mobilise": "mobilised", "amnesty": "amnesty",
	"survey": "survey", "restore": "wonder", "seal": "circle_sealed", "policy": "policy"}
const WHAT := {"power": "Power House", "machine": "Machine Works", "arsenal": "Arsenal"}
const ROMAN := ["0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const STAGES := ["Unclaimed", "Claimed", "Secured", "Integrated"]
const JOBS := [["deposits", "land", "working the deposits"], ["plants", "works", "working the plants"],
	["soldiers", "infantry", "under arms"], ["free", "people", "free, 1 Works each"]]
const STATES := {"working": ["●", "Working", "3f6b2a"], "idle": ["⚠", "Idle", "b4453a"], "damaged": ["✗", "Damaged", "b4453a"],
	"occupied": ["▨", "Occupied", "b4453a"], "empty": ["+", "Free slot", "3f5f86"]}
const LINK_WORD := {"track": "Track", "barge": "Barge line", "road": "Road", "sea": "Sea lane", "rail": "Rail"}

var t                             # ui/v66/table.gd
var scroll: ScrollContainer
var body: VBoxContainer
var open_tid := ""                # the territory row that stands open
var could_open := false
var _shown := ""                  # what the panel was last filled with, to keep the place in the scroll
var _quotes := {}                 # "card|at" -> e.cards.check(), which copies the whole state: asked once per place
var _targets := {}                # card -> e.cards.targets()
var _asked_at := 0                # the state those were asked of


func _init(table = null) -> void:
	t = table


func _ready() -> void:
	name = "Panel66"
	theme = FM.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_theme_stylebox_override("panel", FM.box("panel_single", 12, 12))
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_preset(PRESET_RIGHT_WIDE)
	offset_left = -WIDE - 8
	offset_right = -8
	offset_top = 96             # under the store
	offset_bottom = -96         # over the seal button
	grow_horizontal = GROW_DIRECTION_BEGIN
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	hide()
	refresh()


func refresh() -> void:
	if body == null or t == null or t.m == null or t.e == null or t.look == null:
		return
	var kind := String(t.sel.get("kind", ""))
	var id: Variant = t.sel.get("id", "")
	var sig := "%s|%s" % [kind, id]
	var at := scroll.scroll_vertical if sig == _shown else 0
	if sig != _shown:
		open_tid = String(id) if kind == "site" else ""
	_shown = sig
	_forget_old()
	Kit.clear(body)
	var made := false
	match kind:
		"region":
			made = _region(String(id))
		"site":
			var site: Dictionary = t.look.site(t.me, String(id))
			made = not site.is_empty() and _region(String(site.get("rn", "")))
		"army":
			made = _army(int(id))
		"link":
			made = _link(String(id))
	visible = made
	if made:
		(func(): scroll.scroll_vertical = at).call_deferred()


## Quotes hold until something changes that they hang on: an order, a deal, the hand or the store.
func _forget_old() -> void:
	var p: PlayerState = t.e.s.players[t.me]
	var rules = t.m.get("rules")
	var now := hash([t.e.s.get_instance_id(), t.e.s.turn, t.me, rules.plan_log.size() if rules != null else 0, p.hand, p.upgrades,
		p.gold, p.works, p.stock, t.e.s.v66.get("nations", [{}])[t.me].get("orders", [])])
	if now != _asked_at:
		_asked_at = now
		_quotes.clear()
		_targets.clear()


func _quote(card: String, at: Dictionary) -> Dictionary:
	var key := "%s|%s" % [card, at]
	if not _quotes.has(key):
		_quotes[key] = t.e.cards.check(t.e.s.players[t.me], card, at)
	return _quotes[key]


func _again() -> void:
	refresh.call_deferred()


## An icon with a number or a few words, the sentence on hover.
func _pair(icon: String, text: String, tip: String, tint := FM.INK, px := 18) -> Control:
	var h := FM.row([Kit.icon(icon, px)], 3)
	if text != "":
		h.add_child(FM.label(text, 13, tint, "strong"))
	return Bits.still(h, tip)


## What the next stage waits for: the rounds, or the first thing missing.
func _next(r: Dictionary) -> Control:
	var said := String(r["next"])
	var need: Array = r.get("need", [])
	var tip := "Next stage\n%s%s" % [said, "" if need.is_empty() else "\n" + "\n".join(need)]
	var row: Control
	if said.begins_with("Seen") or said.begins_with("Known") or said.begins_with("Only"):
		row = _pair("fog", str(int(r.get("round_seen", 0))) if said.begins_with("Seen") else "", said)
	elif need.is_empty() or said.begins_with("Integrates in"):
		var rounds := said.to_int() if said.begins_with("Integrates in") else 1
		row = FM.row([FM.icon_rect("claim", 18), _pair("timer", str(rounds), tip)], 4)
		Bits.still(row, tip)
	else:
		var first := String(need[0])
		row = _pair("claim", first if first.split(" ").size() <= 4 else "", tip, FM.INK_SOFT)
	row.name = "Next"
	return row


# ------------------------------------------------------------------ region
func _region(rn: String) -> bool:
	if rn == "":
		return false
	var know: int = t.look.know(t.me, rn)
	var r: Dictionary = t.look.region(t.me, rn) if know > 0 else {}
	if r.is_empty():
		_head("Unexplored land", "Nothing is known of it.")
		return true
	var npc := String(r.get("npc", ""))
	var owner := int(r.get("owner", -1))
	var own: bool = owner == t.me and npc == ""
	var stage := int(r.get("stage", -1))

	var title := Kit.said(String(r.get("name", Names.place(rn))), 22, FM.INK, "title")
	title.name = "Name"
	var top := FM.row([title], 6)
	if _known(r, "prize"):
		var prize := FM.icon_rect("vp", 22)
		prize.tooltip_text = "Prize: %s" % r["prize"]
		top.add_child(prize)
	body.add_child(top)
	var ring := Ring.new()
	ring.parts = maxi(0, stage)
	ring.custom_minimum_size = Vector2(18, 18)
	var what := "%s · %s" % [r.get("identity", "—"), r.get("stage_name", STAGES[stage] if stage >= 0 else "—")]
	var kind_row := FM.row([FM.icon_rect(String(r.get("icon", "land")), 20), FM.label(what, 14, FM.INK, "strong"), ring], 6)
	Bits.still(kind_row, "Stage: %s, %d of 3." % [r.get("stage_name", "—"), maxi(0, stage)])
	body.add_child(kind_row)
	if not own:
		var who := FM.row([Kit.said(String(r.get("who", npc)), 14, FM.INK_SOFT, "italic")], 6)
		var round_seen := int(r.get("round_seen", -1))
		if round_seen >= 0 and know < 3 and not String(r.get("next", "")).begins_with("Seen"):
			var seen := _pair("timer", str(round_seen) if round_seen > 0 else "0",
				"Last seen round %d." % round_seen if round_seen > 0 else "Known from before the first round.")
			seen.name = "Seen"
			who.add_child(seen)
		body.add_child(who)
	if _known(r, "next") and String(r["next"]) != String(r.get("stage_name", "")):
		body.add_child(_next(r))
	_alerts(r)
	_hand_fits(rn, r)
	_magic(r)
	if npc != "":
		_independent(r)
	_occupation(rn, r)
	body.add_child(FM.rule())
	_people(r, own)
	_balance(r, own)
	if own:
		_region_orders(rn, r)
	if t.e.s.regions.has(rn):
		_map(rn, r, owner)
	var sites: Array = r.get("sites", [])
	for i in sites.size():
		_site_row(rn, i, sites[i], own)
	_links(rn, r)
	_could(r)
	return true


func _known(d: Dictionary, k: String) -> bool:
	var v: Variant = d.get(k)
	if v == null:
		return false
	if v is String or v is Array or v is Dictionary:
		return not v.is_empty()
	return int(v) >= 0


func _head(title: String, line: String) -> void:
	var l := Kit.said(title, 22, FM.INK, "title")
	l.tooltip_text = line
	l.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(l)


func _alerts(r: Dictionary) -> void:
	var a: Dictionary = r.get("alert", {})
	if a.is_empty():
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var quiet: bool = a.get("quiet", false)
	var full := String(a.get("words", a.get("short", "")))
	var brief := full
	if brief.split(" ").size() > 5:
		brief = String(a.get("short", "")) if String(a.get("short", "")) != "" else brief.get_slice(".", 0)
	var words := Kit.said(brief, 14, FM.INK if quiet else FM.RED, "body" if quiet else "strong")
	words.name = "Alert"
	var top := FM.row([FM.icon_rect(String(a.get("icon", "alerts")), 24), words], 6)
	Bits.still(top, full)
	v.add_child(top)
	var fixes := HFlowContainer.new()
	fixes.add_theme_constant_override("h_separation", 5)
	var list = a.get("fix", [])
	for f in (list if list is Array else [list]):
		var b := _fix(f)
		if b != null:
			fixes.add_child(b)
	if fixes.get_child_count() > 0:
		v.add_child(fixes)
	body.add_child(Bits.tile(v))
	var rest: Array = r.get("alerts", []).filter(func(x): return x.get("words", "") != a.get("words", ""))
	if not rest.is_empty():
		var row := FM.row([], 6)
		row.name = "Also"
		for x in rest:
			var mark := FM.icon_rect(String(x.get("icon", "alerts")), 20)
			mark.tooltip_text = String(x.get("words", ""))
			mark.mouse_filter = MOUSE_FILTER_PASS
			row.add_child(mark)
		body.add_child(row)


## One way out of a trouble: a command to send, a lens to look through, or a card to place.
func _fix(f: Dictionary) -> Button:
	var label := String(f.get("label", ""))
	if label == "":
		return null
	var b: Button
	if f.has("cmd"):
		b = Kit.button(label, "", "%s\nAn order: undone from its seal." % label, func(): t.send(f["cmd"]), 13)
		b.disabled = not t.my_turn()
	elif f.has("card"):
		var how := String(f.get("how", "card"))
		var tail := "Place %s on the map." % Kit.name_of_card(f["card"]) if how == "card" else "Turns %s face down." % Kit.name_of_card(f["card"])
		b = Kit.button(label, "card", "%s\n%s" % [label, tail], func(): t.pick_place(f["card"], how), 13)
		b.disabled = not t.my_turn()
	elif f.has("lens"):
		b = Kit.button(label, "", "%s\nShows it on the map." % label, func(): t.set_lens(f["lens"]), 13)
	else:
		return null
	b.name = "Fix " + label
	return Kit.compact(b, 8, 3)


func _independent(r: Dictionary) -> void:
	var v := VBoxContainer.new()
	v.name = "Independent"
	v.add_theme_constant_override("separation", 2)
	var infl: Variant = r.get("influence")
	if infl is Array:
		infl = infl[t.me] if t.me < infl.size() else null
	var trade := FM.row([], 12)
	for x in [["Wants", r.get("want", "")], ["Offers", r.get("offer", "")]]:
		var good := str(x[1])
		var word := Kit.word(good) if good != "" else "—"
		var line := FM.row([FM.label(x[0], 13, FM.INK_SOFT)], 3)
		line.name = x[0]
		line.add_child(Kit.icon(Kit.good_name(good), 18) if Kit.ICON.has(good) else FM.label(word, 13))
		trade.add_child(Bits.still(line, "%s: %s" % [x[0], word]))
	if r.has("budget"):
		trade.add_child(_pair("gold", str(int(r["budget"])), "Has %d Gold to spend" % int(r["budget"])))
	v.add_child(trade)
	var pips: Control
	if infl == null:
		pips = _pair("favour", "—", "Influence unknown")
	else:
		pips = Bits.pips("favour", int(infl), 3,
			"Influence %d/3. At 3, and more than anyone else, they become your Protectorate." % int(infl), 18)
	trade.add_child(pips)
	body.add_child(Bits.tile(v))


func _occupation(rn: String, r: Dictionary) -> void:
	var occ: Dictionary = r.get("occupied", {})
	if occ.is_empty():
		return
	var mine: bool = occ.values().has(t.me)
	var said := "%d of its territories are %s." % [occ.size(), "held by your troops" if mine else "occupied"]
	var held := _pair("occupied", str(occ.size()), said, FM.RED, 22)
	held.name = "Occupied"
	body.add_child(held)
	if not mine:
		return
	var how := String(r.get("occupy", ""))
	var row := FM.row([], 6)
	for x in [["requisition", "Requisition", "Take half its goods. It will join you one mood step lower."],
			["administer", "Administer", "Take nothing. Its mood holds and integration is one Upkeep shorter."]]:
		var id: String = x[0]
		var b := Kit.button(x[1], "", "%s\n%s" % [x[1], x[2]], func(): t.send({"type": "occupy", "rn": rn, "how": id}), 14)
		b.name = x[1]
		b.disabled = not t.my_turn()
		row.add_child(Kit.compact(b, 10, 4, how == id))
	body.add_child(row)


func _people(r: Dictionary, own: bool) -> void:
	var row := FM.row([Bits.still(FM.row([FM.icon_rect("people", 20)]), "People\nHow many live here, and how many there is room for.")], 8)
	row.name = "People"
	var people := int(r.get("people", -1))
	var room := int(r.get("room", -1))
	row.add_child(FM.label("—", 14, FM.INK_SOFT) if people < 0 else
		FM.label("%d/%d" % [people, room] if room >= 0 else str(people), 14, FM.INK, "strong"))
	if _known(r, "mood"):
		var causes: Array = []
		for w in r.get("why", []):
			causes.append("%s %s" % [Kit.signed(int(w[1])), w[0]])
		var mood := String(r.get("mood_name", ""))
		var said := "%s\n%s" % [mood, "\n".join(causes) if not causes.is_empty() else "Nothing is moving it."]
		row.add_child(Bits.morale(int(r["mood"]), said, 22))
	body.add_child(row)
	if people < 0:
		return
	# one figure for each person, grouped by the work they do; hollow ones are room to spare
	var jobs: Dictionary = r.get("jobs", {})
	var figures := HFlowContainer.new()
	figures.add_theme_constant_override("h_separation", 10)
	var placed := 0
	for j in JOBS:
		var n := int(jobs.get(j[0], 0))
		if n <= 0:
			continue
		placed += n
		var group := FM.row([], -5)
		for i in n:
			group.add_child(FM.icon_rect("person", 20))
		var job := FM.icon_rect(j[1], 16)
		job.remove_meta("icon")      # here it is a kind of work, which the group's own tip says
		job.size_flags_vertical = SIZE_SHRINK_END
		group.add_child(job)
		Bits.still(group, "%d %s" % [n, j[2]])
		figures.add_child(group)
	var spare := maxi(0, room - people) if room >= 0 else 0
	if people - placed > 0 or spare > 0:
		var group := FM.row([], -5)
		for i in maxi(0, people - placed):
			group.add_child(FM.icon_rect("person", 20))
		for i in spare:
			group.add_child(FM.icon_rect("person_none", 20))
		Bits.still(group, "Room for %d more" % spare if spare > 0 else "%d people" % (people - placed))
		figures.add_child(group)
	if figures.get_child_count() > 0 and (own or not jobs.is_empty()):
		body.add_child(figures)


func _balance(r: Dictionary, own: bool) -> void:
	var net: Dictionary = r.get("net", {})
	var out := {}
	var into := {}
	for g in net:
		if int(net[g]) > 0:
			out[g] = int(net[g])
		elif int(net[g]) < 0:
			into[g] = -int(net[g])
	var rows := [["Makes", r.get("makes", {})], ["Needs", r.get("needs", {})]]
	if not out.is_empty():
		rows.append(["Sends out", out])
	if not into.is_empty():
		rows.append(["Takes in", into])
	for x in rows:
		var label := FM.label(x[0], 14, FM.INK, "strong")
		label.custom_minimum_size.x = 76
		var row := FM.row([label], 6)
		row.name = x[0]
		var goods: Dictionary = x[1]
		if goods.is_empty():
			row.add_child(FM.label("nothing" if own else "—", 14, FM.INK_SOFT))
		else:
			row.add_child(Kit.amounts(goods))
		body.add_child(row)


func _region_orders(rn: String, r: Dictionary) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	var favoured: bool = r.get("favoured", false)
	var first := Kit.button("Priority" + (" ✓" if favoured else ""), "people", "Priority region\nNew people come here first.",
		func(): t.send({"type": "favour", "rn": rn}), 13)
	first.name = "Favour"
	first.disabled = not t.my_turn()
	row.add_child(Kit.compact(first, 8, 3, favoured))
	if int(r.get("stage", -1)) == 1:
		var drop := Kit.button("Give up claim", "", "Give up the claim\nThe land goes back to no one.", func(): pass, 13)
		drop.pressed.connect(func():
			if Bits.asked(drop):
				t.send({"type": "drop_claim", "rn": rn}))
		drop.name = "DropClaim"
		drop.disabled = not t.my_turn()
		row.add_child(Kit.compact(drop, 8, 3))
	for p in r.get("projects", []):
		var line := FM.row([FM.icon_rect("plans", 18), FM.label(_project_name(p), 13),
			FM.icon_rect("works", 16), FM.label(str(int(p.get("left", 0))), 13, FM.INK, "strong")], 4)
		Bits.still(line, "%s: %d Works left\nA project, paid from Works at each Upkeep." % [_project_name(p), int(p.get("left", 0))])
		row.add_child(line)
		if p.has("id"):
			var go := Kit.button("First", "", "Build this first\nWorks go to it before other projects.",
				func(): t.send({"type": "project_first", "id": p["id"]}), 13)
			go.name = "First"
			go.disabled = not t.my_turn()
			row.add_child(Kit.compact(go, 6, 1))
	body.add_child(row)


func _project_name(p: Dictionary) -> String:
	for k in ["name", "what", "card"]:
		if String(p.get(k, "")) != "":
			return Kit.name_of_card(String(p[k])).capitalize()
	return "Project"


func _map(rn: String, r: Dictionary, owner: int) -> void:
	var map := Patch.new()
	map.name = "RegionMap"
	var sites: Array = r.get("sites", [])
	for i in sites.size():
		var tid := String(sites[i].get("tid", ""))
		map.sites[tid] = sites[i]
		map.numerals[tid] = ROMAN[mini(i + 1, ROMAN.size() - 1)]
	var flow = null
	var map3d = t.get("map3d")
	if map3d != null and map3d.ink:
		flow = map3d.flow
	map.chosen = open_tid
	map.setup(t.e.s, rn, t.e.s.players[owner].color.lightened(0.32) if owner >= 0 else Color("#d9cfae"), flow)
	map.custom_minimum_size = Vector2(0, 150)
	map.chosen_patch.connect(_open)
	body.add_child(map)


## "II of III", or what is known of it, or "" for a level not seen.
func _levels(s: Dictionary) -> String:
	var level := int(s.get("level", -1))
	var limit := int(s.get("limit", -1))
	if level < 0:
		return ""
	return ROMAN[level] + (" of " + ROMAN[limit] if limit >= 0 else "")


func _open(tid: String) -> void:
	open_tid = "" if open_tid == tid else tid
	_again()


func _site_row(rn: String, i: int, s: Dictionary, own: bool) -> void:
	var tid := String(s.get("tid", ""))
	var state := String(s.get("state", ""))
	var mark: Array = STATES.get(state, ["", "", "55504b"])
	var b := Button.new()
	b.name = "Site " + tid
	Feel.wire_button(b)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var about: Array = [s.get("name", tid)]
	if STATES.has(state):
		about.append(STATES[state][1] + ("" if String(s.get("why", "")) == "" else ": " + String(s["why"])))
	if String(s.get("good", "")) != "" and _levels(s) != "":
		about.append("%s, level %s" % [Kit.word(String(s["good"])), _levels(s)])
	about.append("Click to close." if open_tid == tid else "Click for what it takes, gives and allows.")
	b.tooltip_text = "\n".join(about)
	b.pressed.connect(_open.bind(tid))
	var row := FM.row([], 5)
	row.add_child(FM.label("%s" % ROMAN[mini(i + 1, ROMAN.size() - 1)], 13, FM.INK_SOFT, "strong"))
	var nm := FM.label(String(s.get("name", tid)), 14, FM.INK, "strong")
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(nm)
	var good := String(s.get("good", ""))
	var builds: Array = s.get("builds", [])
	if good != "":
		row.add_child(Kit.icon(Kit.good_name(good) if Kit.ICON.has(good) else "land", 18))
		var reach := _levels(s).replace(" of ", "/")
		if reach != "":
			row.add_child(FM.label(reach, 13))
	elif not builds.is_empty():
		row.add_child(FM.label(String(builds[0].get("name", builds[0].get("id", ""))), 13))
	elif _known(s, "place"):
		row.add_child(FM.label(String(s["place"]), 13))
	if state != "":
		row.add_child(FM.label("%s %s" % [mark[0], mark[1] if not state in ["working", "empty"] else ""], 13, Color(mark[2]), "strong"))
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	Bits.still(row)
	b.add_child(row)
	b.custom_minimum_size = Vector2(0, 30)
	body.add_child(Kit.compact(b, 8, 3, open_tid == tid))
	if open_tid == tid:
		_site_open(rn, s, own)


func _site_open(rn: String, s: Dictionary, own: bool) -> void:
	var tid := String(s.get("tid", ""))
	var v := VBoxContainer.new()
	v.name = "Open " + tid
	v.add_theme_constant_override("separation", 3)
	v.add_child(_site_head(s))
	for build in s.get("builds", []):
		var head := "%s%s" % [build.get("name", build.get("id", "")), " II" if int(build.get("level", 1)) > 1 else ""]
		if String(build.get("state", "ok")) != "ok":
			head += " (%s%s)" % [build["state"], "" if String(build.get("why", "")) == "" else ": " + String(build["why"])]
		v.add_child(Kit.said(head, 13, FM.INK, "strong"))
		var takes: Dictionary = build.get("takes", {})
		var makes: Dictionary = build.get("makes", {})
		if not takes.is_empty() or not makes.is_empty() or int(build.get("staff", 0)) > 0:
			var row := FM.row([], 5)
			for g in [takes, makes]:
				if g == makes and not takes.is_empty() and not makes.is_empty():
					row.add_child(FM.label("→", 14))
				if not g.is_empty():
					var box := Kit.amounts(g, false, 16, 13)
					box.size_flags_horizontal = SIZE_FILL
					box.custom_minimum_size.x = g.size() * 36
					row.add_child(box)
			if int(build.get("staff", 0)) > 0:
				row.add_child(Bits.still(FM.row([FM.icon_rect("person", 18), FM.label(str(int(build["staff"])), 13)], 1),
					"%d people work it" % int(build["staff"])))
			v.add_child(row)
	var project: Dictionary = s.get("project", {})
	if not project.is_empty():
		var row := FM.row([FM.icon_rect("plans", 18), FM.label(_project_name(project), 13),
			FM.meter(float(project.get("done", 0.0)), 1.0, FM.SLATE, Vector2(90, 10))], 5)
		if int(project.get("left", -1)) >= 0:
			row.add_child(FM.icon_rect("works", 16))
			row.add_child(FM.label(str(int(project["left"])), 13, FM.INK, "strong"))
		v.add_child(Bits.still(row, "Building site: Works still to pay."))
	var orders: Array = _orders_at(rn, tid, "") if t.my_turn() else []
	for o in _orders(orders):
		v.add_child(o)
	# without a button to show for them, the names of the cards that could go here
	if orders.is_empty() and not s.get("can", []).is_empty():
		var can: Array = s["can"].map(func(name_):
			return _pair("card", String(name_), "A card that could go here: %s" % name_, FM.INK_SOFT))
		v.add_child(Bits.flow(can, 8))
	body.add_child(Bits.tile(v, true))


## The territory at a glance: how it does, what it gives, how far its deposit goes, and its building places.
func _site_head(s: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.name = "Head"
	row.add_theme_constant_override("h_separation", 12)
	var ground := " · ".join([String(s.get("ground", "")), String(s.get("place", ""))].filter(func(x): return x != ""))
	var state := String(s.get("state", ""))
	var good := String(s.get("good", "")) if _known(s, "good") else ""
	if STATES.has(state) and (state != "empty" or int(s.get("slots", -1)) <= 0):      # the open places say it
		var why := String(s.get("why", ""))
		var trouble := not state in ["working", "empty"]
		var said: String = STATES[state][0]
		if trouble:
			said += " " + (why if why != "" and why.split(" ").size() <= 4 else STATES[state][1])
		var mark := FM.label("✓" if state == "working" else said, 14, Color(STATES[state][2]), "strong")
		row.add_child(Bits.still(FM.row([mark]), "\n".join([STATES[state][1], why, ground].filter(func(x): return x != ""))))
	var gives: Dictionary = s.get("gives", {})
	var shown := gives if not gives.is_empty() else ({good: 0} if good != "" else {})
	for g in shown:
		var n := int(shown[g])
		row.add_child(_pair(Kit.good_name(g) if Kit.ICON.has(g) else "land", str(n) if n != 0 else "",
			"Gives %d %s" % [n, Kit.word(g)] if n != 0 else Kit.word(g)))
	var reach := _levels(s)
	if good != "" and reach != "":
		var l := FM.row([FM.label(reach.replace(" of ", "/"), 14, FM.INK, "strong")])
		row.add_child(Bits.still(l, "%s, level %s" % [Kit.word(good), reach]))
	var slots := int(s.get("slots", -1))
	var free := int(s.get("free", -1))
	if slots > 0 and free >= 0:
		var pips := Bits.pips("house", free, slots, "%d of %d building slots free" % [free, slots], 18)
		pips.name = "Slots"
		row.add_child(pips)
	return row


# ------------------------------------------------------------------ cards that fit
## The cards in hand that can be aimed here, each with its targets: at a territory, a link, or anywhere in a region.
func _fitting(rn: String, tid: String, link: String) -> Array:
	var out: Array = []
	if t.e.cards == null:
		return out
	var p: PlayerState = t.e.s.players[t.me]
	var tids: Array = t.e.s.regions.get(rn, {}).get("terr", {}).keys()
	var seen := {}
	for card in p.hand:
		if seen.has(card):
			continue
		seen[card] = true
		var all: Array = []
		if t.e.cards.has_method("targets"):
			if not _targets.has(card):
				var found: Array = t.e.cards.targets(p, card)
				_targets[card] = t.look.known_targets(card, found) if t.look.has_method("known_targets") else found
			all = _targets[card]
		else:
			match String(t.e.cards.data(card).get("target", "")):
				"tid":
					all = [{"tid": tid}] if tid != "" else tids.map(func(x): return {"tid": x})
				"rn":
					all = [{"rn": rn}]
				"rns":
					all = [{"rns": [rn]}]
				"link":
					all = [{"link": link}]
		var here: Array = all.filter(func(at):
			if tid != "":
				return at.get("tid", "") == tid
			if link != "":
				return at.get("link", "") == link or at.get("links", []).has(link)
			return at.get("rn", "") == rn or at.get("rns", []).has(rn) or tids.has(at.get("tid", "")) \
				or String(at.get("link", "")).split("|").has(rn))
		if not here.is_empty():
			out.append({"card": card, "ats": here})
	return out


func _orders_at(rn: String, tid: String, link: String) -> Array:
	var out: Array = []
	for f in _fitting(rn, tid, link):
		for at in f["ats"]:
			out.append({"card": f["card"], "at": at, "check": _quote(f["card"], at)})
	return out


## The orders a place takes, one row a card. A card with one way to be played is a button with its cost and what comes of
## it; one with several is a button that opens the popup of picture cards for this place.
func _orders(list: Array) -> Array:
	var cards: Array = []
	var by := {}
	for o in list:
		if not by.has(o["card"]):
			by[o["card"]] = []
			cards.append(o["card"])
		by[o["card"]].append(o)
	return cards.map(func(c): return _order(c, by[c]))


func _order(card: String, ways: Array) -> Control:
	var at: Dictionary = ways[0]["at"]
	var many := ways.size() > 1
	var word := Kit.name_of_card(card)
	var named := func(a: Dictionary) -> String:
		for k in ["what", "unit", "good"]:
			if String(a.get(k, "")) != "":
				return String(WHAT.get(a[k], String(a[k]).capitalize()))
		return ""
	if not many and named.call(at) != "":
		word += ": " + String(named.call(at))
	var open: Array = ways.filter(func(o): return String(o["check"].get("why", "")) == "")
	var c: Dictionary = (open[0] if not open.is_empty() else ways[0])["check"]
	var why := "" if not open.is_empty() else String(c.get("why", ""))
	var about := why
	if about == "":
		about = "Play it here. Undone from its seal."
		if many:
			var names: Array = ways.map(func(o): return named.call(o["at"])).filter(func(x): return x != "")
			about = "Choose here: %s." % (", ".join(names) if not names.is_empty() else "%d ways" % ways.size())
	var run := func(): t.send({"type": "card", "card": card, "at": at})
	if many:
		run = func(): t.pick_here(card, ways.map(func(o): return o["at"]))
	var b := Kit.button(word, "card" if why == "" else "locked", "%s\n%s" % [word, about], run, 13)
	b.name = "Play " + word
	b.disabled = why != ""
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 8)
	line.add_child(Kit.compact(b, 8, 3))
	var cost_of := func(q: Dictionary): return str([q.get("price", {}), q.get("uses", 0), q.get("project", false)])
	if ways.all(func(o): return cost_of.call(o["check"]) == cost_of.call(c)):
		line.add_child(Kit.cost(c, 16))
	if not many:
		line.add_child(Kit.result(c, 16))
	if t.e.est != null:
		# the faces once for the card, if every way of playing it moves them alike
		var faces := _reaction(card, at)
		if ways.all(func(o): return str(_reaction(card, o["at"])) == str(faces)):
			for x in faces:
				var face := FM.figure(ArtMap.estate(x[0]), Vector2(22, 22))
				var good := int(x[1]) > 0
				line.add_child(Bits.still(FM.row([face, FM.label("▲" if good else "▼", 13, FM.GREEN if good else FM.RED, "strong")], 0),
					"%s: %s" % [x[0], x[2]]))
	return line


## Who would nod or frown: a card answers as the event it will raise.
func _reaction(card: String, at: Dictionary) -> Array:
	var d: Dictionary = t.e.cards.data(card)
	var event: String = EVENTS.get(d.get("fx", ""), "")
	var id := String(d.get("p", {}).get("id", ""))
	if d.get("fx", "") == "building":
		event = "housing" if id == "housing" else ""
	if d.get("fx", "") == "region_mod" and String(d.get("p", {}).get("mod", "")) == "schools":
		event = "school"
	if d.get("rite", false):
		event = "rite"
	if event == "":
		return []
	var data := at.duplicate()
	if event == "policy":
		data["id"] = d.get("id", "")
	return t.e.est.reaction(t.me, event, data)


func _hand_fits(rn: String, r: Dictionary) -> void:
	if t.e.s.players[t.me].hand.is_empty():
		return
	var fits := _fitting(rn, "", "")
	if fits.is_empty():
		return
	var row := HFlowContainer.new()
	row.name = "Fits"
	row.tooltip_text = "Cards in hand that fit"
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 4)
	var p: PlayerState = t.e.s.players[t.me]
	for f in fits:
		var card: String = f["card"]
		# targets are legal and payable already; a price off the card needs no copy of the state
		var why := ""
		var price: Dictionary = t.e.cards.data_for(p, card).get("price", {}) if t.e.cards.has_method("data_for") \
				else _quote(card, f["ats"][0]).get("price", {})
		var said := Kit.amounts_said(price)
		var b := Kit.button(Kit.name_of_card(card), "card", "%s\n%s%s" % [Kit.name_of_card(card),
			"Costs %s. " % said if said != "" else "", why if why != "" else "Click, then click a lit place."],
			func(): t.pick_place(card, "card"), 13)
		b.name = "Card " + Kit.name_of_card(card)
		b.disabled = not t.my_turn()
		if why != "":
			b.modulate.a = 0.65
		row.add_child(Kit.compact(b, 8, 3))
	body.add_child(row)


# ------------------------------------------------------------------ Wonders and Circles
func _magic(r: Dictionary) -> void:
	var w: Dictionary = r.get("wonder", {})
	if not w.is_empty():
		var v := _magic_box("Wonder", FM.icon_rect("wonders", 24), "%s%s" % [w["name"], ", restored" if w["done"] else ""], w)
		v.add_child(_magic_line("wonders", "Now", String(w["now"])))
		if String(w["restore"]) != "":
			v.add_child(_magic_line("upgrade", "If restored", String(w["restore"])))
		_magic_card(v, r, w)
	var c: Dictionary = r.get("circle", {})
	if not c.is_empty():
		var v := _magic_box("Circle", FM.figure(FM.place("Circle"), Vector2(24, 24)), String(c["name"]), c)
		var words := String(c["words"])
		var back := RegEx.create_from_string("\\d+ Veil").search(words)
		var line := _pair("veil", "+%d" % back.get_string().to_int() if back != null else "Sealed", words)
		line.name = "Words"
		v.add_child(line)
		_magic_card(v, r, c)


## A Wonder's effect, without its flourish and only as long as a glance; all of it on hover.
func _magic_line(icon: String, when: String, words: String) -> Control:
	var brief := words.get_slice(": ", words.get_slice_count(": ") - 1).trim_suffix(".").trim_suffix(" each round here")
	var line := _pair(icon, brief if brief.split(" ").size() <= 5 else "", "%s: %s" % [when, words])
	line.name = when
	return line


func _magic_box(kind: String, icon: Control, title: String, d: Dictionary) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = kind
	v.add_theme_constant_override("separation", 1)
	body.add_child(v)
	var said := Kit.said(title, 15, FM.INK, "strong")
	said.name = "Title"
	var head := FM.row([icon, said], 6)
	Bits.still(head, "%s\n%s at %s" % [title, kind, d["place"]])
	v.add_child(head)
	return v


## The card in hand that works on it; the button itself sits with the cards that fit.
func _magic_card(v: VBoxContainer, r: Dictionary, d: Dictionary) -> void:
	if String(d["card"]) == "":
		return
	var why := ""
	if not d["reach"]:
		why = ", once you hold this region" if int(r.get("owner", -1)) != t.me else ", not payable yet"
	var line := _pair("card", String(d["card"]), "In hand: %s%s" % [d["card"], why])
	if why != "":
		line = FM.row([line, FM.icon_rect("locked", 16)], 4)
		Bits.still(line, "In hand: %s%s" % [d["card"], why])
	line.name = "Card"
	v.add_child(line)


# ------------------------------------------------------------------ links and what it could become
func _links(rn: String, r: Dictionary) -> void:
	var links: Array = r.get("links", [])
	if links.is_empty():
		return
	var row := HFlowContainer.new()
	row.name = "Links"
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 4)
	for l in links:
		var key := String(l.get("key", ""))
		var other := String(l.get("b", "")) if l.get("a", "") == rn else String(l.get("a", ""))
		var load := ""
		if l.has("used") and l.has("cap"):
			load = "%d/%d" % [int(l["used"]), int(l["cap"])]
		var trouble := " ✗" if l.get("cut", false) else (" ⚠" if l.get("full", false) else "")
		var text := "%s %s%s" % [Names.place(other), load, trouble]
		var said := "%s to %s %s%s" % [LINK_WORD.get(l.get("kind", ""), "Link"), Names.place(other), load,
			", cut" if l.get("cut", false) else (", full" if l.get("full", false) else "")]
		var b := Kit.button(text, "railway" if l.get("kind", "") == "rail" else "route", "%s\nClick for what it carries." % said,
			func(): t.select("link", key), 13)
		b.name = "Link " + key
		if trouble != "":
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, FM.RED)
		row.add_child(Kit.compact(b, 8, 2))
	body.add_child(row)


func _could(r: Dictionary) -> void:
	var could: Array = r.get("could", [])
	if could.is_empty():
		return
	var b := Kit.button(("▾ " if could_open else "▸ ") + "Could become", "", "What it could become\n%s" % "\n".join(could), func():
		could_open = not could_open
		_again(), 14)
	b.name = "Could"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.add_child(Kit.compact(b, 8, 3))
	if could_open:
		var items: Array = could.map(func(line): return _could_item(String(line)))
		var flow := Bits.flow(items, 10)
		flow.name = "Becomes"
		body.add_child(flow)


## One of look.gd's lines as an icon and a few words; the line itself on hover.
func _could_item(line: String) -> Control:
	var deep := RegEx.create_from_string("^(.+) at .+ can reach (\\d+)$").search(line)
	if deep != null:
		for g in Kit.WORD:
			if Kit.WORD[g] == deep.get_string(1):
				return _pair(Kit.good_name(g), ROMAN[clampi(deep.get_string(2).to_int(), 0, ROMAN.size() - 1)], line)
	if line.ends_with("free slot") or line.ends_with("free slots"):
		return _pair("house", "+%d" % line.to_int(), line)
	if line.begins_with("Prize: "):
		return _pair("vp", "", line)
	return _pair("route", line.trim_prefix("Road to ").trim_prefix("River barge or road to "), line)


# ------------------------------------------------------------------ army
func _army(id: int) -> bool:
	var a: Dictionary = t.look.army(t.me, id)
	if a.is_empty():
		return false
	var owner := int(a.get("owner", -1))
	var own: bool = owner == t.me
	var general: Variant = a.get("general", "")
	var named := String(general.get("name", "")) if general is Dictionary else String(general)
	var spec := String(a.get("spec", general.get("spec", "") if general is Dictionary else ""))
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	head.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(Kit.said(named if named != "" else "Army", 21, FM.INK, "title"))
	var who: String = t.e.s.players[owner].civ if owner >= 0 else "No nation"
	head.add_child(Kit.said("%s army%s" % [who, "" if spec == "" else " · " + spec], 14, FM.INK_SOFT, "italic"))
	var portrait := ArtMap.tex("generals", spec)
	var face: Control = null
	if portrait != null:
		face = FM.figure(portrait, Vector2(60, 66))
		face.tooltip_text = "%s\n%s" % [named if named != "" else "General", spec]
		face.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(FM.row([face, head] if face != null else [head], 8))
	if own:
		_rename(id, named)
	body.add_child(FM.rule())

	var units: Variant = a.get("units")
	var stats := FM.row([], 16)
	var size_n := int(a.get("size", units.size() if units is Array else 0))
	stats.add_child(Bits.count("men", str(size_n), "%d units" % size_n))
	var power: Variant = a.get("power")
	if power != null and not (power is Array and power.is_empty()):
		var said: String = "%s–%s" % [power[0], power[1]] if power is Array else str(power)
		stats.add_child(Bits.count("strength", said, "Power" if not power is Array else "Power: an estimate"))
	body.add_child(stats)
	if units is Array and not units.is_empty():
		var cards := HFlowContainer.new()
		cards.name = "Units"
		cards.add_theme_constant_override("h_separation", 4)
		cards.add_theme_constant_override("v_separation", 4)
		for u in units:
			var kind := String(u.get("unit", u.get("t", "")))
			cards.add_child(UnitCard.chip(kind, float(u.get("hp", 10.0))))
		body.add_child(cards)
	elif units is int:
		body.add_child(_pair("fog", "?", "%s units. What they are, your scouts can't tell." % units, FM.INK_SOFT, 22))
	else:
		body.add_child(_pair("fog", "?", "What they are, your scouts can't tell.", FM.INK_SOFT, 22))

	var ready: Variant = a.get("ready")
	var supplied: Variant = a.get("supplied")
	var status := FM.row([], 14)
	status.name = "Status"
	if ready != null:
		var line := FM.label("✓ Ready" if ready else "○ Reserve", 14, FM.INK, "strong")
		line.name = "Ready"
		line.tooltip_text = "Ready\nIt can march and fight." if ready else "Reserve\nEats nothing, needs one Upkeep to be ready."
		line.mouse_filter = MOUSE_FILTER_PASS
		status.add_child(line)
	if supplied != null:
		var line := FM.label("✓ Supplied" if supplied else "⚠ Not supplied", 14, FM.INK if supplied else FM.RED, "strong")
		line.name = "Supplied"
		line.tooltip_text = "Supplied" if supplied else "Not supplied\nNo line back to your store."
		line.mouse_filter = MOUSE_FILTER_PASS
		status.add_child(line)
	body.add_child(status)
	var order: Variant = a.get("order")
	var ordered := String(order.get("kind", order.get("type", ""))) if order is Dictionary else str(order) if order != null else ""
	var said := "Order: %s" % (ordered.capitalize() if ordered != "" else "none")
	status.tooltip_text = said
	# an order with no button of its own below shows as a mark; Hold and Entrench light their button
	if ordered != "" and (not own or not ordered in ["hold", "entrench"]):
		status.add_child(_pair("move" if ordered == "march" else "hold", "", said))
	var aim: Variant = a.get("aim")
	if aim is Dictionary and not aim.is_empty():
		var aimed := "%s %s" % [String(aim.get("aim", "")).capitalize(), Names.place(String(aim.get("at", "")))]
		body.add_child(_pair("war", aimed, "Aim: " + aimed, FM.RED))
	elif aim is String and aim != "":
		body.add_child(_pair("war", aim, "Aim: " + aim, FM.RED))
	if not own:
		return true
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	var acts := [["Hold", "hold", "Hold\nStand where it is this round.", {"type": "hold", "army": id}],
		["Entrench", "dig", "Entrench\nDig in: better in defence each round it stays.", {"type": "entrench", "army": id}]]
	if ready != null:
		acts.append(["To reserve" if ready else "Make ready", "people",
			"Reserve\nEats nothing and costs no wages." if ready else "Make ready\nTakes one Upkeep. Ready units eat and are paid.",
			{"type": "reserve", "army": id, "on": bool(ready)}])
	for x in acts:
		var cmd: Dictionary = x[3]
		var b := Kit.button(x[0], x[1], x[2], func(): t.send(cmd), 14)
		b.name = x[0]
		b.disabled = not t.my_turn()
		var on: bool = String(cmd["type"]) == ordered
		if on:
			b.tooltip_text += "\n" + said
		row.add_child(Kit.compact(b, 8, 4, on))
	row.add_child(_pair("move", "", "March\nClick the map to march.", FM.INK, 24))
	body.add_child(row)
	return true


func _rename(id: int, named: String) -> void:
	var box := LineEdit.new()
	box.name = "Rename"
	box.text = named
	box.max_length = 32
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_font_size_override("font_size", 14)
	box.editable = t.my_turn()
	box.tooltip_text = "The general's name\nType a new one and press Enter."
	var send := func(text: String):
		if text.strip_edges() != "" and text.strip_edges() != named:
			t.send({"type": "rename", "army": id, "name": text.strip_edges()})
	box.text_submitted.connect(send)
	var go := Kit.button("Rename", "", "Rename the general.", func(): send.call(box.text), 13)
	go.name = "RenameGo"
	go.disabled = not t.my_turn()
	body.add_child(FM.row([box, Kit.compact(go, 8, 3)], 5))


# ------------------------------------------------------------------ link
func _link(key: String) -> bool:
	var l: Dictionary = t.look.link(t.me, key)
	if l.is_empty():
		return false
	var a := String(l.get("a", key.get_slice("|", 0)))
	var b := String(l.get("b", key.get_slice("|", 1)))
	body.add_child(Kit.said(LINK_WORD.get(l.get("kind", ""), "Link"), 22, FM.INK, "title"))
	var ends := FM.row([], 5)
	for rn in [a, b]:
		var go := Kit.button(Names.place(rn), "", "Go to %s." % Names.place(rn), func():
			t.select("region", rn)
			t.focus(rn), 13)
		go.name = "End " + rn
		ends.add_child(Kit.compact(go, 8, 2))
	body.add_child(ends)
	body.add_child(FM.rule())
	if l.has("used") and l.has("cap"):
		var full: bool = l.get("full", false)
		var said := "%d of %d used%s" % [int(l["used"]), int(l["cap"]), " · full" if full else ""]
		var row := FM.row([FM.meter(float(l["used"]), float(l["cap"]), FM.RED if full else FM.SLATE, Vector2(180, 14)),
			FM.label("%d/%d" % [int(l["used"]), int(l["cap"])], 14, FM.RED if full else FM.INK, "strong")], 8)
		row.name = "Load"
		Bits.still(row, said if String(l.get("why", "")) == "" else said + "\n" + String(l["why"]))
		body.add_child(row)
	if l.get("cut", false):
		var cut := _pair("cutoff", "Cut", "Cut: nothing passes.", FM.RED, 22)
		cut.name = "Cut"
		body.add_child(cut)
	var goods: Dictionary = l.get("goods", {})
	var carries := FM.row([FM.label("Carries", 14, FM.INK, "strong")], 6)
	carries.name = "Carries"
	carries.add_child(FM.label("nothing", 14, FM.INK_SOFT) if goods.is_empty() else Kit.amounts(goods))
	body.add_child(carries)
	var left: Variant = l.get("left")
	if (left is Dictionary and not left.is_empty()) or (not left is Dictionary and left != null and int(left) > 0):
		var behind := FM.row([FM.label("Left behind", 14, FM.RED, "strong")], 6)
		behind.name = "Behind"
		behind.add_child(Kit.amounts(left) if left is Dictionary else FM.label(str(left), 14, FM.RED, "strong"))
		body.add_child(behind)
	var raise: Array = _orders_at(a, "", key) if t.my_turn() else []
	var orders := VBoxContainer.new()
	orders.name = "Raise"
	orders.tooltip_text = "What would raise it"
	orders.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(orders)
	for o in _orders(raise):
		orders.add_child(o)
	if raise.is_empty():
		var none := _pair("card", "—", "No card in hand works on this link.", FM.INK_SOFT)
		orders.add_child(none)
	return true


## The region's map, with only what the panel's view says: a numeral and the deposit, never yields read from the state.
class Patch extends "res://ui/region_map.gd":
	var sites := {}           # tid -> its view model

	func _draw_given(tid: String, at: Vector2, _s: float) -> void:
		var good := String(sites.get(tid, {}).get("good", ""))
		if good != "":
			draw_circle(at, 13.0, Color(FM.LIGHT, 0.9))
			draw_texture_rect(FM.icon(preload("res://ui/v66/kit.gd").ICON.get(good, "land")), Rect2(at - Vector2(10, 10), Vector2(20, 20)), false)
		numeral(self, at + Vector2(-16.0 if good != "" else 0.0, 0), numerals.get(tid, ""), tone(tid))

	func _get_tooltip(at: Vector2) -> String:
		var tid := territory_at(at)
		return "" if tid == "" else "%s. %s" % [numerals.get(tid, ""), sites.get(tid, {}).get("name", "")]


## The stage as a ring of three parts.
class Ring extends Control:
	var parts := 0

	func _draw() -> void:
		var at := size * 0.5
		var r := size.x * 0.5 - 2.0
		for i in 3:
			var a := -PI / 2 + TAU * i / 3.0 + 0.16
			draw_arc(at, r, a, a + TAU / 3.0 - 0.32, 12, FM.INK if i < parts else Color(FM.INK, 0.22), 4.0 if i < parts else 2.0, true)
