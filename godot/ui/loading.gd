## The sheet over the screen while a game is made ready: the nation's arms and what is being done.
## The work itself runs on another thread (App._open), so this keeps moving. App adds one and calls stage() and finish().
extends CanvasLayer

var _root := Control.new()
var _bar: Control
var _word: Label
var _goal := 0.0
var _at := 0.0
var _creep := 0.0                # the bar edges on within a stage, so that it never stands still
var _t := 0.0


static func open(civ: String) -> CanvasLayer:
	var l: CanvasLayer = load("res://ui/loading.gd").new()
	l._build(civ)
	return l


func _build(civ: String) -> void:
	name = "Loading"
	layer = 130
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = FM.theme()
	add_child(_root)
	FM.paper_bg(_root)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	mid.add_child(v)
	var crest: Texture2D = ArtMap.crest(civ) if civ != "" else null
	if crest != null:
		var c := FM.crested(crest, Vector2(210, 224))
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(c)
	var full: String = Content.table("NATIONS").get(civ, {}).get("name", civ) if civ != "" else "Twilight of the Old World"
	var t := FM.title(full, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(FM.rule())
	_word = FM.italic("", 19, FM.INK_SOFT)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_word)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(520, 22)
	_bar.draw.connect(_draw_bar)
	v.add_child(_bar)


## What is being done, and how much of the whole is done once it is (0..1).
func stage(word: String, upto: float) -> void:
	_word.text = word
	_at = maxf(_at, _goal)
	_goal = upto


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_at = lerpf(_at, _goal, 1.0 - exp(-0.9 * delta))
	_bar.queue_redraw()


func _draw_bar() -> void:
	var r := Rect2(Vector2(0, 5), Vector2(_bar.size.x, 12))
	_bar.draw_rect(r, FM.LIGHT)
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _at, r.size.y)), Color(FM.SLATE, 0.75))
	_bar.draw_rect(r, FM.INK, false, 1.6)
	# a column marches along the front of the bar
	for i in 3:
		var x := r.size.x * _at - 7.0 - i * 13.0
		if x > 4.0:
			_bar.draw_circle(Vector2(x, 11.0 - absf(sin(_t * 7.0 + i * 0.9)) * 3.0), 3.4, FM.PAPER, true, -1.0, true)


func finish() -> void:
	_at = 1.0
	_goal = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
