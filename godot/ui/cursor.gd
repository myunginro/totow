## Mouse cursors cut from the corner flourish of the panels (Ink.corner), and the pointing hand on everything that can be clicked.
extends RefCounted

const DIR := "res://ui/fm/cursors/"
const TIP := Vector2(3, 3)


static func setup(tree: SceneTree) -> void:
	var arrow: Texture2D = load(DIR + "arrow.svg")
	var point: Texture2D = load(DIR + "point.svg")
	var move: Texture2D = load(DIR + "move.svg")
	Input.set_custom_mouse_cursor(arrow, Input.CURSOR_ARROW, TIP)
	Input.set_custom_mouse_cursor(point, Input.CURSOR_POINTING_HAND, TIP)
	for shape in [Input.CURSOR_DRAG, Input.CURSOR_MOVE, Input.CURSOR_CAN_DROP]:
		Input.set_custom_mouse_cursor(move, shape, TIP)
	tree.node_added.connect(_on_node)


## Buttons, tabs and sliders made anywhere get the pointing hand; a disabled button keeps the arrow.
static func _on_node(n: Node) -> void:
	if not (n is BaseButton or n is TabBar or n is Slider):
		return
	var c: Control = n
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if c is BaseButton:
		var update := func():
			c.mouse_default_cursor_shape = Control.CURSOR_ARROW if c.disabled else Control.CURSOR_POINTING_HAND
		c.draw.connect(update)
