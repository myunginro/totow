## One line of numbers per nation per round, shared by the table and the computer games.
extends RefCounted

static func row(m, p) -> Dictionary:
	var s = m.state; var r = m.rules
	var tids: Array = r.territories_of(p.pid)
	var people := 0; var room := 0; var devs := 0
	for t in tids:
		people += r.ppl.count(t)
		room += r.ppl.capacity(t) if r.ppl.has_method("capacity") else 0
		devs += r.dev.built(t).size()
	var units := 0
	for a in r.war.armies_of(p.pid): units += a["units"].size()
	var inc: Dictionary = r.income(p)
	return {"round": s.turn, "pid": p.pid, "civ": p.civ, "plan": p.focus, "cpu": p.is_cpu, "vp": r.score.total(p), "src": r.score.breakdown(p),
		"gold": int(p.gold), "works": int(p.works), "stock": p.stock.duplicate(), "income": inc, "terr": tids.size(), "regions": s.owned(p.pid).size(),
		"people": people, "room": room, "devs": devs, "units": units, "rep": p.reputation, "deck": p.all_cards().size(),
		"issues": p.all_cards().filter(func(c): return c.begins_with("I:")).size(), "favour": p.favour.duplicate(), "titles": p.titles.duplicate(),
		"projects": r.ppl.projects(p).size(), "routes": r.active_routes(p).size(), "hunger": p.hunger, "rail": r.rail_count(p.pid), "forts": s.owned(p.pid).filter(func(x): return x["imps"].has("Fort")).size(), "seats": s.get("cities").keys().filter(func(t): return tids.has(t)).size(), "restless": tids.filter(func(t): return s.restless.has(t)).size()}

static func plain(v):
	if v is Dictionary:
		var o := {}
		for k in v: o[str(k)] = plain(v[k])
		return o
	if v is Array or v is PackedStringArray: return Array(v).map(func(x): return plain(x))
	if v is Vector2i: return [v.x, v.y]
	if v is Object: return null
	return v

static func line(f: FileAccess, d: Dictionary) -> void:
	f.store_line(JSON.stringify(plain(d))); f.flush()

## The map as a whole: free land in reach of the nations by land, free land in all, who holds the city-states.
static func world(m) -> Dictionary:
	var s = m.state; var r = m.rules
	var seen := {}; var q: Array = []; var free := 0; var kingdoms := 0; var touch := {}
	for t in s.T:
		if r.owner_of(t) >= 0:
			seen[t] = true; q.append(t)
		elif r.settle._open(t): free += 1
		else: kingdoms += 1
	var home := 0
	while not q.is_empty():
		var t = q.pop_front()
		for u in r.settle._beside(t):
			if r.owner_of(t) >= 0 and r.owner_of(u) >= 0 and r.owner_of(t) != r.owner_of(u): touch[r.owner_of(t)] = true
			if not seen.has(u) and r.settle._open(u):
				seen[u] = true; home += 1; q.append(u)
	var cities := {}
	for t in s.cities: cities[t] = r.owner_of(t)
	return {"t": "world", "round": s.turn, "free": free, "home": home, "kingdoms": kingdoms, "nations": s.players.size(), "touch": touch.size(), "cities": cities}
