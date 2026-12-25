## A painted frame, button or slip (art/fm/ui, cut by tools/cut_sheets.gd) stretched to any size: the ends and corners keep
## their shape, the runs between them stretch. `cols` and `rows` cut the picture: [from, to, stretch] in picture pixels.
extends StyleBox

var tex: Texture2D
var cols: Array = []
var rows: Array = []
var scale := 0.5                 # interface units per picture pixel; the pictures are cut at twice the size they are shown
var grows := false               # ornate corners: smaller on small plates
var fit := false                 # one row: the ends grow with the height of the box, up to `most`
var most := 0.62
var fill := Color(0, 0, 0, 0)    # laid under the picture, `inset` in from the edge
var inset := 4.0
var tint := Color.WHITE
var disc := Vector2.ZERO         # a round patch of paper on top: how far in, and its radius
var over := 0.0                  # how far the picture reaches out over the box


static func make(picture: Texture2D, ends: Vector2, tops := Vector2.ZERO) -> StyleBox:
	var b = load("res://ui/paint_box.gd").new()
	b.tex = picture
	var s := picture.get_size()
	b.cols = [[0.0, ends.x, false], [ends.x, s.x - ends.y, true], [s.x - ends.y, s.x, false]]
	b.rows = [[0.0, s.y, true]] if tops == Vector2.ZERO else [[0.0, tops.x, false], [tops.x, s.y - tops.y, true], [s.y - tops.y, s.y, false]]
	b.fit = tops == Vector2.ZERO
	b.grows = ends.x > 60.0
	return b


func _spans(cuts: Array, room: float, k: float) -> Array:
	var fixed := 0.0
	var loose := 0.0
	for c in cuts:
		if c[2]:
			loose += c[1] - c[0]
		else:
			fixed += (c[1] - c[0]) * k
	var squeeze := minf(1.0, room / maxf(fixed, 0.01))
	var rest := maxf(0.0, room - fixed)
	var out: Array = []
	var at := 0.0
	for c in cuts:
		var w: float = rest * (c[1] - c[0]) / maxf(loose, 0.01) if c[2] else (c[1] - c[0]) * k * squeeze
		out.append([at, w])
		at += w
	return out


func _draw(canvas: RID, rect: Rect2) -> void:
	if tex == null:
		return
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, rect.grow(-inset), fill)
	var r := rect.grow(over)
	var k := minf(r.size.y / tex.get_height(), most) if fit else minf(scale, maxf(0.26, minf(r.size.x, r.size.y) / 1300.0) if grows else scale)
	var xs := _spans(cols, r.size.x, k)
	var ys := _spans(rows, r.size.y, k)
	for i in cols.size():
		for j in rows.size():
			if xs[i][1] <= 0.0 or ys[j][1] <= 0.0:
				continue
			RenderingServer.canvas_item_add_texture_rect_region(canvas, Rect2(r.position + Vector2(xs[i][0], ys[j][0]), Vector2(xs[i][1], ys[j][1])),
				tex.get_rid(), Rect2(cols[i][0], rows[j][0], cols[i][1] - cols[i][0], rows[j][1] - rows[j][0]), tint, false, true)
	if disc.y > 0.0:
		RenderingServer.canvas_item_add_circle(canvas, Vector2(rect.position.x + disc.x, rect.get_center().y), disc.y, Color("#f7f6f2"), true)
