## The one contest formula: battles, sea fights and sieges all show these odds and then roll once.
extends RefCounted

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


## The attacker's chance, from both strengths and both sides' edges.
func odds(att_strength: float, def_strength: float, att_edge: float, def_edge: float) -> float:
	var w: Dictionary = Content.table("WAR")
	var a: float = pow(maxf(0.0, att_strength), w["exponent"])
	var d: float = pow(maxf(0.0, def_strength), w["exponent"])
	var base := 0.5 if a + d <= 0.0 else a / (a + d)
	var cap: float = w["edge_cap"]
	var edge: float = clampf(att_edge, -cap, cap) - clampf(def_edge, -cap, cap)
	return clampf(base + float(w["edge_value"]) * edge, w["odds_min"], w["odds_max"])


## Roll once at `chance`. The seed parts name the fight, so seat order and who asks never change the result.
## "margin" runs from 0 (a near thing) to 1 (decisive).
func roll(chance: float, seed_parts: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn] + seed_parts)
	var x := rng.randf()
	var won := x < chance
	var margin := (chance - x) / chance if won else (x - chance) / (1.0 - chance)
	return {"won": won, "margin": clampf(margin, 0.0, 1.0)}
