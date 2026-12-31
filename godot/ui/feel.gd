## One place for motion: how buttons, popups, numbers and seals answer. Everything runs off one node that stops
## processing when nothing moves. "Animation speed" scales it all; "Reduced motion" drops springs and shakes.
extends RefCounted

const Sfx := preload("res://ui/sfx.gd")
const Ink := preload("res://ui/ink.gd")
const INK := Color("#1c1a19")
const RED := Color("#b4453a")
const GREEN := Color("#3f6b2a")
const PAPER := Color("#f7f6f2")

static var _run: Node
static var _shown := {}        # key -> the number a label or pile shows now
static var _seen := {}         # "match|seat" -> what was there at the last look
static var _live := {}         # popup key -> the layer that is up
static var _gains: Array = []
static var _say: Control


## Steps every job until it says it is done; asleep otherwise.
class Runner extends Node:
	var jobs := {}      # key -> [node, fn(dt) -> bool done]

	func _init() -> void:
		name = "Feel"
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_process(false)

	func add(key: String, node: Object, fn: Callable) -> void:
		jobs[key] = [weakref(node), fn]
		set_process(true)

	func _process(delta: float) -> void:
		tick(delta)

	func tick(delta: float) -> void:
		var dt := minf(delta, 0.05) * Feel_speed()
		for key in jobs.keys():
			var j: Array = jobs.get(key, [])
			if j.is_empty():
				continue
			if j[0].get_ref() == null or j[1].call(dt):
				if jobs.get(key) == j:
					jobs.erase(key)
		if jobs.is_empty():
			set_process(false)

	static func Feel_speed() -> float:
		var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
		return clampf(float(app.settings.get("anim_speed", 1.0)), 0.1, 6.0) if app != null else 1.0


# ------------------------------------------------------------------ settings and springs
static func speed() -> float:
	return Runner.Feel_speed()


static func reduced() -> bool:
	var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
	return app != null and bool(app.settings.get("reduced_motion", false))


## A damped spring solved exactly, so that it moves the same at any frame rate. zeta 1 is critical; under 1
## it overshoots. Returns [position, velocity]; x, v and target may be floats or vectors.
static func spring(x: Variant, v: Variant, target: Variant, omega: float, zeta: float, dt: float) -> Array:
	var x0: Variant = x - target
	if zeta >= 0.999:
		var e := exp(-omega * dt)
		var b: Variant = v + x0 * omega
		return [target + (x0 + b * dt) * e, (v - b * omega * dt) * e]
	var wd := omega * sqrt(1.0 - zeta * zeta)
	var e := exp(-zeta * omega * dt)
	var c := cos(wd * dt)
	var s := sin(wd * dt)
	var nx: Variant = (x0 * c + (v + x0 * (zeta * omega)) * (s / wd)) * e
	var nv: Variant = (v * c - (x0 * (omega * omega) + v * (zeta * omega)) * (s / wd)) * e
	return [target + nx, nv]


# ------------------------------------------------------------------ setting up
static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func runner() -> Runner:
	if _run == null or not is_instance_valid(_run):
		_run = Runner.new()
		var tree := _tree()
		tree.root.add_child.call_deferred(_run)
		tree.node_added.connect(_on_node)
		_walk.call_deferred(tree.root)
		Sfx.start_music.call_deferred()
	return _run


## Called by FM.theme() and FM.button(): from then on every button answers.
static func install() -> void:
	runner()


static func busy() -> int:
	return runner().jobs.size()


static func _walk(n: Node) -> void:
	_on_node(n)
	for c in n.get_children(true):
		_walk(c)


static func _on_node(n: Node) -> void:
	if n is BaseButton:
		wire_button(n)
		return
	if n.has_meta("feel_wired"):
		return
	if n is TabBar:
		n.set_meta("feel_wired", true)
		n.tab_changed.connect(func(_i): if _under_mouse(n): Sfx.play("tab"))
	elif n is SpinBox:
		n.set_meta("feel_wired", true)
		n.value_changed.connect(func(_v): if _under_mouse(n): Sfx.play("toggle"))
	elif n is Slider:
		n.set_meta("feel_wired", true)
		n.drag_ended.connect(func(changed): if changed: Sfx.play("toggle"))
	elif n is PopupMenu:
		n.set_meta("feel_wired", true)
		n.about_to_popup.connect(func(): Sfx.play("popup_open"))
		n.id_pressed.connect(func(_i): Sfx.play("click"))


