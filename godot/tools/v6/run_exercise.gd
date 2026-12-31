extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 or (not args.is_empty() and args[0] not in V6Content.SCENARIOS):
		printerr("Usage: -- [corridor-4|maritime-4]")
		quit(2)
		return
	var scenarios := V6Content.SCENARIOS.keys() if args.is_empty() else Array(args)
	for id: String in scenarios:
		var session := V6Session.new(V6Content.opening(id), 0)
		session.run_cpus()
		for i in session.history.size():
			print(JSON.stringify({"scenario": id, "rules": V6Content.REVISION,
				"scenario_hash": session.world.scenario_hash, "checkpoint": i + 1, "result": session.history[i]}))
	quit()
