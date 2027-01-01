## Every icon and picture on a V6.6 screen says what it is on hover (ui/tips.gd, or ui/v66/tip.gd): walks each sheet,
## the HUD, the side panel and the pick popup of a built game and lists what says nothing. Run headless.
extends SceneTree

var fails := 0
var tool_
var tips
var t


func _init() -> void:
	create_timer(100.0).timeout.connect(func(): print("TIMEOUT"); quit(2))
	_run.call_deferred()


func _frames(n := 4) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	load("res://core/content.gd").load_all()
	Data66.load_all()
	tool_ = load("res://tools/make_war_save.gd")
	tips = load("res://ui/tips.gd")
	var app = root.get_node("App")
	app.dry_window = true
	app.settings["map_view"] = "3d"
	app.settings["game_edition"] = GameEdition.V66
	app.settings["autosave"] = false
	app.settings["confirm_alerts"] = false
	app.new_game(tool_.setup_for(tool_.SEED, false), [0])
	var until := Time.get_ticks_msec() + 60000
	while (current_scene == null or not current_scene.has_method("open_orders") or app.loading != null) and Time.get_ticks_msec() < until:
		await process_frame
	t = current_scene
	await _frames(20)
	t.close_sheet()
	await _frames()

	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/v66/icon_tips.json"))["ICON_TIPS"]
	_check(tips.means("steel")[0] == "Ore" and tips.means("good_arms")[0] == "Arms", "the V6.6 table is read in a V6.6 game")
	var kept = app.match_
	app.match_ = null
	_check(tips.means("steel")[0] == "Materiel" and tips.means("good_arms").is_empty(), "and not outside one")
	app.match_ = kept
	_check(table.values().all(func(v): return v is String or (v.size() == 2 and v[0] != "" and v[1] != "")), "every entry has a name and a line")

	_walk("HUD", t.hud)
	var other: int = 1
	for x in [["dispatch", null], ["trade", null], ["deal", other], ["deal", t.m.state.v66["free"].keys()[0]], ["nations", null],
			["armies", null], ["deck", null], ["report", null], ["end", null]]:
		t.open_sheet(x[0], x[1])
		await _frames()
		_walk("sheet %s %s" % [x[0], "" if x[1] == null else str(x[1])], t.sheets)
		t.close_sheet()
	var s: GameState = t.m.state
	var mine: Array = s.regions.keys().filter(func(r): return int(s.regions[r]["owner"]) == t.me)
	var theirs: Array = s.regions.keys().filter(func(r): return int(s.regions[r]["owner"]) != t.me)
	for rn in mine.slice(0, 3) + theirs.slice(0, 3):
		t.select("region", rn)
		await _frames()
		_walk("panel region " + rn, t.panel)
	for a in s.armies.slice(0, 2):
		t.select("army", a["id"])
		await _frames()
		_walk("panel army %s" % a["id"], t.panel)
	t.select("link", s.v66.links.keys()[0])
	await _frames()
	_walk("panel link", t.panel)
	t.select("", "")
	# the pick popup (ui/v66/pick_pop.gd): add any other way of opening it here
	var p: PlayerState = s.players[t.me]
	t.ask_basic(p.hand[0]); await _frames(); _walk("pick popup, Basic Orders", t.picker); t.cancel()
	p.hand.assign(["C:Raise a Plant", "C:Raise Regiment"])
	p.gold = 30.0
	p.works = 30.0
	for good in ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]:
		p.stock[good] = 9.0
	t.refresh()
	await _frames()
	_walk("hand", t.hand)
	var plants: Array = t.e.cards.targets(p, "C:Raise a Plant")
	_check(not plants.is_empty(), "a place for a plant")
	if not plants.is_empty():
		t.pick_here("C:Raise a Plant", plants.filter(func(x): return x["tid"] == plants[0]["tid"]))
		await _frames()
		_walk("pick popup, Raise a Plant", t.picker)
		t.cancel()
	t.pick_here("C:Raise Regiment", t.e.cards.targets(p, "C:Raise Regiment"))
	await _frames()
	_walk("pick popup, Raise Regiment: kinds", t.picker)
	t.confirm_picker()
	await _frames()
	_walk("pick popup, Raise Regiment: places", t.picker)
	t.cancel()
	print("\n%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _walk(where: String, n: Node) -> void:
	var bare: Array = []
	var seen := [0]
	if n != null:
		_look(n, bare, seen)
	_check(n != null and bare.is_empty(), "%s: %d icons and pictures, %d say nothing" % [where, seen[0], bare.size()])
	for b in bare:
		print("        ", b)


func _look(n: Node, bare: Array, seen: Array) -> void:
	if n is CanvasItem and not n.visible:
		return
	if n.get("title_text") != null:      # a card face: ui/card_tips.gd speaks for it
		return
	if n is Control:
		var icon := String(n.get_meta("icon", ""))
		var picture: bool = n is TextureRect and n.texture != null
		if icon != "" or picture:
			seen[0] += 1
			if not ((icon != "" and not tips.means(icon).is_empty()) or (icon == "" and _said(n))):
				var art: String = n.texture.resource_path if picture else ""
				bare.append("%s %s  at %s" % [icon if icon != "" else "picture", art, n.get_path()])
	for c in n.get_children():
		_look(c, bare, seen)


## A tooltip of its own or of what it lies on, as ui/tips.gd looks for one, or a V6.6 tip.
func _said(c: Control) -> bool:
	var x: Node = c
	var stopped := false
	while x is Control:
		if x.has_meta("tip66"):
			return true
		if not stopped and x.tooltip_text.strip_edges() != "":
			return true
		stopped = stopped or (x != c and x.mouse_filter == Control.MOUSE_FILTER_STOP)
		x = x.get_parent()
	return false
