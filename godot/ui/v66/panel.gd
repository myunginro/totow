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
		body.add_child(Kit.said(String(r.get("who", npc)), 14, FM.INK_SOFT, "italic"))
		if _known(r, "round_seen") and int(r["round_seen"]) > 0 and know < 3 and not String(r.get("next", "")).begins_with("Seen"):
			var seen := Kit.said("Last seen round %d." % int(r["round_seen"]) if int(r["round_seen"]) > 0 else "Known from before the first round.", 13, FM.INK_SOFT, "italic")
			seen.name = "Seen"
			body.add_child(seen)
	if _known(r, "next") and String(r["next"]) != String(r.get("stage_name", "")):
		var next := Kit.said(String(r["next"]), 13, FM.INK_SOFT)
		next.tooltip_text = "Still needed\n%s" % "\n".join(r.get("need", [])) if not r.get("need", []).is_empty() else ""
		next.mouse_filter = MOUSE_FILTER_PASS
		body.add_child(next)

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
	body.add_child(Kit.said(title, 22, FM.INK, "title"))
	body.add_child(Kit.said(line, 14, FM.INK_SOFT, "italic"))


func _alerts(r: Dictionary) -> void:
	var a: Dictionary = r.get("alert", {})
	if a.is_empty():
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var quiet: bool = a.get("quiet", false)
	var words := Kit.said(String(a.get("words", a.get("short", ""))), 14, FM.INK if quiet else FM.RED, "body" if quiet else "strong")
	words.name = "Alert"
	v.add_child(FM.row([FM.icon_rect(String(a.get("icon", "alerts")), 24), words], 6))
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
		var row := FM.row([FM.label("Also", 13, FM.INK_SOFT)], 6)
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
	for row in [["Wants", r.get("want", "")], ["Offers", r.get("offer", "")]]:
		var said := Kit.word(str(row[1])) if str(row[1]) != "" else "—"
		if row[0] == "Wants" and r.has("budget"):
			said += " (has %d Gold)" % r["budget"]
		var line := Kit.said("%s: %s" % [row[0], said], 14)
		line.name = row[0]
		v.add_child(line)
	var pips: Control = FM.row([FM.label("Influence", 14, FM.INK)], 6)
	if infl == null:
		pips.add_child(FM.label("—", 14, FM.INK_SOFT))
	else:
		pips.add_child(Bits.pips("favour", int(infl), 3, "Influence %d of 3. At 3, and more than anyone else, they become your Protectorate." % int(infl), 18))
		pips.add_child(FM.label("%d/3" % int(infl), 13, FM.INK_SOFT))
	v.add_child(pips)
	body.add_child(Bits.tile(v))


func _occupation(rn: String, r: Dictionary) -> void:
	var occ: Dictionary = r.get("occupied", {})
	if occ.is_empty():
		return
	var mine: bool = occ.values().has(t.me)
	var held := Kit.said("%d of its territories are %s." % [occ.size(), "held by your troops" if mine else "occupied"], 14, FM.RED)
	body.add_child(FM.row([FM.icon_rect("occupied", 22), held], 6))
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
	body.add_child(Kit.said("Requisition: half its goods, a worse mood later.  Administer: nothing now, sooner yours.", 13, FM.INK_SOFT))


