## The armies in the region shown: a swallow-tailed flag each, in the nation's colour with its crest and unit count,
## sticking out from under the side panel's left edge. A click opens the army.
extends Control

const Region := preload("res://ui/panels/region.gd")
const SIZE := Vector2(68, 34)
const TUCK := 12.0        # how much stays under the panel
const OUT := 8.0          # how much farther it comes under the pointer
const TOP := 52.0
const GAP := 6.0

var g


func _init(game) -> void:
	g = game
	name = "ArmyTabs"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func fill(rn: String) -> void:
	clear()
	var s: GameState = g.m.state
	var mh: MiniHex = s.mhex
	var sight := PackedByteArray()
	if g.fog_on and mh != null and not s.over:
		sight = mh.fog(s, g.me)
	var y: float = g.ctx_panel.position.y + TOP
	for a in s.armies:
		if a["reg"] != rn or a["units"].is_empty():
			continue
		var own: bool = a["owner"] == g.me
		if not own and not sight.is_empty() and not mh.footprint(a).any(func(k): return sight[mh.index[k]] == 2):
			continue
		if y + SIZE.y > g.ctx_panel.position.y + g.ctx_panel.size.y:
			break
		var tab := Flag.new()
		tab.name = "Army %d" % int(a["id"])
		tab.tint = s.players[a["owner"]].color
		tab.crest = g._emblem(s.players[a["owner"]].civ)
		tab.count = str(a["units"].size())
		tab.home = g.ctx_panel.position.x + TUCK - SIZE.x
		tab.position = Vector2(tab.home, y)
		tab.size = SIZE
		tab.tooltip_text = Region.army_tip(g, a, own)
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.opened.connect(func(): g._go_to_army.call_deferred(a))
		add_child(tab)
		y += SIZE.y + GAP


class Flag extends Control:
	signal opened

	var tint := Color.WHITE
	var crest: Texture2D
	var count := ""
	var home := 0.0

	func _init() -> void:
		mouse_entered.connect(_slide.bind(OUT))
		mouse_exited.connect(_slide.bind(0.0))

	func _slide(by: float) -> void:
		create_tween().tween_property(self, "position:x", home - by, 0.12).set_ease(Tween.EASE_OUT)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			accept_event()
			opened.emit()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([Vector2(w, 1), Vector2(1, 1), Vector2(12, h * 0.5), Vector2(1, h - 1), Vector2(w, h - 1)])
		draw_colored_polygon(Transform2D(0.0, Vector2(2, 3)) * pts, Color(FM.INK, 0.2))
		draw_colored_polygon(pts, tint.lerp(FM.PAPER, 0.35))
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.6, true)
		if crest != null:
			draw_texture_rect(crest, Rect2(13, 4, 25, 26), false)
		var f := FM.font("strong")
		draw_string_outline(f, Vector2(41, h * 0.5 + 6), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, FM.PAPER)
		draw_string(f, Vector2(41, h * 0.5 + 6), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, FM.INK)
