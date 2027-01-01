## The V6.6 tutorial (ui/v66/tutor.gd), headless: each lesson is played through by doing what each step asks, as a
## player would, and the overlay is checked at every step. The autosave file must not change.
extends SceneTree

const MOST_WORDS := 22
var failures := 0
var _plate := 0.0               # the odds the march plate showed before Attack
var errors: Catcher
var app
var t
var tutor
var Tutor


class Catcher extends Logger:
	var list: Array = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _traces: Array) -> void:
		if error_type != ERROR_TYPE_WARNING:
			list.append("%s:%d %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	errors = Catcher.new()
	OS.add_logger(errors)
	create_timer(110.0).timeout.connect(func():
		print("TIMEOUT at ", "" if tutor == null or not is_instance_valid(tutor) else tutor.step().get("id", ""))
		_restore()
		quit(2))
	call_deferred("_run")


var _started := Time.get_ticks_msec()
var _save_path := ""
var _saved := PackedByteArray()
var _had := false


func _restore() -> void:
	if _save_path == "":
		return
	if _had:
		var f := FileAccess.open(_save_path, FileAccess.WRITE)
		f.store_buffer(_saved)
		f.close()
	elif FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)


func _autosave() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(_save_path) if FileAccess.file_exists(_save_path) else PackedByteArray()


func _run() -> void:
	app = root.get_node("App")
	Tutor = load("res://ui/v66/tutor.gd")
	app.dry_window = true
	app.settings["map_view"] = "3d"
	app.settings["game_edition"] = GameEdition.V66
	app.settings["anim_speed"] = 8.0        # the round's replay is not what is tested
	app.settings["autosave"] = true        # as a player has it: a lesson must still not write
	app.settings["confirm_alerts"] = true
	app.settings["confirm_choices"] = true
	app.settings["tutorial_done"] = []
	_save_path = app.save_path("autosave")
	_had = FileAccess.file_exists(_save_path)
	_saved = _autosave()
	var words_ok := true
	for l in Tutor.lessons():
		for s in l["steps"]:
			if str(s["text"]).split(" ", false).size() > MOST_WORDS:
				words_ok = false
				print("     too long: ", l["id"], " ", s["id"])
	check(words_ok, "no text over %d words" % MOST_WORDS)

	# lesson 1, then lesson 2 in the same game
	await _open("first")
	if t != null:
		await _play()
		check(done_has("first") and _done_box("NextLesson"), "lesson 1 ends with its box and a next lesson")
		tutor.done_box.find_child("NextLesson", true, false).pressed.emit()
		await _frames(3)
		check(tutor.lesson == "trade" and not tutor.finished, "lesson 2 goes on in the same game")
		await _play()
		check(done_has("trade") and _done_box("NextLesson"), "lesson 2 ends with its box")
		var grain: Array = t.m.state.v66["contracts"].filter(func(c): return int(c["to"]) == t.me and c["good"] == "Grain")
		print("     grain contract: ", grain.map(func(c): return [c["n"], c.get("sent", 0), c.get("used", 0)]), " store ", t.m.state.players[0].stock["Grain"])
		check(not grain.is_empty() and int(grain[0].get("sent", 0)) > 0, "and the Grain arrived")
		tutor.done_box.find_child("PlayOn", true, false).pressed.emit()
		await _frames(3)
		check(not is_instance_valid(tutor) or tutor.is_queued_for_deletion(), "play on takes the tutorial away")
		await _saves_again("Play on")

	# lesson 2 on its own
	await _open("trade")
	if t != null:
		check(app.commands.size() >= 4 and t.m.state.turn == 2, "lesson 2 on its own plays the first round first")
		await _play()
		check(done_has("trade") and _done_box("Title"), "and it ends the same way")

	await _open("war")
	if t != null:
		await _play()
		check(done_has("war") and _done_box("PlayOn") and not _done_box("NextLesson"), "lesson 3 ends with its box")
		var fought: Array = t.m.state.playback.filter(func(x): return x["t"] == "battle" and x["sides"]["att"][0]["owner"] == t.me)
		var chance := float(fought[0]["odds"]) if not fought.is_empty() else 0.0
		print("     plate ", roundi(_plate * 100.0), "%, battle ", roundi(chance * 100.0), "%")
		check(_plate >= 0.70 and _plate <= 0.85, "the plate shows a good bet")
		check(absf(chance - _plate) < 0.03, "the battle is fought at the odds shown")
		check(not fought.is_empty() and bool(fought[0]["won"]), "and the lesson's attack wins")

	await _cancel_and_leave()
	check(_autosave() == _saved, "the autosave file is unchanged")

	app.new_game(Tutor.setup_for("first").merged({"tutorial": "", "scenario": ""}, true), [0])
	await _table()
	await _frames(10)
	check(t.get_node_or_null("Tutor") == null, "a game without a lesson has no tutor")
	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for e in errors.list.slice(0, 12):
		print("     ", e)
	_restore()
	print("%d failures in %.0f s" % [failures, (Time.get_ticks_msec() - _started) / 1000.0])
	quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + what)