func _people(r: Dictionary, own: bool) -> void:
	var row := FM.row([FM.label("People", 14, FM.INK, "strong")], 8)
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
		var flag := Bits.morale(int(r["mood"]), said, 22)
		var word := FM.label(mood, 14, FM.INK)
		word.tooltip_text = said
		word.mouse_filter = MOUSE_FILTER_PASS
		row.add_child(FM.row([flag, word], 3))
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
		var said := "%s · %d Works left" % [_project_name(p), int(p.get("left", 0))]
		var line := FM.row([FM.icon_rect("plans", 18), FM.label(said, 13)], 4)
		Bits.still(line, "A project: paid from Works at each Upkeep.")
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
	b.tooltip_text = "%s\n%s" % [s.get("name", tid), "Click to close." if open_tid == tid else "Click for what it takes, gives and allows."]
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
		row.add_child(FM.icon_rect(Kit.ICON.get(good, "land"), 18))
		var reach := _levels(s)
		if reach != "":
			row.add_child(FM.label(reach, 13))
	elif not builds.is_empty():
		row.add_child(FM.label(String(builds[0].get("name", builds[0].get("id", ""))), 13))
	elif _known(s, "place"):
		row.add_child(FM.label(String(s["place"]), 13))
	if state != "":
		row.add_child(FM.label("%s %s" % [mark[0], mark[1] if state != "working" else ""], 13, Color(mark[2]), "strong"))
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
	var ground: Array = [String(s.get("ground", "")), String(s.get("place", ""))].filter(func(x): return x != "")
	if not ground.is_empty():
		v.add_child(Kit.said(" · ".join(ground), 13, FM.INK_SOFT, "italic"))
	var state := String(s.get("state", ""))
	if STATES.has(state):
		var why := String(s.get("why", ""))
		var said: String = STATES[state][1] + ("" if why == "" else ": " + why)
		v.add_child(Kit.said(said, 13, Color(STATES[state][2]), "strong"))
	if _known(s, "good"):
		var reach := _levels(s)
		v.add_child(Kit.said("%s%s" % [Kit.word(String(s["good"])), "" if reach == "" else ", level " + reach], 13))
	var gives: Dictionary = s.get("gives", {})
	if not gives.is_empty():
		v.add_child(FM.row([FM.label("Gives", 13, FM.INK_SOFT), Kit.amounts(gives, false, 16, 13)], 6))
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
	if int(s.get("slots", -1)) >= 0 and int(s.get("free", -1)) >= 0:
		v.add_child(Kit.said("%d of %d building slots free" % [int(s["free"]), int(s["slots"])], 13, FM.INK_SOFT))
	var project: Dictionary = s.get("project", {})
	if not project.is_empty():
		var row := FM.row([FM.icon_rect("plans", 18), FM.label(_project_name(project), 13),
			FM.meter(float(project.get("done", 0.0)), 1.0, FM.SLATE, Vector2(90, 10))], 5)
		if int(project.get("left", -1)) >= 0:
			row.add_child(FM.label("%d left" % int(project["left"]), 13))
		v.add_child(Bits.still(row, "Building site: Works still to pay."))
	var orders: Array = _orders_at(rn, tid, "") if t.my_turn() else []
	for o in orders:
		v.add_child(_order(o))
	# without a button to show for them, the names of the cards that could go here
	if orders.is_empty() and not s.get("can", []).is_empty():
		v.add_child(Kit.said("Cards: " + ", ".join(s["can"]), 13, FM.INK_SOFT))
	body.add_child(Bits.tile(v, true))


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


## An order, with its price beside what it changes, and the estates' faces at it.
func _order(o: Dictionary) -> Control:
	var card: String = o["card"]
	var at: Dictionary = o["at"]
	var c: Dictionary = o["check"]
	var why := String(c.get("why", ""))
	var word := Kit.name_of_card(card)
	for k in ["what", "unit", "good"]:
		if String(at.get(k, "")) != "":
			word += ": " + String(WHAT.get(at[k], String(at[k]).capitalize()))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var after: Array = c.get("after", [])
	var price: Dictionary = c.get("price", {})
	var b := Kit.button(word, "card", "%s\n%s" % [word, why if why != "" else "Play it here. Undone from its seal."],
		func(): t.send({"type": "card", "card": card, "at": at}), 13)
	b.name = "Play " + word
	b.disabled = why != ""
	var line := FM.row([Kit.compact(b, 8, 3)], 8)
	var cost := Kit.amounts(price, false, 16, 13)
	if price.is_empty():
		cost.add_child(FM.label("free", 13, FM.INK_SOFT))
	line.add_child(cost)
	if t.e.est != null:
		for x in _reaction(card, at):
			var face := FM.figure(ArtMap.estate(x[0]), Vector2(22, 22))
			var good := int(x[1]) > 0
			line.add_child(Bits.still(FM.row([face, FM.label("▲" if good else "▼", 13, FM.GREEN if good else FM.RED, "strong")], 0),
				"%s: %s" % [x[0], x[2]]))
	v.add_child(line)
	if why != "":
		v.add_child(Kit.said(why, 13, FM.RED))
	# each change on its own line
	for line_ in after:
		v.add_child(Kit.said(String(line_), 13, FM.INK_SOFT))
	return v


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
	body.add_child(FM.label("Cards in hand that fit", 14, FM.INK, "strong"))
	var row := HFlowContainer.new()
	row.name = "Fits"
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
		v.add_child(Kit.said("Now: " + String(w["now"]), 13))
		if String(w["restore"]) != "":
			v.add_child(Kit.said("If restored: " + String(w["restore"]), 13, FM.INK_SOFT))
		_magic_card(v, r, w)
	var c: Dictionary = r.get("circle", {})
	if not c.is_empty():
		var v := _magic_box("Circle", FM.figure(FM.place("Circle"), Vector2(24, 24)), String(c["name"]), c)
		v.add_child(Kit.said(String(c["words"]), 13))
		_magic_card(v, r, c)


func _magic_box(kind: String, icon: Control, title: String, d: Dictionary) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = kind
	v.add_theme_constant_override("separation", 1)
	body.add_child(v)
	var said := Kit.said(title, 15, FM.INK, "strong")
	said.name = "Title"
	v.add_child(FM.row([icon, said], 6))
	v.add_child(Kit.said("%s at %s" % [kind, d["place"]], 13, FM.INK_SOFT, "italic"))
	return v


