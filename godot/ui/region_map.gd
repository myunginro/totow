## A region seen from straight above: its mini-hexes, shaded by territory, with what each one produces.
extends Control

const HexRes := preload("res://core/hex_resources.gd")
const SHADES := [1.0, 0.86, 1.08, 0.93, 0.8, 1.14]

var state
var region := ""
var base := Color("#d9cfae")
var _icons := {}


func setup(game_state, rn: String, colour: Color) -> void:
	state = game_state
	region = rn
	base = colour
	custom_minimum_size = Vector2(0, 170)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in HexRes.KINDS:
		_icons[k] = load("res://ui/fm/i_%s.png" % k)
	queue_redraw()


func _draw() -> void:
	var mh = state.mhex
	if mh == null or not state.regions.has(region):
		return
	var terr: Array = state.regions[region]["terr"].keys()
	var hexes: Array = []
	var box := Rect2()
	for t in terr:
		for i in mh.hexes_of.get(t, []):
			var c: Vector2 = mh.centre[i]
			box = Rect2(c, Vector2.ZERO) if hexes.is_empty() else box.expand(c)
			hexes.append([i, t])
	if hexes.is_empty():
		return
	var r: float = mh.r
	box = box.grow(r)
	var k := minf(size.x / box.size.x, size.y / box.size.y)
	var off := (size - box.size * k) * 0.5 - box.position * k
	var owner_of := {}
	for h in hexes:
		owner_of[mh.keys[h[0]]] = h[1]
	for h in hexes:
		var i: int = h[0]
		var centre: Vector2 = mh.centre[i] * k + off
		var pts := PackedVector2Array()
		for n in 6:
			pts.append(centre + Vector2.from_angle(PI / 6.0 + n * PI / 3.0) * r * k)
		var v: float = SHADES[terr.find(h[1]) % SHADES.size()]
		draw_colored_polygon(pts, Color(base.r * v, base.g * v, base.b * v))
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, Color(0.11, 0.1, 0.07, 0.25), 1.0, true)
		# a heavier line wherever the next hex is another territory, or outside the region
		var nb: Array = mh.get_script().neighbours(mh.keys[i])
		for d in 6:
			if owner_of.get(nb[d], "") == h[1]:
				continue
			var j: int = mh.index.get(nb[d], -1)
			var toward: Vector2 = (mh.centre[j] - mh.centre[i]) if j >= 0 else Vector2.from_angle(-d * PI / 3.0)
			var a := toward.angle()
			draw_line(centre + Vector2.from_angle(a - PI / 6.0) * r * k, centre + Vector2.from_angle(a + PI / 6.0) * r * k,
				Color("#1d1912"), 2.0, true)
		if state.hres.has(i):
			var s := r * k * 1.15
			draw_texture_rect(_icons[state.hres[i]], Rect2(centre - Vector2.ONE * s * 0.5, Vector2.ONE * s), false)
