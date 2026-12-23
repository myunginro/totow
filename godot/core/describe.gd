## Plain-language text for card, enhancement and signature effects (shown in the hand, tooltips and choices).
class_name Describe
extends RefCounted

const TEXT := {
	"gold": "%+d Gold", "works": "+%d Industry", "draw": "draw %d", "energy": "+%d Energy", "spies": "+%d spy",
	"renown": "%+d renown", "calm": "calm unrest (%d)", "cycle": "cycle %d card", "intrigue": "+%d to covert actions",
	"route": "open a trade route", "route_slot": "+%d route slot", "route_yield": "+%d route income",
	"gold_per_route": "+%d Gold per route", "market": "a market day", "sell_best": "sell your best good (x%d)",
	"subs": "+%d export capacity", "temp_store": "+%d storage this round", "store": "+%d storage", "store_all": "+%d storage for every good",
	"lux": "+%d Luxuries", "output": "+%d output", "invest": "invest abroad", "patronage": "fund a patron",
	"envoy": "%d envoys to city-states", "court": "court a circle", "seek_circle": "seek a hidden circle",
	"expedition": "an expedition", "settle": "settle a new region", "rail": "lay a railway",
	"callup": "call up the reserves", "free_callup": "a free call-up", "campaign": "an extra campaign",
	"rally": "rally morale", "drill": "drill an army", "entrench": "dig in", "ration": "ration supplies",
	"recall": "recall an army", "requisition": "requisition %d goods", "seize": "seize %d Industry",
	"security": "+%d defence against spies", "purge": "purge spies", "sullen": "workers turn sullen",
	"prepare": "keep a card for next turn", "free": "free to play", "bonds": "war bonds (repay later)",
	"giant": "hire a giant", "mamluks": "raise a Mamluk regiment", "extra_option": "+%d choice when drafting",
	"est_low": "help your unhappiest estate", "sell_colony": "sell a colony", "peace_gold": "%+d Gold in peacetime",
}


static func effects(d) -> String:
	if typeof(d) == TYPE_ARRAY:
		if d.size() == 2 and typeof(d[1]) == TYPE_DICTIONARY:
			return "Cost %d. %s" % [int(d[0]), effects(d[1])]
		return ", ".join(d.map(func(x): return effects(x)))
	if typeof(d) != TYPE_DICTIONARY:
		return str(d)
	var parts: Array = []
	for k in d:
		var v = d[k]
		match k:
			"exhaust":
				continue
			"minister":
				parts.append("seat your best estate at Support 5+ as Minister")
				continue
			"claim_dispute":
				parts.append("fight out a border dispute (odds shown, then rolled)")
				continue
			"forced_march":
				parts.append("one army marches at double time for free")
				continue
			"est", "est2":
				parts.append("%s %+.1f" % [v[0], float(v[1])])
			"unit", "unit2":
				parts.append("raise %s" % v)
			"war_unit":
				parts.append("at war: raise %s" % v)
			"peace_unit":
				parts.append("in peace: raise %s" % v)
			"unit_disc":
				parts.append("cheaper units (%s)" % str(v))
			"cure":
				parts.append("remove a %s issue" % v)
			"policy":
				parts.append("lasting policy: %s" % v)
			"stock":
				parts.append("gain " + ", ".join(v.keys().map(func(g): return "%d %s" % [int(v[g]), g])))
			_:
				var t: String = TEXT.get(k, k.replace("_", " ") + " %s")
				if t.contains("%"):
					parts.append(t % (int(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else v))
				else:
					parts.append(t)
	var s := ", ".join(parts)
	if d.has("exhaust"):
		s += " (then removed from your deck)"
	return s.substr(0, 1).to_upper() + s.substr(1)
