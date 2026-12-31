## The small boxes a choice of place is made with: a territory by what it gives and its building places, a region by its
## goods and developments. The Develop popup, the plans, and action cards all use these.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const Expand := preload("res://ui/panels/expand.gd")


## Building places as small squares, filled ones first.
static func slots(used: int, most: int, px := 9) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(maxi(most, 1) * (px + 3) - 3, px + 1)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in most:
			var r := Rect2(i * (px + 3), 0.5, px, px)
			if i < used:
				c.draw_rect(r, FM.INK)
			c.draw_rect(r, FM.INK, false, 1.2))
	return c


## [used, most] building places of a territory, or of all a holding's land and its charter slot.
static func room(g, tid: String) -> Array:
	return load("res://ui/panels/region.gd")._slots(g, tid)


static func region_room(g, rn: String) -> Array:
	var r: Dictionary = g.m.state.regions[rn]
	var used := 0
	var most := 0
	for tid in r["terr"]:
		var one := room(g, tid)
		used += one[0]
		most += one[1]
	if g.m.rules.tm.whole(r):
		most += 1
		used += 1 if r.get("charter", "") != "" else 0
	return [used, most]


## A territory: its goods over its building places. d: {chosen, why, name (node), width, run, extra: Control}. It is lit on
## the map while the pointer is on it.
static func land(g, tid: String, d := {}) -> Button:
	var s: GameState = g.m.state
	var b := _box(d, "Land " + tid.replace(" ", "_"))
	b.set_meta("tid", tid)
	var v: VBoxContainer = b.get_child(0)
	v.add_child(LandMarks.row(s, tid, LandMarks.goods_of(s, tid), 20, true))
	var at := room(g, tid)
	v.add_child(slots(at[0], at[1]))
	var tip: Array = [g._tname(tid), "Gives " + LandMarks.words(LandMarks.goods_of(s, tid)), "%d of %d building places used" % at]
	_finish(g, b, v, tip, d, [tid])
	return b


## A holding: its goods this round over its developments. d as for land().
static func region(g, rn: String, d := {}) -> Button:
	var s: GameState = g.m.state
	var r: Dictionary = s.regions[rn]
	var b := _box(d, "Region " + rn.replace(" ", "_"))
	b.set_meta("rn", rn)
	var v: VBoxContainer = b.get_child(0)
	var name_ := FM.label(g.nice(rn), 13, FM.INK, "strong")
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.clip_text = true
	v.add_child(name_)
	var gives: Dictionary = g.m.rules.dev.region_output(r)
	var goods := Bits.goods(gives, false, 17)
	goods.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(goods)
	var at := region_room(g, rn)
	v.add_child(slots(at[0], at[1], 8))
	var tids: Array = r["terr"].keys()
	_finish(g, b, v, [g.nice(rn), "Gives " + (LandMarks.words(gives) if not gives.is_empty() else "nothing now"),
		"%d of %d building places used" % at], d, tids)
	return b


static func _box(d: Dictionary, node_name: String) -> Button:
	var b := FM.button("", d.get("run", func(): pass), "btn", 13)
	b.set_script(Small)
	b.name = node_name
	b.set_meta("pick", true)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	return b


static func _finish(g, b: Button, v: VBoxContainer, tip: Array, d: Dictionary, tids: Array) -> void:
	if d.has("extra"):
		v.add_child(d["extra"])
		tip.append_array(d.get("said", []))
	var why: String = d.get("why", "")
	Bits.still(v)
	b.disabled = why != ""
	if why != "":
		v.modulate.a = 0.45
		tip.append(why)
	b.tooltip_text = "\n".join(tip)
	var width: float = d.get("width", 118.0)
	var fit := func():      # as wide as its goods need: they must not spill into the next box
		var need: Vector2 = v.get_combined_minimum_size()
		b.custom_minimum_size = Vector2(maxf(width, need.x + 14.0), maxf(52.0, need.y + 12.0))
	v.minimum_size_changed.connect(fit)
	fit.call()
	if d.get("chosen", false):
		Expand._style(b, true, false)
	b.mouse_entered.connect(func():
		if g.map3d:
			g.map3d.show_sites(tids, ""))
	b.mouse_exited.connect(func():
		if g.map3d:
			g._show_sites())


## A box a picker can mark as chosen.
class Small extends Button:
	func set_chosen(on: bool) -> void:
		load("res://ui/panels/expand.gd")._style(self, on, false)


static func grid(columns := 3) -> GridContainer:
	var c := GridContainer.new()
	c.columns = columns
	c.add_theme_constant_override("h_separation", 6)
	c.add_theme_constant_override("v_separation", 6)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c
