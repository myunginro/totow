## The frames of the eight kinds of card. Every card is the same upright sheet with a double rule and scrolled corners;
## the kind shows in the shape of the picture window, the mat it is set in and (in fm_card.gd) the colour of the border.
## Everything is laid out in card units (320 x 460) and built once per (frame, scale); main thread only.
extends RefCounted

const Ink := preload("res://ui/ink.gd")
const W := 320.0
const H := 460.0
const RULE := 10.0                      # from the outer line to the inner one
const MAT := Rect2(20, 19, 280, 199)    # the rectangle the window is cut in

## Where things sit: top of the title plaque, the rule under it, the body text box and the kind word.
const PLAIN := {"title": 222.0, "rule": 270.0, "body": Rect2(20, 274, 280, 152), "tag": 434.0, "name_w": 270.0}


static var _cache := {}


static func layout(_frame: String) -> Dictionary:
	return PLAIN


## {outer, inner, window: closed outlines without a repeated point; *_pen: the same as the pen draws them;
##  window_uv: the box round the window} at scale k.
static func of(frame: String, k: float) -> Dictionary:
	var key := "%s@%.4f" % [frame, k]
	if _cache.has(key):
		return _cache[key]
	var g := _build(frame)
	var out := {}
	for n in ["outer", "inner", "window"]:
		var pts := _scaled(g[n], k)
		out[n] = pts
		out[n + "_pen"] = _pen(pts, hash([frame, n]))
	out["window_uv"] = _bounds(out["window"])
	_cache[key] = out
	return out


static func _build(frame: String) -> Dictionary:
	var outer := _box(Rect2(2, 2, W - 4, H - 4))
	return {"outer": outer, "inner": _box(Rect2(2, 2, W - 4, H - 4).grow(-RULE)), "window": _window(frame)}


static func _box(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


static func _window(frame: String) -> PackedVector2Array:
	var m := MAT.grow(-5.0)
	var l := m.position.x
	var r := m.end.x
	var t := m.position.y
	var b := m.end.y
	var mid := m.get_center()
	var w := PackedVector2Array()
	match frame:
		"card_land":           # a view: the whole width of the sheet
			w = _box(Rect2(2.0 + RULE, 2.0 + RULE, W - 4.0 - RULE * 2.0, 206))
		"card_court":          # an arched window
			_arc(w, Vector2(mid.x, t + 62), Vector2(m.size.x * 0.5, 62), PI, TAU, 32)
			w.append_array([Vector2(r, b), Vector2(l, b)])
		"card_war":            # a shield
			w.append_array([Vector2(l, t), Vector2(r, t), Vector2(r, b - 54)])
			_arc(w, Vector2(mid.x, b - 54), Vector2(m.size.x * 0.5, 54), 0.0, PI, 32)
		"card_intrigue":       # a cut gem
			w.append_array([Vector2(l + 46, t), Vector2(r - 46, t), Vector2(r, t + 46), Vector2(r, b - 46),
				Vector2(r - 46, b), Vector2(l + 46, b), Vector2(l, b - 46), Vector2(l, t + 46)])
		"card_sig":            # a cartouche: the corners bitten out
			var bite := Vector2(26, 26)
			_arc(w, Vector2(l, t), bite, PI * 0.5, 0.0)
			_arc(w, Vector2(r, t), bite, PI, PI * 0.5)
			_arc(w, Vector2(r, b), bite, PI * 1.5, PI)
			_arc(w, Vector2(l, b), bite, TAU, PI * 1.5)
		"card_law":            # a pediment
			w.append_array([Vector2(l, t + 58), Vector2(mid.x, t), Vector2(r, t + 58), Vector2(r, b), Vector2(l, b)])
		"card_rite":           # an oval
			_arc(w, mid, m.size * 0.5, 0.0, TAU - TAU / 56.0, 55)
		"card_issue":          # torn along the foot
			w.append_array([Vector2(l, t), Vector2(r, t)])
			for i in 13:
				w.append(Vector2(lerpf(r, l, i / 12.0), b - 2.0 - (15.0 if i % 2 == 1 else 0.0) - 5.0 * absf(Ink.jit(i, 5))))
		_:
			w = _box(m)
	return w


## Append a piece of an ellipse, from angle a to angle b.
static func _arc(pts: PackedVector2Array, c: Vector2, r: Vector2, a: float, b: float, n: int = 12) -> void:
	for i in n + 1:
		var t := lerpf(a, b, float(i) / n)
		pts.append(c + Vector2(cos(t), sin(t)) * r)


static func _bounds(pts: PackedVector2Array) -> Rect2:
	if pts.is_empty():
		return Rect2()
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


## Scale, and drop points that fall on each other (they break triangulation).
static func _scaled(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var q := p * k
		if out.is_empty() or out[out.size() - 1].distance_to(q) > 0.3:
			out.append(q)
	if out.size() > 1 and out[0].distance_to(out[out.size() - 1]) <= 0.3:
		out.resize(out.size() - 1)
	return out


## The outline as a hand would draw it: closed, long sides a little unsteady.
static func _pen(pts: PackedVector2Array, salt: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		out.append(a)
		var steps := int(a.distance_to(b) / 24.0)
		var n := (b - a).normalized().orthogonal()
		for j in range(1, steps):
			out.append(a.lerp(b, float(j) / steps) + n * Ink.jit(j + i * 31, salt) * 0.9)
	if not out.is_empty():
		out.append(out[0])
	return out
