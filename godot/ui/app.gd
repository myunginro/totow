## App (autoload): settings, the current game, the command pipeline, saves, screen changes.
extends Node

const Names := preload("res://ui/names.gd")
const Cursor := preload("res://ui/cursor.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")

signal applied(pid: int, cmd: Dictionary)
signal game_changed

const SETTINGS_PATH := "user://settings.cfg"
const SAVE_DIR := "user://saves"
var settings := {
	"master": 0.8, "music": 0.6, "sfx": 0.8, "fullscreen": false, "ui_scale": 1.0, "anim_speed": 1.0,
	"autosave": true, "difficulty": "normal", "map_view": "3d", "confirm_end_turn": false,
	"confirm_alerts": true, "confirm_choices": true, "reduced_motion": false, "bird_eye": false,
	"shadows": true, "aa": 4, "vsync": true, "max_fps": 0,
	"online_name": "", "online_address": "127.0.0.1", "online_port": Net.DEFAULT_PORT,
}
var setup: Dictionary = {}
var match_: Match
var local_seats: Array = [0]
var commands: Array = []      # [pid, cmd] in order: the game's command log
var net: Net
var _replaying := false
var saved_size := 0           # how long the command log was at the last save or load
var dry_window := false       # tests: leave the user's window alone
var quit_hook := Callable()   # tests: called instead of quitting
var _capped := false


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Cursor.setup(get_tree())
		add_child(preload("res://ui/tips.gd").new())
	load_settings()
	net = Net.new()
	net.started.connect(_on_net_started)
	net.changed.connect(func():
		if is_online():
			applied.emit(net.client.seat, {}))


func _process(delta: float) -> void:
	if net != null and net.online:
		net.poll(delta)


## Is the game on screen an online one? Then match_ is the client (core/net/client.gd) and the host runs the rules.
func is_online() -> bool:
	return net != null and net.client != null and match_ == net.client


# ------------------------------------------------------------------ settings
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	apply_settings()


func save_settings() -> void:
	store_settings()
	apply_settings()


## Only write them down (applying them also sets the window again).
func store_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)


func apply_settings() -> void:
	apply_window()
	apply_scale()
	apply_graphics()
	apply_audio()


func apply_window() -> void:
	if DisplayServer.get_name() == "headless" or dry_window:
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != bool(settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)


## The game screen lays itself out once, so a change there needs the screen built again (ui/game_menu.gd).
func apply_scale() -> void:
	if DisplayServer.get_name() != "headless":
		get_tree().root.content_scale_factor = float(settings["ui_scale"])


## Shadows and smooth edges are read by the map (Map3D.apply_graphics() for one that is already up).
func apply_graphics() -> void:
	InkLook.shadows = bool(settings["shadows"])
	var cap := int(settings["max_fps"])
	if cap > 0 or _capped:          # "none" leaves alone what the engine was started with
		Engine.max_fps = cap
		_capped = cap > 0
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.VSYNC_ENABLED if settings["vsync"] else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != mode:
			DisplayServer.window_set_vsync_mode(mode)


