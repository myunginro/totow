extends SceneTree
func _initialize() -> void:
	Content.load_all()
	var t0 := Time.get_ticks_msec()
	var w := WorldGen.generate(4, 11, {"size": "small"})
	print("gen ", Time.get_ticks_msec() - t0)
	var s := GameState.new()
	s.load_world(w)
	var om := OrganicMap.new()
	om.step = 0.25
	t0 = Time.get_ticks_msec()
	om.build(s, 11)
	print("build ", Time.get_ticks_msec() - t0, " ", om.nx, "x", om.nz)
	quit()
