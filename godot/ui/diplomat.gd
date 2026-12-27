## Your diplomat: a named character with a face, who brings offers and hostile acts as a small slip on the game screen
## and says, on the deal sheet, what your estates and regions feel (speech marks with a plus or a minus).
## Also the icon and short word of every term of a deal.
extends PanelContainer

const Names := preload("res://ui/names.gd")
const Developments := preload("res://core/v4/developments.gd")
const Bits := preload("res://ui/bits.gd")

## term -> [icon, word]
const TERMS := {"goods": ["gold", "Goods"], "nap": ["pact", "Pact"], "end_war": ["peace", "Peace"], "border": ["border", "Border"],
	"land": ["land", "Land"], "forgive": ["forgive", "Forgive"], "withdraw": ["withdraw", "Withdraw"], "spare": ["spare", "Spare"],
	"merchant": ["caravan", "Merchant"]}
## the peace terms -> [icon, word]
const PEACE := {"claim": ["claim", "Claim"], "reparations": ["reparations", "Reparations"], "honours": ["honours", "Honours"],
	"embargo": ["embargo", "Embargo"]}
const FACES := ["chancery", "academy", "explorer", "merchants", "nobility", "press"]
const W := 430.0

static var _gone := {}        # "match|seat|report" -> true: put away

var g
var _sig := ""


static func name_of(s: GameState, pid: int) -> String:
	var lists: Dictionary = Content.table("GENERAL_NAMES")
	var of: Dictionary = lists.get(s.players[pid].civ, lists["default"])
	var last: Array = of["last"]
	return "Envoy " + str(last[posmod(hash([s.world_seed, "diplomat", pid]), last.size())])


static func portrait(s: GameState, pid: int) -> Texture2D:
	return ArtMap.tex("people", FACES[posmod(hash([s.world_seed, "face"]) + pid, FACES.size())])


static func face(s: GameState, pid: int, px: float) -> Control:
	var pic := FM.figure(portrait(s, pid), Vector2(px, px))
	pic.tooltip_text = "%s\nYour diplomat" % name_of(s, pid)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pic


## The icon of a term: a good shows itself.
static func term_icon(t: Dictionary) -> String:
	if t.get("t", "") == "goods":
		return Bits.Box.GOODS.get(t.get("good", "gold"), "gold")
	return TERMS.get(t.get("t", ""), ["offer"])[0]


## One side of a deal as a row of icons with amounts; a dash for nothing.
static func terms_row(terms: Array, px := 24) -> Control:
	var out: Array = []
	for t in terms:
		var text := ""
		if t["t"] == "goods":
			text = str(t["n"]) if int(t.get("rounds", 0)) == 0 else "%d×%d" % [t["n"], t["rounds"]]
		out.append(FM.row([FM.icon_rect(term_icon(t), px), FM.label(text, 15, FM.INK, "strong")], 1))
	if out.is_empty():
		out.append(FM.label("—", 16, FM.INK_SOFT))
	return FM.row(out, 6)


## What the estates and regions say, as speech marks: who, and a mark.
static func voices(g, list: Array, px := 40) -> Control:
	var s: GameState = g.m.state
	var out := FM.row([], 8)
	for v in list:
		var tex: Texture2D = null
		if v["kind"] == "estate":
			tex = ArtMap.estate(v["who"])
		elif s.regions.has(v["who"]):
			tex = FM.place(Developments.look(s, s.regions[v["who"]]["terr"].keys()[0]))
		var who: String = v["who"] if v["kind"] == "estate" else Names.place(v["who"])
		var mark := Feeling.new()
		mark.up = v["feel"] > 0
		mark.custom_minimum_size = Vector2(px * 0.6, px * 0.6)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 3))
		pc.name = "voice " + who
		pc.add_child(FM.row([FM.figure(tex, Vector2(px, px)), mark], 3))
		pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Bits.still(pc, "%s\n%s" % [who, v["text"]])
		pc.mouse_filter = Control.MOUSE_FILTER_PASS
		out.add_child(pc)
	return out


## Pleased or not: a pip like those of the estates, green with a plus or red with a minus.
class Feeling extends Control:
	var up := true

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.4
		var c := size * 0.5
		draw_circle(c, r, FM.GREEN if up else FM.RED, true, -1.0, true)
		draw_arc(c, r, 0.0, TAU, 32, FM.INK, 1.4, true)
		draw_line(c - Vector2(r * 0.5, 0), c + Vector2(r * 0.5, 0), FM.PAPER, 2.4, true)
		if up:
			draw_line(c - Vector2(0, r * 0.5), c + Vector2(0, r * 0.5), FM.PAPER, 2.4, true)


# ------------------------------------------------------------------ the report slip
func _init(game) -> void:
	g = game
	name = "Diplomat"
	add_theme_stylebox_override("panel", FM.box("panel", 18, 12))
	custom_minimum_size.x = W
	visible = false


