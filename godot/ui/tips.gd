## Every tooltip in the game: a small paper card that comes at once and follows what the pointer is on. App adds one;
## Godot's own tooltips are off (gui/timers/tooltip_delay_sec in project.godot).
## It shows the control's tooltip_text (or its parents', as Godot would): a short first line becomes the title. If the
## pointer is on an icon, what that icon means follows below, from data/v4/icon_tips.json, so every icon explains itself.
## A control may still build its own card with _make_custom_tooltip(), and `under` (a Callable) says how high it may start.
## A card under the pointer has its keywords beside it (ui/card_tips.gd), and so does whatever an icon on a card
## means: those stand at the card's edge, not at the pointer. A control with the meta "tip_card", a Callable(at) ->
## {key, wait, make} or {}, builds its own tip for the spot (the map: ui/land_tip.gd).
extends CanvasLayer

const WAIT := 0.14               # seconds before the first card
const NEXT := 0.5                # for this long after one card, the next comes without waiting
const WIDE := 340.0
const TITLE_MOST := 44           # a longer first line is a sentence, not a title
const CARD_WAIT := 0.25          # seconds on a game card before its keywords
const CardTips := preload("res://ui/card_tips.gd")

static var _means := {}          # icon -> [name, text]
static var _means66 := {}        # the V6.6 table, kept apart from the others'

## meanings that have no picture of their own, and the one they borrow
const ART := {"good_machines": "engineer", "good_arms": "guns"}

var card: Control
var _edge: Control = null        # the card the tip stands beside; null: it follows the pointer
var _quiet := ""                 # a spot's tip that was clicked away
var _on := ""                    # what the card is about
var _wait := 0.0
var _since := 99.0               # since a card was last up
var _at := Vector2(-1, -1)        # the pointer
var _was_at := Vector2(-1, -1)
var _hushed: Control = null      # clicked: quiet until the pointer goes elsewhere


const CAMPAIGN_MEANINGS := {
	"gold": ["Gold", "Pays freight, deals, projects and upkeep."],
	"grain": ["Grain", "Feeds people and armies and supplies expeditions and settlements."],
	"lux": ["Luxuries", "Used in projects, policies and dealings with the old powers."],
	"energy": [],
	"honours": [],
	"levy": [],
	"vp": ["National standing", "Current national power and lasting accomplishments. Highest standing at the end wins."],
	"score": ["National standing", "Industry, Prosperity, Commerce, Sovereignty and Legacy."],
	"reputation": ["Reputation", "Affects diplomacy and charter income. Below 4, rivals can attack without a reputation penalty."],
	"restless": ["Restless", "Production has stopped here. Resolve its Disorder to calm the site."],
	"muster": ["Recruit", "Raise units using a Regimental Commission or an emergency levy at the capital."],
	"expand": ["Settlement", "Use a Settlement Charter to fund settlement beside a holding."],
	"develop": ["Construction", "Build at a suitable site using an order from your hand."],
	"caravan": ["Freight", "Open a route with a Freight Charter. Deliveries between nations depend on goods, demand and capacity."],
	"voyage": [],
	"route": ["Trade routes", "Markets, Harbours and port policy can expand your route network."],
	"land": ["Territory", "Ground that can support residents, local production and construction."],
}


func _ready() -> void:
	name = "Tips"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


static func means(icon: String) -> Array:
	# V6.6 has its own words; an icon it does not name falls through to the common table
	if App.match_ != null and App.match_.rules.has_v66_rules():
		if _means66.is_empty():
			_means66 = JSON.parse_string(FileAccess.get_file_as_string("res://data/v66/icon_tips.json"))["ICON_TIPS"]
		if _means66.has(icon):
			return _means66[icon]
	if App.match_ != null and App.match_.rules.has_v65_rules() and CAMPAIGN_MEANINGS.has(icon):
		return CAMPAIGN_MEANINGS[icon]
	if _means.is_empty():
		_means = JSON.parse_string(FileAccess.get_file_as_string("res://data/v4/icon_tips.json"))["ICON_TIPS"]
	return _means.get(icon, [])


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_at = ev.position
	if ev is InputEventMouseButton and ev.pressed:
		_hushed = get_viewport().gui_get_hovered_control()
		_quiet = _on
		_drop()