static func _under_mouse(c: Control) -> bool:
	return c.is_visible_in_tree() and c.get_global_rect().has_point(c.get_global_mouse_position())


# ------------------------------------------------------------------ buttons
static func wire_button(b: BaseButton) -> void:
	if b.has_meta("feel_wired"):
		return
	b.set_meta("feel_wired", true)
	var st := {"s": 1.0, "sv": 0.0, "h": 0.0, "over": false, "down": false, "shake": -1.0, "ripple": -1.0, "at": Vector2.ZERO}
	b.set_meta("feel", st)
	b.mouse_entered.connect(func():
		st["over"] = true
		if not b.disabled:
			Sfx.play("hover")
		_move_button(b, st))
	b.mouse_exited.connect(func():
		st["over"] = false
		st["down"] = false
		_move_button(b, st))
	b.button_down.connect(func():
		st["down"] = true
		if not reduced():
			st["s"] = 0.96
			st["sv"] = 0.0
			st["ripple"] = 0.0
			var at := b.get_local_mouse_position()
			st["at"] = at if Rect2(Vector2.ZERO, b.size).has_point(at) else b.size * 0.5
		_move_button(b, st)
		_apply_button(b, st))
	b.button_up.connect(func():
		st["down"] = false
		_move_button(b, st))
	b.pressed.connect(func(): Sfx.play(_click_of(b)))
	b.gui_input.connect(func(ev):
		if b.disabled and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			refuse(b, st))
	b.draw.connect(func(): _draw_ripple(b, st))


static func _click_of(b: BaseButton) -> String:
	if b.toggle_mode:
		return "toggle"
	if b is Button and (b.get_theme_font_size("font_size") >= 18 and (b as Button).text != "×"):
		return "click_big"
	return "click"


static func refuse(b: BaseButton, st: Dictionary) -> void:
	Sfx.play("disabled")
	if b.tooltip_text != "":
		say(b, b.tooltip_text)
	if not reduced():
		st["shake"] = 0.0
		_move_button(b, st)


static func _move_button(b: BaseButton, st: Dictionary) -> void:
	runner().add("b%d" % b.get_instance_id(), b, func(dt: float) -> bool: return _step_button(b, st, dt))


static func _step_button(b: BaseButton, st: Dictionary, dt: float) -> bool:
	var lit := 1.0 if st["over"] and not b.disabled else 0.0
	var still := reduced()
	st["h"] = lit if still else move_toward(st["h"], lit, dt / 0.1)
	var goal := 1.0 if still else (0.96 if st["down"] else (1.0 + 0.015 * lit))
	if still:
		st["s"] = 1.0
		st["sv"] = 0.0
	else:
		var r := spring(st["s"], st["sv"], goal, 60.0 if st["down"] else 30.0, 1.0 if st["down"] else 0.42, dt)
		st["s"] = r[0]
		st["sv"] = r[1]
	if st["shake"] >= 0.0:
		st["shake"] += dt
		if st["shake"] > 0.28:
			st["shake"] = -1.0
	var had: bool = st["ripple"] >= 0.0
	if had:
		st["ripple"] += dt
		if st["ripple"] > 0.3:
			st["ripple"] = -1.0
		b.queue_redraw()
	var done: bool = st["h"] == lit and absf(st["s"] - goal) < 0.0008 and absf(st["sv"]) < 0.01 and st["shake"] < 0.0 and st["ripple"] < 0.0
	if done:
		st["s"] = goal
		st["sv"] = 0.0
	_apply_button(b, st)
	return done


## Moved and scaled only as drawn (offset transform): containers keep their layout and clicks their target.
static func _apply_button(b: BaseButton, st: Dictionary) -> void:
	var h: float = st["h"]
	var s: float = st["s"]
	var x := 0.0
	if st["shake"] >= 0.0:
		x = sin(st["shake"] * 55.0) * 4.0 * (1.0 - st["shake"] / 0.28)
	var y := 0.0 if reduced() else -1.5 * h + (1.0 if st["down"] else 0.0)
	b.offset_transform_enabled = absf(s - 1.0) > 0.0005 or absf(x) > 0.01 or absf(y) > 0.01
	b.offset_transform_visual_only = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	b.offset_transform_scale = Vector2(s, s)
	b.offset_transform_position = Vector2(x, y)
	b.self_modulate = Color.WHITE.lerp(Color(0.9, 0.9, 0.92), h)


