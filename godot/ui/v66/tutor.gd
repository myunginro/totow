## The V6.6 tutorial: dims the screen round what a lesson step is about, rings it in ink and points a small bubble at it.
## The lessons are data (data/v66/tutorial.json); see "Tutorial" in context/docs/v66_build.md. It changes nothing in
## the game: it only opens and selects what a step is about, through the table's own functions.
extends Control

const Feel := preload("res://ui/feel.gd")
const IconText := preload("res://ui/icon_text.gd")
const InkBox := preload("res://ui/ink_box.gd")
const WorldOptions := preload("res://ui/world_options.gd")

const DATA := "res://data/v66/tutorial.json"
const LANDING := "res://ui/landing.tscn"
const SEED := 6                     # Qolla's home on this world has all that the first two lessons ask of it
const WAR_SEED := 5000              # as tools/make_war_save.gd
const WAR_SECRET := 50001
const Z := 250                      # over sheets (200) and the confirm box (210), under the hand-over (300)
const WIDE := 300.0
const STUCK_MS := 1000              # a target missing this long: the bubble goes to the middle and offers Next
const SKIP_MS := 1200               # an automatic screen that has not come by then will not come
const FLOW := ["report", "dispatch", "battle"]
const SHADER := """shader_type canvas_item;
uniform vec4 holes[12];
uniform int count = 0;
uniform float dim = 0.55;
uniform vec4 ink : source_color = vec4(0.11, 0.1, 0.09, 1.0);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float a = dim;
	for (int i = 0; i < count; i++) {
		vec2 half_ = holes[i].zw * 0.5;
		vec2 d = abs(at - holes[i].xy - half_) - half_ + vec2(6.0);
		float far = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - 6.0;
		a = min(a, dim * smoothstep(-2.0, 16.0, far));
	}
	COLOR = vec4(ink.rgb, a);
}"""

var t                               # ui/v66/table.gd
var lesson := ""
var steps: Array = []
var at := 0                         # the step shown
var entered := false                # what the step shows first has been opened
var stuck := false
var quiet := true                   # out of the way: another screen has the floor
var finished := false
var vars := {}                      # "$home" and the like, found in the game
var rects: Array = []               # the lit places of this frame; the first is what the arrow points at
var bubble: PanelContainer
var next_btn: Button
var done_box: Control
var _shade: ColorRect
var _ink: Control
var _turn := 0
var _seen := false                  # the step's own sheet has been up
var _scrolled := false
var _missing_since := -1
var _idle_since := -1
var _back := 0                      # frames the step's way has been shut
var _sig := ""
var _own_sheet := ""                # a sheet this tutorial opened itself
var _panning := false
var _let := false                   # the press went through, so the release must too
var _looked := 0                    # frames since the camera was last moved closer
var _ready_in := 6                  # frames before the table has laid itself out


func _init(table = null) -> void:
	t = table


# ================================================================== lessons and games
static func lessons() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))["lessons"]


static func setup_for(id: String) -> Dictionary:
	var war := id == "war"
	var kinds: Array = []
	for i in 4:
		kinds.append({"kind": "human" if i == 0 else "cpu", "peer": 1 if i == 0 else 0, "difficulty": "normal"})
	var out := {"edition": GameEdition.V66, "seats": 4, "seed": WAR_SEED if war else SEED, "rounds": 20 if war else 8,
		"world": {"size": 0.5} if war else WorldOptions.world_defaults(GameEdition.V66), "rules": {}, "seat_kinds": kinds,
		"civs": ["Qolla", "Haus Rang de Fre", "Kahedriya", "Aurebor"] if war else ["Qolla", "Kahedriya", "Aurebor", "Haus Rang de Fre"],
		"difficulty": "normal", "scenario": "tutorial_war" if war else "tutorial", "tutorial": id}
	if war:
		out["secret_seed"] = WAR_SECRET
	return out


## A new game for this lesson.
static func start(id: String) -> void:
	var app := _app()
	if app.has_meta("tutor_at"):
		app.remove_meta("tutor_at")
	app.new_game(setup_for(id), [0])


static func _app() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("App")


static func done_list() -> Array:
	return _app().settings.get("tutorial_done", [])


static func _mark_done(id: String) -> void:
	var app := _app()
	var list: Array = done_list().duplicate()
	if not list.has(id):
		list.append(id)
	app.settings["tutorial_done"] = list
	if DisplayServer.get_name() != "headless" and not app.dry_window:      # tests leave the settings file alone
		app.store_settings()


