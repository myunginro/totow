## The small boxes that stand beside a game card under the pointer: why it can't be played, what playing it costs
## beyond its Energy, and each term in its text a new player wouldn't know (data/v4/keywords.json). ui/tips.gd
## places them.
extends RefCounted

const WIDE := 214.0
const MOST := 4
## a card's corner sign -> the keyword that explains it
const MARKS := {"spent": "Spent", "keep": "Keep", "fleeting": "Fleeting", "levy": "Levy", "muster": "Muster",
	"expand": "Expand", "develop": "Develop", "any": "Two actions"}


const CAMPAIGN_HIDDEN := ["Energy", "Develop", "Levy", "Voyage", "Yields", "Two actions", "Mercenary", "Operation"]
const CAMPAIGN_TERMS := {
	"Restless": "Production has stopped here. Resolving its Disorder can calm the site.",
	"Debt Due": "Pressure from unpaid upkeep. While held, it takes 1 Gold a round.",
	"Relic": "An artefact that can give the nation an enduring benefit.",
	"Wonder": "An ancient site. Securing a restored Wonder at Upkeep earns a Legacy.",
	"Expand": "Settle eligible land with a paid Settlement Charter.",
	"Trade route": "A freight line with finite capacity. Shipments depend on production, demand and access.",
	"Reputation": "Standing with other nations on a scale of 0 to 10. It affects diplomatic costs and charter income.",
}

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
	if card.has_meta("locked"):
		boxes.append(_box("Locked land", "locked", "Part of this region, but not yours.", FM.INK))
	for n in card.get_meta("notes", []):
		boxes.append(_box(n[0], "", n[1], FM.INK))
	var campaign := card.family != ""
	if card.prices.values().has("?"):
		boxes.append(_box("Variable price", "works", "Hover over a destination while dragging to see the actual cost.", FM.INK))
	elif card.prices.values().any(func(value): return "/" in str(value)):
		var about := "The first amount is for a caravan and the second is for a merchant ship." if card.family != "Rite" else ("The first amount casts the rite and the second overcasts it.")
		boxes.append(_box("Two prices", "goods" if card.family != "Rite" else "veil", about, FM.INK))
	var said_already: Array = []
	for m in card.marks:        # what its corner signs mean
		var word: String = MARKS.get(m, "")
		if campaign and m == "spent":
			var text := "Pays goods up front and takes spare Works to finish. This copy stays with the project until it completes." if card.family == "Program" else (
				"Enacts a lasting policy and leaves the deck." if card.family == "Policy" else "Leaves your deck once used.")
			boxes.append(_box(card.family, m, text, FM.INK))
			said_already.append(word)
			continue
		for k in words():
			if k["word"] == word and boxes.size() < MOST:
				boxes.append(_box(k["word"], k["icon"], k["text"], FM.INK))
				said_already.append(word)
	for k in terms(card.body_text):
		if boxes.size() >= MOST:
			break
		if said_already.has(k["word"]) or (campaign and CAMPAIGN_HIDDEN.has(k["word"])):
			continue
		var definition: String = CAMPAIGN_TERMS.get(k["word"], k["text"]) if campaign else k["text"]
		boxes.append(_box(k["word"], k["icon"], definition, FM.INK))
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