## Ink spreading from the click, over the button.
static func _draw_ripple(b: BaseButton, st: Dictionary) -> void:
	var t: float = st["ripple"]
	if t < 0.0:
		return
	var k := clampf(t / 0.3, 0.0, 1.0)
	var at: Vector2 = st["at"]
	var reach := clampf(maxf(b.size.x, b.size.y) * 0.6, 18.0, 90.0)
	var r := 4.0 + reach * (1.0 - pow(1.0 - k, 3.0))
	var box := Rect2(Vector2(1, 1), b.size - Vector2(2, 2))
	var blob := PackedVector2Array()
	for i in 24:
		var p := at + Vector2.from_angle(TAU * i / 24.0) * r * (1.0 + Ink.jit(i, int(at.x)) * 0.18)
		blob.append(p.clamp(box.position, box.end))
	if Geometry2D.triangulate_polygon(blob).size() > 0:
		b.draw_colored_polygon(blob, Color(INK, 0.16 * (1.0 - k)))
	blob.append(blob[0])
	b.draw_polyline(blob, Color(INK, 0.55 * (1.0 - k)), 1.4, true)
	for i in 6:
		var p := at + Vector2.from_angle(i * 1.1 + at.y) * r * 1.15
		if box.has_point(p):
			b.draw_circle(p, 2.2 * (1.0 - k), Color(INK, 0.6 * (1.0 - k)))


# ------------------------------------------------------------------ words over the screen
static func _layer() -> CanvasLayer:
	var tree := _tree()
	var l: CanvasLayer = tree.root.get_node_or_null("FeelLayer")
	if l == null:
		l = CanvasLayer.new()
		l.name = "FeelLayer"
		l.layer = 60
		tree.root.add_child(l)
	return l


## A short note above `c`: why it can't be done.
static func say(c: CanvasItem, text: String, at: Vector2 = Vector2.INF) -> void:
	if _say != null and is_instance_valid(_say):
		_say.free()
	var l := Label.new()
	_say = l
	l.name = "Say"
	l.text = text.split("\n")[0] if text.length() > 90 else text
	l.add_theme_font_override("font", load("res://ui/fm.gd").font())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", RED)
	l.add_theme_color_override("font_outline_color", PAPER)
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer().add_child(l)
	if at == Vector2.INF:
		var r: Rect2 = (c as Control).get_global_rect()
		at = Vector2(r.get_center().x, r.position.y)
	var sz := l.get_minimum_size()
	var vp := l.get_viewport_rect().size
	var to := Vector2(clampf(at.x - sz.x * 0.5, 6.0, maxf(6.0, vp.x - sz.x - 6.0)), maxf(6.0, at.y - sz.y - 6.0)).round()
	l.position = to
	var st := {"t": 0.0}
	runner().add("say", l, func(dt: float) -> bool:
		st["t"] += dt
		var t: float = st["t"]
		l.position = to + Vector2(0, 0.0 if reduced() else 8.0 * maxf(0.0, 1.0 - t / 0.12))
		l.modulate.a = clampf((1.8 - t) / 0.35, 0.0, 1.0)
		if t >= 1.8:
			l.queue_free()
			return true
		return false)


# ------------------------------------------------------------------ popups and the side panel
## For a popup made and freed each time: ease it in now, and leave a fading sheet behind when it goes. One made
## again under the same key while the old one is still up is the same popup redrawn: no ease, no sound.
static func popup(layer: Control, panel: Control, key: String, dim: bool = true) -> void:
	var old: Object = _live[key].get_ref() if _live.has(key) else null
	var fresh: bool = old == null or not (old as Node).is_inside_tree()
	_live[key] = weakref(layer)
	if fresh:
		ease_in(layer, panel)
		Sfx.play("popup_open")
	var home: WeakRef = weakref(layer.get_parent())
	var id := layer.get_instance_id()
	panel.tree_exiting.connect(func():
		var now: Object = _live[key].get_ref() if _live.has(key) else null
		if now == null or now.get_instance_id() != id or not panel.is_inside_tree() or not layer.visible:
			return
		var rect := panel.get_global_rect()
		var sb := panel.get_theme_stylebox("panel")
		(func():
			var last: Object = _live[key].get_ref() if _live.has(key) else null
			var h: Node = home.get_ref()
			if (last == null or last.get_instance_id() == id) and h != null and h.is_inside_tree():
				_live.erase(key)
				Sfx.play("popup_close")
				_ghost(rect, sb, dim)).call_deferred())


