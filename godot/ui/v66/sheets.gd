## The V6.6 sheets: full screens that open over the map and close back to the same view. One file each under sheets/.
## Facts come from the view models (e.look, e.pol, e.cards, e.stand, e.deck); everything is done through table.send().
extends Control

const C := preload("res://ui/v66/sheets/common.gd")
const SHEETS := {
	"dispatch": preload("res://ui/v66/sheets/dispatch.gd"),
	"trade": preload("res://ui/v66/sheets/trade.gd"),
	"deal": preload("res://ui/v66/sheets/deal.gd"),
	"nations": preload("res://ui/v66/sheets/nations.gd"),
	"armies": preload("res://ui/v66/sheets/armies.gd"),
	"deck": preload("res://ui/v66/sheets/deck.gd"),
	"battle": preload("res://ui/v66/sheets/battle.gd"),
	"report": preload("res://ui/v66/sheets/report.gd"),
	"end": preload("res://ui/v66/sheets/end.gd"),
}

var t                              # the table
var sheet := ""
var arg: Variant = null
var ui := {}                       # what is chosen on the open sheet; kept over refreshes, gone on open()
var body: VBoxContainer            # scrolls
var foot: VBoxContainer            # stays in sight: the confirming button lives here
var _panel: PanelContainer
var _title: Label
var _note: Label
var _scroll: ScrollContainer
var _pad: MarginContainer          # holds the body; its height is what the sheet follows
var _queued := false

## what the sheets read
var me: int:
	get:
		return int(t.me)
var e:
	get:
		return t.e
var s: GameState:
	get:
		return t.e.s
var player: PlayerState:
	get:
		return t.e.s.players[int(t.me)]


func _init(table = null) -> void:
	t = table
	name = "Sheets"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = FM.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_place)      # the table calls refresh() when an order lands, online too


func is_open() -> bool:
	return visible


func open(sheet_name: String, sheet_arg: Variant = null) -> void:
	if not SHEETS.has(sheet_name):
		return
	sheet = sheet_name
	arg = sheet_arg
	ui = {}
	visible = true
	move_to_front()
	_build()


func close() -> void:
	if not visible:
		return
	visible = false
	sheet = ""
	_clear()
	if t.has_method("close_sheet"):      # the table gives the map its keys back
		t.close_sheet()


## Rebuild what is open, where it was scrolled to. The table may call this after any change.
func refresh() -> void:
	_queued = false
	if visible:
		var at := _scroll.scroll_vertical if _scroll != null else 0
		_build()
		_scroll.set_deferred("scroll_vertical", at)


func _later() -> void:
	if visible and not _queued:
		_queued = true
		refresh.call_deferred()


func can_act() -> bool:
	return t.my_turn() and not s.over


## Every order goes through here.
func send(cmd: Dictionary) -> void:
	if not can_act():
		return
	var ok: Variant = t.send(cmd)
	if ok is bool and not ok:
		ui["refused"] = true      # the table's red line is behind the sheet
	_later()


## A button that gives an order: shut, with the reason, when `why` says so or it is not the player's turn.
func order_button(text: String, cb: Callable, why := "", style := "btn", size := 16) -> Button:
	var shut := why
	if shut == "" and not can_act():
		shut = "You can read this now, but not act."
	var b := FM.button(text, cb, style, size)
	b.disabled = shut != ""
	b.tooltip_text = shut
	b.set_meta("order", true)
	return b


## Close, and take the player to a place on the map.
func go(id: String, kind := "region", what: Variant = null) -> void:
	close()
	t.focus(id)
	t.select(kind, id if what == null else what)


func _unhandled_key_input(ev: InputEvent) -> void:
	_esc(ev)


func _input(ev: InputEvent) -> void:      # before the game menu hears it
	_esc(ev)


func _esc(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _gui_input(ev: InputEvent) -> void:      # only what the panel did not take: a click beside it
	if ev is InputEventMouseButton:
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _panel.get_rect().has_point(ev.position):
			close()
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FM.DIM)


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_panel = null
	body = null
	foot = null
	_scroll = null


func _build() -> void:
	_clear()
	var script = SHEETS[sheet]
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override("panel", FM.box("panel", 26, 22))
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_title = FM.title(script.title(self), 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_note = FM.italic("", 15, FM.RED)
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if s.over:
		_note.text = "" if sheet == "end" else "The game is over."
	elif not t.my_turn():
		_note.text = "Sealed: you can read, not act."
	elif ui.get("refused", false):
		_note.text = "That can't be done now."
	head.add_child(_note)
	var x := FM.button("Close", close, "btn", 15)
	x.name = "Close"
	x.tooltip_text = "Close (Esc)"
	head.add_child(x)
	v.add_child(head)
	v.add_child(FM.rule())

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 4)
	pad.add_theme_constant_override("margin_right", 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pad)
	_pad = pad
	body = VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 10)
	pad.add_child(body)
	v.add_child(_scroll)
	foot = VBoxContainer.new()
	foot.name = "Foot"
	foot.add_theme_constant_override("separation", 6)
	v.add_child(foot)
	# wrapped labels ask for a great height before they know their width: hold the panel to the screen once they do
	_panel.minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	_pad.minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	script.build(self)
	if foot.get_child_count() > 0:
		v.add_child(FM.rule())
		v.move_child(v.get_child(-1), foot.get_index())
	_place()


## As tall as its content, up to the most a sheet may be (then the body scrolls), in the middle of the screen.
func _place() -> void:
	if _panel == null:
		return
	var room := size if size.x > 1.0 else get_viewport_rect().size
	var wide: float = SHEETS[sheet].WIDE
	var w := minf(room.x - 64.0, wide)
	var most := minf(room.y - 44.0, 840.0)
	_panel.custom_minimum_size = Vector2(w, 0)
	var rest := _panel.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(_pad.get_combined_minimum_size().y, 0.0, maxf(0.0, most - rest))
	var h := minf(rest + _scroll.custom_minimum_size.y, most)
	_panel.size = Vector2(w, h)
	_place_again.call_deferred(Vector2(w, h))
	_panel.position = ((room - _panel.size) * 0.5).floor()
	queue_redraw()


func _place_again(want: Vector2) -> void:
	if _panel != null:
		_panel.size = want
		_panel.position = (((size if size.x > 1.0 else get_viewport_rect().size) - _panel.size) * 0.5).floor()