func _process(delta: float) -> void:
	_since = 0.0 if card != null else _since + delta
	var c := get_viewport().gui_get_hovered_control()
	if c != _hushed:
		_hushed = null
	if get_viewport().gui_is_dragging() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drop()
		return
	var held := _held_card()
	if held != null and (c == null or c == held or not c.has_meta("icon")):
		_keywords(held, "", delta)
		return
	if c != null and c.has_meta("tip_card"):
		_spot(c, delta)
		return
	_quiet = ""
	if c == null or _hushed != null:
		_drop()
		return
	var at := _at
	var said := said_at(c, at)
	var icon := icon_at(c, at)
	var on_card := card_of(c)
	if on_card is FMCard and means(icon).is_empty():
		_keywords(on_card, said[0], delta)
		return
	if said[0] == "" and means(icon).is_empty():
		_drop()
		return
	var key := "%d|%s|%s" % [said[1].get_instance_id() if said[1] != null else 0, said[0], icon]
	if key != _on:
		_drop()
		_on = key
		_wait = 0.0 if _since < NEXT else WAIT
	if card == null:
		_wait -= delta
		if _wait <= 0.0:
			_edge = on_card
			_show(said[0], said[1], icon)
	if card != null:
		_place(at, said[1])


## The card raised in the hand, if any.
func _held_card() -> FMCard:
	for h in get_tree().get_nodes_in_group("card_hands"):
		var up: FMCard = h.hovered_card()
		if up != null:
			return up
	return null


## The game card c is, or lies on: a card itself, an offer box holding one card, or a unit's or army's card.
static func card_of(c: Control) -> Control:
	var x: Node = c
	while x is Control:
		if x is FMCard or x.has_meta("card"):
			return x
		if x is BaseButton:
			var inside := x.find_children("*", "FMCard", true, false)
			if inside.size() == 1:
				return inside[0]
		x = x.get_parent()
	return null


func _keywords(of: FMCard, said: String, delta: float) -> void:
	var key := "card|%d|%s|%s" % [of.get_instance_id(), of.why, said]
	if key != _on:
		_drop()
		_on = key
		_wait = CARD_WAIT
	if card == null:
		_wait -= delta
		if _wait <= 0.0:
			var stack := CardTips.build(of, said)
			if stack != null:
				_edge = of
				_raise(stack)
	if card != null:
		_place(_at, null)


## The tip for a spot inside a control: it waits for the pointer to rest, then changes at once from spot to spot.
func _spot(c: Control, delta: float) -> void:
	var tip: Dictionary = {}
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		tip = (c.get_meta("tip_card") as Callable).call(_at)
	if tip.is_empty() or tip["key"] == _quiet:
		_drop()
		return
	_quiet = ""
	var key: String = "spot|" + String(tip["key"])
	var moved := _at.distance_to(_was_at) > 3.0
	_was_at = _at
	if key != _on:
		var up := card != null and _on.begins_with("spot|")
		_drop()
		_on = key
		_wait = 0.0 if up else float(tip["wait"])
	elif card == null and moved:        # not resting yet
		_wait = float(tip["wait"])
	if card == null:
		_wait -= delta
		if _wait <= 0.0:
			_raise(_paper((tip["make"] as Callable).call()))
	if card != null:
		_place(_at, null)


func _drop() -> void:
	_on = ""
	_edge = null
	if card != null:
		card.queue_free()
		card = null