## The choice of lessons, over the title screen.
static func menu(parent: Control) -> Control:
	var box := Control.new()
	box.name = "Lessons"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(box)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(centre)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 30, 24))
	centre.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	var head := FM.title("Learn to play", 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var n := 0
	for l: Dictionary in lessons():
		n += 1
		var id: String = l["id"]
		var b := FM.button("%d. %s%s" % [n, l["name"], "  ✓" if done_list().has(id) else ""], func(): start(id), "btn", 19)
		b.name = "Lesson_" + id
		b.custom_minimum_size = Vector2(320, 46)
		v.add_child(b)
	var back := FM.button("Back", func(): box.queue_free(), "btn", 16)
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	return box


# ================================================================== the overlay
func _ready() -> void:
	name = "Tutor"
	theme = FM.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = Z
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_shade.material = mat
	add_child(_shade)
	_ink = Control.new()
	_ink.name = "Pen"
	_ink.mouse_filter = MOUSE_FILTER_IGNORE
	_ink.set_anchors_preset(PRESET_FULL_RECT)
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	if t.tip != null:
		t.tip.z_index = Z + 10           # the map's and the HUD's tips stay readable
	_use(str(App.setup.get("tutorial", "")))
	if lesson == "war" and App.commands.is_empty():      # the developed start has no round behind it to report
		t._reported[t.me] = t.m.state.turn
	if App.has_meta("tutor_at"):         # the table was built again (a change of scale)
		var was: Array = App.get_meta("tutor_at")
		if was[0] == lesson and not App.commands.is_empty():
			at = was[1]
	_show(false)


func _use(id: String) -> void:
	lesson = id
	steps = []
	for l: Dictionary in lessons():
		if l["id"] == id:
			steps = l["steps"]
	at = 0
	vars = {}
	_fresh()


func _fresh() -> void:
	entered = false
	stuck = false
	_seen = false
	_scrolled = false
	_missing_since = -1
	_idle_since = -1
	_back = 0
	_sig = ""
	rects = []
	if t.m != null:
		_turn = t.m.state.turn


func step() -> Dictionary:
	return steps[at] if at >= 0 and at < steps.size() else {}


func go_to(i: int) -> void:
	if i >= steps.size():
		_finish()
		return
	at = maxi(0, i)
	App.set_meta("tutor_at", [lesson, at])
	_fresh()
	_show(false)


func next() -> void:
	go_to(at + 1)


## Out of the lesson: the game stays as it is and can be played on.
func leave() -> void:
	App.setup["tutorial"] = ""
	if App.has_meta("tutor_at"):
		App.remove_meta("tutor_at")
	_close_own()
	if t.tip != null:
		t.tip.z_index = 60
	set_process(false)
	set_process_input(false)
	hide()
	queue_free()


## The second lesson begun on its own: the first round is played as the first lesson plays it.
func _catch_up() -> void:
	var p: PlayerState = t.m.state.players[t.me]
	var sites: Dictionary = t.m.state.v66["sites"]
	var grain: Array = t.e.cards.targets(p, "C:Improve Works").filter(func(o): return sites[o["tid"]]["good"] == "Grain")
	if not grain.is_empty():
		t.send({"type": "card", "card": "C:Improve Works", "at": grain[0]})
	var plant: Array = t.e.cards.targets(t.m.state.players[t.me], "C:Raise a Plant")
	if not plant.is_empty():
		t.send({"type": "card", "card": "C:Raise a Plant", "at": plant[0]})
	var scout: Array = t.e.deck.basic_targets(t.m.state.players[t.me], "scout")
	if not scout.is_empty():
		t.send({"type": "basic", "card": "C:Housing", "what": "scout", "at": scout[0]})
	t._end_turn()


# ================================================================== every frame
func _process(_delta: float) -> void:
	if finished or t == null or t.m == null:
		return
	if _ready_in > 0:
		_ready_in -= 1
		if _ready_in == 0 and lesson == "trade" and App.commands.is_empty() and t.m.state.turn == 1:
			_catch_up()
		return
	if step().is_empty():
		return
	var st := step()
	var now := Time.get_ticks_msec()
	var open := str(t.sheets.sheet) if t._sheet_open() else ""
	if not entered and _own_sheet != "" and str(st.get("open", {}).get("sheet", "")) != _own_sheet:
		_close_own()
		return
	var wants := str(st.get("sheet", ""))
	# asked before anything else: what ends a step often brings the next screen with it
	if entered:
		if wants != "" and open == wants:
			_seen = true
		if _done(st):
			next()
			return
	var busy: bool = t.game_menu.is_open() or (t.handover != null and t.handover.visible) or t._replaying()
	# another screen has the floor, unless this step is about to replace it with its own
	var other: bool = open != "" and open != wants and (entered or open in FLOW)
	if busy or other:
		_idle_since = -1
		_show(false)
		return
	if not entered:
		if st.get("auto", false) and open != wants:
			if _idle_since < 0:
				_idle_since = now
			if now - _idle_since > SKIP_MS and open == "":
				next()
				return
			_show(false)
			return
		_enter(st)
		return
	if st.has("back"):
		_back = _back + 1 if _shut(str(st["back"])) else 0
		if _back > 3:
			go_to(_index("march") if st["back"] == "no_pin" else at - 1)
			return
	if st.has("target") and st["target"] == ["hex:$hex"]:
		_come_closer()
	_aim_at(st)
	var wanted: bool = not st.get("target", []).is_empty()
	var missing: bool = wanted and (rects.is_empty() or _impossible(st))
	if not missing:
		_missing_since = -1
		stuck = false
	elif _missing_since < 0:
		_missing_since = now
	elif now - _missing_since > STUCK_MS:
		stuck = true
	if missing and not stuck:
		_ink.queue_redraw()
		return
	_show(true)
	_layout(st)


func _index(id: String) -> int:
	for i in steps.size():
		if steps[i]["id"] == id:
			return i
	return at


func _show(on: bool) -> void:
	quiet = not on
	_shade.visible = on or finished
	_ink.visible = on
	if bubble != null:
		bubble.visible = on


func _enter(st: Dictionary) -> void:
	entered = true
	_turn = t.m.state.turn
	var open: Dictionary = st.get("open", {})
	_find_vars(st)
	if open.has("sheet"):
		var want := str(open["sheet"])
		if want == "":
			if t._sheet_open() and not str(t.sheets.sheet) in FLOW:
				t.close_sheet()
		elif not t._sheet_open() or str(t.sheets.sheet) != want:
			t.open_sheet(want)
			_own_sheet = want
	if open.has("lens"):
		t.set_lens(str(open["lens"]))
	if open.has("select"):
		var rn := _word(str(open["select"]))
		if rn == "":
			t.select("", "")
		else:
			t.select("region", rn)
	if open.has("army") and vars.has("$army"):
		t.select("army", vars["$army"])
	if open.has("focus"):
		var f := _word(str(open["focus"]))
		if open["focus"] == "$army":
			for a in t.m.state.armies:
				if a["id"] == vars.get("$army", -1):
					f = a["ter"]
		if open.has("zoom"):
			t.map3d.dist = float(open["zoom"])
		if f != "":
			t.focus(f)
	_bubble(st)
	_show(false)


func _close_own() -> void:
	if _own_sheet != "" and t._sheet_open() and str(t.sheets.sheet) == _own_sheet:
		t.close_sheet()
	_own_sheet = ""


# ------------------------------------------------------------------ names in the lesson that stand for places
func _word(said: String) -> String:
	var out := said
	for k: String in vars:
		out = out.replace(k, str(vars[k]))
	return "" if out.contains("$") else out


func _find_vars(st: Dictionary) -> void:
	var s: GameState = t.m.state
	var p: PlayerState = s.players[t.me]
	var said := str(st)
	vars["$home"] = p.capital
	if said.contains("$grain") and not vars.has("$grain"):
		for o: Dictionary in t.e.cards.targets(p, "C:Improve Works"):
			if s.v66["sites"][o["tid"]]["good"] == "Grain":
				vars["$grain"] = o["tid"]
				break
	if said.contains("$free"):
		var claimed := ""
		for line: Dictionary in t._nation().get("orders", []):
			if line.get("card", "") == "C:Settlement Charter" and str(line.get("what", "")) == "":
				claimed = str(line["at"].get("rn", ""))
		var near: Array = t._neighbours(p.capital)
		var list: Array = t.e.cards.targets(p, "C:Settlement Charter").map(func(o): return str(o["rn"]))
		list = list.filter(func(rn): return t.look.know(t.me, rn) > 0)
		list.sort_custom(func(a, b): return [not near.has(a), a] < [not near.has(b), b])
		if claimed != "":
			vars["$free"] = claimed
		elif not list.is_empty() and not vars.has("$free"):
			vars["$free"] = list[0]
	if said.contains("$offer"):
		for o: Dictionary in s.offers:
			if o["to"] is int and o["to"] == t.me and o["from"] == 1:
				vars["$offer"] = o["id"]
	if said.contains("$link") and not vars.has("$link"):
		var keys: Array = s.v66["links"].keys()
		keys.sort()
		var best := -1
		for key: String in keys:
			var l: Dictionary = s.v66["links"][key]
			if l["kind"] == "sea" or (l["a"] != p.capital and l["b"] != p.capital):
				continue
			var other: String = l["b"] if l["a"] == p.capital else l["a"]
			var score := 1 if int(s.regions[other]["owner"]) == t.me else 0
			if score > best:
				best = score
				vars["$link"] = key
	if (said.contains("$army") or said.contains("$hex")) and not vars.has("$hex"):
		_find_attack()


## The army with the best attack it can make this round, and the hex to click. The hex is beside the enemy, not
## theirs: marching onto them stops the army short, which the odds shown while planning do not count.
func _find_attack() -> void:
	var s: GameState = t.m.state
	var ter = t.m.rules.ter
	var best := -1.0
	for a: Dictionary in s.armies:
		if a["owner"] != t.me or a["units"].is_empty():
			continue
		if not vars.has("$army"):
			vars["$army"] = a["id"]
		var field: Dictionary = ter.march_field(a)
		if field.is_empty():
			continue
		var theirs := {}
		for b: Dictionary in s.armies:
			if b["owner"] != t.me and not b["units"].is_empty() and t.m.rules.at_war(t.me, b["owner"]):
				for k in s.mhex.footprint(b):
					theirs[k] = true
		for k in field["range"]:
			if theirs.has(k) or not MiniHex.neighbours(k).any(func(n): return theirs.has(n)):
				continue
			var odds: Dictionary = t.m.rules.war.odds(a, k, ter.cover_default(a, field, k))
			if not odds.is_empty() and float(odds["chance"]) > best:
				best = float(odds["chance"])
				vars["$army"] = a["id"]
				vars["$hex"] = k


# ------------------------------------------------------------------ has the step been done?
func _orders() -> Array:
	return t._nation().get("orders", [])


func _ordered(card: String) -> bool:
	return _orders().any(func(o): return o.get("card", "") == "C:" + card and str(o.get("what", "")) == "")


func _done(st: Dictionary) -> bool:
	var want: Dictionary = st.get("do", {})
	if want.is_empty():
		return false
	var s: GameState = t.m.state
	var k: String = want.keys()[0]
	var v: Variant = want[k]
	match k:
		"tip":
			return t.tip != null and t.tip.card != null and t.tip._spot == ["good", v]
		"selected":
			var id := _word(str(v))
			if t.sel["kind"] == "region":
				return str(t.sel["id"]) == id
			return t.sel["kind"] == "site" and s.T.has(t.sel["id"]) and str(s.T[t.sel["id"]]["h"]) == id
		"ordered":
			return _ordered(str(v))
		"picker":
			return (t.picker != null and t.picked == "C:" + str(v)) or _ordered(str(v))
		"basic":
			return _orders().any(func(o): return str(o.get("what", "")) != "")
		"lens":
			return t.lens == str(v)
		"sealed":
			return s.turn > _turn or s.over
		"sheet":
			return t._sheet_open() and str(t.sheets.sheet) == str(v)
		"closed":
			return _seen and not (t._sheet_open() and str(t.sheets.sheet) == str(v))
		"dispatched":
			return _seen and not t._sheet_open() \
				and not t.m.state.players[t.me].pending.any(func(c): return c.get("kind", "") in ["dispatch66", "find66"])
		"accepted":
			return s.v66.get("contracts", []).any(func(c): return int(c["from"]) == 1 and int(c["to"]) == t.me and c["good"] == "Grain")
		"army":
			return t.sel["kind"] == "army" and str(t.sel["id"]) == str(vars.get("$army", ""))
		"pinned":
			return not t.march.pin.is_empty() or _marched()
		"marched":
			return _marched()
	return false


func _marched() -> bool:
	return t.m.state.armies.any(func(a): return a["owner"] == t.me and a.get("order", {}).get("kind", "") == "march")


## Has what the step stands on been put away (a popup closed, a march given up)?
func _shut(how: String) -> bool:
	if how == "no_picker":
		return t.picker == null
	if how == "no_sheet":
		return not t._sheet_open()
	return t.march.pin.is_empty() and not _marched() and t.picker == null


## An order the step asks for that the rules would not take.
func _impossible(st: Dictionary) -> bool:
	var want: Dictionary = st.get("do", {})
	var card := str(want.get("ordered", want.get("picker", "")))
	if card == "" and not want.has("basic"):
		return false
	if t.picker != null or t.drag_layer != null:
		return false
	if t.e.deck.orders_left(t.m.state.players[t.me]) <= 0 or not t.my_turn():
		return true
	var node = t._card_node("C:" + card) if card != "" else null
	return node != null and node.why != ""


# ------------------------------------------------------------------ where the targets are, found anew every frame
func _aim_at(st: Dictionary) -> void:
	var list: Array = []
	for spec: String in st.get("target", []):
		list.append_array(_rects_of(_word(spec)))
	# a card in the air or chosen: point at where it goes
	if t.picked != "" and t.picker == null:
		for spec: String in st.get("target", []):
			if spec == "places" or spec.begins_with("ter:") or spec.begins_with("region:"):
				var there := _rects_of(_word(spec))
				if not there.is_empty():
					list = there + list.filter(func(r): return not there.has(r))
					break
	rects = list


func _find(root_: Node, path: String) -> Control:
	var node: Node = root_
	for part in path.split("/"):
		if node == null:
			return null
		node = node.find_child(part, true, false)
	return node as Control


func _box(c: Control) -> Rect2:
	if c == null or not c.is_visible_in_tree() or c.size.x < 2.0 or c.size.y < 2.0:
		return Rect2()
	return (c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).intersection(get_viewport_rect())


func _one(r: Rect2) -> Array:
	var seen := r.intersection(get_viewport_rect())
	return [seen] if seen.size.x > 4.0 and seen.size.y > 4.0 else []


func _rects_of(spec: String) -> Array:
	if spec == "":
		return []
	var kind := spec.get_slice(":", 0)
	var id := spec.substr(kind.length() + 1)
	var s: GameState = t.m.state
	match kind:
		"hud":
			return _one(_box(_find(t.hud, id)))
		"panel":
			if not t.panel.visible:
				return []
			return _one(_box(t.panel if id == "" else _find(t.panel, id)))
		"sheet":
			if not t._sheet_open():
				return []
			var node := _find(t.sheets, id)
			if node != null and not _scrolled and id != "Panel" and t.sheets._scroll.is_ancestor_of(node):
				_scrolled = true
				t.sheets._scroll.ensure_control_visible.call_deferred(node)
			var r := _box(node)
			if node != null and id != "Panel" and t.sheets._scroll.is_ancestor_of(node):
				r = r.intersection(_box(t.sheets._scroll))
			return _one(r)
		"pop":
			return _one(_box(_find(t.picker, id))) if t.picker != null else []
		"plate":
			return _one(_box(t.march.plate if id == "" else _find(t.march.plate, id)))
		"seal":
			return _one(_box(t.seal_btn))
		"hand":
			var out := Rect2()
			for fc in t.hand.cards:
				if fc.visible and (id == "*" or fc.key == "C:" + id):
					var r := _box(fc) if id == "*" else _uncovered(fc)
					if r.size.y > 4.0:
						out = r if out.size == Vector2.ZERO else out.merge(r)
					if id != "*":
						break
			return _one(out)
		"ter":
			return _one(t._box_of({"tid": id})) if s.T.has(id) else []
		"region":
			return _one(t._box_of({"rn": id})) if s.regions.has(id) else []
		"places":
			var out: Array = []
			if t.picked != "" and t.picker == null:
				for p: String in t._places():
					if s.T.has(p) or s.regions.has(p):
						out.append_array(_one(t._box_of({"tid": p})))
			return out
		"link":
			var mid: Variant = t._link_screen(id)
			return _one(Rect2(mid - Vector2(28, 28), Vector2(56, 56))) if mid != null else []
		"army":
			var foot: Variant = t.map3d.army_on_screen(int(id))
			return _one(Rect2(foot - Vector2(34, 56), Vector2(68, 70))) if foot != null else []
		"hex":
			if not vars.has("$hex"):
				return []
			var i: int = t.map3d.mh.index.get(vars["$hex"], -1)
			if i < 0:
				return []
			var c: Vector2 = t.map3d.mh.centre[i]
			var p := Vector3(c.x, t.map3d.height_at(c), c.y)
			if t.map3d.cam.is_position_behind(p):
				return []
			return _one(Rect2(t.map3d.cam.unproject_position(p) - Vector2(22, 22), Vector2(44, 44)))
	return []


## A card of the hand without the strip the next one lies over. The frame is drawn 6 px outside its rect.
func _uncovered(fc: Control) -> Rect2:
	var r := _box(fc)
	for other in t.hand.cards:
		if other == fc or not other.visible or other.z_index <= fc.z_index:
			continue
		var over := _box(other)
		if over.position.x > r.get_center().x and over.position.x < r.end.x:
			r.size.x = over.position.x - 6.0 - r.position.x
	return r


## A sign over the lit hex would take the click for itself: come closer until the hex is bare.
func _come_closer() -> void:
	_looked += 1
	if _looked < 12 or not t.march.pin.is_empty() or t.map3d.dist <= 4.5:
		return
	var there := _rects_of("hex:$hex")
	if not there.is_empty():
		var p: Vector2 = there[0].get_center()
		var sign_: Array = t.map3d.realm.under(t.map3d.marks.aim(p))
		if (sign_.is_empty() or str(sign_[0]) == "link") and t.map3d.peek_hex(p) == vars["$hex"]:
			return
	_looked = 0
	t.map3d.zoom_goal = 0.0
	t.map3d.dist *= 0.85
	t.map3d._place_camera()
	there = _rects_of("hex:$hex")
	if not there.is_empty():
		t._shift_to(there[0].get_center(), t.free_rect().get_center())


# ================================================================== the bubble
func _bubble(st: Dictionary) -> void:
	if bubble != null:
		remove_child(bubble)
		bubble.queue_free()
	bubble = PanelContainer.new()
	bubble.name = "Bubble"
	bubble.add_theme_stylebox_override("panel", FM.box("panel", 16, 12))
	bubble.mouse_filter = MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	bubble.add_child(v)
	var wide := WIDE - 40.0
	var title := FM.title(str(st.get("title", "")), 19)
	title.name = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = wide
	v.add_child(title)
	var words := IconText.make(str(st.get("text", "")), 15, wide)
	words.name = "Words"
	words.set_meta("said", str(st.get("text", "")))
	v.add_child(words)
	var foot := FM.row([], 8)
	var count := FM.label("%d/%d" % [at + 1, steps.size()], 13, FM.INK_SOFT)
	count.name = "Count"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(count)
	var out := FM.button("Leave lesson", leave, "btn", 11)
	out.name = "Leave"
	out.focus_mode = Control.FOCUS_NONE
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(out)
	next_btn = FM.button("Next", next, "btn_red", 15)
	next_btn.name = "Next"
	next_btn.focus_mode = Control.FOCUS_NONE
	foot.add_child(next_btn)
	v.add_child(foot)
	add_child(bubble)
	bubble.visible = false


## Look-at steps have Next; so has the step a tip ends, and any step that cannot be done.
func _has_next(st: Dictionary) -> bool:
	var want: Dictionary = st.get("do", {})
	return stuck or want.is_empty() or want.has("tip")


func _layout(st: Dictionary) -> void:
	next_btn.visible = _has_next(st)
	bubble.reset_size()
	var vp := get_viewport_rect().size
	var lit: Array = [] if stuck else rects
	# what the bubble must not lie on
	var hard: Array = lit.slice(0, 1)
	if st.get("target", []) != ["places"]:
		for r: Rect2 in lit.slice(1):
			if not t.picked != "":
				hard.append(r)
	var soft: Array = lit.slice(1)
	if t.picker != null:
		hard.append(_box(t.picker))
	if t.confirm_box != null:
		hard.append(_box(t.confirm_box.get_child(1)))
	if t.march.plate.visible:
		hard.append(_box(t.march.plate))
	if t._sheet_open():
		hard.append(_box(t.sheets.foot))
	else:
		for c in [t.hud.standing_box, t.hud.estate_box, t.hud.store_box, t.hud.left_col, t.hud.bottom_col, t.seal_btn, t.panel]:
			soft.append(_box(c))
		soft.append(Rect2(t.hand.position.x, vp.y - t._peek(), t.hand.size.x, t._peek()))
	if t.drag_layer != null and t.preview != null and t.preview.visible:
		soft.append(_box(t.preview))
	var key := str([bubble.size, next_btn.visible, vp, _rounded(hard), _rounded(soft.slice(0, 8))])
	# while a card is in the air the bubble stays where it is, unless it is in the way
	var held: bool = t.drag_layer != null and not lit.is_empty() and not Rect2(bubble.position, bubble.size).intersects(lit[0])
	if key != _sig and not held:
		_sig = key
		bubble.position = _spot_for(bubble.size, lit, hard, soft)

	var holes := PackedVector4Array()
	var shown: Array = lit.slice(0, 11)
	if t.picker != null:
		shown = [_box(t.picker)] + shown.slice(0, 10)
	for r: Rect2 in shown:
		var g := r.grow(6.0)
		holes.append(Vector4(g.position.x, g.position.y, g.size.x, g.size.y))
	var n := holes.size()
	holes.resize(12)
	var mat: ShaderMaterial = _shade.material
	mat.set_shader_parameter("holes", holes)
	mat.set_shader_parameter("count", n)
	# while a card looks for its place the map's own marks must stay readable
	mat.set_shader_parameter("dim", 0.08 if t.drag_layer != null or (t.picked != "" and t.picker == null) else 0.55)
	_ink.queue_redraw()


func _rounded(list: Array) -> Array:
	return list.map(func(r): return Rect2i((r.position / 10.0).round(), (r.size / 10.0).round()))


## The nearest free spot beside the first target; the middle of the screen when there is none.
func _spot_for(size_: Vector2, lit: Array, hard: Array, soft: Array) -> Vector2:
	var vp := get_viewport_rect().size
	var middle := ((vp - size_) * 0.5).round()
	if lit.is_empty():
		return middle
	var aim: Rect2 = lit[0]
	for walls: Array in [hard, lit.slice(0, 1)]:
		var best := INF
		var spot := middle
		var y := 8.0
		while y <= vp.y - size_.y - 8.0:
			var x := 8.0
			while x <= vp.x - size_.x - 8.0:
				var r := Rect2(x, y, size_.x, size_.y)
				x += 16.0
				if walls.any(func(w): return w.size != Vector2.ZERO and r.intersects(w.grow(12.0))):
					continue
				var gap := Vector2(maxf(0.0, maxf(aim.position.x - r.end.x, r.position.x - aim.end.x)),
					maxf(0.0, maxf(aim.position.y - r.end.y, r.position.y - aim.end.y))).length()
				var cost := absf(gap - 64.0) * 2.0 + r.get_center().distance_to(aim.get_center()) * 0.3
				for w: Rect2 in soft:
					cost += r.intersection(w).get_area() * 0.006
				if cost < best:
					best = cost
					spot = r.position
			y += 16.0
		if best < INF:
			return spot.round()
	return middle


# ------------------------------------------------------------------ the pen
func _draw_ink() -> void:
	if quiet or stuck or rects.is_empty() or bubble == null:
		return
	var frame := InkBox.new()
	frame.fill = Color(0, 0, 0, 0)
	frame.width = 2.4
	for i in mini(6, rects.size()):
		# a target inside another lit one gets a close ring only, so that nothing beside it is covered
		var inside := rects.any(func(o): return o != rects[i] and o.encloses(rects[i]))
		var r: Rect2 = rects[i].grow(0.0 if inside else 6.0).intersection(get_viewport_rect().grow(-2.0))
		if not inside:
			_ink.draw_rect(r, Color(FM.PAPER, 0.9), false, 6.0)
		_ink.draw_style_box(frame, r.grow(0.0 if inside else 1.5))
	var to_box: Rect2 = rects[0].grow(10.0)
	var from_box := Rect2(bubble.position, bubble.size)
	var a := to_box.get_center().clamp(from_box.position, from_box.end)
	var b := a.clamp(to_box.position, to_box.end)
	var way := b - a
	if way.length() < 22.0:
		return
	var dir := way.normalized()
	var nudge := 0.0 if Feel.reduced() else (sin(Time.get_ticks_msec() / 220.0) + 1.0) * 2.5
	a += dir * (3.0 + nudge * 0.4)
	b -= dir * (2.0 + (5.0 - nudge))
	var bend := Vector2(-dir.y, dir.x) * clampf(way.length() * 0.18, 6.0, 60.0)
	if bend.y > 0.0:
		bend = -bend
	var mid := (a + b) * 0.5 + bend
	var line := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		var wobble := Vector2(-dir.y, dir.x) * sin(u * 17.0) * 0.9
		line.append(a.lerp(mid, u).lerp(mid.lerp(b, u), u) + wobble)
	var end_dir := (b - mid).normalized()
	var head := PackedVector2Array([b - end_dir.rotated(0.5) * 16.0, b + end_dir * 2.0, b - end_dir.rotated(-0.5) * 14.0])
	for pen: Array in [[FM.PAPER, 8.0], [FM.INK, 3.2]]:
		_ink.draw_polyline(line, pen[0], pen[1], true)
		_ink.draw_polyline(head, pen[0], pen[1], true)


# ================================================================== the end of a lesson
func _finish() -> void:
	finished = true
	quiet = true
	_mark_done(lesson)
	if App.has_meta("tutor_at"):
		App.remove_meta("tutor_at")
	_close_own()
	_ink.hide()
	if bubble != null:
		bubble.hide()
	_shade.show()
	var mat: ShaderMaterial = _shade.material
	mat.set_shader_parameter("count", 0)
	mat.set_shader_parameter("dim", 0.55)
	done_box = Control.new()
	done_box.name = "Done"
	done_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(done_box)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	done_box.add_child(centre)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 30, 22))
	centre.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	var head := FM.title("Lesson done", 30)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.custom_minimum_size.x = 300
	v.add_child(head)
	var ids: Array = lessons().map(func(l): return l["id"])
	var after: int = ids.find(lesson) + 1
	if after < ids.size():
		var go := FM.button("Next lesson", _next_lesson, "btn_red", 20)
		go.name = "NextLesson"
		v.add_child(go)
	var on := FM.button("Play on", _play_on, "btn", 17)
	on.name = "PlayOn"
	v.add_child(on)
	var title := FM.button("Title screen", _to_title, "btn", 17)
	title.name = "Title"
	v.add_child(title)
	for b in v.find_children("*", "Button", true, false):
		b.focus_mode = Control.FOCUS_NONE


