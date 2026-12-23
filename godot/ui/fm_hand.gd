## The hand, fanned along an arc at the bottom of the screen. Hovered cards rise, straighten and come to the front;
## the selected card stays raised.
class_name FMHand
extends Control

const RADIUS := 1800.0
const MAX_STEP := 5.0          # degrees between neighbouring cards
const SPREAD := 30.0           # widest fan, degrees
const SINK := 34.0             # how far resting cards sit below the bottom edge

var cards: Array = []
var hovered: FMCard = null
var selected: FMCard = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_cards(list: Array) -> void:
	for c in cards:
		if is_instance_valid(c):
			c.queue_free()
	cards = list
	hovered = null
	selected = null
	for c in cards:
		add_child(c)
		c.face.position.y = 0
		c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
		c.mouse_entered.connect(func(): _hover(c, true))
		c.mouse_exited.connect(func(): _hover(c, false))
		if c.selected:
			selected = c
	layout(false)


func _hover(c: FMCard, on: bool) -> void:
	if on:
		hovered = c
	elif hovered == c:
		hovered = null
	layout(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		layout(false)


func layout(animate: bool) -> void:
	var n := cards.size()
	if n == 0:
		return
	var step := minf(MAX_STEP, SPREAD / maxf(1.0, n - 1))
	var cw: float = cards[0].size.x
	step = minf(step, rad_to_deg(maxf(0.0, size.x - cw * 1.1) / RADIUS) / maxf(1.0, n - 1))
	var cx := size.x * 0.5
	var base := size.y + SINK
	for i in n:
		var c: FMCard = cards[i]
		var t := float(i) - (n - 1) * 0.5
		var ang := deg_to_rad(t * step)
		var bottom := Vector2(cx + RADIUS * sin(ang), base + RADIUS * (1.0 - cos(ang)))
		var rot := ang
		var sc := 1.0
		var lift := 0.0
		if c == hovered and not c.disabled:
			rot = 0.0
			sc = 1.18
			lift = SINK + 26.0
		elif c == selected:
			lift = SINK + 10.0
			sc = 1.06
		var pos := bottom - Vector2(c.size.x * 0.5, c.size.y + lift)
		c.z_index = 100 if c == hovered else (50 if c == selected else i)
		if animate:
			var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "position", pos, 0.14)
			tw.tween_property(c, "rotation", rot, 0.14)
			tw.tween_property(c, "scale", Vector2(sc, sc), 0.14)
		else:
			c.position = pos
			c.rotation = rot
			c.scale = Vector2(sc, sc)
