## What several V6.6 sheets show the same way: goods, prices, cards, nations and places.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")

const GOODS := ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]
const GOOD_ICON := {"Grain": "grain", "Materiel": "steel", "Fuel": "fuel", "Luxuries": "lux", "Machines": "engineer",
	"Arms": "guns", "gold": "gold", "works": "works", "veil": "veil"}
const GOOD_WORD := {"Materiel": "Ore", "gold": "Gold", "works": "Works", "veil": "Veil"}
const PRICE_ORDER := ["works", "gold", "Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms", "veil"]
const FIELDS := [["Industry", "works", "Plants, mines and projects"], ["People", "people", "Room, mood and migration"],
	["Links", "route", "Roads, rail, ports and trade"], ["War", "war", "Armies and forts"],
	["State", "nations", "Envoys, agents and policies"], ["Discovery", "sight", "Surveys, Wonders and the Veil"]]
const TRUST := ["Wary", "Neutral", "Trusted"]


static func good(k: String) -> String:
	return GOOD_WORD.get(k, k)


static func icon_of(k: String) -> String:
	return GOOD_ICON.get(k, "goods")


## Machines and Arms borrow the engineers' and the guns' pictures: this makes their icons explain the good.
static func tag(c: Control, good: String) -> Control:
	if good in ["Machines", "Arms"]:
		for x in [c] + c.find_children("*", "TextureRect", true, false):
			if x.get_meta("icon", "") == icon_of(good):
				x.set_meta("icon", "good_" + good.to_lower())
	return c


## A good's icon, explained as the good.
static func good_icon(good: String, px := 20) -> Control:
	return tag(FM.icon_rect(icon_of(good), px), good)


static func plain(card: String) -> String:
	return card.trim_prefix("C:")


## A good as its icon and a number; the word is in the tooltip. No number: the icon alone.
static func goods_bit(k: String, n: Variant = null, tint := FM.INK, px := 20, tip := "") -> Control:
	var said := tip if tip != "" else (good(k) if n == null else "%s %s" % [n, good(k)])
	if n == null:
		return tag(mark(icon_of(k), said, px), k)
	return tag(Bits.count(icon_of(k), str(n), said, tint, px), k)


## An icon that stands for words, which are in its tooltip.
static func mark(icon: String, tip: String, px := 20, shade := Color.WHITE) -> Control:
	var r := FM.icon_rect(icon, px)
	r.tooltip_text = tip
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = shade
	return r


## `n` of `most` as dots; what they count is in the tooltip.
static func dots(n: int, most: int, tip: String) -> Control:
	var d := Dots.new()
	d.n = n
	d.most = most
	d.custom_minimum_size = Vector2(most * 12.0, 12)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.tooltip_text = tip
	d.mouse_filter = Control.MOUSE_FILTER_PASS
	return d


class Dots extends Control:
	var n := 0
	var most := 3

	func _draw() -> void:
		for i in most:
			var at := Vector2(6.0 + i * 12.0, size.y * 0.5)
			draw_circle(at, 4.6, FM.INK if i < n else FM.SHADE)
			draw_arc(at, 4.6, 0, TAU, 16, FM.INK, 1.1, true)


## A price in every good there is; "Free" when there is none.
static func price(cost: Dictionary, have := {}, px := 20) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in PRICE_ORDER:
		var n := int(cost.get(k, 0))
		if n <= 0:
			continue
		var short: bool = have.has(k) and float(have[k]) < n
		h.add_child(tag(Bits.count(icon_of(k), str(n), "%d %s" % [n, good(k)], FM.RED if short else FM.INK, px), k))
	if h.get_child_count() == 0:
		h.add_child(FM.label("Free", 14, FM.INK_SOFT))
	return h


static func have(p: PlayerState) -> Dictionary:
	var out: Dictionary = p.stock.duplicate()
	out["gold"] = p.gold
	out["works"] = p.works
	return out


static func text(words: String, size := 15, tint := FM.INK, wide := 0.0, kind := "body") -> Label:
	var l := FM.label(words, maxi(size, 13), tint, kind)
	if wide > 0.0:
		FM.wrap(l, wide)
	return l