func apply_audio() -> void:
	for bus in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"]]:
		var i := AudioServer.get_bus_index(bus[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(max(0.0001, float(settings[bus[1]]))))


func quit_game() -> void:
	if quit_hook.is_valid():
		quit_hook.call()
	else:
		get_tree().quit()


# ------------------------------------------------------------------ games
## setup: {seats, seed, world: {size, land_frac, ...} or {} for an exported world, rounds, difficulty,
##         seat_kinds: [{kind: human|cpu, peer, difficulty}], civs: [], foci: []}
var choose_setup: Dictionary = {}   # a dealt setup waiting for nations to be chosen
var choose_humans: Array = []


func new_game(s: Dictionary, seats_here: Array) -> void:
	net.leave()
	setup = s.duplicate(true)
	local_seats = seats_here
	commands.clear()
	saved_size = 0
	_build_match()
	goto("res://ui/game.tscn")


func _build_match() -> void:
	match_ = Match.from_setup(setup)
	Names.use(match_.state)
	game_changed.emit()


func _on_net_started(s: Dictionary) -> void:
	setup = s.duplicate(true)
	local_seats = net.my_seats()
	commands.clear()
	saved_size = 0
	match_ = net.client
	Names.use(match_.state)
	game_changed.emit()
	goto("res://ui/game.tscn")


## The only way the UI changes the game.
func submit(pid: int, cmd: Dictionary) -> void:
	if not local_seats.has(pid):
		return
	if is_online():
		net.client.send(cmd)
		return
	_apply(pid, cmd)


func _apply(pid: int, cmd: Dictionary) -> void:
	if match_ == null:
		return
	var turn := match_.state.turn
	if Commands.apply(match_, pid, cmd):
		commands.append([pid, cmd])
		applied.emit(pid, cmd)
	run_cpus()
	if match_.state.turn != turn:
		if settings["autosave"] and not _replaying:
			save_game("autosave")


## CPUs play until a human seat is up. Online the host does this.
func run_cpus() -> void:
	if is_online():
		return
	while match_ != null and not match_.state.over and match_.active().is_cpu:
		match_.cpu_turn()
	# with nobody but people at the table nothing else starts the round and deals the cards
	if match_ != null and not match_.state.over and match_.simultaneous and match_.state.players.all(func(p): return not p.is_cpu) \
			and not match_._round_started:
		match_.start_round()
		match_.begin_plan(match_.humans_waiting()[0])


func replay(log: Array) -> void:
	_replaying = true
	_build_match()
	run_cpus()
	commands.clear()
	for e in log:
		var pid: int = e[1] if e.size() == 3 else e[0]
		var cmd: Dictionary = e[2] if e.size() == 3 else e[1]
		Commands.apply(match_, pid, cmd)
		commands.append([pid, cmd])
		run_cpus()
	_replaying = false
	game_changed.emit()


func state_hash() -> int:
	var s := match_.state
	var parts: Array = [s.turn]
	for p in s.players:
		parts += [p.vp, snappedf(p.gold, 0.01), p.hand.size(), p.deck.size()]
	for n in s.region_names:
		parts += [s.regions[n]["owner"], s.regions[n]["level"]]
	return hash(parts)


func current_turn() -> int:
	return match_.state.turn if match_ != null else -1


# ------------------------------------------------------------------ saves
const NAME_LENGTH := 40


func save_path(slot: String) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


## A name that is safe as a file name: no separators or other signs a file system refuses, no leading dots.
func clean_save_name(text: String) -> String:
	var out := ""
	for ch in text:
		if not ch in "/\\:*?\"<>|" and ch.unicode_at(0) >= 32:
			out += ch
	out = out.strip_edges()
	while out.begins_with("."):
		out = out.substr(1).strip_edges()
	return out.left(NAME_LENGTH).strip_edges()


## Whose game it is, for the list of saves. A shared screen names nobody.
func save_nation() -> String:
	if match_ == null or local_seats.is_empty():
		return ""
	return "Hot seat" if local_seats.size() > 1 else str(match_.state.players[local_seats[0]].civ)


## Something was done that no save holds.
func unsaved() -> bool:
	return match_ != null and not match_.state.over and commands.size() > saved_size


func save_game(slot: String) -> bool:
	if is_online() or match_ == null:      # the host saves the real game itself
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	# written beside it first, so that a failure leaves an older save whole
	var tmp := save_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "setup": setup, "local_seats": local_seats, "commands": commands,
		"turn": match_.state.turn, "round": mini(match_.state.turn, match_.state.rounds), "nation": save_nation(),
		"time": Time.get_datetime_string_from_system()}))
	var err := f.get_error()
	f.close()
	if err != OK or DirAccess.rename_absolute(tmp, save_path(slot)) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	saved_size = commands.size()
	return true


func list_saves() -> Array:
	var out: Array = []
	var d := DirAccess.open(SAVE_DIR)
	if d == null:
		return out
	for fn in d.get_files():
		if fn.ends_with(".json"):
			out.append(fn.trim_suffix(".json"))
	out.sort()
	return out


## The contents of a save, or {} if it is missing or not a save.
func read_save(slot: String) -> Dictionary:
	var f := FileAccess.open(save_path(slot), FileAccess.READ)
	if f == null:
		return {}
	var json := JSON.new()            # parse_string() would print an error for a damaged file
	if json.parse(f.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("setup") is Dictionary or not d.get("commands") is Array or not d.get("local_seats", []) is Array:
		return {}
	if not d["setup"].get("seats") is float or not d["setup"].has("seed"):
		return {}
	for e in d["commands"]:
		if not e is Array or not e.size() in [2, 3] or not e[-1] is Dictionary or not e[-1].get("type") is String:
			return {}
	return d


## {slot, nation, round, time, ok} for the list of saves.
func save_info(slot: String) -> Dictionary:
	var d := read_save(slot)
	return {"slot": slot, "ok": not d.is_empty(), "nation": str(d.get("nation", "")), "round": int(d.get("round", d.get("turn", 0))),
		"time": str(d.get("time", ""))}


func delete_save(slot: String) -> bool:
	return DirAccess.remove_absolute(save_path(slot)) == OK


func load_game(slot: String) -> bool:
	var d := read_save(slot)
	if d.is_empty():
		return false
	net.leave()
	setup = d["setup"]
	local_seats = d.get("local_seats", [0]).map(func(x): return int(x))
	replay(d["commands"])
	saved_size = commands.size()
	goto("res://ui/game.tscn")
	return true


func goto(path: String) -> void:
	apply_scale()
	get_tree().call_deferred("change_scene_to_file", path)
