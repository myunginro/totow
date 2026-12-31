## A general's portrait: the painting art/fm/generals/<spec>.png once there is one, until then a plain ink bust in
## an oval medallion washed in the nation's colour. The army's number turns the head and changes hat and moustache.
extends Control

var tint := Color.WHITE
var seed_id := 0
var tex: Texture2D            # the real portrait, when it exists


static func make(spec: String, id: int, col: Color, sz: Vector2) -> Control:
	var c: Control = load("res://ui/general_portrait.gd").new()
	c.tint = col
	c.seed_id = id
	c.tex = ArtMap.tex("generals", spec) if spec != "" else null
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _oval(at: Vector2, rx: float, ry: float, from := 0.0, to := TAU, n := 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(from, to, float(i) / n)
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	var ci := get_canvas_item()
	var mid := size * 0.5
	var rx := minf(size.x * 0.5, size.y * 0.42) - 3.0
	var ry := size.y * 0.5 - 3.0
	var field := _oval(mid, rx, ry)
	field.remove_at(field.size() - 1)
	draw_colored_polygon(field, FM.LIGHT)
	draw_colored_polygon(field, Color(tint, 0.28))
	_soft_wash(mid + Vector2(0, -ry * 0.08), rx * 0.92, ry * 0.86)
	if tex != null:
		var t := tex.get_size()
		var k := minf(rx * 2.0 / t.x, ry * 2.0 / t.y)
		draw_texture_rect(tex, Rect2(mid - t * k * 0.5, t * k), false)
	else:
		_bust(ci, mid, ry)
	FM.Ink.poly(ci, _oval(mid, rx, ry), FM.INK, 1.8)
	FM.Ink.poly(ci, _oval(mid + Vector2(FM.Ink.jit(seed_id, 4), 0.5), rx - 3.5, ry - 3.5, 0.3, TAU + 0.1), Color(FM.INK, 0.55), 0.9)
	FM.Ink.diamond(ci, mid - Vector2(0, ry), 4.0)
	FM.Ink.diamond(ci, mid + Vector2(0, ry), 4.0)


## One uneven pool of colour, thinning to nothing at its edge.
func _soft_wash(at: Vector2, rx: float, ry: float) -> void:
	var rim := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		var k := 1.0 + 0.07 * sin(3.0 * a + seed_id) + 0.04 * sin(5.0 * a + seed_id * 2.3)
		rim.append(at + Vector2(cos(a) * rx, sin(a) * ry) * 1.0 + Vector2(cos(a) * rx, sin(a) * ry) * (k - 1.0))
	for i in 48:
		draw_polygon(PackedVector2Array([at, rim[i], rim[i + 1]]), PackedColorArray([Color(tint, 0.6), Color(tint, 0.08), Color(tint, 0.08)]))


## Head and shoulders in ink. Drawn on a grid 100 high about the middle of the medallion, facing `f`.
func _bust(ci: RID, mid: Vector2, ry: float) -> void:
	var u := ry / 50.0
	var lot := absi(hash([seed_id, "face"]))
	var f := 1.0 if lot % 2 == 0 else -1.0
	var p := func(x: float, y: float) -> Vector2: return mid + Vector2(x * f, y) * u
	var ink := Color(FM.INK, 0.92)
	# shoulders, closed along the foot of the oval
	var body := PackedVector2Array([p.call(-31, 33), p.call(-27, 24), p.call(-9, 17), p.call(9, 17), p.call(27, 24), p.call(31, 33)])
	var rx := minf(size.x * 0.5, size.y * 0.42) - 3.0
	var edge := asin(33.0 * u / ry)
	body[0] = mid + Vector2(-cos(edge) * rx * f, 33.0 * u)
	body[body.size() - 1] = mid + Vector2(cos(edge) * rx * f, 33.0 * u)
	var foot := _oval(mid, rx, ry, edge, PI - edge, 16)
	if f < 0:
		foot.reverse()
	for i in range(1, foot.size() - 1):
		body.append(foot[i])
	draw_colored_polygon(body, ink)
	# collar and buttons left in the paper
	FM.Ink.poly(ci, PackedVector2Array([p.call(-8, 18), p.call(1, 28), p.call(9, 18)]), FM.LIGHT, 1.6)
	for i in 3:
		draw_circle(p.call(1.5, 32 + i * 5.5), 1.2 * u, FM.LIGHT)
	for side in [-1.0, 1.0]:
		FM.Ink.poly(ci, PackedVector2Array([p.call(side * 17, 23), p.call(side * 27, 27)]), FM.LIGHT, 2.2)
	# neck, head with a nose to the fore
	draw_colored_polygon(PackedVector2Array([p.call(-6, 6), p.call(6, 6), p.call(7, 18), p.call(-7, 18)]), ink)
	var skin := Color("#e8c9a6")      # warm paper, with a flush on the cheek and pen hatching on the far side
	draw_colored_polygon(_oval(p.call(0, -2), 11.5 * u, 14.0 * u), skin)
	draw_colored_polygon(PackedVector2Array([p.call(9, -6), p.call(16, 2), p.call(9, 3)]), skin)
	draw_colored_polygon(_oval(p.call(4, 2), 4.0 * u, 3.0 * u), Color(FM.RED, 0.2))
	draw_colored_polygon(PackedVector2Array([p.call(-6, -13), p.call(-11.5, -4), p.call(-10, 5), p.call(-6, 10), p.call(-5, 2)]), Color(FM.SEPIA, 0.3))
	for i in 5:
		var y := -7.0 + i * 3.6
		FM.Ink.poly(ci, PackedVector2Array([p.call(-10.0 + absf(i - 2) * 0.7, y + 2.5), p.call(-4.5, y - 1.5)]), Color(FM.INK, 0.55), 0.8)
	FM.Ink.poly(ci, _oval(p.call(0, -2), 11.5 * u, 14.0 * u), ink, 1.1)
	FM.Ink.poly(ci, PackedVector2Array([p.call(10, -6), p.call(16, 2), p.call(10, 3)]), ink, 1.1)
	FM.Ink.poly(ci, PackedVector2Array([p.call(3, -7), p.call(9, -7.5)]), ink, 1.0)
	draw_circle(p.call(6, -5), 1.3 * u, ink)
	var style := posmod(seed_id, 3)
	if (lot / 2) % 3 != 0:      # a moustache, standing out past the lip
		draw_colored_polygon(PackedVector2Array([p.call(8, 4), p.call(17, 6), p.call(19, 4), p.call(17, 9), p.call(8, 8)]), ink)
	match style:
		0:      # peaked cap
			draw_colored_polygon(PackedVector2Array([p.call(-13, -10), p.call(-14, -21), p.call(-4, -26), p.call(13, -23), p.call(12, -11)]), ink)
			draw_colored_polygon(PackedVector2Array([p.call(10, -12), p.call(21, -8), p.call(11, -8)]), ink)
			FM.Ink.poly(ci, PackedVector2Array([p.call(-13, -12.5), p.call(12, -12.5)]), FM.LIGHT, 1.3)
		1:      # crested helmet
			var dome := _oval(p.call(0, -9), 13.0 * u, 13.0 * u, PI, TAU, 20)
			draw_colored_polygon(dome, ink)
			FM.Ink.poly(ci, PackedVector2Array([p.call(-15, -8), p.call(17, -8)]), ink, 2.4 * u)
			draw_colored_polygon(PackedVector2Array([p.call(-2, -21), p.call(0, -34), p.call(3, -21)]), ink)
			FM.Ink.poly(ci, PackedVector2Array([p.call(-11, -14), p.call(11, -14)]), FM.LIGHT, 1.1)
		2:      # bicorne with a cockade
			draw_colored_polygon(PackedVector2Array([p.call(-22, -10), p.call(-12, -23), p.call(2, -28), p.call(15, -22), p.call(23, -9), p.call(0, -13)]), ink)
			draw_circle(p.call(5, -19), 2.8 * u, FM.LIGHT)
			draw_circle(p.call(5, -19), 1.3 * u, FM.RED)