func _drop_done() -> void:
	finished = false
	if done_box != null:
		remove_child(done_box)
		done_box.queue_free()
		done_box = null


func _next_lesson() -> void:
	var ids: Array = lessons().map(func(l): return l["id"])
	var id: String = ids[ids.find(lesson) + 1]
	# the second lesson goes on in the first one's game; the third needs its own
	if id == "trade" and App.setup.get("scenario", "") == "tutorial":
		App.setup["tutorial"] = id
		_drop_done()
		_use(id)
		_show(false)
		return
	start(id)


func _play_on() -> void:
	leave()


func _to_title() -> void:
	App.setup["tutorial"] = ""
	App.net.leave()
	App.goto(LANDING)


# ================================================================== what gets through
## The screen's own parts, which a chosen card must not be dropped through by a click.
func _on_ui(p: Vector2) -> bool:
	if t._sheet_open():
		return true
	for c in [t.hud.standing_box, t.hud.estate_box, t.hud.store_box, t.hud.left_col, t.hud.bottom_col, t.hud.sheet_row,
			t.seal_btn, t.panel]:
		if _box(c).has_point(p):
			return true
	return false


## The card of the hand under a point, or null.
func _card_at(p: Vector2):
	var fc = t.hand.hovered_card()
	if fc != null and _box(fc).has_point(p):
		return fc
	return t.hand._pick(p - t.hand.global_position, t.hand.hovered)


