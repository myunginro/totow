## Both title-screen choices must run in one process without sharing edition-specific rules.
extends SceneTree

var failures := 0


func _initialize() -> void:
	var setup := {"seats": 4, "seed": 5000, "seat_kinds": range(4).map(func(_i): return {"kind": "human"}),
		"rules": {"political_world": "established"}}
	var classic := Match.from_setup(setup.merged({"edition": GameEdition.V4}))
	var current := Match.from_setup(setup.merged({"edition": GameEdition.V65}))
	check(not classic.rules.has_v65_rules() and current.rules.has_v65_rules(), "setup selects the rules for each match")
	var plan := Snapshot.clone_rules(classic.rules)
	check(not plan.has_v65_rules(), "planning copies retain the edition")
	plan.dispose()
	for p: PlayerState in classic.state.players:
		check(p.deck.count("C:Royal Decree") == 2 and not p.deck.has("C:Machine Works Program"), "Classic deals the original deck")
	for p: PlayerState in current.state.players:
		check(p.deck.has("C:Machine Works Program") and p.deck.has("C:Survey Expedition"), "V6.5 deals the industrial and survey cards")
	var p: PlayerState = classic.state.players[0]
	p.pending.clear()
	classic.rules.disp.offer(p)
	check(p.pending[0]["options"].all(func(o): return not Content.table("CARDS4").get(o.get("card", ""), {}).get("v65_only", false)),
		"Classic Dispatch uses the original card pool")
	var old := {"version": 1, "setup": setup}
	check(GameEdition.saved_edition(old) == GameEdition.V4, "unmarked Classic saves select V4")
	var prior := {"version": GameEdition.V65_FORMAT, "setup": setup}
	check(GameEdition.saved_edition(prior) == GameEdition.V65, "unmarked development saves select V6.5")
	check(GameEdition.saved_edition({"version": 4, "setup": setup.merged({"edition": GameEdition.V4})}) == "",
		"mismatched save metadata is refused")
	check(Net.Server.save_path("table", 0, GameEdition.V4) != Net.Server.save_path("table", 0, GameEdition.V65),
		"online saves use edition-specific folders")
	classic.rules.dispose()
	current.rules.dispose()
	quit(0 if failures == 0 else 1)


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