## What he has to report to this seat: offers waiting, and nations that have turned on us.
static func reports(g) -> Array:
	var s: GameState = g.m.state
	var me: int = g.me
	var out: Array = []
	for o in s.offers:
		if o["state"] == "open" and o["to"] == me:
			out.append({"key": "offer|%d" % o["id"], "kind": "offer", "from": o["from"], "offer": o})
	for w in s.wars.values():
		if w["b"] is int and (w["a"] == me or w["b"] == me) and w.get("att", -1) != me and int(w["from"]) >= s.turn - 1:
			out.append({"key": "war|%d|%d" % [w["att"], w["from"]], "kind": "war", "from": w["att"]})
	return out


func _id(key: String) -> String:
	return "%d|%d|%s" % [g.m.get_instance_id(), g.me, key]


## Build the slip for the first report not put away. `centre`: where its middle hangs.
func fill(centre: Vector2) -> void:
	var list: Array = reports(g) if g._my_turn() else []
	list = list.filter(func(r): return not _gone.has(_id(r["key"])))
	var shut: String = g.host_busy(["answer"]) if not list.is_empty() else ""
	var sig := str([g.me, g.m.state.turn, list.map(func(r): return r["key"]), shut])
	if sig != _sig:
		_sig = sig
		for c in get_children():
			remove_child(c)
			c.queue_free()
		if not list.is_empty():
			add_child(_report(list[0], list.size(), shut))
			FM.Feel.ease_in(self, null)
	set_meta("on", not list.is_empty())
	reset_size()
	position = Vector2(centre.x - size.x * 0.5, centre.y).round()


func _report(r: Dictionary, count: int, shut: String) -> Control:
	var s: GameState = g.m.state
	var me: int = g.me
	var q: PlayerState = s.players[r["from"]]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var line := ""
	var mid := FM.row([], 6)
	mid.add_child(FM.figure(g._emblem(q.civ), Vector2(30, 34)))
	if r["kind"] == "offer":
		var o: Dictionary = r["offer"]
		var demand: bool = o["give"].is_empty()
		line = "%s %s" % [Names.short(q.civ), "demands" if demand else "offers a deal"]
		# what comes to us, then what goes
		mid.add_child(terms_row(o["give"]))
		mid.add_child(FM.icon_rect("tri_right", 14))
		mid.add_child(terms_row(o["get"]))
		if o["threat"] == "war":
			mid.add_child(Bits.still(FM.icon_rect("war", 28), "Or war\nRefuse, and they have a cause against you"))
	else:
		line = "%s turns on us" % Names.short(q.civ)
		mid.add_child(FM.icon_rect("war", 30))
	var top := FM.row([FM.italic(name_of(s, me), 14)], 4)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	if count > 1:
		top.add_child(FM.label("1/%d" % count, 13, FM.INK_SOFT, "strong"))
	var key: String = r["key"]
	var x := FM.button("", func():
		_gone[_id(key)] = true
		g.refresh(), "btn", 12)
	x.name = "PutAway"
	for st in ["normal", "hover", "pressed", "focus"]:
		x.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	x.icon = FM.icon("cross")
	x.expand_icon = true
	x.custom_minimum_size = Vector2(18, 18)
	x.tooltip_text = "Put away\nIt stays under Nations"
	top.add_child(x)
	v.add_child(top)
	var said := FM.label(line, 16, FM.INK, "strong")
	said.name = "Line"
	v.add_child(said)
	v.add_child(mid)
	var acts := FM.row([], 8)
	var pid: int = q.pid
	var nations: Script = load("res://ui/panels/nations.gd")
	if r["kind"] == "offer":
		var o: Dictionary = r["offer"]
		var why: String = shut if shut != "" else g.m.rules.dip.check(o, true)
		var yes := {"type": "answer", "id": o["id"], "yes": true}
		var a := Bits.act("tick_on", "Yes", func(): g.send(yes), {"why": why, "tip": "Yes\nThe deal binds at once", "px": 26, "sure": true})
		g.foresee_cmd(a, yes)
		acts.add_child(a)
		acts.add_child(Bits.act("cross", "No", func(): g.send({"type": "answer", "id": o["id"], "yes": false}),
			{"why": shut, "tip": "No\nRefuse the deal", "px": 26, "sure": true}))
		acts.add_child(Bits.act("sight", "Look", func(): nations.open_deal(g, pid), {"tip": "Look\nThe whole deal", "px": 26}))
	else:
		acts.add_child(Bits.act("m_nations", "Nation", func(): nations.open_card(g, pid), {"tip": "Nation\nHow you stand with them", "px": 26}))
		var home: String = g.m.rules.capital_territory(q)
		acts.add_child(Bits.act("pin", "Map", func(): g.show_place(home), {"why": "" if home != "" else "They hold no land", "tip": "Map\nShow their capital", "px": 26}))
	v.add_child(acts)
	var both := FM.row([face(s, me, 74), v], 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return both