## For a popup that is only shown and hidden.
static func watch(layer: Control, panel: Control, dim: bool = true) -> void:
	var st := {"on": layer.visible, "rect": Rect2(), "due": false}
	var settle := func():
		st["due"] = false
		if not layer.is_inside_tree() or layer.visible == st["on"]:
			return
		st["on"] = layer.visible
		if layer.visible:
			ease_in(layer, panel)
			if dim:
				Sfx.play("popup_open")
		else:
			_ghost(st["rect"], panel.get_theme_stylebox("panel"), dim)
			if dim:
				Sfx.play("popup_close")
	layer.visibility_changed.connect(func():
		if st["on"] and not layer.visible:
			st["rect"] = panel.get_global_rect()
		if not st["due"]:
			st["due"] = true
			settle.call_deferred())


## Fade `layer` in over 160 ms and let `panel` (if any) grow the last few hundredths. Input is not held up.
static func ease_in(layer: Control, panel: Control) -> void:
	var st := {"t": 0.0}
	var fn := func(dt: float) -> bool:
		st["t"] += dt
		var k := clampf(st["t"] / 0.16, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		layer.modulate.a = e
		var s := 1.0 if reduced() else lerpf(0.965, 1.0, e)
		if panel == null:
			return k >= 1.0
		panel.offset_transform_enabled = k < 1.0
		panel.offset_transform_visual_only = true
		panel.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		panel.offset_transform_scale = Vector2(s, s)
		return k >= 1.0
	layer.modulate.a = 0.0
	runner().add("in%d" % layer.get_instance_id(), layer, fn)


static func _ghost(rect: Rect2, sb: StyleBox, dim: bool) -> void:
	if rect.size.x < 2.0:
		return
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer().add_child(g)
	if dim:
		var d := ColorRect.new()
		d.color = Color(0.11, 0.16, 0.25, 0.3)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.size = g.get_viewport_rect().size
		g.add_child(d)
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	p.pivot_offset = rect.size * 0.5
	g.add_child(p)
	var st := {"t": 0.0}
	runner().add("out%d" % g.get_instance_id(), g, func(dt: float) -> bool:
		st["t"] += dt
		var k := clampf(st["t"] / 0.1, 0.0, 1.0)
		g.modulate.a = (1.0 - k) * 0.85
		if not reduced():
			p.scale = Vector2.ONE * (1.0 - 0.025 * k)
		if k >= 1.0:
			g.queue_free()
		return k >= 1.0)


## A drop box: plain, a place that will take the card, or the one under it.
static func lit(box: PanelContainer, sb: StyleBox, state: int) -> void:
	if "grows" in sb:          # a painted frame: only its paper changes colour
		sb.fill = [PAPER, Color("#dfe6ec"), Color("#bccbdb")][clampi(state, 0, 2)]
	elif state == 1:
		sb.tint = Color("#b7c7d8", 0.4)
		sb.ink = Color("#3f5f86")
		sb.width = 2.2
	elif state == 2:
		sb.tint = Color("#b7c7d8", 0.98)
		sb.ink = Color("#3f5f86")
		sb.width = 3.4
	box.add_theme_stylebox_override("panel", sb)
	var goal := 1.05 if state == 2 and not reduced() else 1.0
	var st := {"s": box.offset_transform_scale.x if box.offset_transform_enabled else 1.0, "v": 0.0}
	runner().add("lit%d" % box.get_instance_id(), box, func(dt: float) -> bool:
		var r := spring(st["s"], st["v"], goal, 30.0, 0.55, dt)
		st["s"] = r[0]
		st["v"] = r[1]
		var done: bool = absf(st["s"] - goal) < 0.001 and absf(st["v"]) < 0.02
		var s: float = goal if done else st["s"]
		box.offset_transform_enabled = absf(s - 1.0) > 0.0005
		box.offset_transform_visual_only = true
		box.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		box.offset_transform_scale = Vector2(s, s)
		return done)


# ------------------------------------------------------------------ numbers
static func _number(text: String) -> int:
	return int(text.get_slice("/", 0).replace(",", ""))


static func _written(n: int, like: String) -> String:
	var s := str(absi(n))
	if like.contains(",") or (not like.contains("/") and absi(n) >= 1000):
		var i := s.length() - 3
		while i > 0:
			s = s.substr(0, i) + "," + s.substr(i)
			i -= 3
	var tail := like.substr(like.find("/")) if like.contains("/") else ""
	return ("-" if n < 0 else "") + s + tail


## A number in a label that may be rebuilt at any time: it counts from what was last seen under `key`, with a
## bump and a tint.
static func tick(l: Label, key: String, text: String) -> void:
	var goal := _number(text)
	var had: bool = _shown.has(key)
	var from: float = _shown.get(key, float(goal))
	if not had or int(round(from)) == goal or reduced():
		_shown[key] = float(goal)
		if had and int(round(from)) != goal and goal > from:
			_gain(key)
		return
	if goal > from:
		_gain(key)
	var tint := GREEN if goal > from else RED
	l.text = _written(int(round(from)), text)
	var st := {"t": 0.0}
	runner().add("n" + key, l, func(dt: float) -> bool:
		st["t"] += dt
		var k := clampf(st["t"] / 0.45, 0.0, 1.0)
		var at := lerpf(from, goal, 1.0 - pow(1.0 - k, 2.0))
		_shown[key] = at
		l.text = text if k >= 1.0 else _written(int(round(at)), text)
		var fade := clampf((st["t"] - 0.45) / 0.35, 0.0, 1.0)
		l.add_theme_color_override("font_color", tint.lerp(INK, fade))
		var s := 1.0 + 0.22 * sin(PI * clampf(st["t"] / 0.25, 0.0, 1.0))
		l.offset_transform_enabled = s > 1.0005
		l.offset_transform_visual_only = true
		l.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		l.offset_transform_scale = Vector2(s, s)
		return fade >= 1.0)


## One sound for everything that came in at once.
static func _gain(key: String) -> void:
	var what := key.get_slice("|", key.get_slice_count("|") - 1)
	if what in ["energy", "vp"]:
		return
	if _gains.is_empty():
		(func():
			var name := "coin"
			if not _gains.has("gold"):
				if _gains.has("works"):
					name = "works"
				elif _gains.has("grain"):
					name = "grain"
			_gains.clear()
			Sfx.play(name)).call_deferred()
	_gains.append(what)


## The count drawn on a pile: it runs to the new number, and the pile bumps.
static func ticked(b: Control, key: String, n: int) -> int:
	if not _shown.has(key) or reduced():
		_shown[key] = float(n)
		return n
	var from: float = _shown[key]
	var st: Dictionary = b.get_meta("count", {"goal": int(round(from))})
	b.set_meta("count", st)
	if st["goal"] != n:
		st["goal"] = n
		st["from"] = from
		st["t"] = 0.0
		runner().add("p%d" % b.get_instance_id(), b, func(dt: float) -> bool:
			st["t"] += dt
			var k := clampf(st["t"] / 0.4, 0.0, 1.0)
			_shown[key] = lerpf(st["from"], st["goal"], k)
			var s := 1.0 + 0.1 * sin(PI * clampf(st["t"] / 0.22, 0.0, 1.0))
			b.offset_transform_enabled = s > 1.0005
			b.offset_transform_visual_only = true
			b.offset_transform_pivot_ratio = Vector2(0.5, 0.8)
			b.offset_transform_scale = Vector2(s, s)
			b.queue_redraw()
			return k >= 1.0)
	return int(round(_shown[key]))


## Energy as beads under its seal: they fill and drain one by one.
static func pips(c: Control, key: String, energy: int, most: int) -> void:
	var st: Dictionary = c.get_meta("pips", {})
	if st.get("key", "") != key or st.get("fill", []).size() != most:
		var fill: Array = []
		for i in most:
			fill.append(1.0 if i < energy else 0.0)
		st = {"key": key, "fill": fill, "want": energy}
		c.set_meta("pips", st)
	elif st["want"] != energy:
		st["want"] = energy
		var moving := {"t": 0.0}
		runner().add("e%d" % c.get_instance_id(), c, func(dt: float) -> bool:
			var done := true
			var fill: Array = st["fill"]
			moving["t"] += dt
			for i in fill.size():
				var goal := 1.0 if i < int(st["want"]) else 0.0
				fill[i] = goal if reduced() else move_toward(fill[i], goal, dt / 0.16)
				done = done and fill[i] == goal
				if fill[i] != goal and not reduced():
					break      # one after another
			c.queue_redraw()
			return done)
	var mid := c.size * 0.5
	for i in most:
		var a := PI * 0.5 + (float(i) - (most - 1) * 0.5) * minf(0.34, 2.4 / maxf(1.0, most))
		var at := mid + Vector2(cos(PI - a), sin(a)) * 43.0
		var f: float = st["fill"][i]
		c.draw_circle(at, 6.0, PAPER)
		if f > 0.0:
			c.draw_circle(at, 6.0 * f, RED)
		c.draw_arc(at, 6.0, 0.0, TAU, 16, INK, 1.2, true)


# ------------------------------------------------------------------ the seal on the orders
static func stamp(screen: Control, button: Control) -> void:
	Sfx.play("seal", 0.02)
	var at := button.get_global_rect().get_center() - Vector2(0, 26)
	var w := Control.new()
	w.name = "Stamp"
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.position = at
	_layer().add_child(w)
	w.draw.connect(func():
		var blob := PackedVector2Array()
		for i in 22:
			blob.append(Vector2.from_angle(TAU * i / 22.0) * (48.0 + Ink.jit(i, 3) * 9.0))
		w.draw_colored_polygon(blob, RED)
		blob.append(blob[0])
		w.draw_polyline(blob, INK, 1.6, true)
		w.draw_arc(Vector2.ZERO, 35.0, 0.0, TAU, 40, Color(PAPER, 0.6), 1.6, true)
		Ink.diamond(w.get_canvas_item(), Vector2.ZERO, 14.0))
	var st := {"t": 0.0}
	var shaken: WeakRef = weakref(screen)
	var fn := func(dt: float) -> bool:
		st["t"] += dt
		var t: float = st["t"]
		var still := reduced()
		var k := clampf(t / 0.09, 0.0, 1.0)
		w.scale = Vector2.ONE * (1.0 if still else lerpf(1.9, 1.0, k * k))
		w.modulate.a = k if t < 0.45 else clampf(1.0 - (t - 0.45) / 0.2, 0.0, 1.0)
		var s: Control = shaken.get_ref()
		if s != null:
			var u := (t - 0.09) / 0.18
			var on := not still and u > 0.0 and u < 1.0
			s.offset_transform_enabled = on
			s.offset_transform_visual_only = true
			s.offset_transform_position = Vector2(sin(u * TAU * 2.0), cos(u * TAU * 1.5)) * 4.0 * (1.0 - u) if on else Vector2.ZERO
		if t >= 0.66:
			w.queue_free()
		return t >= 0.66
	fn.call(0.0)
	runner().add("stamp", w, fn)


# ------------------------------------------------------------------ news on the game screen
## Called at the end of every refresh of the game screen: sounds for what is new since the last look.
static func heard(g: Control) -> void:
	var s: GameState = g.m.state
	var me: int = g.me
	var key := "%d|%d" % [g.m.get_instance_id(), me]
	var now := {"deck": g.m.state.players[me].deck.size(), "discard": g.m.state.players[me].discard.size(), "turn": s.turn, "wars": g.m.rules.wars_of(me).size(),
		"treaties": s.treaties.filter(func(t): return t.get("a", -1) is int and (t.get("a", -1) == me or t.get("b", -1) == me)).size(),
		"offers": s.offers.filter(func(o): return o.get("to", -1) == me and o.get("state", "") == "open").size(),
		"people": 0, "built": s.rail.size() + s.road.size(), "over": s.over, "alerts": {}}
	for r in g.m.rules.territories_of(me):
		now["people"] += int(s.people.get(r, 0))
		for d in s.devs.get(r, []):
			now["built"] += 0 if d.get("ruin", false) else 1
	if g.alerts != null:
		for a in g.alerts.shown:
			now["alerts"][a["key"]] = a["level"]
	var was: Dictionary = _seen.get(key, {})
	_seen[key] = now
	if was.is_empty():
		Sfx.play("round_start", 0.0)
		return
	if now["deck"] > was["deck"] and now["discard"] < was["discard"]:
		g.hand.reshuffle()
	if now["over"] and not was["over"]:
		Sfx.play("victory" if me in s.stats.get("winners", [int(s.stats.get("winner", -1))]) else "defeat", 0.0)
		return
	if now["turn"] > was["turn"]:
		Sfx.play("round_start", 0.0)
	if now["wars"] > was["wars"]:
		Sfx.play("war_declared", 0.0)
	if now["treaties"] > was["treaties"]:
		Sfx.play("treaty")
	if now["offers"] > was["offers"]:
		Sfx.play("offer")
	if now["people"] > was["people"]:
		Sfx.play("town_grow")
	if now["built"] > was["built"]:
		Sfx.play("build")
	var loud := ""
	for k in now["alerts"]:
		if not was["alerts"].has(k):
			if now["alerts"][k] == "urgent":
				loud = "alert_urgent"
			elif loud == "" and now["alerts"][k] == "notice":
				loud = "alert"
	if loud != "":
		Sfx.play(loud, 0.0)