## May a press at this point of the screen reach the game?
func allowed(p: Vector2) -> bool:
	if finished or quiet or stuck:
		return true
	if bubble != null and bubble.visible and Rect2(bubble.position, bubble.size).has_point(p):
		return true
	var st := step()
	var acts: bool = st.has("do")
	if not acts and not st.has("allow"):
		return false
	if acts:
		if t.drag_layer != null or t.picker != null or t.confirm_box != null:
			return true
		if t.picked != "" and not _on_ui(p):
			return true
	var list: Array = st.get("allow", []).duplicate()
	if acts:
		list.append_array(st.get("target", []))
	for spec: String in list:
		var word := _word(spec)
		if word.begins_with("hand:"):
			var fc = _card_at(p)
			if fc != null and (word == "hand:*" or fc.key == "C:" + word.substr(5)):
				return true
			continue
		for r: Rect2 in _rects_of(word):
			if r.grow(4.0).has_point(p):
				return true
	return false


func _input(ev: InputEvent) -> void:
	if t == null or t.game_menu == null or t.game_menu.is_open() or (t.handover != null and t.handover.visible):
		return
	if ev is InputEventKey:
		_keys(ev)
		return
	if finished or quiet:
		_panning = false
		# the hand hears the pointer itself: keep it still under the end box
		if finished and ev is InputEventMouseButton and ev.pressed and ev.position.y > get_viewport_rect().size.y - t._peek():
			get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseButton:
		if not ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			return                       # the wheel zooms the map everywhere
		if ev.pressed:
			_let = allowed(ev.position)
			if not _let:
				_panning = not _on_ui(ev.position)
				get_viewport().set_input_as_handled()
		elif not _let:
			_panning = false
			get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion and _panning:
		if ev.button_mask == 0:
			_panning = false
			return
		t.map3d._drag(ev.position - ev.relative, ev.position)
		get_viewport().set_input_as_handled()


func _keys(ev: InputEventKey) -> void:
	if not ev.pressed or not (finished or not quiet):
		return
	var key := ev.keycode
	var eat := false
	if finished:
		eat = key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_TAB]
	else:
		var st := step()
		var want: Dictionary = st.get("do", {})
		if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if _has_next(st):
				eat = true
				if not ev.echo:
					next()
			elif key == KEY_SPACE:
				eat = not want.has("sealed")
			else:
				eat = t.picker == null and t.confirm_box == null and t.march.pin.is_empty()
		elif key == KEY_ESCAPE:
			eat = _own_sheet != "" and t._sheet_open()
		elif key == KEY_TAB or (key >= KEY_1 and key <= KEY_6):
			eat = true
	if eat:
		get_viewport().set_input_as_handled()
