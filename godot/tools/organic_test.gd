extends SceneTree
func _initialize() -> void:
	Content.load_all()
	var args := OS.get_cmdline_user_args()
	var warp := float(args[0]) if args.size() > 0 else 0.42
	var jit := float(args[1]) if args.size() > 1 else 0.34
	var wt := float(args[2]) if args.size() > 2 else 0.38
	var tot := [0, 0, 0]
	for cfg in [[4, 11, "small"], [6, 22, "standard"], [8, 33, "large"]]:
		var w := WorldGen.generate(cfg[0], cfg[1], {"size": cfg[2]})
		var s := GameState.new()
		s.load_world(w)
		# grid adjacency baseline
		var gridmiss := 0
		var om := OrganicMap.new()
		om.warp = warp; om.jitter = jit; om.weight = wt
		var t0 := Time.get_ticks_msec()
		om.build(s, cfg[1])
		var ms := Time.get_ticks_msec() - t0
		var r := om.check(s)
		var sizes := {}
		for v in om.ids:
			if v >= 0 and v < om.R: sizes[v] = sizes.get(v, 0) + 1
		var arr := sizes.values(); arr.sort()
		print("%d seats %s: %dx%d samples, %d ms, missing %d extra %d, region size min %d med %d max %d, regions %d/%d drawn" % [cfg[0], cfg[2], om.nx, om.nz, ms, r[0], r[1], arr[0], arr[arr.size()/2], arr[-1], arr.size(), om.R])
	quit()
