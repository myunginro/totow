## One place for sound. play("name") picks a variant of audio/name_1.wav ... (or audio/name.wav), made by
## tools/make_sounds.py. A missing file is silence, and so is the headless display driver.
extends RefCounted

const DIR := "res://audio/"
const POOL := 12
## name -> [bus volume in dB on top of the file's own level, least gap between two in ms]
const MIX := {"hover": [-8.0, 70], "card_hover": [-4.0, 70], "card_draw": [0.0, 45], "card_discard": [-2.0, 45],
	"click": [0.0, 40], "coin": [0.0, 250], "works": [0.0, 250], "grain": [0.0, 250], "march": [0.0, 400],
	"battle": [0.0, 400], "burn": [0.0, 400], "siege": [0.0, 400], "sail": [0.0, 400], "build": [0.0, 300]}

static var played := {}          # name -> times asked for; read by tests
static var _streams := {}        # name -> [AudioStream]
static var _last_variant := {}
static var _last_at := {}        # name -> ticks in ms
static var _pool: Array = []
static var _next := 0
static var _root: Node
static var _loops: Array = []


static func silent() -> bool:
	return DisplayServer.get_name() == "headless"


static func variants(name: String) -> Array:
	if not _streams.has(name):
		var out: Array = []
		if ResourceLoader.exists(DIR + name + ".wav"):
			out.append(load(DIR + name + ".wav"))
		var i := 1
		while ResourceLoader.exists(DIR + "%s_%d.wav" % [name, i]):
			out.append(load(DIR + "%s_%d.wav" % [name, i]))
			i += 1
		_streams[name] = out
	return _streams[name]


static func _node() -> Node:
	if _root == null or not is_instance_valid(_root):
		_root = Node.new()
		_root.name = "Sfx"
		_pool = []
		for i in POOL:
			var p := AudioStreamPlayer.new()
			p.bus = "SFX"
			_root.add_child(p)
			_pool.append(p)
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_root)
	return _root


## `pitch_jitter`: how far the pitch may stray, as a share. `volume`: 0..1 on top of the mix.
static func play(name: String, pitch_jitter: float = 0.04, volume: float = 1.0) -> bool:
	var now := Time.get_ticks_msec()
	var mix: Array = MIX.get(name, [0.0, 30])
	if now - int(_last_at.get(name, -100000)) < int(mix[1]):
		return false
	_last_at[name] = now
	played[name] = int(played.get(name, 0)) + 1
	if silent() or volume <= 0.0:
		return false
	var list := variants(name)
	if list.is_empty():
		return false
	var v := randi() % list.size()
	if list.size() > 1 and v == int(_last_variant.get(name, -1)):
		v = (v + 1) % list.size()
	_last_variant[name] = v
	_node()
	var free: AudioStreamPlayer = null
	for i in POOL:
		var p: AudioStreamPlayer = _pool[(_next + i) % POOL]
		if not p.playing:
			free = p
			break
	if free == null:
		free = _pool[_next % POOL]
	_next += 1
	free.stream = list[v]
	free.volume_db = float(mix[0]) + linear_to_db(clampf(volume, 0.001, 1.0))
	free.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if free.is_inside_tree():
		free.play()
	else:
		free.play.call_deferred()
	return true


## The room tone and the theme, looping for as long as the game runs. Safe to call again.
static func start_music() -> void:
	if silent() or not _loops.is_empty():
		return
	for e in [["ambience", "SFX", -6.0], ["theme", "Music", -4.0]]:
		if not ResourceLoader.exists(DIR + String(e[0]) + ".wav"):
			continue
		var s: AudioStreamWAV = load(DIR + String(e[0]) + ".wav")
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = e[1]
		p.volume_db = e[2]
		p.autoplay = true
		_node().add_child(p)
		_loops.append(p)
