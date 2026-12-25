## Every mini-hex offers one resource, or nothing. A region produces what its hexes hold, and its enhancements each
## favour one resource (sometimes at another's expense). All numbers to tune are the constants below.
extends RefCounted

const KINDS := ["grain", "steel", "fuel", "lux", "gold", "works"]
const STOCK := {"grain": "Grain", "steel": "Steel", "fuel": "Fuel", "lux": "Luxuries"}

## territory type -> out of 10 hexes, how many hold each resource (the rest hold nothing)
const MIX := {
	"Farmland": {"grain": 6}, "Pasture": {"grain": 3}, "Fishery": {"grain": 3},
	"Plantation": {"lux": 4, "grain": 1}, "Vineyard": {"lux": 4, "grain": 1},
	"Forest": {"steel": 3, "grain": 1}, "Mine": {"steel": 5, "fuel": 2}, "Quarry": {"steel": 3, "fuel": 1},
	"Prospect": {"gold": 6, "steel": 1}, "Mill Town": {"works": 5, "grain": 1}, "Foundry": {"works": 3, "steel": 3},
	"Market Town": {"gold": 3, "grain": 1}, "Harbour": {"gold": 3, "grain": 2}, "University Town": {"works": 3},
	"Cathedral Town": {"gold": 3}, "Post Town": {"gold": 3}, "Capital": {"works": 4, "gold": 2},
}

const PER_UNIT := 3.0        # hexes for one unit of yield
const FULL_HEXES := 12       # beyond this many of one resource in a region, further hexes count half
const BOOST := 0.5           # one favouring enhancement: +50 per cent (two at most)
const CROWDING := 0.25       # and what it costs the resource it crowds out
## enhancement group -> the resource it favours ("main" = whichever the region has most of)
const FAVOURS := {"foundry": "steel", "military": "steel", "works": "works", "workshop": "works", "dojo": "works",
	"gold": "gold", "counting_house": "gold", "order": "grain", "horse_fair": "grain", "surge": "fuel", "cycle": "fuel",
	"goods": "main"}
const CROWDS := {"steel": ["grain"], "fuel": ["grain"], "works": ["grain"], "grain": ["steel", "fuel"]}


## Lay resources on the map. Decided by the world seed and the place, so every peer and reload agrees.
static func assign(s) -> void:
	s.hres = {}
	var mh = s.mhex
	if mh == null:
		return
	for i in mh.keys.size():
		_lay(s, i)


## Lay one territory's resources again, after its type changed (a drained marsh, developed wilds).
static func reassign(s, tid: String) -> void:
	var mh = s.mhex
	if mh == null:
		return
	for i in mh.keys.size():
		if mh.tid[i] == tid:
			s.hres.erase(i)
			_lay(s, i)


static func _lay(s, i: int) -> void:
	var mh = s.mhex
	var mix: Dictionary = MIX.get(s.TTYPE.get(mh.tid[i], ""), {})
	if mh.water[i] == 1 or mix.is_empty():
		return
	var roll: int = posmod(hash([s.world_seed, mh.keys[i], "res"]), 10)
	for k in KINDS:
		roll -= int(mix.get(k, 0))
		if roll < 0:
			s.hres[i] = k
			break


## {resource: number of hexes} in a region.
static func counts(s, r: Dictionary) -> Dictionary:
	var out := {}
	for t in r["terr"]:
		for i in s.mhex.hexes_of.get(t, []):
			if s.hres.has(i):
				out[s.hres[i]] = out.get(s.hres[i], 0) + 1
	return out


## {resource: multiplier} from the region's working enhancements.
static func multipliers(s, r: Dictionary) -> Dictionary:
	var n := counts(s, r)
	var main := ""
	for k in KINDS:
		if n.get(k, 0) > n.get(main, 0):
			main = k
	var boosts := {}
	var crowded := {}
	for i in r.get("enh", []).size():
		if r.get("dormant", {}).has(i):
			continue
		var k: String = FAVOURS.get(r["enh"][i][0], "")
		if k == "main":
			k = main
		if k == "":
			continue
		boosts[k] = mini(2, boosts.get(k, 0) + 1)
		for c in CROWDS.get(k, []):
			crowded[c] = mini(2, crowded.get(c, 0) + 1)
	var out := {}
	for k in KINDS:
		out[k] = 1.0 + BOOST * boosts.get(k, 0) - CROWDING * crowded.get(k, 0)
	return out


## {resource: amount} one Produce gives, to the nearest half, before tier and nation bonuses.
static func yields(s, r: Dictionary) -> Dictionary:
	var n := counts(s, r)
	var m := multipliers(s, r)
	var out := {}
	for k in n:
		var c := minf(n[k], FULL_HEXES) + maxf(0.0, n[k] - FULL_HEXES) * 0.5
		var v: float = snappedf(c / PER_UNIT * m[k], 0.5)
		if v > 0.0:
			out[k] = v
	return out
