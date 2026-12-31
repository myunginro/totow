extends SceneTree

const SCREEN := preload("res://v6/v6_screen.tscn")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func _initialize() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	for scenario: String in V6Content.SCENARIOS:
		var session := V6Session.new(V6Content.opening(scenario), 4)
		var control := V6Session.new(V6Content.opening(scenario), 4)
		var opening_cash: float = session.world.nations[0].gold
		var project := {}
		for site: Dictionary in session.world.sites:
			if site.owner == 0:
				for command: Dictionary in session.site_commands(0, int(site.id)):
					if command.kind == "extract" and command.get("design", -1) < 0:
						project = command
						break
			if not project.is_empty():
				break
		check(not project.is_empty(), scenario + " has an ordinary extraction option")
		if project.is_empty():
			continue
		var target: Dictionary = session.world.sites[project.site]
		var original: float = target.extraction[project.item]
		check(not session.submit({"kind": "industry", "site": -1, "item": "standard"}).is_empty(), "invalid site rejected")
		check(session.submit(project).is_empty(), "extraction planned")
		check(not session.submit(project).is_empty(), "duplicate construction rejected")
		check(session.submit({"kind": "undo"}).is_empty(), "undo accepted")
		check(session.submit(project).is_empty(), "extraction planned again")
		check(session.world.nations[0].gold == opening_cash and target.extraction[project.item] == original, "sealed orders preserve live state")
		var movement := {}
		for formation: Dictionary in session.world.formations:
			if formation.owner != 0:
				continue
			for edge: Dictionary in session.world.edges:
				var destination := -1
				if edge.a == formation.site:
					destination = int(edge.b)
				elif edge.b == formation.site:
					destination = int(edge.a)
				if destination >= 0:
					var trial := {"kind": "move", "unit": int(formation.id), "site": destination}
					if session._validate(trial).is_empty():
						movement = trial
						break
			if not movement.is_empty():
				break
		check(not movement.is_empty(), "opening has a legal redeployment")
		if not movement.is_empty():
			check(session.submit(movement).is_empty(), "movement planned")
			check(not session.submit(movement).is_empty(), "formation cannot move twice")
		var first_trade: Dictionary = {}
		for shipment: Dictionary in session.economy.trace:
			if shipment.kind == "spot":
				first_trade = shipment
				break
		check(not first_trade.is_empty(), "opening includes spot trade")
		var seller: int = session.economy.groups[first_trade.source].owner
		var buyer: int = session.economy.groups[first_trade.destination].owner
		var good: String = first_trade.good
		for seat in 4:
			if seat == seller:
				check(session.submit({"kind": "propose", "buyer": buyer, "good": good,
					"quantity": 0.4, "price": 0.8, "duration": 2}).is_empty(), "seller can propose exact terms")
			session.submit({"kind": "seal"})
			control.submit({"kind": "seal"})
		if not movement.is_empty():
			check(session.world.formations[movement.unit].site == movement.site, "formation redeploys")
			check(session.world.stations[movement.unit][0] == movement.site, "fuel demand follows the formation")
		check(absf(target.extraction[project.item] - minf(1.0, original + 0.3)) < 1e-6, "paid extraction completes")
		check(session.economy.totals.raw[project.item] > control.economy.totals.raw[project.item], "construction changes the next checkpoint")
		check(session.world.proposals.size() == 1 and session.world.contracts.is_empty(), "no delivery agreement without buyer consent")
		var term: Dictionary = session.world.proposals[0]
		for seat in 4:
			if seat == 0:
				check(session.offers[0].size() == 2, "contextual window supplies two eligible offers")
				if not session.offers[0].is_empty():
					check(session.submit({"kind": "research", "design": session.offers[0][0], "accelerated": true}).is_empty(), "temporary opportunity accelerates paid research")
					check(session.submit({"kind": "retain", "design": session.offers[0][1]}).is_empty(), "unused opportunity retained")
			if seat == buyer:
				check(session.submit({"kind": "accept", "id": term.id}).is_empty(), "buyer can consent")
				check(not session.submit({"kind": "accept", "id": term.id}).is_empty(), "duplicate consent rejected")
			else:
				check(not session.submit({"kind": "accept", "id": term.id}).is_empty(), "third party cannot consent")
			session.submit({"kind": "seal"})
		check(session.economy.firm.size() == 1, "signed term participates in the actual economy")
		if not session.economy.firm.is_empty():
			check(session.economy.firm[0].delivered > 0, "signed term delivers physical materials")
		check(session.world.nations[0].known.size() == 4 and session.offers[0].size() == 1, "research completes and retained opportunity survives")
		while not session.done:
			session.submit({"kind": "seal"})
		var replay := V6Session.new(V6Content.opening(scenario), 4)
		var commands: Array = JSON.parse_string(JSON.stringify(session.log, "", true, true))
		for command: Dictionary in commands:
			check(replay.submit(command).is_empty(), "replay accepts the serialized command")
		check(replay.world == session.world and replay.history == session.history, "native replay reproduces the exercise")
		var path := OS.get_environment("TMPDIR").path_join("totow-test-v6-%d.json" % OS.get_process_id())
		check(session.save_game(path), "V6 save written")
		var loaded := V6Session.load_game(path)
		check(loaded != null and loaded.world == session.world and loaded.history == session.history, "save replay reproduces the exercise")
		DirAccess.remove_absolute(path)
		var board: Control = SCREEN.instantiate()
		root.add_child(board)
		board.session = session
		for tab in 5:
			board.selected_tab = tab
			board.render()
			await process_frame
		board.queue_free()
		print(scenario, ": ", session.history.size(), " checkpoints, ", session.log.size(), " logged orders")
	print("V6 session checks. Failures: ", failures)
	quit(0 if failures == 0 else 1)
