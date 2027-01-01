## The V6.6 choice popup: the options as square picture cards in the middle of the screen, over a dimmed map. Select,
## then confirm (a double click does both; with "confirm choices" off a click commits). The table owns the choice:
## picker_rows and picker_sel are read and written there, and a card only says what its row says.
## Rows: {"label", "run", "why", "lines": [words for the tooltip], "quote": e.cards.check(), "at", "warn", "spec",
## "icon"}. Rows with "kind" and "kind_label" are chosen in two steps: the kind, then the place.
extends PanelContainer

const Box := preload("res://ui/choice_box.gd")
const Kit := preload("res://ui/v66/kit.gd")
const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")
const Portrait := preload("res://ui/general_portrait.gd")
const SheetParts := preload("res://ui/v66/sheets/common.gd")
const Developments := preload("res://core/v4/developments.gd")
const GAP := 14.0
const SIDE := Vector2(150, 220)        # smallest and largest side of a card
const PER_ROW := 5
## what stands on a card: units (art/fm/units) and buildings (art/fm/buildings, one painting each)
const UNIT_ART := {"Militia": "Veche Militia", "Infantry": "Riflemen", "Guards": "Grenadiers", "Cavalry": "Dragoons",
	"Guns": "Artillery", "Engineers": "Sappers", "Engine": "Landship"}
const BUILDING_ART := {"power": "Steam Mill", "machine": "Engine Works", "arsenal": "Arsenal", "housing": "Tenements",
	"garden": "Botanical Garden", "granary": "Granary", "market": "Counting House", "port": "Drydock",
	"depot": "Rail Junction", "fort": "Barracks", "school": "Public School", "combine": "Steam Hammer"}
const AIM_ICON := {"annex": "land", "liberate": "favour", "open": "route", "arms": "war", "reparations": "reparations"}
## what a war aim wins, in a few words
const AIM_WORDS := {"annex": "take the region", "liberate": "free the region", "open": "open the way",
	"arms": "break their arms", "reparations": "they pay you"}
## a general's gift in a few words; the sentence of data/v4/war.json is the tooltip
const GENERAL_WORDS := {"Cavalier": "Cavalry +1 move, +1 attack", "Drillmaster": "never caught marching",
	"Quartermaster": "eats half Grain", "Sapper": "+1 siege, builds roads", "Stalwart": "+1 edge holding",
	"Pathfinder": "+1 sight, easy forest", "Marshal": "holds 12 units", "Admiral": "+1 gun per ship"}

var t                                  # ui/v66/table.gd
var title := ""
var go_word := "Play"
var step := 0                          # two steps: 0 the kind, 1 the place
var kind := ""                         # the kind chosen at step 0
var go: Button
var shade: ColorRect                   # the dimmed map under the popup; a click on it closes
var boxes: Array = []                  # the cards on show
var shown: Array = []                  # the row each card stands for
var cols := 1


func setup(table, title_: String, go_word_: String) -> void:
	t = table
	title = title_
	go_word = go_word_
	name = "Picker"
	z_index = 185
	add_theme_stylebox_override("panel", FM.box("panel", 20, 14))
	shade = ColorRect.new()
	shade.name = "PickShade"
	shade.color = Color(FM.INK, 0.3)
	shade.z_index = 184
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			t.cancel())
	t.add_child(shade)
	t.add_child(self)
	get_viewport().size_changed.connect(build)
	resized.connect(_centre)
	build()


func _exit_tree() -> void:
	if is_instance_valid(shade):
		shade.queue_free()


## Is the choice made in two steps?
func _stepped() -> bool:
	return not t.picker_rows.is_empty() and t.picker_rows[0].has("kind")


## The confirm button at the first of two steps goes on to the second. True: nothing was chosen yet.
func advance() -> bool:
	if not _stepped() or step != 0 or t.picker_sel < 0:
		return false
	kind = t.picker_rows[t.picker_sel]["kind"]
	step = 1
	t.picker_sel = _first_open(_rows_of(kind))
	build()
	return true


func back() -> bool:
	if step == 0:
		return false
	step = 0
	build()
	return true


## Arrow keys: by one card, or by a row of cards.
func move(dx: int, dy: int) -> void:
	var at: int = _card_of(t.picker_sel)
	if at < 0 or shown.is_empty():
		return
	_select(shown[clampi(at + dx + dy * cols, 0, shown.size() - 1)])