func done_has(id: String) -> bool:
	return Tutor.done_list().has(id)


func _done_box(button: String) -> bool:
	return tutor.done_box != null and tutor.done_box.find_child(button, true, false) != null


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func _table() -> void:
	var until := Time.get_ticks_msec() + 30000
	while (current_scene == null or not current_scene.has_method("open_orders") or current_scene == t or app.loading != null) \
			and Time.get_ticks_msec() < until:
		await process_frame
	t = current_scene


func _open(id: String) -> void:
	Tutor.start(id)
	await _table()
	await _frames(12)
	tutor = t.get_node_or_null("Tutor")
	check(tutor != null, "lesson %s opens with its tutor" % id)
	if tutor == null:
		t = null


## Until the current step shows its bubble. False if it never does.
func _shown() -> bool:
	var until := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until:
		if tutor.finished or (not tutor.quiet and tutor.entered):
			await _frames(3)
			if tutor.finished or not tutor.quiet:
				return true
		await process_frame
	return false


func _play() -> void:
	var guard := 0
	while not tutor.finished and guard < 40:
		guard += 1
		if not await _shown():
			if tutor.finished:
				break
			check(false, "step %s shows (sheet %s, picked %s, stuck %s)" % [tutor.step().get("id"), t.sheets.sheet, t.picked, tutor.stuck])
			tutor.next()
			continue
		if tutor.finished:
			break
		var at: int = tutor.at
		var st: Dictionary = tutor.step()
		var name_ := "%s %d/%d %s" % [tutor.lesson, at + 1, tutor.steps.size(), st["id"]]
		_inspect(name_, st)
		await _do(name_, st)
		var until := Time.get_ticks_msec() + 12000
		while not tutor.finished and tutor.at == at and Time.get_ticks_msec() < until:
			await process_frame
		if not tutor.finished and tutor.at == at:
			check(false, "%s: doing it ends the step" % name_)
			tutor.next()


## The step's target is found, on the screen and clear of the bubble, and nothing fell back.
func _inspect(name_: String, st: Dictionary) -> void:
	var vp: Vector2 = t.get_viewport_rect().size
	var bubble := Rect2(tutor.bubble.position, tutor.bubble.size)
	var bad: Array = []
	if tutor.stuck:
		bad.append("stuck")
	if not st.get("target", []).is_empty():
		if tutor.rects.is_empty():
			bad.append("no target")
		else:
			var r: Rect2 = tutor.rects[0]
			if not Rect2(Vector2.ZERO, vp).grow(1.0).encloses(r):
				bad.append("target off screen %s" % r)
			if bubble.intersects(r):
				bad.append("bubble %s over target %s" % [bubble, r])
	if not Rect2(Vector2.ZERO, vp).encloses(bubble):
		bad.append("bubble off screen %s" % bubble)
	if bubble.size.x > 301.0:
		bad.append("bubble %d wide" % bubble.size.x)
	check(bad.is_empty(), "%s %s" % [name_, ", ".join(bad)])
	# what the step is about takes a press, the dimmed rest does not
	if st.has("do") and not tutor.rects.is_empty():
		var r: Rect2 = tutor.rects[0]
		var at := r.get_center()
		if str(st["target"][0]).begins_with("hand:"):
			at = Vector2(r.position.x + r.size.x * 0.5, r.position.y + 20.0)
		if not tutor.allowed(at):
			check(false, "%s: its target takes a press at %s" % [name_, at])
	elif not st.has("do") and not st.has("allow") and not tutor.rects.is_empty():
		if tutor.allowed(tutor.rects[0].get_center()):
			check(false, "%s: a look-at step takes no press" % name_)


func _press_next() -> void:
	if tutor.next_btn.visible:
		tutor.next_btn.pressed.emit()


func _card(key: String) -> int:
	return t.m.state.players[t.me].hand.find("C:" + key)


## A real press and release, through the whole input chain.
func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await _frames(2)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await _frames(2)


func _move(at: Vector2, mask: int) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	ev.button_mask = mask
	root.push_input(ev, true)


