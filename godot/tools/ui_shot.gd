## Screenshot of the game screen after a few rounds: godot --path . res://tools/ui_shot.tscn  (env SHOT_OUT, SHOT_ROUNDS, SHOT_TAB)
extends Node

var frames := 0
var g: Control


func _ready() -> void:
	var m := Match.create(6, 6000, [])
	var rounds := int(OS.get_environment("SHOT_ROUNDS")) if OS.get_environment("SHOT_ROUNDS") != "" else 6
	for i in rounds:
		m.play_round()
	m.state.players[0].is_cpu = false
	App.match_ = m
	App.local_seats = [0]
	if OS.get_environment("SHOT_HOTSEAT") != "":
		m.state.players[1].is_cpu = false
		App.local_seats = [0, 1]
	App.run_cpus()
	if OS.get_environment("SHOT_DRAFT") != "":
		m.state.players[0].pending.append({"kind": "estate_card", "options": ["Black Chamber", "Call-up", "Charter"], "ctx": {"draft": true, "skip": 1}})
	if OS.get_environment("SHOT_SUMMIT") != "":
		m.state.summit_call = {"measures": ["Trade Pact", "Arms Limitation"], "round": m.state.turn + 1}
	g = load("res://ui/game.tscn").instantiate()
	add_child(g)
	var mine: Array = m.rules.mil.armies_of(0)
	if not mine.is_empty():
		mine.sort_custom(func(a, b): return a["units"].size() > b["units"].size())
		g.sel_army = mine[0]
		g.sel_region = mine[0]["reg"]
	var p = m.state.players[0]
	if not p.hand.is_empty():
		g.picked = p.hand[0]
	if OS.get_environment("SHOT_TAB") != "":
		g.tabs.current_tab = int(OS.get_environment("SHOT_TAB"))
		g.tabs_panel.visible = true
	if OS.get_environment("SHOT_NOFOG") != "":
		g.fog_on = false
	g.refresh()
	if OS.get_environment("SHOT_ZOOM") != "" and g.map3d:
		var best: Dictionary = {}
		var bn := -1
		for a in m.state.armies:
			var near := 0
			for b in m.state.armies:
				if m.state.regions.has(a["reg"]) and (b["reg"] == a["reg"] or m.state.regions[a["reg"]]["adj"].has(b["reg"])):
					near += 1
			if near > bn:
				bn = near
				best = a
		g.map3d.dist = float(OS.get_environment("SHOT_ZOOM"))
		g.map3d.focus(best["reg"])
		g.army_open = false
		g.sel_army = {}
		g.refresh()
	if OS.get_environment("SHOT_MOUNT") != "" and g.map3d:
		var best := ""
		var bn := -1
		for n in m.state.region_names:
			var k := 0
			for t in m.state.regions[n]["terr"]:
				if m.state.TT.get(t, "") == "mountains":
					k += 1
			if k > bn:
				bn = k
				best = n
		g.map3d.dist = float(OS.get_environment("SHOT_MOUNT"))
		g.map3d.focus(best)
		g.army_open = false
		g.sel_army = {}
		g.refresh()
	if OS.get_environment("SHOT_HOTSEAT") != "":
		g._end_turn()


func _process(_d: float) -> void:
	frames += 1
	if frames == 20 and OS.get_environment("SHOT_HOVER") != "" and g.hand.cards.size() > 2:
		g.hand._hover(g.hand.cards[2], true)
	if frames == 39 and g.map3d:
		print("vp ", g.map3d.vp.size, " ctl ", g.map3d.size, " target ", g.map3d.target, " dist ", g.map3d.dist)
	if frames == 40:
		var img := get_viewport().get_texture().get_image()
		var out := OS.get_environment("SHOT_OUT") if OS.get_environment("SHOT_OUT") != "" else "/tmp/ui_shot.png"
		img.save_png(out)
		print("saved ", out)
		get_tree().quit()
