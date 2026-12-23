extends SceneTree
func _initialize() -> void:
	Content.load_all()
	var m := Match.from_setup(SimRecord.cpu_setup(6, 777, 18, {"size": "standard"}, "normal"))
	var om := OrganicMap.new()
	om.build(m.state, m.state.world_seed)
	for g in ["P0 Coal", "P0 Capital", "P0 Farmland"]:
		var cnt := {}
		for j in om.nx * om.nz:
			if om.ids[j] >= 0 and om.names[om.ids[j]] == g:
				cnt[om.slots[j]] = cnt.get(om.slots[j], 0) + 1
		print(g, " k=", m.state.gsize.get(g), " orig=", m.state.orig_size.get(g), " tsize=", om.tsize.get(g), " slots=", cnt, " TT=", [0,1,2,3,4].map(func(j): return m.state.TT.get("%s#%d" % [g, j], "-")))
	var img := om.cell_image2(m.state)
	var c: Vector2i = m.state.regions["P0 Coal"]["cell"]
	print("cell2 at P0 Coal: ", img.get_pixel(c.x + 2, c.y + 2))
	quit()