## [text, the control it belongs to]: the first with something to say, from c upwards.
static func said_at(c: Control, at: Vector2) -> Array:
	var x: Node = c
	while x is Control:
		var text: String = x.get_tooltip(x.get_global_transform_with_canvas().affine_inverse() * at)
		if text.strip_edges() != "":
			return [text.strip_edges(), x]
		if x.mouse_filter == Control.MOUSE_FILTER_STOP:
			break
		x = x.get_parent()
	return ["", null]


## The name of the icon drawn under the pointer, in c or anything it covers.
static func icon_at(c: Control, at: Vector2) -> String:
	var best := ""
	var small := INF
	var stack: Array = [c]
	while not stack.is_empty():
		var x: Control = stack.pop_back()
		if not x.visible or not Rect2(Vector2.ZERO, x.size).has_point(x.get_global_transform_with_canvas().affine_inverse() * at):
			continue
		if x.has_meta("icon") and x.size.x * x.size.y <= small:
			small = x.size.x * x.size.y
			best = x.get_meta("icon")
		for k in x.get_children():
			if k is Control:
				stack.append(k)
	return best


func _show(text: String, from: Control, icon: String) -> void:
	var own: Object = from._make_custom_tooltip(text) if from != null and from.has_method("_make_custom_tooltip") else null
	_raise(_paper(own if own is Control else _page(text, icon)))


## One paper card around what it says.
static func _paper(inside: Control) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 14, 10))
	pc.add_child(inside)
	return pc


func _raise(made: Control) -> void:
	card = made
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in card.find_children("*", "Control", true, false):
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.reset_size()


static func _page(text: String, icon: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var lines := text.split("\n", false)
	var m := means(icon)
	var title := ""
	if lines.size() > 1 and lines[0].length() <= TITLE_MOST:
		title = lines[0]
		lines.remove_at(0)
	if title != "":
		v.add_child(FM.label(title.trim_suffix("."), 16, FM.INK, "strong"))
	for l in lines:
		v.add_child(_line(l, FM.INK))
	if m.size() < 2:
		return v
	# the same word twice helps nobody
	var known: bool = text.strip_edges().trim_suffix(".").to_lower() == String(m[0]).to_lower()
	if known:
		for x in v.get_children():
			v.remove_child(x)
			x.free()
	elif text != "":
		v.add_child(FM.rule())
	v.add_child(FM.row([FM.icon_rect(ART.get(icon, icon), 26), FM.label(m[0], 15, FM.INK, "strong")], 6))
	if m[1] != "":
		v.add_child(_line(m[1], FM.INK_SOFT))
	return v


static func _line(text: String, tint: Color) -> Label:
	var l := FM.label(text, 15, tint)
	var w := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	return FM.wrap(l, WIDE) if w > WIDE else l


## Beside the pointer, or beside the game card it is about; always whole on the screen.
func _place(at: Vector2, from: Control) -> void:
	var room := get_viewport().get_visible_rect().size
	var s := card.get_combined_minimum_size()
	card.size = s
	var p := at + Vector2(16, 20)
	if _edge != null and is_instance_valid(_edge):
		var r := screen_rect(_edge)
		p = Vector2(r.end.x + 6.0, r.position.y)
		if p.x + s.x > room.x - 6.0:
			p.x = r.position.x - s.x - 6.0
	else:
		if from != null and "under" in from and from.under is Callable and from.under.is_valid():
			p.y = maxf(p.y, float(from.under.call()))
		if p.x + s.x > room.x - 6.0:
			p.x = at.x - s.x - 10.0
		if p.y + s.y > room.y - 6.0:
			p.y = at.y - s.y - 10.0
	card.position = p.clamp(Vector2(6, 6), (room - s - Vector2(6, 6)).max(Vector2(6, 6))).round()


## Where a control is drawn, turned and scaled as it is.
static func screen_rect(c: Control) -> Rect2:
	var xf := c.get_global_transform_with_canvas()
	var r := Rect2(xf * Vector2.ZERO, Vector2.ZERO)
	for corner in [Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y)]:
		r = r.expand(xf * corner)
	return r