func _rows_of(k: String) -> Array:
	return range(t.picker_rows.size()).filter(func(i): return t.picker_rows[i]["kind"] == k)


func _why(i: int) -> String:
	return str(t.picker_rows[i].get("why", ""))


func _first_open(rows: Array) -> int:
	for i: int in rows:
		if _why(i) == "":
			return i
	return -1


## The card that stands for row `i`: its own, or at the first step its kind's.
func _card_of(i: int) -> int:
	if i < 0:
		return -1
	if _stepped() and step == 0:
		for c in shown.size():
			if t.picker_rows[shown[c]]["kind"] == t.picker_rows[i]["kind"]:
				return c
		return -1
	return shown.find(i)


static func _cost_of(row: Dictionary) -> String:
	var q: Dictionary = row.get("quote", {})
	return str([q.get("price", {}), int(q.get("uses", 0)), q.get("project", false)])


func build() -> void:
	if t == null or t.picker_rows.is_empty():
		return
	var rows: Array = t.picker_rows
	var first := _stepped() and step == 0
	shown = []
	if first:
		var seen := {}
		for i in rows.size():
			var k: String = rows[i]["kind"]
			if not seen.has(k):
				seen[k] = true
				var open := _first_open(_rows_of(k))
				shown.append(open if open >= 0 else i)
	else:
		shown = _rows_of(kind) if _stepped() else range(rows.size())
	for c in get_children():
		remove_child(c)
		c.queue_free()
	boxes = []

	# what is the same for every card is said once, over them
	var quoted: bool = shown.all(func(i): return rows[i].has("quote"))
	var one_cost: bool = quoted and shown.all(func(i): return _cost_of(rows[i]) == _cost_of(rows[shown[0]]))
	var one_why := _why(shown[0])
	if shown.size() < 2 or not shown.all(func(i): return _why(i) == one_why):
		one_why = ""
	var one_warn := str(rows[shown[0]].get("warn", ""))
	if not shown.all(func(i): return str(rows[i].get("warn", "")) == one_warn):
		one_warn = ""

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := FM.row([], 8)
	var said := FM.title(title + (": " + str(rows[shown[0]]["kind_label"]) if _stepped() and step == 1 else ""), 24)
	said.name = "Title"
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.custom_minimum_size.x = 36      # the title stays in the middle against the ×
	head.add_child(gap)
	head.add_child(said)
	var x := FM.button("×", t.cancel, "btn", 16)
	x.name = "Cancel"
	x.tooltip_text = "Close"
	x.focus_mode = Control.FOCUS_NONE
	head.add_child(x)
	v.add_child(head)
	if one_cost:
		var c := Kit.cost(rows[shown[0]]["quote"], 22, true)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(c)
	for red: String in [one_why, one_warn]:
		if red != "":
			var l := FM.label(red, 15, FM.RED, "strong")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Bits.still(l, str(rows[shown[0]].get("warn_said", red)))
			v.add_child(l)

	# how many fit in a row, and how big a square that leaves
	var vp: Vector2 = t.get_viewport_rect().size
	var n := shown.size()
	var widest := clampi(int((vp.x - 100.0 + GAP) / (SIDE.x + GAP)), 1, PER_ROW)
	cols = n if n <= widest else mini(widest, ceili(n / 2.0))
	var lines := ceili(float(n) / cols)
	var tall := vp.y - 220.0
	var side := clampf(minf((vp.x - 100.0 - GAP * (cols - 1)) / cols, (tall - GAP * (mini(lines, 2) - 1)) / mini(lines, 2)), SIDE.x, SIDE.y)
	# one picture height for the whole popup: room is kept for every line any card has
	var own_cost := quoted and not one_cost
	var used := 72.0
	if shown.any(func(i): return not _marks_of(rows[i]).is_empty() or _words_of(rows[i]) != ""):
		used += 24.0
	if own_cost:
		used += 24.0
	if one_why == "" and shown.any(func(i): return _why(i) != ""):
		used += 22.0
	if one_warn == "" and shown.any(func(i): return str(rows[i].get("warn", "")) != ""):
		used += 22.0
	var pic_size := Vector2(side - 2 * Box.PAD, maxf(54.0, side - used))
	var grid := VBoxContainer.new()
	grid.name = "Rows"
	grid.add_theme_constant_override("separation", int(GAP))
	var line: HBoxContainer
	for c in n:
		if c % cols == 0:
			line = HBoxContainer.new()
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_theme_constant_override("separation", int(GAP))
			grid.add_child(line)
		var i: int = shown[c]
		var b := _card(i, side, pic_size, first, own_cost, one_why, one_warn)
		boxes.append(b)
		line.add_child(b)
	var width := cols * side + (cols - 1) * GAP + 12.0
	var sc := Box.scroll(grid, tall)
	sc.custom_minimum_size.x = maxf(width, 300.0)
	v.add_child(sc)

	var foot := FM.row([], 16)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	if _stepped() and step == 1:
		var b := FM.button("‹ Back", back, "btn", 16)
		b.name = "Back"
		b.focus_mode = Control.FOCUS_NONE
		foot.add_child(b)
	go = FM.button("Next" if first else go_word, t.confirm_picker, "btn_red", 18)
	go.name = "Confirm"
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size.x = 150
	go.visible = _asks()
	foot.add_child(go)
	v.add_child(foot)
	_select(t.picker_sel if _card_of(t.picker_sel) >= 0 else _first_open(shown))
	reset_size()
	_centre()


