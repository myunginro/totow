## How a territory is told apart on every screen: what it gives, as goods icons with numbers, and the emblem of its
## special place if it has one. A city-state's seat carries the town emblem, and its owner a neutral crest.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const PICS := {"Harbour": "Harbour", "Market": "Market Town", "University": "University Town", "Cathedral": "Cathedral Town",
	"Garrison": "Garrison Town", "Capital": "Capital"}


static func place_of(s, tid: String) -> String:
	return String(s.TTYPE.get(tid, ""))


static func is_city(s, tid: String) -> bool:
	return s.T.has(tid) and (s.cities.has(tid) or String(s.regions.get(s.T[tid]["h"], {}).get("kind", "")) == "city")


## The picture of a special place, or null.
static func pic(place: String) -> Texture2D:
	return FM.place(PICS[place]) if PICS.has(place) else null


## The territory's emblem: its place's picture, a house for a city without one, else null.
static func emblem(s, tid: String) -> Texture2D:
	var out := pic(place_of(s, tid))
	return out if out != null or not is_city(s, tid) else FM.icon("city")


static func goods_of(s, tid: String) -> Dictionary:
	return s.land_out.get(tid, {})


## Current output excludes powered production, which is reported separately at the last Upkeep.
static func output_line(goods: Dictionary, seen: bool) -> String:
	if not seen:
		return "Out of sight. Production unknown."
	return "No current local output." if goods.is_empty() else "Local output at Upkeep · " + words(goods)


static func operations(rules, pid: int, tid: String, seen: bool) -> Array[String]:
	var result: Array[String] = []
	var p: PlayerState = rules.s.players[pid]
	if seen and rules.owner_of(tid) == pid:
		for report in p.industry:
			if report["tid"] != tid:
				continue
			var line := "Last Upkeep · %s made %d Works" % [report["name"], report["works"]]
			if not report["used"].is_empty():
				line += " using " + words(report["used"])
			if report["reason"] != "":
				line += " · " + report["reason"]
			result.append(line)
	if p.surveys.has(tid):
		var survey: Dictionary = p.surveys[tid]
		result.append("Surveyed in round %d" % int(survey["round"]) if survey.has("round") else "Survey expedition ordered")
	return result


## [icon, count, ink]. Public installations are visible, receipts and unbuilt projects belong to their owner.
static func site_marks(rules, pid: int, tid: String) -> Array:
	var s: GameState = rules.s
	var marks: Array = []
	var mine: bool = rules.owner_of(tid) == pid
	if mine:
		var p: PlayerState = s.players[pid]
		var reports := p.industry.filter(func(report): return report["tid"] == tid)
		if not reports.is_empty():
			var works := 0
			for report in reports:
				works += int(report["works"])
			marks.append(["develop", str(works), FM.RED if works == 0 else Color("#215a52")])
		var projects := s.projects.filter(func(job): return job["pid"] == pid and job["tid"] == tid)
		if not projects.is_empty():
			var left := 0
			for job in projects:
				left += int(job["left"])
			marks.append(["building", str(left), Color("#9a5625")])
	if not marks.any(func(mark): return mark[0] == "develop") and rules.dev.built(tid).any(
			func(asset): return not rules.dev.data(asset["id"]).get("recipe", {}).is_empty()):
		marks.append(["develop", "", Color("#215a52")])
	if s.TTYPE.get(tid, "") in ["Market", "Harbour"]:
		var count := s.trade.filter(func(route): return route["owner"] == pid and route["from"] == tid and route["state"] != "captured").size()
		marks.append(["route" if s.TTYPE[tid] == "Market" else "ship", str(count) if count > 0 else "", Color("#305577")])
	if is_city(s, tid) or s.TTYPE.get(tid, "") == "Capital":
		marks.append(["people", str(rules.ppl.count(tid)), FM.INK])
	return marks


## The icon of the good the land gives most of.
static func main_icon(s, tid: String) -> String:
	var out := goods_of(s, tid)
	var best := ""
	for g in Content.table("LAND")["goods"]:
		if int(out.get(g, 0)) > int(out.get(best, 0)):
			best = g
	return Bits.Box.GOODS.get(best, "land")


## [[icon texture, number]] in the usual order of the goods.
static func pieces(goods: Dictionary) -> Array:
	var out: Array = []
	for k in Bits.GOODS_ORDER:
		if int(goods.get(k, 0)) != 0:
			out.append([FM.icon(Bits.Box.GOODS.get(k, k)), str(int(goods[k]))])
	return out


static func words(goods: Dictionary) -> String:
	var out: Array = []
	for k in Bits.GOODS_ORDER:
		if int(goods.get(k, 0)) != 0:
			out.append("%d %s" % [int(goods[k]), Bits.word_of(k)])
	return ", ".join(out)


## The emblem (if any) and the goods side by side. `tight`: only as wide as they are, to be centred.
static func row(s, tid: String, goods: Dictionary, px := 22, tight := false) -> Control:
	var h := FM.row([], 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var em := emblem(s, tid)
	if em != null:
		var p := FM.figure(em, Vector2(px * 1.5, px * 1.5))
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(p)
	var g := Bits.goods(goods, false, px)
	g.tooltip_text = ""
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 6)
	if tight:
		var parts := pieces(goods)
		g.custom_minimum_size.x = goods_width(parts, px) + 6.0 * parts.size()
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(g)
	return Bits.still(h)


## Width of goods drawn by draw_goods().
static func goods_width(parts: Array, px: float) -> float:
	var f := FM.font("strong")
	var w := 0.0
	for p in parts:
		w += px + f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px * 0.82)).x + 4.0
	return maxf(0.0, w - 4.0)


## Goods on a canvas, centred on `mid`.
static func draw_goods(on: CanvasItem, mid: Vector2, parts: Array, px: float, tint := Color.WHITE) -> void:
	var f := FM.font("strong")
	var size := roundi(px * 0.82)
	var x := mid.x - goods_width(parts, px) * 0.5
	for p in parts:
		on.draw_texture_rect(p[0], Rect2(x, mid.y - px * 0.5, px, px), false, tint)
		x += px
		on.draw_string(f, Vector2(x, mid.y + size * 0.36), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(FM.INK, tint.a))
		x += f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 4.0


## A city-state's mark: a shield in no nation's colour with a town on it.
static func draw_city(on: CanvasItem, box: Rect2) -> void:
	var p := func(x: float, y: float) -> Vector2: return box.position + Vector2(x, y) * box.size
	var pts := PackedVector2Array([p.call(0.1, 0.06), p.call(0.9, 0.06), p.call(0.88, 0.6), p.call(0.5, 0.98), p.call(0.12, 0.6)])
	on.draw_colored_polygon(pts, FM.SHADE)
	pts.append(pts[0])
	on.draw_polyline(pts, FM.INK, 1.3, true)
	on.draw_texture_rect(FM.icon("city"), Rect2(p.call(0.2, 0.12), box.size * 0.6), false)


static func city_mark(px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func(): draw_city(c, Rect2(Vector2.ZERO, c.size)))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
