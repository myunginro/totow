## Round-by-round battle auto-resolve (port of v8/battle.py).
## Each round: fire, shock, morale, rally and regroup, pursuit. Ends when a side breaks, withdraws, or after the last round.
class_name Battle
extends RefCounted


class BUnit:
	var ref: Dictionary
	var t: String
	var hp: float
	var hp0: float
	var m: float
	var m0: float
	var state := "ok"
	var engaged := false
	var xp: int
	var dealt := 0.0
	var st: Dictionary

	func _init(r: Dictionary, morale_bonus: float, stats: Dictionary) -> void:
		ref = r
		t = r["t"]
		st = stats[t]
		hp = float(r["hp"])
		hp0 = hp
		xp = int(r.get("xp", 0))
		m0 = float(st["morale"]) + (1 if xp >= 2 else 0) + (1 if xp >= 4 else 0) + morale_bonus
		m = m0 * (0.6 + 0.4 * hp / 10.0)

	func vet() -> float:
		return 1.0 + (0.1 if xp >= 2 else 0.0) + (0.1 if xp >= 4 else 0.0)

	func eff() -> float:
		return (hp / 10.0) * (0.7 if state == "shaken" else 1.0) * vet()

	func val() -> float:
		return float(st["shock"]) + float(st["fire"]) + 0.5

	func up() -> bool:
		return state == "ok" or state == "shaken"


class BSide:
	var units: Array = []
	var edge: float
	var general: int
	var frontage: int
	var defending: bool
	var str0: float
	var front: Array = []
	var reserve: Array = []
	var wings: Array = []
	var rear: Array = []

	func _init(us: Array, morale_bonus: float, p_edge: float, p_general: int, p_frontage: int, p_def: bool, stats: Dictionary) -> void:
		for u in us:
			units.append(BUnit.new(u, morale_bonus, stats))
		edge = p_edge
		general = p_general
		frontage = p_frontage
		defending = p_def
		str0 = 0.0
		for u in units:
			str0 += u.val() * u.hp
		if str0 <= 0:
			str0 = 1.0
		form()

	func form() -> void:
		var line: Array = []
		var cav: Array = []
		var back: Array = []
		for u in units:
			if not u.up():
				continue
			match u.st["role"]:
				"line": line.append(u)
				"cav": cav.append(u)
				_: back.append(u)
		line.sort_custom(func(a, b): return a.hp * float(a.st["shock"]) > b.hp * float(b.st["shock"]))
		front = line.slice(0, frontage)
		reserve = line.slice(frontage)
		wings = cav.slice(0, 2)
		reserve.append_array(cav.slice(2))
		rear = back
		if front.is_empty():
			var spare: Array = wings + rear + reserve
			front = spare.slice(0, frontage)

	func fighting() -> Array:
		return units.filter(func(u): return u.up())

	func broken(thresh: float = 0.55) -> bool:
		var gone := 0.0
		var hurt := 0.0
		for u in units:
			if u.state == "routing" or u.state == "dead":
				gone += u.val() * u.hp0
			else:
				hurt += u.val() * (u.hp0 - u.hp)
		return (gone + hurt) / str0 >= thresh or fighting().is_empty()


static func _hit(rng: RandomNumberGenerator, target: BUnit, dmg: float, cover: float, dmg_log: Dictionary) -> float:
	dmg = max(0.3, dmg - float(target.st["armor"]) * 0.4)
	if rng.randf() < cover:
		return 0.0
	target.hp = max(0.0, target.hp - dmg)
	dmg_log[target] = dmg_log.get(target, 0.0) + dmg
	return dmg


static func _pick(rng: RandomNumberGenerator, a: Array):
	return a[rng.randi_range(0, a.size() - 1)]


static func _alive_hp(side: BSide) -> float:
	var t := 0.0
	for u in side.units:
		if u.up():
			t += u.hp
	return t


