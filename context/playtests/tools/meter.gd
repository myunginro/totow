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
		"projects": r.ppl.projects(p).size(), "routes": r.active_routes(p).size(), "hunger": p.hunger, "restless": tids.filter(func(t): return s.restless.has(t)).size()}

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