## A label that takes the room there is and wraps in it.
static func line(words: String, size := 15, tint := FM.INK, kind := "body") -> Label:
	var l := FM.label(words, maxi(size, 13), tint, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 60
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func crest(civ: String, px := 34) -> Control:
	var tex := ArtMap.crest(civ)
	var r := FM.figure(tex if tex != null else FM.icon("nations"), Vector2(px, px * 1.1))
	r.tooltip_text = civ
	return r


static func wrapped_row(sep := 10) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", sep)
	f.add_theme_constant_override("v_separation", 4)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


static func column(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func row(items: Array, sep := 8) -> HBoxContainer:
	var h := FM.row(items, sep)
	for c in items:
		c.size_flags_vertical = c.size_flags_vertical if c is Label else Control.SIZE_SHRINK_CENTER
	return h


static func section(into: Control, words: String, tip := "") -> void:
	var h := FM.heading(words, 18)
	if tip != "":
		h.tooltip_text = tip
		h.mouse_filter = Control.MOUSE_FILTER_PASS
	into.add_child(h)


static func empty(into: Control, words: String, tip := "") -> void:
	var l := line(words, 15, FM.INK_SOFT, "italic")
	if tip != "":
		l.tooltip_text = tip
		l.mouse_filter = Control.MOUSE_FILTER_PASS
	into.add_child(l)


# ------------------------------------------------------------------ places and people
static func region_name(sh, rn: String) -> String:
	if rn == "":
		return ""
	if sh.e.look != null:
		var v: Dictionary = sh.e.look.region(sh.me, rn)
		if String(v.get("name", "")) != "":
			return v["name"]
	return Names.place(rn)


static func civ(sh, pid: int) -> String:
	return sh.s.players[pid].civ if pid >= 0 and pid < sh.s.players.size() else "Nobody"


static func trust_word(v: Variant) -> String:
	if v is int or v is float:
		return TRUST[clampi(int(v) + 1, 0, 2)]
	return str(v).capitalize() if str(v) != "" else "Neutral"


static func nation(sh, other: int) -> Dictionary:
	return sh.e.look.nation(sh.me, other) if sh.e.look != null else {}


static func trust_of(sh, other: int) -> String:
	var v := nation(sh, other)
	if v.has("trust"):
		return trust_word(v["trust"])
	return trust_word(sh.e.pol.trust(sh.me, other)) if sh.e.pol != null else "Neutral"


static func at_war(sh, other: int) -> bool:
	var v: Variant = nation(sh, other).get("war", null)
	if v == null:
		return sh.e.rules.at_war(sh.me, other)
	if v is bool:
		return v
	return not (v is int and v == 0) and str(v) not in ["", "[]", "{}", "false"]


## Goods out of a view model, however it lists them: {good: n}, ["Fuel"], [["Fuel", 2]] or words. n is 0 if unsaid.
static func goods_of(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v:
			if (v[k] is int or v[k] is float) and float(v[k]) > 0:
				out[String(k)] = int(v[k])
	elif v is Array:
		for x in v:
			if x is String:
				out[x] = 0
			elif x is Array and x.size() >= 2:
				out[String(x[0])] = int(x[1])
			elif x is Dictionary and x.has("good"):
				out[String(x["good"])] = int(x.get("n", 0))
	return out


## Anything a view model says, as words.
static func words(v: Variant) -> String:
	if v is Array:
		return ", ".join(v.map(func(x): return words(x)).filter(func(x): return x != ""))
	if v is Dictionary:
		if v.has("words"):
			return str(v["words"])
		var said: String = str(v.get("name", v.get("kind", v.get("aim", ""))))
		said = {"nap": "Non-aggression pact", "guarantee": "Guarantee", "transit": "Transit", "map": "Shared map"}.get(said, said)
		if v.has("until"):
			said += " to round %d" % int(v["until"])
		return said
	if v is bool:
		return ""
	return str(v)


# ------------------------------------------------------------------ cards
static func policy_of(card: String) -> Dictionary:
	var key := plain(card)
	for p: Dictionary in Data66.table("policies").get("policies", []):
		if p["id"] == key or p["name"] == key:
			return p
	return {}


## A card's data with the player's improvement; a policy's where it is one.
static func card_data(sh, card: String) -> Dictionary:
	var d: Dictionary = {}
	if sh.e.cards != null:
		d = sh.e.cards.data_for(sh.player, card)
	if d.is_empty():
		d = policy_of(card)
	if d.is_empty():
		d = {"name": plain(card), "text": "", "price": {}, "kind": "Order", "family": ""}
	return d


static func art(d: Dictionary) -> Texture2D:
	var at := String(d.get("art", "")).split("/")
	return ArtMap.tex(at[0], at[1]) if at.size() == 2 else null


static func frame_of(d: Dictionary) -> String:
	if d.has("seat") or d.get("kind", "") == "Policy":
		return "card_law"
	return {"War": "card_war", "Discovery": "card_rite", "State": "card_intrigue"}.get(d.get("family", ""), "card_court")


static func can_improve(sh, card: String) -> bool:
	if sh.player.upgrades.has(card) or sh.e.cards == null:
		return false
	return not Dictionary(sh.e.cards.data(card).get("plus", {})).is_empty()


## The card as an improvement would leave it: the new price, from its own "plus". What changes is said beside it.
static func improved(sh, card: String) -> Dictionary:
	var d: Dictionary = sh.e.cards.data(card).duplicate(true)
	var plus: Dictionary = d.get("plus", {})
	if plus.has("price"):
		d["price"] = plus["price"]
	return d


## A card's face at k of full size, with its price under it (the face itself has no room for every good).
static func face(sh, d: Dictionary, k := 0.66, chosen := false, cb := Callable()) -> Control:
	var v := column(3)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var kind: String = "Policy" if d.has("seat") else String(d.get("kind", "Order"))
	var c := FMCard.make(String(d.get("name", "")), String(d.get("text", d.get("effect", ""))), art(d), frame_of(d), -1, k, [], kind)
	c.selected = chosen
	c._restyle()
	if cb.is_valid():
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		c.pressed.connect(cb)
	else:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var room := Control.new()      # a chosen card lifts: keep it off the words above
	room.custom_minimum_size.y = 26.0 * k if cb.is_valid() else 0.0
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(room)
	v.add_child(c)
	v.add_child(price(d.get("price", {}), have(sh.player)))
	return v


## A small card for piles and pickers: picture, name, price. What it does is on hover.
static func mini(sh, card: String, chosen := false, cb := Callable(), why := "", count := 1) -> Control:
	var d := card_data(sh, card)
	var b := Button.new()
	b.name = plain(card)
	b.custom_minimum_size = Vector2(158, 130)
	b.disabled = why != ""
	var does := String(d.get("text", d.get("effect", "")))
	if sh.player.upgrades.has(card) and str(d.get("improved", "")) != "":
		does += "\nImproved: %s" % d["improved"]
	b.tooltip_text = "%s\n%s%s" % [d.get("name", ""), why + "\n" if why != "" else "", does]
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if cb.is_valid() and why == "" else Control.CURSOR_ARROW
	var frame := FM.box("btn", 16, 8, FM.SKY if chosen else Color.WHITE)
	b.add_theme_stylebox_override("normal", frame)
	b.add_theme_stylebox_override("disabled", frame)
	if chosen:
		b.add_theme_stylebox_override("hover", frame)
	if cb.is_valid():
		b.pressed.connect(cb)
	var v := column(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var pic := art(d)
	if pic != null:
		var r := FM.figure(pic, Vector2(142, 58))
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.clip_contents = true
		v.add_child(r)
	var head := text(String(d.get("name", "")) + (" +" if sh.player.upgrades.has(card) else "") + (" ×%d" % count if count > 1 else ""), 14, FM.INK, 142, "strong")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	v.add_child(price(d.get("price", {}), {}, 18))
	b.add_child(v)
	Bits.still(v)
	if why != "":
		v.modulate.a = 0.5
	var fit := func(): b.custom_minimum_size.y = maxf(130.0, v.get_combined_minimum_size().y + 18.0)
	v.minimum_size_changed.connect(fit)
	v.ready.connect(fit)
	return b


## {card: how many}, by name, so that no order of a pile shows.
static func counted(cards: Array) -> Dictionary:
	var sorted := cards.duplicate()
	sorted.sort()
	var out := {}
	for c in sorted:
		out[c] = int(out.get(c, 0)) + 1
	return out
