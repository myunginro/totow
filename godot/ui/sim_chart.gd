## VP of every nation over the rounds, with a marker for the round being viewed. Click to jump to a round.
class_name SimChart
extends Control

signal clicked_round(r: int)

var curves: Array = []
var colors: Array = []
var marker := 0


func _draw() -> void:
	draw_style_box(FM.box("panel", 26, 16), Rect2(Vector2.ZERO, size))
	if curves.is_empty():
		draw_string(FM.font("italic"), Vector2(0, size.y * 0.5), "Fig. 2. Victory points by round, once a game is loaded.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, FM.INK_SOFT)
		return
	var n: int = curves[0].size()
	var top := 1
	for c in curves:
		for v in c:
			top = max(top, int(v))
	var pad := Vector2(48, 28)
	var w := size.x - pad.x - 24
	var h := size.y - pad.y * 2
	var font := FM.font("body")
	for k in 5:
		var v := int(round(top * k / 4.0))
		var y := pad.y + h - h * v / float(top)
		draw_line(Vector2(pad.x, y), Vector2(pad.x + w, y), Color(0, 0, 0, 0.08))
		draw_string(font, Vector2(22, y + 4), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, FM.INK)
	var mx := pad.x + w * (marker - 1) / float(max(n - 1, 1))
	draw_line(Vector2(mx, pad.y), Vector2(mx, pad.y + h), FM.GOLD, 2.0)
	for i in curves.size():
		var pts := PackedVector2Array()
		for r in n:
			pts.append(Vector2(pad.x + w * r / float(max(n - 1, 1)), pad.y + h - h * curves[i][r] / float(top)))
		if pts.size() > 1:
			draw_polyline(pts, colors[i] if i < colors.size() else Color.BLACK, 2.0, true)
	draw_string(font, Vector2(pad.x + 4, pad.y + 2), "VP by round (click to jump)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, FM.INK)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not curves.is_empty():
		var n: int = curves[0].size()
		var w := size.x - 72
		clicked_round.emit(clampi(int(round((ev.position.x - 48) / w * (n - 1))) + 1, 1, n))
