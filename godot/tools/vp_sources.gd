## Average VP sources by focus: godot --headless --path . -s res://tools/vp_sources.gd -- <seats> <seed> <games> ['rules json']
extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var seats := int(a[0]); var seed0 := int(a[1]); var games := int(a[2])
	var over: Dictionary = JSON.parse_string(a[3]) if a.size() > 3 else {}
	var src := {}
	var cnt := {}
	var land := {}
	for g in games:
		var m := Match.create(seats, seed0 + g, [], WorldGen.generate(seats, seed0 + g), {"rules": over})
		while not m.state.over:
			m.cpu_turn()
		for p in m.state.players:
			cnt[p.focus] = cnt.get(p.focus, 0) + 1
			land[p.focus] = land.get(p.focus, 0.0) + m.rules.tm.land(p.pid)
			if not src.has(p.focus):
				src[p.focus] = {}
			for k in p.vp_src:
				if not str(k).begins_with("aw:"):
					src[p.focus][k] = src[p.focus].get(k, 0.0) + p.vp_src[k]
	for f in src:
		var parts: Array = []
		var ks: Array = src[f].keys()
		ks.sort_custom(func(x, y): return src[f][x] > src[f][y])
		for k in ks.slice(0, 9):
			parts.append("%s %.1f" % [k, src[f][k] / cnt[f]])
		print("%-8s land %.1f: %s" % [f, land[f] / cnt[f], ", ".join(parts)])
	quit()
