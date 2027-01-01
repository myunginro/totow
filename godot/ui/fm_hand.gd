## The hand along the bottom edge of the screen. Cards rest half below the edge; the one under the pointer pops
## up whole, upright and in front. The selected card stays partly raised.
##
## Every card has a slot and a drawn transform that chases it on a spring. `cards` is in the rules' order (the
## screen indexes it); `order` is the order the player keeps them in, which is only the screen's business.
class_name FMHand
extends Control

signal came_back                 # a card held over the board was brought back down into the hand

const Feel := preload("res://ui/feel.gd")
const Sfx := preload("res://ui/sfx.gd")

const PEEK := 272.0             # how much of a resting card shows, in card units: picture and title
const RAISE := 30.0             # how much higher the selected card rests
const TILT := 1.6               # degrees between neighbouring cards
const SPREAD := 8.0             # widest fan, degrees
const DROP := 8.0               # how far the outer cards sit below the middle ones
const GROW := 1.18
const DRAG_FROM := 8.0          # a press that moves further than this is a drag
const SWING := 0.21             # most a held card swings, radians (12 degrees)
const DEAL := 0.06              # seconds between two cards off the draw pile

static var _memory := {}        # seat -> the card ids in the order the player keeps them

var cards: Array = []
var order: Array = []
var seat := ""                   # whose hand this is; set before set_cards
var deck: Control                # where cards come from
var pile: Control                # where they go
var covered := Callable()        # true while the screen is hidden: nothing is dealt meanwhile
var peek := PEEK                 # card units a resting card shows; V6.6 writes its cards from the top and shows less
var play_into := Vector2.INF     # where the card being played was dropped, in viewport coordinates
var returning := {}              # card id -> where on the screen it comes back from (an online play turned down)
var hovered: FMCard = null
var selected: FMCard = null
var blocked := Callable()       # true while something lies over the hand
var _held: FMCard = null         # the card the button went down on, until it moves off or is let go
var _held_at := Vector2.ZERO
var _pointer := Vector2(-1e6, -1e6)      # last pointer position, in viewport coordinates
var _seat_now := "?"
var _drag := {}                  # {card, grab, press, out, hold, vel, was}
var _carry: FMCard = null        # the card out of the hand, on the pointer
var _carry_small := false
var _carry_edge := 0.0
var _flyers: Array = []          # cards and backs on their way elsewhere
var _drag_hold := Vector2.ZERO   # the grabbed point of the carried card, and how fast it goes
var _drag_vel := Vector2.ZERO
var _carry_grab := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("card_hands")       # ui/tips.gd asks which card is raised
	set_process(false)


## The card popped up under the pointer, or null while one is held or something lies over the hand.
func hovered_card() -> FMCard:
	if not is_visible_in_tree() or not _drag.is_empty() or _carry != null or _is_blocked() or not is_instance_valid(hovered) \
			or not hovered.visible or hovered.wait > 0.0:
		return null
	return hovered


## How far the resting hand stands above the bottom edge.
func peek_height() -> float:
	return peek * (cards[0].scale_k if not cards.is_empty() else 0.5)


## Still moving: read by tests.
func busy() -> bool:
	return is_processing()