## The card in hand that works on it; the button itself sits with the cards that fit.
func _magic_card(v: VBoxContainer, r: Dictionary, d: Dictionary) -> void:
	if String(d["card"]) == "":
		return
	var why := ""
	if not d["reach"]:
		why = ", once you hold this region" if int(r.get("owner", -1)) != t.me else ", not payable yet"
	var line := Kit.said("In hand: %s%s" % [d["card"], why], 13, FM.INK, "strong")
	line.name = "Card"
	v.add_child(line)


# ------------------------------------------------------------------ links and what it could become
func _links(rn: String, r: Dictionary) -> void:
	var links: Array = r.get("links", [])
	if links.is_empty():
		return
	body.add_child(FM.label("Links", 14, FM.INK, "strong"))
	for l in links:
		var key := String(l.get("key", ""))
		var other := String(l.get("b", "")) if l.get("a", "") == rn else String(l.get("a", ""))
		var load := ""
		if l.has("used") and l.has("cap"):
			load = "%d/%d" % [int(l["used"]), int(l["cap"])]
		var trouble := " ✗ cut" if l.get("cut", false) else (" ⚠ full" if l.get("full", false) else "")
		var text := "→ %s  %s %s%s" % [Names.place(other), LINK_WORD.get(l.get("kind", ""), "Link").to_lower(), load, trouble]
		var b := Kit.button(text, "railway" if l.get("kind", "") == "rail" else "route", "%s\nClick for what it carries." % text,
			func(): t.select("link", key), 13)
		b.name = "Link " + key
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		if trouble != "":
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, FM.RED)
		body.add_child(Kit.compact(b, 8, 2))


func _could(r: Dictionary) -> void:
	var could: Array = r.get("could", [])
	if could.is_empty():
		return
	var b := Kit.button(("▾ " if could_open else "▸ ") + "What it could become", "", "What this region could become.", func():
		could_open = not could_open
		_again(), 14)
	b.name = "Could"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.add_child(Kit.compact(b, 8, 3))
	if could_open:
		for line in could:
			body.add_child(Kit.said("· " + String(line), 13))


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
	body.add_child(FM.row([FM.figure(portrait, Vector2(60, 66)), head] if portrait != null else [head], 8))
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
		body.add_child(Kit.said("%s units. What they are, your scouts can't tell." % units, 14, FM.INK_SOFT, "italic"))
	else:
		body.add_child(Kit.said("What they are, your scouts can't tell.", 14, FM.INK_SOFT, "italic"))

	var ready: Variant = a.get("ready")
	if ready != null:
		var line := Kit.said("✓ Ready" if ready else "○ Reserve: eats nothing, needs one Upkeep to be ready", 14, FM.INK, "strong")
		line.name = "Ready"
		body.add_child(line)
	var supplied: Variant = a.get("supplied")
	if supplied != null:
		var line := Kit.said("✓ Supplied" if supplied else "⚠ Not supplied", 14, FM.INK if supplied else FM.RED, "strong")
		line.name = "Supplied"
		body.add_child(line)
	var order: Variant = a.get("order")
	var ordered := String(order.get("kind", order.get("type", ""))) if order is Dictionary else str(order) if order != null else ""
	if own or ordered != "":
		body.add_child(Kit.said("Order: %s" % (ordered.capitalize() if ordered != "" else "none"), 14))
	var aim: Variant = a.get("aim")
	if aim is Dictionary and not aim.is_empty():
		body.add_child(Kit.said("Aim: %s %s" % [String(aim.get("aim", "")).capitalize(), Names.place(String(aim.get("at", "")))], 14, FM.RED))
	elif aim is String and aim != "":
		body.add_child(Kit.said("Aim: " + aim, 14, FM.RED))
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
		row.add_child(Kit.compact(b, 8, 4))
	body.add_child(row)
	body.add_child(Kit.said("Click the map to march.", 13, FM.INK_SOFT, "italic"))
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
		var row := FM.row([FM.meter(float(l["used"]), float(l["cap"]), FM.RED if full else FM.SLATE, Vector2(180, 14)),
			FM.label("%d of %d used%s" % [int(l["used"]), int(l["cap"]), " · full" if full else ""], 14, FM.RED if full else FM.INK, "strong")], 8)
		row.name = "Load"
		body.add_child(row)
	if l.get("cut", false):
		body.add_child(FM.row([FM.icon_rect("cutoff", 22), Kit.said("Cut: nothing passes.", 14, FM.RED, "strong")], 6))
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
	if String(l.get("why", "")) != "":
		body.add_child(Kit.said(String(l["why"]), 13, FM.INK_SOFT))
	var raise: Array = _orders_at(a, "", key) if t.my_turn() else []
	body.add_child(FM.label("What would raise it", 14, FM.INK, "strong"))
	for o in raise:
		body.add_child(_order(o))
	if raise.is_empty():
		body.add_child(Kit.said("No card in hand works on this link.", 13, FM.INK_SOFT, "italic"))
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
