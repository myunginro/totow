## Builds every structure and checks that each territory type, development and wonder has one, and where layout() puts them.
##   godot --headless --path . --quit-after 2000 -s res://map3d/structures/preview/check.gd
extends SceneTree

const Structures := preload("res://map3d/structures/structures.gd")

var fails := 0


func _initialize() -> void:
	_check_models()
	_check_layout()
	print("FAILS ", fails)
	quit()


func _ok(good: bool, what: String) -> void:
	print("ok   " if good else "FAIL ", what)
	fails += int(not good)


func _check_models() -> void:
	var devs: Dictionary = Content.table("DEVELOPMENTS")
	var wonders: Dictionary = Content.table("WONDERS4")
	var kinds := Structures.kinds()
	_ok(devs.keys().all(func(d): return kinds.has(Structures.dev_kind(d))), "%d developments have a model" % devs.size())
	_ok(wonders.keys().all(func(w): return kinds.has(Structures.wonder_kind(w)) and Structures.max_variant(Structures.wonder_kind(w)) == 2),
			"%d wonders have a ruined and a restored model" % wonders.size())
	_ok(Content.table("TYPES").keys().all(func(t): return t == "Wilds" or kinds.has(Structures.TYPE_KIND.get(t, ""))), "every territory type but Wilds has a model")
	_ok(Structures.PLOTS.all(func(k): return kinds.has(k)), "every plot belongs to a structure")
	for k in kinds:
		for v in range(1, Structures.max_variant(k) + 1):
			var m := Structures.mesh(k, v)
			var box := m.get_aabb()
			var wide := 0.0
			for p in m.get_faces():
				wide = maxf(wide, Vector2(p.x, p.z).length())
			var tris := m.get_faces().size() / 3
			_ok(tris > 0 and tris <= 6000 and wide <= Structures.REACH + 0.001 and box.end.y <= 0.41, "%s %d: %d triangles, reach %.3f, height %.3f" % [k, v, tris, wide, box.end.y])
			if Structures.has_plot(k):
				Structures.plot(k, v)


## An unplayed world with people in every seat, first as it starts, then with everything built that can be.
func _check_layout() -> void:
	var m = load("res://core/match.gd").create(6, 6000, [0, 1, 2, 3, 4, 5])
	var s = m.state
	var rules = m.rules
	var mh = s.mhex
	var before := {}
	for t in s.T:
		before[t] = Structures.layout(s, mh, t)
	var ids: Array = Content.table("DEVELOPMENTS").keys()
	var wonders: Array = Content.table("WONDERS4").keys()
	var n := 0
	for t in s.T:
		n += 1
		s.devs[t] = range(rules.dev.slots(t)).map(func(k): return {"id": ids[(n + k) % ids.size()], "by": 0, "from": 0, "ruin": false})
		s.people[t] = 9
		s.prebuilt.get_or_add(t, "Telegraph Office")
		s.wonders[t] = {"name": wonders[n % wonders.size()], "found": true, "restored": false}
		s.T[t]["circle"] = {"name": "", "found": true, "favour": {}}
		s.T[t]["rift"] = {"strength": 1, "age": 0, "target": ""}
		var r: Dictionary = s.regions[s.T[t]["h"]]
		r.merge({"imps": ["Fort"], "rail": true, "charter": "Arsenal", "extra": "Chapel"}, true)
	var moved := 0
	var bad := 0
	var shared := 0
	var left_out := 0
	for t in s.T:
		var full: Array = Structures.layout(s, mh, t)
		var spots := {}
		for it in full:
			bad += int(mh.water[it["hex_index"]] == 1 or it["hex_index"] == Structures.army_hex(mh, t))
			var key := [it["hex_index"], it["offset"]]
			shared += int(spots.has(key))
			spots[key] = true
		for it in before[t]:
			# a settlement grows, but stays where it is
			moved += int(not full.any(func(o): return [o["kind"], o["hex_index"], o["offset"]] == [it["kind"], it["hex_index"], it["offset"]]))
		left_out += int(mh.hexes_of.has(t) and not full.any(func(it): return it["kind"] == "rift"))
	_ok(bad == 0, "nothing on water or on an army's hex (%d)" % bad)
	_ok(shared == 0, "no two on one spot (%d)" % shared)
	_ok(moved == 0, "nothing moved when the rest was built (%d)" % moved)
	print("     with everything built at once, territories without room for the last piece: %d of %d" % [left_out, s.T.size()])
	s.devs = {s.T.keys()[0]: [{"id": "Granary", "by": 0, "from": s.turn + 1, "ruin": false}]}
	var kinds_at := func() -> Array: return Structures.layout(s, mh, s.T.keys()[0]).map(func(it): return it["kind"])
	_ok(kinds_at.call().has("dev_site"), "a development not yet working is a building site")
	s.devs[s.T.keys()[0]][0]["ruin"] = true
	_ok(kinds_at.call().has("dev_ruin"), "a razed one is a ruin")
	for t in s.wonders:
		s.wonders[t]["found"] = false
	_ok(s.T.keys().all(func(t): return not Structures.layout(s, mh, t).any(func(it): return Structures.max_variant(it["kind"]) == 2)), "hidden wonders stay hidden")
