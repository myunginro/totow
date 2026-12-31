extends Control

signal picked(id: int)

const COLORS := [Color("#e3aa63"), Color("#6bbcaf"), Color("#bf8fb6"), Color("#9cabec")]
var world: Dictionary
var result: Dictionary
var selection := 0
var overlay := 0


func point(site: Dictionary) -> Vector2:
	return Vector2(35, 46) + Vector2(site.x, site.y) * (size - Vector2(70, 100)) / extent()


func extent() -> Vector2:
	var bounds := Vector2.ONE
	for site: Dictionary in world.sites:
		bounds = bounds.max(Vector2(site.x, site.y))
	return bounds


func _draw() -> void:
	if world.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#202926"))
	var utilization := {}
	if overlay == 1:
		for leg: Dictionary in result.edges:
			utilization[V6Routes.pair(leg.a, leg.b)] = leg.used / leg.capacity
	for edge: Dictionary in world.edges:
		var a: Dictionary = world.sites[int(edge.a)]
		var b: Dictionary = world.sites[int(edge.b)]
		var color := Color("#7b877a") if edge.kind == "land" else Color("#69aacc")
		var width := 2.0
		if overlay == 1:
			var ga: int = result.keys.get(int(a.id), -1)
			var gb: int = result.keys.get(int(b.id), -1)
			var used: float = utilization.get(V6Routes.pair(ga, gb), 0.0)
			color = Color("#586f6a").lerp(Color("#fa895f"), used)
			width += 4 * used
		draw_line(point(a), point(b), color, width, true)
	var stationed := {}
	for unit: Dictionary in world.formations:
		stationed[int(unit.site)] = stationed.get(int(unit.site), 0) + 1
	for site: Dictionary in world.sites:
		var p := point(site)
		var id := int(site.id)
		var color: Color = Color("#707973") if site.owner < 0 else COLORS[int(site.owner)]
		draw_circle(p, 15, Color("#131a18"), true, -1, true)
		draw_circle(p, 12, color, true, -1, true)
		if site.id in world.gateways:
			draw_arc(p, 17, 0, TAU, 28, color, 1.5, true)
		if id == selection:
			draw_arc(p, 21, 0, TAU, 28, Color.WHITE, 2, true)
		if stationed.has(id):
			draw_rect(Rect2(p + Vector2(8, -17), Vector2(7, 7)), Color("#faf1ce"))
		draw_string(ThemeDB.fallback_font, p + Vector2(-9, 4), str(id), HORIZONTAL_ALIGNMENT_CENTER, 18, 12, Color("#111916"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var closest := -1
		var distance := 25.0
		for site: Dictionary in world.sites:
			var candidate := point(site).distance_to(event.position)
			if candidate < distance:
				closest = int(site.id)
				distance = candidate
		if closest >= 0:
			picked.emit(closest)
			accept_event()