static func _asks() -> bool:
	return App.settings.get("confirm_choices", true)


func _select(i: int) -> void:
	t.picker_sel = i
	var at := _card_of(i)
	for c in boxes.size():
		boxes[c].set_chosen(c == at and _asks())
	go.disabled = i < 0 or _why(i) != ""


func _press(b: Button, i: int) -> void:
	var twice: bool = b.has_meta("twice")
	b.remove_meta("twice")
	_select(i)
	if twice or not _asks():
		t.confirm_picker.call_deferred()


static func _marks_of(row: Dictionary) -> Array:
	return row.get("quote", {}).get("marks", [])


## The few words of a card that has no marks to say what it does.
static func _words_of(row: Dictionary) -> String:
	return str(row.get("words", GENERAL_WORDS.get(str(row.get("spec", "")), "")))


func _card(i: int, side: float, pic_size: Vector2, first: bool, own_cost: bool, one_why: String, one_warn: String) -> Button:
	var row: Dictionary = t.picker_rows[i]
	var q: Dictionary = row.get("quote", {})
	var label := str(row["kind_label"] if first else row["label"])
	var why := _why(i)
	var warn := str(row.get("warn", ""))
	var words := _words_of(row)
	var tip: Array = [label]
	var all := Kit.result_said(q) if not q.is_empty() else ""
	if all != "":
		tip.append(all)
	tip.append_array(row.get("lines", []))
	if warn != "":
		tip.append(str(row.get("warn_said", warn)))

	var marks := _marks_of(row)
	var d := {"title": label, "pic": _picture(row, pic_size), "pic_h": pic_size.y, "width": side, "height": side,
		"why": why if one_why == "" else "", "tip": "\n".join(tip)}
	if why != "":
		d["badge"] = FM.icon_rect("locked", 28)
	var b := Box.make(d)
	b.name = ("Kind%d" if first else "Row%d") % i
	b.focus_mode = Control.FOCUS_NONE
	if why != "" and one_why != "":
		b.disabled = true
		b.tooltip_text = why + "\n" + "\n".join(tip)
	var body: Control = b._body
	if not marks.is_empty():
		var r := Kit.result(q, 20, 4, true)
		(r as FlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
		r.custom_minimum_size.x = pic_size.x
		body.add_child(r)
	if words != "":
		body.add_child(Box._text(FM.italic(words, 14, FM.INK), pic_size.x))
	# what a shut choice would cost nothing is not worth a line
	if own_cost and not (why != "" and q.get("price", {}).is_empty()):
		var c := Kit.cost(q, 18, true)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		body.add_child(c)
		Box._ignore(c)          # the card's sentences, and tips.gd still finds the icon under the pointer
	if warn != "" and one_warn == "":
		body.add_child(Box._text(FM.label(warn, 13, FM.RED, "strong"), pic_size.x))
	b.pressed.connect(_press.bind(b, i))
	b.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and ev.double_click:
			b.set_meta("twice", true))
	return b