func set_cards(list: Array) -> void:
	var same := seat == _seat_now
	_seat_now = seat
	var was_at := order.find(hovered)
	var old: Array = order.filter(func(c): return is_instance_valid(c))
	var wanted: Array = old.map(func(c): return c.key) if same else _memory.get(seat, [])
	var free_: Array = list.duplicate()
	var next: Array = []
	var from := {}                  # new node -> the node it replaces
	var left: Array = []
	for i in wanted.size():
		var found: FMCard = null
		for n in free_:
			if n.key == wanted[i]:
				found = n
				break
		if found != null:
			free_.erase(found)
			next.append(found)
			if same:
				from[found] = old[i]
		elif same:
			left.append(old[i])
	var fresh: Array = free_
	next.append_array(fresh)
	var known: bool = same or _memory.has(seat)

	var pressed: FMCard = _held if is_instance_valid(_held) else null
	_held = null
	var held_old: FMCard = _drag.get("card")
	for c in cards:                 # the replaced nodes go; the ones leaving for the pile stay until they land
		if is_instance_valid(c) and not left.has(c) and not c.get_meta("flying", false):
			c.hide()
			c.queue_free()
	cards = list
	order = next
	hovered = null
	selected = null
	for c in cards:
		add_child(c)
		c.face.position.y = 0
		c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
		if c.selected:
			selected = c
	var still := Feel.reduced()
	var dealt := 0
	for c in order:
		var slot := _slot_of(c, false)
		if from.has(c):
			c.take_motion(from[c])
			if still:                   # motion switched off in the middle of a deal
				c.wait = 0.0
				c.flip = -1.0
				c.show_back(false)
				c.face.visible = true
			if from[c] == pressed:      # the press goes on over a new view
				_held = c
				c._down_at = pressed._down_at
				c.grab = pressed.grab
			if from[c] == held_old:
				_drag["card"] = c
		else:
			_snap(c, slot)
			if fresh.has(c) and returning.has(c.key):       # home from where it was sent, face up
				if not still:
					c.s_pos = _local(returning[c.key]) - c.pivot_offset
					c.s_scale = 0.3
					_place(c)
				returning.erase(c.key)
				Sfx.play("card_drop")
			elif fresh.has(c) and not still and deck != null and deck.is_inside_tree():
				c.s_pos = _local(deck.get_global_rect().get_center()) - c.pivot_offset + Vector2(0, c.size.y * 0.15)
				c.s_scale = 0.32
				c.s_rot = -0.3
				c.wait = 0.02 + DEAL * dealt
				c.flip = 0.0
				c.show_back(true)
				c.back.visible = false
				c.face.visible = false
				dealt += 1
	var gone := 0
	for c in left:
		if same and not still and pile != null:
			_fly(c, pile.get_global_rect().get_center(), false, 0.045 * gone)
			gone += 1
		else:
			c.queue_free()
	if not _drag.is_empty() and not order.has(_drag["card"]):
		_drag = {}
	if not known and order.is_empty():
		_memory.erase(seat)
	else:
		_remember()
	# a card under the pointer comes back already raised, with no drop and pop
	if _drag.is_empty() and not _is_blocked():
		hovered = _pick(_pointer - global_position, order[was_at] if was_at >= 0 and was_at < order.size() else null)
		if hovered != null and not from.has(hovered) and not fresh.has(hovered):
			_snap(hovered, _slot_of(hovered, true))
	layout(true)


func _remember() -> void:
	_memory[seat] = order.map(func(c): return c.key)


