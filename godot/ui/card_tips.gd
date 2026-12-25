## The small boxes that stand beside a game card under the pointer: why it can't be played, what playing it costs
## beyond its Energy, and each term in its text a new player wouldn't know (data/v4/keywords.json). ui/tips.gd
## places them.
extends RefCounted

const WIDE := 214.0
const MOST := 4

static var _words: Array = []        # [{word, icon, text, re: RegEx}], the most particular first


static func words() -> Array:
	if _words.is_empty():
		for k in JSON.parse_string(FileAccess.get_file_as_string("res://data/v4/keywords.json"))["KEYWORDS"]:
			var re := RegEx.new()
			re.compile(k.get("match", "\\b%ss?\\b" % k["word"]))
			_words.append({"word": k["word"], "icon": k.get("icon", ""), "text": k["text"], "re": re})
	return _words


## The keywords of a card's text, the most particular first.
static func terms(text: String) -> Array:
	return words().filter(func(k): return k["re"].search(text) != null)


## The stack for this card, or null when it has nothing to add. `said`: what the box it lies in has to say.
static func build(card: FMCard, said := "") -> Control:
	var boxes: Array = []
	if card.why != "" and not card.disabled:
		boxes.append(_box("Can't be played", "", card.why, FM.RED))
	if said != "":
		boxes.append(_box("", "", said, FM.INK))
	for n in card.get_meta("notes", []):
		boxes.append(_box(n[0], "", n[1], FM.INK))
	for k in terms(card.body_text):
		if boxes.size() >= MOST:
			break
		boxes.append(_box(k["word"], k["icon"], k["text"], FM.INK))
	if boxes.is_empty():
		return null
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	for b in boxes:
		v.add_child(b)
	return v


static func _box(title: String, icon: String, text: String, tint: Color) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	if title != "":
		var head := FM.row([], 5)
		if icon != "":
			head.add_child(FM.icon_rect(icon, 19))
		head.add_child(FM.label(title, 15, tint, "strong"))
		v.add_child(head)
	v.add_child(FM.wrap(FM.label(text, 14, FM.RED if tint == FM.RED else FM.INK), WIDE))
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 14, 8))
	pc.add_child(v)
	return pc
