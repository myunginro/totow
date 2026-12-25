## People, developments and projects as the region view and the Goods panel show them.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")


## Of the goods something needs, those its owner lacks: what left it idle. "Fuel" or "Fuel or Materiel".
static func lacking(rules, pid: int, need: Dictionary) -> String:
	if pid < 0 or need.is_empty():
		return "supplies"
	var p: PlayerState = rules.s.players[pid]
	var costs: Dictionary = rules.ppl.running(p)
	var out: Array = need.keys().filter(func(k):
		return int(p.gold if k == "gold" else p.stock.get(k, 0.0)) < int(need[k]) or int(costs[k]["short"]) > 0)
	if out.is_empty():
		out = need.keys()
	return " or ".join(out.map(func(k): return Words.goods_name(k)))


## What a development gives when it runs, with the staff it has: "+3 Works, +1 Gold a route".
static func gives(rules, tid: String, id: String) -> String:
	var effect: Dictionary = rules.dev.data(id).get("effect", {})
	var out: Array = []
	for x in rules.ppl.staffing(tid):
		if x["id"] != id:
			continue
		for per in [["out", ""], ["per_route", " a route"]]:
			for k in effect.get(per[0], {}):
				var full := int(effect[per[0]][k])
				var now: int = rules.ppl.share(tid, full, x["housing"], x["staff"])
				var word: String = {"works": "Works", "gold": "Gold"}.get(k, k)
				out.append(("%+d %s" % [now, word] if now == full else "%+d of %d %s" % [now, absi(full), word]) + per[1])
	return ", ".join(out)


## May p see what stands on a territory now? Its own, or one in sight.
static func in_sight(g, tid: String) -> bool:
	var mh: MiniHex = g.m.state.mhex
	if g.m.rules.owner_of(tid) == g.me or not g.fog_on or g.m.state.over or mh == null:
		return true
	var sight: PackedByteArray = mh.fog(g.m.state, g.me)
	return mh.hexes_of.get(tid, []).any(func(i): return sight[i] == 2)


## People against capacity, one pip each: filled = people, faint = arriving, struck = leaving, hollow = room.
static func pips(rules, tid: String, forecast: Dictionary) -> Control:
	var row := Pips.new()
	row.people = rules.ppl.count(tid)
	row.room = rules.ppl.capacity(tid)
	row.arriving = forecast.get("arrive", []).count(tid)
	row.leaving = forecast.get("leave", []).count(tid)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said := "%d of %d" % [row.people, row.room]
	var tip := "%d people, room for %d." % [row.people, row.room]
	if row.arriving > 0:
		tip += " %d more expected at the next Upkeep." % row.arriving
	if row.leaving > 0:
		tip += " %d expected to leave." % row.leaving
	var h := FM.row([FM.icon_rect("s_men", 18), row, FM.label(said, 14, FM.INK_SOFT)], 6)
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in h.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## What stands on a territory, in the order it was built; the pre-built one first.
static func standing(s: GameState, tid: String) -> Array:
	var list: Array = s.devs.get(tid, []).duplicate()
	var pre: String = s.prebuilt.get(tid, "")
	if pre != "" and not list.any(func(d): return d["id"] == pre):
		list.push_front({"id": pre, "from": 0, "ruin": false, "cold": s.prebuilt_cold.has(tid)})
	return list


## One development in a few words: its staff, what it gives now, what stops it.
static func state_of(rules, tid: String, d: Dictionary) -> Dictionary:
	var s: GameState = rules.s
	var data: Dictionary = rules.dev.data(d["id"])
	if d.get("ruin", false):
		return {"text": "in ruins", "bad": true}
	var upkeep: Dictionary = data.get("upkeep", {})
	if d.get("cold", false):
		return {"text": "idle: no %s" % lacking(rules, rules.owner_of(tid), upkeep), "bad": true}
	if int(d.get("from", 0)) > s.turn:
		return {"text": "starts next round", "bad": false}
	var needs: String = " · needs %s each round" % Words.goods(upkeep) if not upkeep.is_empty() else ""
	for x in rules.ppl.staffing(tid):
		if x["id"] != d["id"]:
			continue
		return {"text": "%d/%d staff · %s%s" % [x["staff"], x["housing"], gives(rules, tid, d["id"]), needs], "bad": x["staff"] < x["housing"]}
	if data.get("family", "") == "yield" and data.get("national", false):
		return {"text": "idle in foreign hands", "bad": true}
	return {"text": "needs no staff" + needs, "bad": false}


