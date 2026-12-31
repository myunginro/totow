## Applies opening ownership to the same holdings and terrain used by the mixed scenario.
extends RefCounted

const MODES := ["frontier", "established", "mixed"]
const LABELS := ["Frontier", "Established", "Mixed"]


static func apply(s: GameState, mode: String) -> void:
	match mode:
		"frontier":
			_open_frontier(s)
		"established":
			_extend_jurisdictions(s)


## Old capitals and free cities remain. Former outlying provinces become unclaimed land.
static func _open_frontier(s: GameState) -> void:
	for n: String in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] < 0 and r["kind"] in ["kingdom", "militarist"] and not r["seat"]:
			r.merge({"kind": "wild", "npc": "", "prov": "Wilds"}, true)


## Fill reachable wilderness from the nearest old capital's existing borders. Layered breadth
## first traversal makes ties reproducible and leaves islands without a land connection free.
static func _extend_jurisdictions(s: GameState) -> void:
	var front: Array = []
	for n: String in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] < 0 and r["kind"] in ["kingdom", "militarist", "gp"]:
			front.append(n)
	var head := 0
	while head < front.size():
		var r: Dictionary = s.regions[front[head]]
		head += 1
		for n: String in r["padj"]:
			var next: Dictionary = s.regions[n]
			if next["owner"] >= 0 or next["kind"] != "wild" or next["island"] != r["island"]:
				continue
			next.merge({"kind": r["kind"], "npc": r["npc"], "prov": r["prov"]}, true)
			front.append(n)