func _local(global: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * global


func _snap(c: FMCard, slot: Array) -> void:
	c.s_pos = slot[0]
	c.s_rot = slot[1]
	c.s_scale = slot[2]
	c.v_pos = Vector2.ZERO
	c.v_rot = 0.0
	c.v_scale = 0.0
	_place(c)


func _place(c: FMCard) -> void:
	var x := 0.0
	if c.shake >= 0.0:
		x = sin(c.shake * 58.0) * 9.0 * (1.0 - c.shake / 0.32)
	var turn := 1.0
	if c.flip >= 0.0 and c.wait <= 0.0:
		turn = maxf(0.03, absf(cos(PI * clampf(c.flip / 0.3, 0.0, 1.0))))
	c.position = c.s_pos + Vector2(x, 0)
	c.rotation = c.s_rot + c.wob
	c.scale = Vector2(turn, 1.0) * c.s_scale * (1.0 + absf(c.wob) * 0.45)
	c.queue_redraw()


func _hover(c: FMCard, on: bool) -> void:
	if on:
		_set_hovered(c)
	elif hovered == c:
		_set_hovered(null)


func _set_hovered(c: FMCard) -> void:
	hovered = c
	if c != null:
		Sfx.play("card_hover")
		if not Feel.reduced():
			c.v_wob = 1.5 if c.s_rot <= 0.0 else -1.5
	layout(true)


## A try that can't work: a short sideways shake, and why.
func refuse(c: FMCard, why: String) -> void:
	Sfx.play("disabled")
	if not Feel.reduced():
		c.shake = 0.0
	# above where the card stands when raised, so that the words never lie across it
	var x := (c.get_global_transform() * (c.size * 0.5)).x
	Feel.say(c, why, Vector2(x, global_position.y + size.y - c.size.y * GROW - 4.0))
	set_process(true)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:       # look again: the hover is lost when the pointer leaves the window or no motion was heard
			_pointer = ev.position
			var at: FMCard = null if _is_blocked() else _pick(_pointer - global_position, hovered)
			if at != hovered:
				_set_hovered(at)
		elif not _drag.is_empty():
			_let_go()
		_held = hovered if ev.pressed and hovered != null else null
		_held_at = ev.position
	if not _drag.is_empty() and ((ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT)):
		if not _drag["out"]:        # out of the hand the screen takes it back itself
			order.assign(_drag["was"])
			get_viewport().set_input_as_handled()
		_drag = {}
		layout(true)
		return
	if not ev is InputEventMouseMotion:
		return
	_pointer = ev.position
	# followed here and not in the card: whatever lies over or under the pointer, the held card comes along
	if _drag.is_empty() and _held != null and _held.draggable and _pointer.distance_to(_held_at) > DRAG_FROM:
		var c := _held
		_held = null
		c._down_at = null
		c.grab = c.get_global_transform().affine_inverse() * _held_at
		_drag = {"card": c, "grab": c.grab, "press": _local(_held_at), "out": false, "hold": _local(_held_at),
			"vel": Vector2.ZERO, "was": order.duplicate()}
		hovered = null
		Sfx.play("card_pick")
		layout(true)
	if not _drag.is_empty():
		if not (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_let_go()      # let go somewhere we never heard about
		else:
			_drag_on()
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # a press keeps hold of its card
		return
	var at: FMCard = null if _is_blocked() else _pick(_pointer - global_position, hovered)
	if at != hovered:
		_set_hovered(at)
	elif at != null:
		set_process(true)        # the tilt follows the pointer


## The held card moved: up over the board it goes to the screen to be played; in the hand it finds a new place.
func _drag_on() -> void:
	var at := _local(_pointer)
	var c: FMCard = _drag["card"]
	var edge := size.y - peek_height()
	var k: float = c.scale_k
	if not _drag["out"]:
		if at.y < minf(edge, float(_drag["press"].y) - 70.0 * k):
			if c.disabled:
				if not _drag.get("told", false):
					_drag["told"] = true
					refuse(c, "You have ended your turn.")
			else:
				_drag["out"] = true
				if c.why != "":
					refuse(c, c.why)
				c.drag_started.emit()      # the screen lays out its drop targets and calls carry()
		else:
			var n := order.size()
			var centre: float = at.x - (float(_drag["grab"].x) - c.size.x * 0.5) * c.s_scale
			var i := clampi(int(round((centre - size.x * 0.5) / maxf(1.0, _spacing()) + (n - 1) * 0.5)), 0, n - 1)
			if i != order.find(c):
				order.erase(c)
				order.insert(i, c)
				Sfx.play("card_hover")
				layout(true)
	elif at.y > edge + 14.0:
		_drag["out"] = false
		came_back.emit()
	set_process(true)


func _let_go() -> void:
	if not _drag.is_empty() and not _drag["out"]:
		Sfx.play("card_drop")
		_remember()
	_drag = {}
	layout(true)


# ------------------------------------------------------------------ out of the hand
## The screen's ghost of card i takes over from the card itself and follows the pointer.
func carry(ghost: FMCard, i: int, grab: Vector2) -> void:
	_carry = ghost
	_carry_small = false
	ghost.pivot_offset = Vector2(ghost.size.x * 0.5, ghost.size.y)
	ghost.in_fan = true
	ghost.face.position.y = 0
	if i >= 0 and i < cards.size():
		ghost.take_motion(cards[i])
		ghost.wait = 0.0
		ghost.flip = -1.0
		ghost.shake = cards[i].shake
	if _drag.is_empty():          # picked up by other means than a drag of ours
		var at := _local(_pointer) if _pointer.x > -1e5 else _local(get_viewport().get_mouse_position())
		_drag_hold = at
		_drag_vel = Vector2.ZERO
	else:
		_drag_hold = _drag["hold"]
		_drag_vel = _drag["vel"]
	_carry_grab = grab
	_step_carry(0.0)
	set_process(true)


## Over a box the card shrinks and hangs under its lower edge (`edge`, in viewport coordinates), clear of the words.
func carry_small(on: bool, edge := 0.0) -> void:
	_carry_small = on
	_carry_edge = edge
	set_process(true)


## Card i takes up where the ghost is, and goes home from there.
func take_back(i: int, ghost: FMCard) -> void:
	_carry = null
	if i < 0 or i >= cards.size() or ghost == null:
		return
	var c: FMCard = cards[i]
	c.take_motion(ghost)
	c.v_pos = _drag_vel
	c.position = c.s_pos
	c.visible = true
	if not _drag.is_empty():
		_drag["card"] = c
		_drag["hold"] = _drag_hold
		_drag["vel"] = _drag_vel
	_place(c)
	set_process(true)


## Card i has been played: it shrinks into the place it was dropped, or else arcs to the discard pile.
func gone(i: int) -> void:
	if i < 0 or i >= cards.size():
		return
	var c: FMCard = cards[i]
	order.erase(c)
	if hovered == c:
		hovered = null
	if Feel.reduced():
		c.visible = false
		Sfx.play("card_play")
		return
	c.visible = true
	if c.frame == "card_rite":
		Sfx.play("rite")
	elif c.frame == "card_intrigue":
		Sfx.play("spy")
	var into := play_into != Vector2.INF
	if into or pile != null:
		Sfx.play("card_play")
		_fly(c, play_into if into else pile.get_global_rect().get_center(), into, 0.0)


func _fly(c: Control, to_global: Vector2, into: bool, delay: float) -> void:
	c.set_meta("flying", true)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = 90
	var mid := c.get_transform() * (c.size * 0.5)
	var to := _local(to_global)
	var up := 30.0 if into else 150.0
	_flyers.append({"c": c, "t": -delay, "dur": 0.24 if into else 0.34, "from": mid, "to": to,
		"ctrl": Vector2(lerpf(mid.x, to.x, 0.45), minf(mid.y, to.y) - up), "s": c.scale.x, "end": 0.04 if into else 0.2,
		"r": c.rotation, "spin": 0.0 if into else 0.5 * signf(to.x - mid.x), "into": into})
	set_process(true)


## The discards go back under the draw pile.
func reshuffle() -> void:
	Sfx.play("shuffle", 0.02)
	if Feel.reduced() or deck == null or pile == null:
		return
	var sz := Vector2(64, 84)
	for i in 6:
		var b := FMCard.card_back(sz)
		b.pivot_offset = sz * 0.5
		add_child(b)
		var a := _local(pile.get_global_rect().get_center())
		var z := _local(deck.get_global_rect().get_center())
		b.position = a - sz * 0.5
		b.visible = false
		_flyers.append({"c": b, "t": -0.05 * i, "dur": 0.42, "from": a, "to": z, "ctrl": Vector2((a.x + z.x) * 0.5, a.y - 190.0 - 14.0 * i),
			"s": 1.0, "end": 0.9, "r": 0.0, "spin": -0.25, "into": false, "back": true})
	set_process(true)


# ------------------------------------------------------------------ motion
func _process(delta: float) -> void:
	advance(delta)


## One frame of every spring. Public so that tests can drive it at any frame rate.
func advance(delta: float) -> void:
	var dt := minf(delta, 0.05) * Feel.speed()
	var busy_ := false
	for c in order:
		if is_instance_valid(c):
			busy_ = _step(c, dt) or busy_
	if _carry != null and is_instance_valid(_carry):
		busy_ = _step_carry(dt) or busy_
	else:
		_carry = null
	for f in _flyers.duplicate():
		var c: Control = f["c"]
		if not is_instance_valid(c):
			_flyers.erase(f)
			continue
		busy_ = true
		var began: bool = f["t"] >= 0.0
		f["t"] += dt
		if f["t"] < 0.0:
			continue
		if not began:
			c.visible = true
			if not f["into"] and not f.get("back", false):
				Sfx.play("card_discard")
		var k := clampf(f["t"] / f["dur"], 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var mid: Vector2 = (f["from"] as Vector2).lerp(f["ctrl"], e).lerp((f["ctrl"] as Vector2).lerp(f["to"], e), e)
		var s: float = lerpf(f["s"], f["end"], e * e if f["into"] else e)
		c.rotation = f["r"] + f["spin"] * e
		c.scale = Vector2(s, s)
		c.position = mid - c.pivot_offset - (c.size * 0.5 - c.pivot_offset).rotated(c.rotation) * s
		c.modulate.a = 1.0 - clampf((k - 0.8) / 0.2, 0.0, 1.0)
		if k >= 1.0:
			_flyers.erase(f)
			c.queue_free()
	if not busy_:
		set_process(false)


func _step(c: FMCard, dt: float) -> bool:
	if c.wait > 0.0:
		if covered.is_valid() and covered.call():
			return true
		c.wait -= dt
		if c.wait > 0.0:
			return true
		c.wait = 0.0
		Sfx.play("card_draw")
		c.show_back(true)
	var moving := false
	var held: bool = not _drag.is_empty() and _drag["card"] == c and not _drag["out"]
	var slot := _slot_of(c, c == hovered)
	var lift := 1.0 if held else 0.45 if c == hovered else 0.2 if c == selected else 0.0
	if held:
		var h := Feel.spring(_drag["hold"], _drag["vel"], _local(_pointer), 34.0, 1.0, dt)
		_drag["hold"] = h[0]
		_drag["vel"] = h[1]
		moving = true
		_swing(c, h[1], 1.12, dt)
		c.s_pos = h[0] - c.pivot_offset - (_drag["grab"] - c.pivot_offset).rotated(c.s_rot) * c.s_scale
		c.v_pos = h[1]
		if Feel.reduced():
			c.s_pos = _local(_pointer) - c.pivot_offset - (_drag["grab"] - c.pivot_offset) * c.s_scale
	else:
		var rot: float = slot[1]
		if c == hovered and not Feel.reduced():      # a small lean toward the pointer
			var centre: float = slot[0].x + c.size.x * 0.5
			rot += clampf((_local(_pointer).x - centre) / c.size.x, -0.5, 0.5) * 0.07
		if Feel.reduced():
			c.s_pos = slot[0]
			c.s_rot = rot
			c.s_scale = slot[2]
		else:
			var p := Feel.spring(c.s_pos, c.v_pos, slot[0], 22.0, 0.86, dt)
			var r := Feel.spring(c.s_rot, c.v_rot, rot, 20.0, 0.5, dt)
			var s := Feel.spring(c.s_scale, c.v_scale, slot[2], 24.0, 0.66, dt)
			c.s_pos = p[0]
			c.v_pos = p[1]
			c.s_rot = r[0]
			c.v_rot = r[1]
			c.s_scale = s[0]
			c.v_scale = s[1]
			if c.s_pos.distance_to(slot[0]) < 0.3 and c.v_pos.length() < 4.0 and absf(c.s_rot - rot) < 0.002 and absf(c.v_rot) < 0.02 \
					and absf(c.s_scale - slot[2]) < 0.001 and absf(c.v_scale) < 0.01:
				c.s_pos = slot[0]
				c.v_pos = Vector2.ZERO
				c.s_rot = rot
				c.v_rot = 0.0
				c.s_scale = slot[2]
				c.v_scale = 0.0
			else:
				moving = true
	moving = _extras(c, lift, dt) or moving
	_place(c)
	return moving


## The swing of a card in the fingers: with sideways speed, and a damped wobble when it stops.
func _swing(c: FMCard, vel: Vector2, grow: float, dt: float) -> void:
	if Feel.reduced():
		c.s_rot = 0.0
		c.v_rot = 0.0
		c.s_scale = grow
		return
	var r := Feel.spring(c.s_rot, c.v_rot, clampf(vel.x * 0.00024, -SWING, SWING), 17.0, 0.34, dt)
	c.s_rot = clampf(r[0], -SWING, SWING)
	c.v_rot = r[1]
	var s := Feel.spring(c.s_scale, c.v_scale, grow, 26.0, 0.55, dt)
	c.s_scale = s[0]
	c.v_scale = s[1]


func _extras(c: FMCard, lift: float, dt: float) -> bool:
	var moving := false
	if Feel.reduced():
		c.wob = 0.0
		c.v_wob = 0.0
		c.lift = lift
	else:
		var w := Feel.spring(c.wob, c.v_wob, 0.0, 34.0, 0.24, dt)
		c.wob = w[0]
		c.v_wob = w[1]
		if absf(c.wob) < 0.0015 and absf(c.v_wob) < 0.05:
			c.wob = 0.0
			c.v_wob = 0.0
		else:
			moving = true
		c.lift = move_toward(c.lift, lift, dt / 0.14)
		moving = moving or c.lift != lift
	if c.flip >= 0.0 and c.wait <= 0.0:
		c.flip += dt
		if c.flip >= 0.3:
			c.flip = -1.0
			c.show_back(false)
		else:
			c.show_back(c.flip < 0.15)
			moving = true
	if c.shake >= 0.0:
		c.shake += dt
		if c.shake >= 0.32:
			c.shake = -1.0
		else:
			moving = true
	return moving


func _step_carry(dt: float) -> bool:
	var c := _carry
	var target := _local(_pointer) if _pointer.x > -1e5 else _drag_hold
	if _carry_small:
		target.y = _local(Vector2(0.0, _carry_edge)).y + _carry_grab.y * 0.42 - 14.0
	var h := Feel.spring(_drag_hold, _drag_vel, target, 34.0, 1.0, dt)
	_drag_hold = h[0]
	_drag_vel = h[1]
	if Feel.reduced():
		_drag_hold = target
		_drag_vel = Vector2.ZERO
	var grow := 0.42 if _carry_small else 1.08
	var was_scale := c.s_scale
	_swing(c, _drag_vel, grow, dt)
	var moving: bool = _drag_hold.distance_to(target) > 0.3 or _drag_vel.length() > 4.0 or absf(c.s_rot) > 0.002 \
			or absf(c.v_rot) > 0.02 or absf(c.s_scale - grow) > 0.001 or absf(was_scale - c.s_scale) > 0.0005
	moving = _extras(c, 0.35 if _carry_small else 1.0, dt) or moving
	c.s_pos = _drag_hold - c.pivot_offset - (_carry_grab - c.pivot_offset).rotated(c.s_rot) * c.s_scale
	var origin := get_global_transform().origin - (c.get_parent() as CanvasItem).get_global_transform().origin
	_place(c)
	c.position += origin
	return moving


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		for c in order:
			_snap(c, _slot_of(c, c == hovered))
		layout(true)
	elif what == NOTIFICATION_WM_MOUSE_EXIT:
		_pointer = Vector2(-1e6, -1e6)
		if hovered != null:
			_set_hovered(null)


func _is_blocked() -> bool:
	return blocked.is_valid() and blocked.call()


## Which card the pointer is on. Along the resting strip it goes by the resting places, so that sliding sideways
## walks through the hand one card at a time; above the strip the raised card is kept while the pointer is on it.
## A card still on its way is also found where it is drawn.
func _pick(at: Vector2, current: FMCard) -> FMCard:
	var on_current := order.has(current) and _holds(_slot_of(current, true), current, at)
	if on_current and at.y < size.y - peek_height():
		return current
	var by: Array = order.duplicate()
	by.reverse()
	if selected != null and order.has(selected):
		by.push_front(selected)
	for c in by:
		if _holds(_slot_of(c, false), c, at):
			return c
	if on_current:
		return current
	for c in by:
		if c.wait <= 0.0 and _holds([c.position, c.rotation, c.s_scale], c, at):
			return c
	return null


func _holds(slot: Array, c: FMCard, at: Vector2) -> bool:
	var xf := Transform2D(slot[1], Vector2(slot[2], slot[2]), 0.0, slot[0] + c.pivot_offset) * Transform2D(0.0, -c.pivot_offset)
	return Rect2(Vector2.ZERO, c.size).has_point(xf.affine_inverse() * at)


func _spacing() -> float:
	var n := order.size()
	var w: float = order[0].size.x if n > 0 else FMCard.BASE.x * 0.5
	return minf(w * 0.94, maxf(0.0, size.x - w * 1.2) / maxf(1.0, n - 1))


## [position, rotation, scale] of a card, resting or popped up.
func _slot_of(c: FMCard, up: bool) -> Array:
	var n := order.size()
	var w := c.size.x
	var h := c.size.y
	var t := float(order.find(c)) - (n - 1) * 0.5
	var spacing := _spacing()
	var ang := deg_to_rad(t * minf(TILT, SPREAD / maxf(1.0, n - 1)))
	var x := size.x * 0.5 + t * spacing - w * 0.5
	var y := size.y - peek_height() + DROP * pow(t / maxf(1.0, (n - 1) * 0.5), 2)
	if up:      # over the part that showed, with the bottom edge on the bottom of the screen
		x += (h - peek_height() * 0.5) * sin(ang)
		return [Vector2(x, size.y - h), 0.0, GROW]
	if c == selected:
		return [Vector2(x, y - RAISE), ang, 1.06]
	return [Vector2(x, y), ang, 1.0]


## Order the cards front to back and let each find its slot.
func layout(animate: bool) -> void:
	var top: FMCard = _drag.get("card")
	if not _drag.is_empty() and _drag["out"]:
		top = null
	for i in order.size():
		var c: FMCard = order[i]
		c.z_index = 120 if c == top else 100 if c == hovered else (50 if c == selected else i)
		if (not animate or Feel.reduced()) and c != top:
			_snap(c, _slot_of(c, c == hovered))
	# clicks go by tree order, not z_index: the raised card must also be the last child
	for i in order.size():
		move_child(order[i], -1)
	for c in [selected, hovered, top]:
		if c != null and order.has(c):
			move_child(c, -1)
	set_process(true)