static func project_name(s: GameState, pr: Dictionary) -> String:
	match pr["kind"]:
		"restore":
			return "Restore %s" % s.wonders.get(pr["tid"], {}).get("name", "a wonder")
		"build":
			if pr["what"] == "wilds":
				return "Clear into %s" % pr["into"]
			return {"fort": "Fort", "rail": "Railway", "road": "Road"}.get(pr["what"], pr["what"])
	return String(pr["what"])


## Where this round's spare labour goes at Upkeep: {"rows": [{"pr", "in"}], "used", "lost"}. Oldest first.
static func labour(rules, p: PlayerState) -> Dictionary:
	var spare := int(p.works)
	var rows: Array = []
	for pr in rules.ppl.projects(p):
		var tid: String = pr["tid"]
		var goes := 0
		if rules.s.occ.has(tid):
			pass
		elif tid != "" and rules.ppl.besieged(tid):
			goes = mini(int(pr["left"]), rules.ppl.labour(p, tid))   # only what is made inside the walls
		else:
			goes = mini(int(pr["left"]), spare)
			spare -= goes
		rows.append({"pr": pr, "in": goes})
	return {"rows": rows, "used": int(p.works) - spare, "lost": spare}


## A project: its name, how far it is, and what flows into it at this Upkeep.
static func project_row(g, box: Control, row: Dictionary, place := true) -> void:
	var s: GameState = g.m.state
	var pr: Dictionary = row["pr"]
	var total := maxi(1, int(pr["cost"]["works"]))
	var done := total - int(pr["left"])
	var name := FM.label(project_name(s, pr), 15, FM.INK, "strong")
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	var bar := FM.meter(done, total, FM.GOLD, Vector2(90, 13))
	box.add_child(FM.row([name, bar, FM.label("%d/%d Works" % [done, total], 14)], 8))
	var said := "+%d this Upkeep" % row["in"]
	if s.occ.has(pr["tid"]):
		said = "stopped: the land is occupied"
	elif place:
		said += " · %s of %s" % [s.TTYPE.get(pr["tid"], "land"), g.nice(s.T[pr["tid"]]["h"])]
	g._line(box, said, 13, FM.RED if row["in"] == 0 else FM.INK_SOFT, "italic")


class Pips extends Control:
	var people := 0
	var room := 0
	var arriving := 0
	var leaving := 0

	const STEP := 12.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(update_minimum_size)

	func _count() -> int:
		return maxi(room, people + arriving)

	func _per_line() -> int:
		return maxi(1, int(maxf(size.x, 12.0 * STEP) / STEP))

	func _get_minimum_size() -> Vector2:
		return Vector2(minf(_count(), 8) * STEP, ceili(_count() / float(_per_line())) * STEP)

	func _draw() -> void:
		var per := _per_line()
		for i in _count():
			var at := Vector2((i % per) * STEP + STEP * 0.5, (i / per) * STEP + STEP * 0.5)
			if i < people:
				# over capacity: they will leave
				draw_circle(at, 4.4, FM.RED if i >= room else FM.INK)
				if i >= people - leaving:
					draw_circle(at, 4.4, FM.PAPER)
					draw_line(at - Vector2(3.5, 3.5), at + Vector2(3.5, 3.5), FM.RED, 1.6, true)
					draw_line(at + Vector2(-3.5, 3.5), at + Vector2(3.5, -3.5), FM.RED, 1.6, true)
			elif i < people + arriving:
				draw_circle(at, 4.4, Color(FM.GREEN, 0.45))
			draw_arc(at, 4.4, 0.0, TAU, 16, FM.INK, 1.1, true)