func _button(at: Vector2, index: int, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = index
	ev.pressed = down
	ev.button_mask = (MOUSE_BUTTON_MASK_LEFT if index == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	ev.position = at
	ev.global_position = at
	root.push_input(ev, true)


## A point near the top of a card of the hand.
func _on_card(card: String) -> Vector2:
	var fc: Control = t._card_node(card if card.begins_with("C:") else "C:" + card)
	return fc.get_global_transform() * Vector2(fc.size.x * 0.5, fc.size.y * 0.08)


## Press on a card, move up over the map in steps and let go.
func _real_drag(card: String, to: Vector2) -> void:
	_move(_on_card(card), 0)
	await _frames(20)
	var from := _on_card(card)
	_button(from, MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	for i in range(1, 9):
		_move(from.lerp(to, i / 8.0), MOUSE_BUTTON_MASK_LEFT)
		await _frames(1)
	check(t.drag_layer != null and t.picked == "C:" + card, "%s is picked up by the pointer" % card)
	_button(to, MOUSE_BUTTON_LEFT, false)
	await _frames(4)


## During a look-at step: the dimmed screen takes no click and no Space, and the map can still be dragged.
func _gate() -> void:
	var turn: int = t.m.state.turn
	await _click(t.seal_btn.get_global_rect().get_center())
	check(t.confirm_box == null and t.m.state.turn == turn, "a click on the dimmed seal does nothing")
	await _click(t.hud.left_col.find_child("war", true, false).get_global_rect().get_center())
	check(t.lens == "realm", "nor on a dimmed lens")
	var was: Vector3 = t.map3d.target
	var from: Vector2 = t.free_rect().position + Vector2(40, 40)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	root.push_input(press, true)
	var move := InputEventMouseMotion.new()
	move.position = from + Vector2(90, 30)
	move.relative = Vector2(90, 30)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(move, true)
	press = press.duplicate()
	press.pressed = false
	press.position = move.position
	root.push_input(press, true)
	await _frames(2)
	check(t.map3d.target.distance_to(was) > 0.05, "the map can be dragged")
	t.map3d.target = was
	t.map3d._place_camera()


## Drag a card of the hand to a place and let it go, as a player does.
func _drag_to(card: String, place: String) -> void:
	t._start_drag(_card(card), "C:" + card)
	await _frames(4)
	var at: Vector2 = t._screen_of(place)
	t._update_drag(at)
	await _frames(2)
	t._release(at)
	await _frames(4)


func _confirm_pick() -> void:
	if t.picker != null:
		t.confirm_picker()
		await _frames(4)
	if t.picker != null:
		t.confirm_picker()
		await _frames(4)


func _do(name_: String, st: Dictionary) -> void:
	if st["id"] == "attack":
		_plate = float(t.march._odds().get("chance", 0.0))
	var want: Dictionary = st.get("do", {})
	if name_.ends_with(" welcome"):
		await _gate()
	if want.is_empty() or want.has("tip"):
		check(tutor.next_btn.visible, "%s has Next" % name_)
		if want.has("tip"):
			var chip: Control = t.hud.store_box.find_child("Grain", true, false)
			t.tip.step(0.1, chip.get_global_rect().get_center(), chip, false, false)
			t.tip.step(1.0, chip.get_global_rect().get_center(), chip, false, false)
			check(t.tip.card != null, "%s: the tip comes up" % name_)
			t.tip.drop()
		_press_next()
		return
	check(not tutor.next_btn.visible, "%s has no Next" % name_)
	var k: String = want.keys()[0]
	match k:
		"selected":
			await _click(t._screen_of(tutor.vars["$home"]))
		"ordered":
			match str(want[k]):
				"Improve Works":
					await _real_drag("Improve Works", t._screen_of(tutor.vars["$grain"]))
					await _confirm_pick()
				"Raise a Plant":
					await _confirm_pick()
				"Settlement Charter":
					await _drag_to("Settlement Charter", tutor.vars["$free"])
					await _confirm_pick()
		"picker":
			t._start_drag(_card(str(want[k])), "C:" + str(want[k]))
			await _frames(4)
			var places: Array = t._lit_tids()
			check(not places.is_empty(), "%s: places are lit" % name_)
			var at: Vector2 = t._screen_of(places[0])
			t._release(at)
			await _frames(4)
		"lens":
			t.hud.left_col.find_child(str(want[k]), true, false).pressed.emit()
		"basic":
			var card: String = t.m.state.players[t.me].hand[0]
			var on := _on_card(card)
			_move(on, 0)
			await _frames(20)
			_button(_on_card(card), MOUSE_BUTTON_RIGHT, true)
			_button(_on_card(card), MOUSE_BUTTON_RIGHT, false)
			await _frames(4)
			check(t.picker != null, "%s: the choice of Basic Orders opens" % name_)
			var pick := -1
			for i in t.picker_rows.size():
				if t.picker_rows[i]["label"] == "Scout" and str(t.picker_rows[i]["why"]) == "":
					pick = i
			if pick >= 0:
				t.picker_sel = pick
			t.confirm_picker()
			await _frames(4)
			if t.picked != "" and t.picker == null:
				var lit: Array = t._lit_tids()
				var at: Vector2 = t._screen_of(lit[0])
				t.click_at(at, t.map3d.peek_hex(at, false))
				await _frames(4)
			await _confirm_pick()
		"sealed":
			t._seal()
			await _frames(3)
			if t.confirm_box != null:
				t.confirm_box.find_child("Anyway", true, false).pressed.emit()
		"sheet":
			t.hud.sheet_row.find_child("Sheet " + str(want[k]), true, false).pressed.emit()
		"closed":
			t.sheets.find_child("Confirm" if str(want[k]) != "battle" else "Close", true, false).pressed.emit()
		"dispatched":
			var option: Control = t.sheets.find_child("Option0", true, false)
			if option != null:
				t.sheets.ui["pick"] = 0
				t.sheets.refresh()
				await _frames(3)
			t.sheets.foot.find_child("Confirm", true, false).pressed.emit()
			await _frames(6)
			if t._sheet_open() and t.sheets.sheet == "dispatch":
				t.sheets.foot.find_child("Confirm", true, false).pressed.emit()
		"accepted":
			t.sheets.find_child("Accept%s" % tutor.vars["$offer"], true, false).pressed.emit()
		"army":
			await _click(t.map3d.army_on_screen(int(tutor.vars["$army"])) + Vector2(0, -6))
		"pinned":
			await _frames(60)        # the camera may still be coming closer
			var c: Vector2 = t.map3d.mh.centre[t.map3d.mh.index[tutor.vars["$hex"]]]
			await _click(t.map3d.cam.unproject_position(Vector3(c.x, t.map3d.height_at(c), c.y)))
			check(t.march.pin.get("hex") == tutor.vars["$hex"], "%s: a click on the lit hex plots to that hex (%s)" % [name_, t.march.pin.get("hex")])
		"marched":
			t.march.plate.find_child("Go", true, false).pressed.emit()
			await _frames(4)
			await _confirm_pick()
	await _frames(3)


## Cancelling the plant popup goes back a step, and leaving mid-lesson leaves a table that plays.
## The game left over from a lesson: a round played is autosaved, and that save opens without the lesson. Puts
## the player's own autosave back afterwards.
func _saves_again(how: String) -> void:
	var turn: int = t.m.state.turn
	app.settings["confirm_alerts"] = false
	t._end_turn()
	await _frames(6)
	check(t.m.state.turn == turn + 1, "%s: and the game plays on" % how)
	var d: Dictionary = app.read_save("autosave")
	check(_autosave() != _saved and str(d.get("setup", {}).get("tutorial", "-")) == "", "%s: autosave works again" % how)
	check(app.load_game("autosave"), "%s: that save loads" % how)
	await _table()
	await _frames(12)
	check(t.get_node_or_null("Tutor") == null and t.m.state.turn == turn + 1, "%s: as a normal game at the same round" % how)
	app.settings["confirm_alerts"] = true
	_restore()


func _cancel_and_leave() -> void:
	await _open("first")
	if t == null:
		return
	var plant: int = tutor._index("plant")
	tutor.go_to(plant)
	await _shown()
	await _do("again", tutor.step())
	await _frames(6)
	check(tutor.step()["id"] == "choose" and t.picker != null, "the plant popup is its own step (%s)" % tutor.step()["id"])
	t.cancel()
	await _frames(12)
	check(tutor.step()["id"] == "plant", "cancelling it goes back to the drag (%s)" % tutor.step()["id"])
	check(_autosave() == _saved, "nothing is autosaved while a lesson runs")
	tutor.bubble.find_child("Leave", true, false).pressed.emit()
	await _frames(4)
	check(t.get_node_or_null("Tutor") == null and str(app.setup["tutorial"]) == "", "Leave lesson takes the tutorial away")
	var turn: int = t.m.state.turn
	t.select("region", t.m.state.players[0].capital)
	await _frames(3)
	check(t.panel.visible, "and the table still selects")
	check(t.m.state.turn == turn, "the round has not moved yet")
	await _saves_again("Leave lesson")