func _centre() -> void:
	var vp: Vector2 = t.get_viewport_rect().size
	var mid: Vector2 = t.free_rect().get_center()
	position = Vector2(mid.x - size.x * 0.5, (vp.y - size.y) * 0.45).clamp(Vector2(8, 8),
			(vp - size - Vector2(8, 8)).max(Vector2(8, 8))).round()


# ------------------------------------------------------------------ the picture of a card
## The first of these that tells the cards apart is what is painted; with one card, the first there is.
func _picture(row: Dictionary, size_: Vector2) -> Control:
	var pic := _painted(row, size_)
	if pic.has_meta("icon"):        # here a picture, not a counter: the card says what it stands for
		pic.remove_meta("icon")
	return pic


func _painted(row: Dictionary, size_: Vector2) -> Control:
	var icon_px := int(minf(size_.x, size_.y) * 0.8)
	if row.has("spec"):
		var a: Dictionary = t.march.army()
		return Portrait.make(str(row["spec"]), int(a.get("id", 0)), t.m.state.players[t.me].color, size_)
	if row.has("icon"):
		return FM.icon_rect(str(row["icon"]), icon_px)
	var at: Dictionary = row.get("at", {})
	var keys := ["unit", "what", "good", "card", "cards", "pid", "name", "army", "tid", "tids", "link", "links", "rn", "rns", "contract"]
	var key := ""
	for differing: bool in [true, false]:
		for k: String in keys:
			if key == "" and at.has(k) and (not differing or shown.any(func(i): return t.picker_rows[i].get("at", {}).get(k) != at[k])):
				key = k
	var value: Variant = at.get(key)
	if value is Array:
		value = value[-1] if not value.is_empty() else ""
	var s: GameState = t.m.state
	var tex: Texture2D = null
	match key:
		"unit":
			tex = ArtMap.unit(UNIT_ART.get(str(value), "Conscripts"))
		"what":
			if BUILDING_ART.has(str(value)):
				tex = ArtMap.tex("buildings", BUILDING_ART[str(value)])
			elif str(value).contains("@"):           # a project, as deck.gd names it: card@place
				tex = _card_art("C:" + str(value).split("@")[0].trim_prefix("C:"))
		"good":
			return Kit.icon(Kit.good_name(str(value)) if Kit.ICON.has(str(value)) else "goods", icon_px)
		"card", "cards":
			tex = _card_art(str(value))
		"pid":
			tex = ArtMap.crest(s.players[int(value)].civ)
		"name":
			tex = ArtMap.crest(str(value))
			if tex == null:
				return FM.icon_rect("kingdom", icon_px)
		"army":
			for a in s.armies:
				if str(a["id"]) == str(value):
					var general: Variant = a.get("general", {})
					var gift := str(general.get("spec", "")) if general is Dictionary else ""
					return Portrait.make(gift, int(a["id"]), s.players[t.me].color, size_)
			return FM.icon_rect("infantry", icon_px)
		"tid", "tids":
			tex = _land(str(value))
		"rn", "rns":
			if s.regions.has(str(value)):
				tex = ArtMap.region(s, s.regions[str(value)])
		"link", "links":
			var l: Dictionary = s.v66["links"].get(str(value), {})
			return FM.icon_rect("railway" if l.get("kind", "") == "rail" else "route", icon_px)
		"contract":
			return FM.icon_rect("trade", icon_px)
	if tex == null:
		tex = _card_art(t.picked)
	if tex == null:
		return FM.icon_rect("card", icon_px)
	var shown_ := FM.figure(tex, size_)
	# a painted view fills its frame; figures and crests on white stand whole within it
	if key in ["tid", "tids", "rn", "rns", "card", "cards"] or tex == _card_art(t.picked):
		shown_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return shown_


func _card_art(card: String) -> Texture2D:
	return SheetParts.art(t.e.cards.data(card)) if card != "" else null


func _land(tid: String) -> Texture2D:
	var s: GameState = t.m.state
	if not s.T.has(tid):
		return null
	var painted := ArtMap.tex("places", Developments.look(s, tid))
	return painted if painted != null else ArtMap.region(s, s.regions[s.T[tid]["h"]])
