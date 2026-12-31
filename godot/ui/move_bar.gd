## An army's move points as a ruled bar: one pip per point, the part a route would use hatched in red.
extends Control

const PIP := Vector2(15, 11)

var full := 4.0       # the army's points in a whole round
var left := 4.0       # what it still has
var used := 0.0       # what the hovered or pinned route takes of that


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_points(of_all: float, have: float, takes: float) -> void:
	full = of_all
	left = have
	used = takes
	custom_minimum_size = Vector2(maxi(1, ceili(full)) * PIP.x + 2.0, PIP.y + 2.0)
	queue_redraw()


func _draw() -> void:
	var ci := get_canvas_item()
	for i in maxi(1, ceili(full)):
		var r := Rect2(Vector2(1 + i * PIP.x, 1), PIP - Vector2(3, 0))
		draw_rect(r, FM.LIGHT)
		var have := clampf(left - i, 0.0, 1.0)
		var keep := clampf(left - used - i, 0.0, 1.0)
		if keep > 0.0:
			draw_rect(Rect2(r.position, Vector2(r.size.x * keep, r.size.y)), FM.SLATE)
		if have > keep:       # this stretch gets marched
			var u := Rect2(r.position + Vector2(r.size.x * keep, 0), Vector2(r.size.x * (have - keep), r.size.y))
			draw_rect(u, Color(FM.RED, 0.35))
			var x := u.position.x - u.size.y
			while x < u.end.x:
				var from := Vector2(x, u.end.y)
				var to := Vector2(x + u.size.y, u.position.y)
				if from.x < u.position.x:
					from += Vector2(1, -1) * (u.position.x - from.x)
				if to.x > u.end.x:
					to -= Vector2(1, -1) * (to.x - u.end.x)
				if to.x > from.x:
					draw_line(from, to, FM.RED, 1.3, true)
				x += 4.0
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			FM.Ink.line(ci, c[k], c[(k + 1) % 4], FM.INK, 1.0, i * 4 + k)
