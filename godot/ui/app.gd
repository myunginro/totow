## App (autoload): settings, the current game, the command pipeline, saves, screen changes.
extends Node

signal applied(pid: int, cmd: Dictionary)
signal game_changed

const SETTINGS_PATH := "user://settings.cfg"
const SAVE_DIR := "user://saves"
var settings := {
	"master": 0.8, "music": 0.6, "sfx": 0.8, "fullscreen": false, "ui_scale": 1.0, "anim_speed": 1.0,
	"autosave": true, "difficulty": "normal", "map_view": "3d", "auto_sell": true, "confirm_end_turn": false,
}
var setup: Dictionary = {}
var match_: Match
var local_seats: Array = [0]
var commands: Array = []      # [pid, cmd] in order: the game's command log
var net: Net
var _replaying := false


func _ready() -> void:
	load_settings()
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.command_delivered.connect(func(seq, pid, cmd): _apply(pid, cmd))
	net.started.connect(_on_net_started)


# ------------------------------------------------------------------ settings
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	apply_settings()


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)
	apply_settings()


func apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
		get_tree().root.content_scale_factor = float(settings["ui_scale"])
	for bus in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"]]:
		var i := AudioServer.get_bus_index(bus[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(max(0.0001, float(settings[bus[1]]))))


# ------------------------------------------------------------------ games
## setup: {seats, seed, world: {size, land_frac, ...} or {} for an exported world, rounds, difficulty,
##         seat_kinds: [{kind: human|cpu, peer, difficulty}], civs: [], foci: []}
var choose_setup: Dictionary = {}   # a dealt setup waiting for nations to be chosen
var choose_humans: Array = []


func new_game(s: Dictionary, seats_here: Array) -> void:
	setup = s.duplicate(true)
	local_seats = seats_here
	commands.clear()
	_build_match()
	goto("res://ui/game.tscn")


func _build_match() -> void:
	match_ = Match.from_setup(setup)
	var humans: Array = match_.state.players.filter(func(q): return not q.is_cpu).map(func(q): return q.pid)
	for i in humans:
		match_.state.players[i].memory["auto_sell"] = settings["auto_sell"]
	game_changed.emit()


func _on_net_started(s: Dictionary) -> void:
	new_game(s, net.my_seats())


## The only way the UI changes the game.
func submit(pid: int, cmd: Dictionary) -> void:
	if not local_seats.has(pid):
		return
	net.send(pid, cmd)


func _apply(pid: int, cmd: Dictionary) -> void:
	if match_ == null:
		return
	var turn := match_.state.turn
	if Commands.apply(match_, pid, cmd):
		commands.append([pid, cmd])
		applied.emit(pid, cmd)
	run_cpus()
	if match_.state.turn != turn:
		net.send_hash(match_.state.turn, state_hash())
		if settings["autosave"] and not _replaying:
			save_game("autosave")


## CPUs play until a human seat is up. Every peer does this on its own: the game is deterministic.
func run_cpus() -> void:
	while match_ != null and not match_.state.over and match_.active().is_cpu:
		match_.cpu_turn()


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
func save_game(slot: String) -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var f := FileAccess.open("%s/%s.json" % [SAVE_DIR, slot], FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "setup": setup, "local_seats": local_seats, "commands": commands,
		"turn": match_.state.turn, "time": Time.get_datetime_string_from_system()}))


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


func load_game(slot: String) -> bool:
	var f := FileAccess.open("%s/%s.json" % [SAVE_DIR, slot], FileAccess.READ)
	if f == null:
		return false
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	setup = d["setup"]
	local_seats = d.get("local_seats", [0])
	replay(d["commands"])
	goto("res://ui/game.tscn")
	return true


func goto(path: String) -> void:
	get_tree().call_deferred("change_scene_to_file", path)