## Units are Dictionaries {t, hp, xp?}; they are changed in place.
## Returns {result: att_win | def_win | stalemate, rounds, att_loss, def_loss, margin}.
static func resolve(att_units: Array, def_units: Array, rng: RandomNumberGenerator, opts: Dictionary = {}) -> Dictionary:
	var stats: Dictionary = Content.table("STATS")
	var terrains: Dictionary = Content.table("TERRAIN")
	var T: Dictionary = terrains.get(opts.get("terrain", "open"), terrains["open"]).duplicate()
	var works: int = opts.get("works", 0)
	if works > 0 and not opts.get("terrain", "open") in ["fort", "city"]:
		T["cover"] = min(0.45, float(T["cover"]) + 0.12 * works)
		T["cav"] = float(T["cav"]) * (1 - 0.15 * works)
	var edge: float = opts.get("edge", 0)
	var att_morale: float = opts.get("att_morale", 7)
	var def_morale: float = opts.get("def_morale", 6)
	var rounds: int = opts.get("rounds", 8)
	var stance: String = opts.get("def_stance", "hold")
	var A := BSide.new(att_units, (att_morale - 7) * 0.4, 1.0 + 0.08 * edge, 0, int(T["front"]), false, stats)
	var D := BSide.new(def_units, (def_morale - 6) * 0.4 + (0.6 if stance == "counter" else 0.0),
		(1.0 - 0.08 * edge) * (1.12 if stance == "counter" else 1.0), 0, int(T["front"]), true, stats)
	var cov_m: float = {"hold": 1.0, "delay": 1.3, "counter": 0.3}.get(stance, 1.0)
	var hp_a0 := _alive_hp(A)
	var hp_d0 := _alive_hp(D)
	if hp_d0 <= 0:
		return {"result": "att_win", "rounds": 0, "att_loss": 0.0, "def_loss": 1.0, "margin": "decisive"}
	var winner := ""
	var rnd := 0
	var ordered := false
	for r in range(1, rounds + 1):
		rnd = r
		var dmg_log := {}
		# 1. fire
		for pair in [[A, D], [D, A]]:
			var side: BSide = pair[0]
			var foe: BSide = pair[1]
			var cover: float = float(T["cover"]) * cov_m if foe.defending else 0.0
			var targets: Array = foe.front.filter(func(u): return u.up())
			if targets.is_empty():
				targets = foe.fighting()
			if targets.is_empty():
				continue
			var shooters: Array = side.front.duplicate()
			shooters.append_array(side.rear.filter(func(u): return int(u.st["rng"]) >= 1))
			shooters.append_array(side.reserve.filter(func(u): return int(u.st["rng"]) >= 2))
			for u in shooters:
				if not u.up():
					continue
				var mult: float = side.edge * (float(T["art"]) if u.st["role"] == "art" else 1.0)
				var shots: float = float(u.st["fire"]) * u.eff() * mult
				var n := int(shots) + (1 if rng.randf() < shots - int(shots) else 0)
				for i in n:
					if rng.randf() > 0.28:
						continue
					var tgt: BUnit = _pick(rng, targets)
					u.dealt += _hit(rng, tgt, float(u.st["dmg"]) * (0.8 + 0.4 * rng.randf()), cover, dmg_log)
					for j in int(u.st["aoe"]):
						var near: Array = targets.filter(func(x): return x != tgt)
						if not near.is_empty():
							_hit(rng, _pick(rng, near), float(u.st["dmg"]) * 0.5, cover, dmg_log)
		# 2. shock
		for pair in [[A, D], [D, A]]:
			var side: BSide = pair[0]
			var foe: BSide = pair[1]
			var cover2: float = float(T["cover"]) * 0.5 * cov_m if foe.defending else 0.0
			var foes_front: Array = foe.front.filter(func(u): return u.up())
			var line: Array = side.front + side.wings
			for i in line.size():
				var u: BUnit = line[i]
				if not u.up():
					continue
				var is_cav: bool = u.st["role"] == "cav"
				if r == 1 and not is_cav and not (side == D and stance == "counter"):
					continue
				var flank := false
				var tgt: BUnit = null
				if side.wings.has(u):
					var foe_wing: Array = foe.wings.filter(func(x): return x.up())
					if not foe_wing.is_empty():
						tgt = _pick(rng, foe_wing)
					elif not foes_front.is_empty():
						tgt = _pick(rng, foes_front)
						flank = true
					else:
						continue
				else:
					if foes_front.is_empty():
						continue
					tgt = foes_front[min(i, foes_front.size() - 1)]
				var charge: float = float(u.st["charge"]) if not u.engaged else 0.0
				var power: float = (float(u.st["shock"]) + charge) * u.eff() * side.edge * (float(T["cav"]) if is_cav else 1.0) * (1.3 if flank else 1.0)
				u.engaged = true
				u.dealt += _hit(rng, tgt, power * 0.6 * (0.6 + 0.8 * rng.randf()), cover2, dmg_log)
				if flank:
					tgt.m -= 1.0
				if tgt.up() and not flank:
					var back: float = float(tgt.st["shock"]) * tgt.eff() * foe.edge * 0.5 * (0.6 + 0.8 * rng.randf())
					_hit(rng, u, back, float(T["cover"]) * 0.5 if side.defending else 0.0, dmg_log)
		# 3. morale
		for side in [A, D]:
			var tot0 := 0.0
			for u in side.units:
				tot0 += u.hp0
			var lost_frac: float = 1.0 - _alive_hp(side) / max(1.0, tot0)
			for u in side.units:
				if not u.up():
					continue
				if u.hp <= 1.0:
					u.state = "dead"
					continue
				var d: float = dmg_log.get(u, 0.0)
				if d <= 0:
					continue
				u.m -= d * 0.7 + lost_frac * 1.2
				if u.m <= 0 or (u.m < u.m0 * 0.3 and rng.randf() < 0.5):
					u.state = "routing"
				elif u.m < u.m0 * 0.55:
					u.state = "shaken"
		# 4. rally and regroup
		for side in [A, D]:
			for u in side.units:
				if u.state == "routing" and rng.randf() < 0.15 + 0.05 * int(u.xp >= 2):
					u.state = "shaken"
					u.m = u.m0 * 0.4
			side.front = side.front.filter(func(u): return u.up())
			side.wings = side.wings.filter(func(u): return u.up())
			side.rear = side.rear.filter(func(u): return u.up())
			while side.front.size() < side.frontage:
				var cand: Array = side.reserve.filter(func(u): return u.up())
				if cand.is_empty():
					cand = (side.wings + side.rear).filter(func(u): return u.up() and u.st["role"] != "art")
					if cand.is_empty():
						break
				var nxt: BUnit = cand[0]
				for c in cand:
					if c.hp * float(c.st["shock"]) > nxt.hp * float(nxt.st["shock"]):
						nxt = c
				side.reserve.erase(nxt)
				side.wings.erase(nxt)
				side.rear.erase(nxt)
				side.front.append(nxt)
			side.reserve = side.reserve.filter(func(u): return u.up())
			for u in side.units:
				if u.state == "shaken" and not side.front.has(u) and not side.wings.has(u) and not side.rear.has(u) and not side.reserve.has(u):
					side.reserve.append(u)
		# 5. pursuit by free cavalry
		for pair in [[A, D], [D, A]]:
			var side: BSide = pair[0]
			var foe: BSide = pair[1]
			var runners: Array = foe.units.filter(func(u): return u.state == "routing")
			if runners.is_empty():
				continue
			if not foe.wings.filter(func(x): return x.up()).is_empty():
				continue
			for c in side.wings:
				if c.state == "ok":
					var t: BUnit = _pick(rng, runners)
					t.hp = max(0.0, t.hp - float(c.st["shock"]) * 0.4 * rng.randf())
		var a_br := A.broken()
		var d_br := D.broken()
		var withdrew := ""
		if stance == "delay" and r == 2 and not a_br:
			withdrew = "D"
		if not (a_br or d_br) and r >= 3:
			var la_: float = 1.0 - _alive_hp(A) / max(0.01, hp_a0)
			var ld_: float = 1.0 - _alive_hp(D) / max(0.01, hp_d0)
			if la_ >= 0.25 and la_ > ld_ + 0.08 and rng.randf() < 0.5:
				withdrew = "A"
			elif ld_ >= 0.3 and ld_ > la_ + 0.12 and rng.randf() < 0.35:
				withdrew = "D"
		if withdrew != "":
			winner = "D" if withdrew == "A" else "A"
			ordered = true
			break
		if a_br or d_br:
			if a_br and d_br:
				winner = "D"
			else:
				winner = "D" if a_br else "A"
			break
	# final pursuit
	if winner != "" and not ordered:
		var win: BSide = A if winner == "A" else D
		var lose: BSide = D if winner == "A" else A
		var cav := 0.0
		for u in win.units:
			if u.st["role"] == "cav" and u.up():
				cav += float(u.st["shock"]) * u.eff()
		var hp0 := 0.0
		for u in lose.units:
			hp0 += u.hp0
		var cap := hp0 * 0.3
		for u in lose.units:
			if u.state != "routing":
				continue
			var cur := 0.0
			for x in lose.units:
				cur += x.hp
			if cur <= cap:
				break
			u.hp = max(0.0, u.hp - cav * 0.35 * rng.randf())
	# write back
	for side in [A, D]:
		var won: bool = (winner == "A" and side == A) or (winner == "D" and side == D)
		for u in side.units:
			u.ref["hp"] = snappedf(u.hp, 0.01)
			if u.hp > 1.0 and (u.engaged or u.dealt > 0):
				u.ref["xp"] = int(u.ref.get("xp", 0)) + (1 if won else 0) + (1 if u.dealt >= 3 else 0)
	var sa := 0.0
	for u in A.units:
		sa += u.hp
	var sd := 0.0
	for u in D.units:
		sd += u.hp
	var la: float = 1.0 - sa / max(0.01, hp_a0)
	var ld: float = 1.0 - sd / max(0.01, hp_d0)
	var res := "stalemate"
	var margin := "narrow"
	if winner != "":
		res = "att_win" if winner == "A" else "def_win"
		var lw: float = la if winner == "A" else ld
		var ll: float = ld if winner == "A" else la
		margin = "withdrew" if ordered else ("decisive" if ll - lw > 0.35 else ("costly" if lw > 0.3 else "narrow"))
	return {"result": res, "rounds": rnd, "att_loss": la, "def_loss": ld, "margin": margin}


static func terrain_of(r: Dictionary) -> String:
	var rt: String = r["rtype"]
	if r["imps"].has("City") or r["kind"] == "capital":
		return "city"
	if r["imps"].has("Fort") or rt in ["Fortress City", "Old Castle"]:
		return "fort"
	if rt in ["Forest March", "Wild Moor"]:
		return "forest"
	if rt == "Mountain Pass" or r["tag"] == "Frontier":
		return "hills"
	return "open"
