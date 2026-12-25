## The kit of parts. Each part is one flat-shaded, vertex-coloured mesh, built once per colour and shared by every
## recipe that uses it (so parts batch into MultiMeshes). Origin on the ground at the part's middle, front = +Z.
## `c` is the part's accent colour (roof, cloth, crop ...), `w` its wall colour; both are palette names.
extends RefCounted

const PALETTE := {
	"plaster": Color("#cdbfa0"), "plaster2": Color("#b9a684"), "white": Color("#ddd5c1"), "stone": Color("#aba393"),
	"stone2": Color("#898478"), "tile": Color("#9d5a43"), "slate": Color("#59636e"), "thatch": Color("#b89c5f"),
	"timber": Color("#765a43"), "plank": Color("#9b7d5a"), "dark": Color("#3f362d"), "earth": Color("#a48d68"),
	"field": Color("#c8b265"), "field2": Color("#a99a55"), "green": Color("#73824f"), "green2": Color("#4f6344"),
	"iron": Color("#62625f"), "coal": Color("#45413d"), "ore": Color("#a0683f"),
	"brass": Color("#b39452"), "gold": Color("#cfae5a"), "canvas": Color("#c9bea2"), "red": Color("#93423a"),
	"blue": Color("#4f6478"), "arcane": Color("#80a6a4"), "water": Color("#7f9ba3"), "brick": Color("#a9694f"),
	"steel": Color("#8f979a"), "glass": Color("#b3cdc6"), "copper": Color("#7fa08c"), "ivy": Color("#7d8c5a"),
	"ember": Color("#d9793b"), "aio": Color("#c9c0b4"), "aio2": Color("#a59db0"), "glow": Color("#a9dccb"), "glow2": Color("#b09acb"), "bruise": Color("#574a5e"),
}

## Colours that shine by themselves: their faces are lit as if they lay flat, whichever way they turn.
const GLOWS := ["ember", "glow", "glow2"]

## part name -> [default accent, default wall]
const PARTS := {
	# primitives: unit sized (1 x 1 x 1, sitting on the ground), scaled by the recipe
	"block": ["stone", ""], "drum": ["stone", ""], "cone": ["slate", ""], "pyramid": ["tile", ""], "dome": ["slate", ""],
	"gable": ["tile", "plaster2"], "orb": ["gold", ""], "ring": ["brass", ""], "hip": ["slate", ""], "mansard": ["slate", ""],
	"rod": ["iron", ""], "arch": ["stone", ""], "fan": ["glass", ""], "vault": ["slate", "plaster2"], "stairs": ["stone", ""],
	"rib_vault": ["white", "glass"], "rib_dome": ["white", "glass"], "beehive": ["aio", ""], "clock": ["white", ""], "disc": ["gold", ""], "beam": ["timber", ""],
	# buildings
	"house": ["tile", "plaster"], "hall": ["slate", "plaster2"], "tower": ["slate", "stone"], "keep": ["", "stone"],
	"shed": ["slate", ""], "tent": ["canvas", ""], "stall": ["red", ""], "factory": ["slate", "brick"], "obs_dome": ["copper", ""],
	# works
	"wall": ["", "stone"], "palisade": ["timber", ""], "bastion": ["", "stone2"], "chimney": ["", "tile"],
	"column": ["", "white"], "mound": ["earth", ""], "adit": ["", ""], "headframe": ["iron", ""],
	"crane": ["", ""], "wheel": ["timber", ""], "mast": ["iron", ""], "scaffold": ["plank", ""],
	"barrel_gun": ["iron", ""], "big_gun": ["steel", ""], "winder": ["iron", ""], "furnace": ["iron", ""], "stove": ["steel", ""],
	"hammer": ["iron", ""], "millwheel": ["timber", ""], "pole": ["timber", ""], "signal": ["red", ""], "cross": ["gold", ""],
	# ruins and stones
	"stump": ["", "white"], "ruin_wall": ["", "aio"], "rubble": ["stone", ""], "rock": ["stone2", ""], "menhir": ["stone", ""],
	"great_ring": ["aio", ""], "broken_ring": ["aio", ""], "broken_dome": ["aio", ""], "tear": ["glow2", "bruise"], "sawblade": ["steel", ""],
	# land and water
	"crop": ["field", ""], "fence": ["timber", ""], "jetty": ["plank", ""], "quay": ["stone", ""], "rails": ["iron", ""],
	"boat": ["", ""], "sailboat": ["canvas", ""], "loco": ["red", ""], "cart": ["plank", ""],
	"wagon": ["tile", ""], "hull": ["red", "coal"], "ribs": ["plank", ""], "steamer": ["red", "coal"],
	"tree": ["green", ""], "palm": ["green", ""], "cypress": ["green2", ""], "horse": ["timber", ""],
	# goods and figures
	"logs": ["timber", ""], "crates": ["plank", ""], "barrels": ["timber", ""], "sacks": ["canvas", ""],
	"coins": ["gold", ""], "beast": ["canvas", ""], "figure": ["red", ""], "flag": ["red", ""], "crystal": ["arcane", ""],
}

static var _cache := {}
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return _mat


static func mesh(part: String, c: String = "", w: String = "") -> ArrayMesh:
	assert(PARTS.has(part), "unknown part " + part)
	if c == "":
		c = PARTS[part][0]
	if w == "":
		w = PARTS[part][1]
	var key := "%s/%s/%s" % [part, c, w]
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_build(st, part, c, w)
		var m := st.commit()
		m.surface_set_material(0, material())
		_cache[key] = m
	return _cache[key]


static func _build(st: SurfaceTool, part: String, c: String, w: String) -> void:
	match part:
		"block": _box(st, 0, 0, 0, 1, 1, 1, c)
		"drum": _prism(st, 0, 0, 0, 0.5, 0.5, 1, 8, c)
		"cone": _prism(st, 0, 0, 0, 0.5, 0, 1, 8, c)
		"pyramid": _prism(st, 0, 0, 0, 0.707, 0, 1, 4, c, PI / 4)
		"dome": _lathe(st, [[0.5, 0.0], [0.46, 0.4], [0.35, 0.72], [0.18, 0.93], [0.0, 1.0]], 12, c)
		"gable": _roof(st, 0, 0, 0, 1, 1, 1, c, w)
		"orb":
			_prism(st, 0, 0, 0, 0.001, 0.38, 0.22, 8, c)
			_prism(st, 0, 0.22, 0, 0.38, 0.5, 0.28, 8, c, 0, false)
			_prism(st, 0, 0.5, 0, 0.5, 0.38, 0.28, 8, c, 0, false)
			_prism(st, 0, 0.78, 0, 0.38, 0, 0.22, 8, c)
		"ring":
			for i in 16:          # radius 0.5, flat, centred on the origin
				var a := TAU * i / 16.0
				var b := TAU * (i + 1) / 16.0
				_beam(st, Vector3(sin(a), 0, cos(a)) * 0.5, Vector3(sin(b), 0, cos(b)) * 0.5, 0.035, c)

		"hip": _hip(st, 1, 1, 1, 0.45, 0.0, c)
		"mansard": _hip(st, 1, 1, 1, 0.78, 0.7, c)
		"rod": _prism(st, 0, 0, 0, 0.5, 0.5, 1, 8, c)
		"beam": _box(st, 0, 0, 0, 1, 1, 1, c)
		"arch":                   # a block with a round-headed opening through it
			var arch := PackedVector2Array([Vector2(-0.36, 0), Vector2(-0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(0.36, 0)])
			for i in 9:
				arch.append(Vector2(cos(PI * i / 8.0) * 0.36, 0.45 + sin(PI * i / 8.0) * 0.4))
			_extrude(st, arch, -0.5, 0.5, c)
		"fan":                    # a round-headed pane
			var pane := PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0)])
			for i in 9:
				pane.append(Vector2(cos(PI * i / 8.0) * 0.5, 0.5 + sin(PI * i / 8.0) * 0.5))
			_extrude(st, pane, -0.5, 0.5, c)
		"vault": _vault(st, c, w)
		"rib_vault":
			_vault(st, w, w)
			for i in 6:
				for k in 6:
					_beam(st, _on_vault(-0.49 + i * 0.196, k), _on_vault(-0.49 + i * 0.196, k + 1), 0.045, c)
			_beam(st, Vector3(-0.5, 1.0, 0), Vector3(0.5, 1.0, 0), 0.06, c)
		"rib_dome":
			_lathe(st, [[0.5, 0.0], [0.46, 0.4], [0.35, 0.72], [0.18, 0.93], [0.0, 1.0]], 12, w)
			for i in 6:
				var d := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0))
				var prof := [Vector2(0.5, 0.0), Vector2(0.46, 0.4), Vector2(0.35, 0.72), Vector2(0.18, 0.93), Vector2(0.0, 1.0)]
				for k in 4:
					_beam(st, d * prof[k].x + Vector3.UP * prof[k].y, d * prof[k + 1].x + Vector3.UP * prof[k + 1].y, 0.045, c)
		"stairs":                 # down towards +z
			for i in 4:
				_box(st, 0, 0, -0.375 + i * 0.25, 1, 1.0 - i * 0.25, 0.25, c)
		"disc":                   # a coin or target, radius 0.5, faces +z
			for q in [[0.5, 0.1], [0.36, 0.16]]:
				var coin := PackedVector2Array()
				for i in 16:
					coin.append(Vector2.from_angle(TAU * i / 16.0) * q[0])
				_extrude(st, coin, -0.1, q[1], c)
			_box(st, 0, -0.09, 0.165, 0.18, 0.18, 0.02, "dark")
		"beehive": _lathe(st, [[0.5, 0.0], [0.5, 0.2], [0.47, 0.42], [0.39, 0.64], [0.25, 0.84], [0.1, 0.96], [0.0, 1.0]], 12, c)
		"clock":                  # radius 0.5, faces +z
			var face := PackedVector2Array()
			for i in 14:
				face.append(Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * 0.5)
			_extrude(st, face, -0.1, 0.1, c)
			_beam(st, Vector3(0, 0, 0.12), Vector3(0, 0.38, 0.12), 0.1, "dark")
			_beam(st, Vector3(0, 0, 0.12), Vector3(0.26, -0.1, 0.12), 0.1, "dark")

		"house":                  # 0.05 x 0.06 x 0.04
			_box(st, 0, -0.02, 0, 0.05, 0.055, 0.04, w)
			_roof(st, 0, 0.035, 0, 0.058, 0.026, 0.05, c, w)
			_box(st, 0.015, 0.04, -0.008, 0.008, 0.028, 0.008, "brick")
			_box(st, 0, 0, 0.02, 0.01, 0.022, 0.003, "dark")
			for x in [-0.016, 0.016]:
				_box(st, x, 0.013, 0.02, 0.008, 0.011, 0.003, "dark")
			for x in [-0.025, 0.025]:
				_box(st, x, 0.013, 0, 0.003, 0.011, 0.009, "dark")
		"hall":                   # 0.11 x 0.085 x 0.055
			_box(st, 0, -0.02, 0, 0.11, 0.07, 0.05, w)
			_box(st, 0, 0.046, 0, 0.115, 0.005, 0.055, "stone2")
			_roof(st, 0, 0.05, 0, 0.12, 0.035, 0.062, c, w)
			_box(st, 0, 0, 0.025, 0.018, 0.03, 0.003, "dark")
			for x in [-0.044, -0.031, -0.018, 0.018, 0.031, 0.044]:
				_box(st, x, 0.02, 0.025, 0.006, 0.018, 0.003, "dark")
			for x in [-0.055, 0.055]:
				for z in [-0.012, 0.012]:
					_box(st, x, 0.02, z, 0.003, 0.018, 0.006, "dark")
		"tower":                  # r 0.02, 0.13 high
			_prism(st, 0, -0.02, 0, 0.022, 0.019, 0.105, 8, w)
			_prism(st, 0, 0.085, 0, 0.023, 0.023, 0.006, 8, w)
			_prism(st, 0, 0.091, 0, 0.027, 0, 0.048, 8, c)
			for i in 4:
				var a := TAU * i / 4.0
				_box(st, sin(a) * 0.0195, 0.058, cos(a) * 0.0195, 0.007, 0.015, 0.003, "dark", a)
			_box(st, 0, 0, 0.02, 0.009, 0.02, 0.004, "dark")
		"keep":                   # r 0.028, 0.095 high
			_prism(st, 0, -0.02, 0, 0.03, 0.027, 0.095, 8, w)
			_prism(st, 0, 0.075, 0, 0.032, 0.032, 0.008, 8, w)
			for i in 8:
				var a := TAU * i / 8.0
				_box(st, sin(a) * 0.027, 0.083, cos(a) * 0.027, 0.011, 0.011, 0.008, w, a)
			for i in 4:
				_box(st, sin(TAU * i / 4.0) * 0.027, 0.045, cos(TAU * i / 4.0) * 0.027, 0.005, 0.016, 0.004, "dark", TAU * i / 4.0)
			_box(st, 0, 0, 0.028, 0.012, 0.022, 0.003, "dark")
		"shed":                   # open sided, 0.1 x 0.055 x 0.06
			for x in [-0.045, 0.045]:
				for z in [-0.022, 0.022]:
					_box(st, x, 0, z, 0.007, 0.042, 0.007, "timber")
			_roof(st, 0, 0.04, 0, 0.11, 0.018, 0.062, c, "timber")
		"tent":                   # r 0.032
			_prism(st, 0, 0, 0, 0.03, 0.028, 0.016, 8, c, 0, false)
			_prism(st, 0, 0.016, 0, 0.033, 0, 0.032, 8, c)
			_box(st, 0, 0, 0.029, 0.01, 0.014, 0.003, "dark")
		"stall":
			_box(st, 0, 0, 0, 0.032, 0.016, 0.022, "plank")
			for x in [-0.015, 0.015]:
				_box(st, x, 0, -0.01, 0.003, 0.038, 0.003, "timber")
			_roof(st, 0, 0.036, 0, 0.042, 0.014, 0.032, c, c)

		"wall":                   # 0.1 long along x, 0.035 high
			_box(st, 0, 0, 0, 0.1, 0.028, 0.016, w)
			for i in 3:
				_box(st, -0.033 + i * 0.033, 0.028, 0, 0.017, 0.012, 0.016, w)
		"palisade":               # 0.08 long along x
			for i in 7:
				_prism(st, -0.036 + i * 0.012, 0, 0, 0.006, 0.006, 0.03, 5, c)
				_prism(st, -0.036 + i * 0.012, 0.03, 0, 0.006, 0, 0.008, 5, c)
		"bastion":
			_prism(st, 0, 0, 0, 0.034, 0.024, 0.042, 4, w)
		"chimney":                # 0.12 high
			_box(st, 0, -0.02, 0, 0.032, 0.04, 0.032, w)
			_prism(st, 0, 0.02, 0, 0.0135, 0.0095, 0.1, 8, w)
			_prism(st, 0, 0.095, 0, 0.012, 0.012, 0.005, 8, "plaster2")
			_prism(st, 0, 0.12, 0, 0.012, 0.0125, 0.012, 8, "coal")
		"column":                 # 0.07 high
			_box(st, 0, 0, 0, 0.018, 0.006, 0.018, w)
			_prism(st, 0, 0.006, 0, 0.0075, 0.0065, 0.058, 6, w)
			_box(st, 0, 0.064, 0, 0.018, 0.006, 0.018, w)
		"mound":                  # spoil heap, r 0.035
			_prism(st, 0, 0, 0, 0.035, 0, 0.032, 7, c)
		"adit":                   # timber mine mouth
			_box(st, 0, 0, -0.008, 0.04, 0.035, 0.02, "dark")
			for x in [-0.024, 0.024]:
				_box(st, x, 0, 0.002, 0.008, 0.042, 0.008, "timber")
			_box(st, 0, 0.04, 0.002, 0.062, 0.009, 0.01, "timber")
		"headframe":              # 0.12 high
			for x in [-1, 1]:
				_beam(st, Vector3(x * 0.028, 0, 0), Vector3(x * 0.007, 0.105, 0), 0.008, "timber")
			_box(st, 0, 0.055, 0, 0.032, 0.006, 0.006, "timber")
			_wheel(st, Vector3(0, 0.105, 0), 0.018, c)
		"crane":                  # jib reaches towards -x
			_box(st, 0, 0, 0, 0.01, 0.11, 0.01, "timber")
			_beam(st, Vector3(0, 0.06, 0), Vector3(-0.05, 0.115, 0), 0.008, "timber")
			_box(st, -0.05, 0.075, 0, 0.002, 0.04, 0.002, "dark")
			_box(st, -0.05, 0.062, 0, 0.018, 0.015, 0.018, "plank")
		"wheel":                  # r 0.03, faces +z, bottom on the ground
			_wheel(st, Vector3(0, 0.03, 0), 0.03, c)
		"mast":                   # lattice mast, 0.22 high
			for i in 4:
				var y := i * 0.055
				var s := 0.038 - i * 0.0075
				for sx in [-1, 1]:
					for sz in [-1, 1]:
						_beam(st, Vector3(sx * s, y, sz * s), Vector3(sx * (s - 0.0075), y + 0.055, sz * (s - 0.0075)), 0.007, c)
				_box(st, 0, y + 0.052, 0, s * 1.8, 0.005, s * 1.8, c)
		"scaffold":               # 0.12 x 0.13 x 0.1
			for x in [-0.062, 0.062]:
				for z in [-0.05, 0.05]:
					_box(st, x, 0, z, 0.007, 0.13, 0.007, "timber")
				_box(st, x, 0.065, 0, 0.007, 0.007, 0.1, c)
			for z in [-0.05, 0.05]:
				_box(st, 0, 0.065 if z > 0 else 0.123, z, 0.125, 0.007, 0.012, c)
		"barrel_gun":             # gun on a carriage, muzzle towards +z
			for x in [-0.016, 0.016]:
				_wheel(st, Vector3(x, 0.016, 0), 0.015, "timber", Vector3.RIGHT)
			_beam(st, Vector3(0, 0.018, 0), Vector3(0, 0.004, -0.05), 0.008, "timber")
			_beam(st, Vector3(0, 0.02, -0.014), Vector3(0, 0.036, 0.058), 0.011, c)
			_box(st, 0, 0.012, 0.008, 0.028, 0.026, 0.003, c)
		"big_gun":                # a coast gun on its turntable, muzzle towards +z, 0.11 long
			_prism(st, 0, 0, 0, 0.034, 0.034, 0.01, 10, "stone2")
			_box(st, 0, 0.01, -0.006, 0.03, 0.02, 0.04, "iron")
			_beam(st, Vector3(0, 0.034, -0.028), Vector3(0, 0.05, 0.03), 0.02, c)
			_beam(st, Vector3(0, 0.05, 0.03), Vector3(0, 0.066, 0.088), 0.012, c)
			var shield := PackedVector2Array([Vector2(-0.026, 0.012), Vector2(0.026, 0.012), Vector2(0.022, 0.056), Vector2(-0.022, 0.056)])
			_extrude(st, shield, 0.012, 0.017, c)

		"factory":                # sawtooth roof with north lights, 0.15 x 0.078 x 0.08
			var saw := PackedVector2Array([Vector2(-0.075, -0.02), Vector2(0.075, -0.02), Vector2(0.075, 0.046)])
			for i in 4:
				var x := 0.075 - i * 0.0375
				saw.append_array([Vector2(x - 0.0375, 0.076), Vector2(x - 0.0375, 0.046)])
			_extrude(st, saw, -0.04, 0.04, w)
			for i in 4:
				var x := -0.075 + i * 0.0375
				_quad(st, Vector3(x, 0.0775, 0.043), Vector3(x + 0.0375, 0.0475, 0.043), Vector3(x + 0.0375, 0.0475, -0.043), Vector3(x, 0.0775, -0.043), c)
				_box(st, x + 0.0005, 0.05, 0, 0.003, 0.022, 0.07, "glass")
				_box(st, x + 0.019, 0.012, 0.04, 0.02, 0.022, 0.003, "dark")
				_box(st, x + 0.019, 0.012, 0.041, 0.002, 0.022, 0.003, w)
				_box(st, x, -0.02, 0.04, 0.006, 0.066, 0.006, w)
		"obs_dome":               # 0.11 across, the slit and telescope towards +z
			_lathe(st, [[0.055, 0.0], [0.055, 0.012], [0.05, 0.034], [0.036, 0.053], [0.018, 0.063], [0.0, 0.066]], 14, c)
			_prism(st, 0, 0, 0, 0.058, 0.058, 0.006, 14, "white")
			var slit := [Vector3(0, 0.012, 0.0555), Vector3(0, 0.034, 0.0505), Vector3(0, 0.053, 0.037), Vector3(0, 0.063, 0.018), Vector3(0, 0.067, 0.0)]
			for i in 4:
				var side := Vector3(0.0085, 0, 0)
				_quad(st, slit[i] - side, slit[i] + side, slit[i + 1] + side, slit[i + 1] - side, "dark")
			_beam(st, Vector3(0, 0.03, 0.01), Vector3(0, 0.062, 0.058), 0.014, "brass")
			_beam(st, Vector3(0, 0.062, 0.058), Vector3(0, 0.074, 0.076), 0.018, "gold")
		"winder":                 # steel winding tower with back stays towards -x, 0.21 high
			for z in [-0.018, 0.018]:         # few, stout beams: a fine lattice clots into black at map distance
				for x in [0.008, 0.048]:
					_beam(st, Vector3(x, -0.02, z), Vector3(0.026 + (x - 0.028) * 0.5, 0.175, z * 0.8), 0.01, c)
				_beam(st, Vector3(-0.075, -0.02, z), Vector3(0.018, 0.17, z * 0.8), 0.011, c)
				_beam(st, Vector3(0.014, 0.085, z), Vector3(0.04, 0.085, z), 0.009, c)
			_box(st, 0.026, 0.17, 0, 0.044, 0.006, 0.044, c)
			_wheel(st, Vector3(0.026, 0.198, 0), 0.03, "red")
		"furnace":                # a blast furnace, 0.2 high
			_prism(st, 0, -0.02, 0, 0.048, 0.044, 0.045, 8, "brick")
			_lathe(st, [[0.034, 0.025], [0.043, 0.06], [0.041, 0.08], [0.026, 0.15], [0.026, 0.165]], 12, c)
			for q in [[0.045, 0.058], [0.036, 0.105], [0.03, 0.14]]:
				_prism(st, 0, q[1], 0, q[0], q[0], 0.006, 12, "steel")
			_prism(st, 0, 0.165, 0, 0.037, 0.037, 0.006, 10, "steel")
			_prism(st, 0, 0.171, 0, 0.018, 0.012, 0.016, 8, "ember")
			_box(st, 0, 0.0, 0.043, 0.022, 0.02, 0.006, "ember")
		"stove":                  # hot-blast stove, 0.14 high
			_lathe(st, [[0.019, -0.02], [0.019, 0.115], [0.016, 0.13], [0.008, 0.139], [0.0, 0.141]], 10, c)
			_prism(st, 0, 0.055, 0, 0.0205, 0.0205, 0.005, 10, "iron")
			_prism(st, 0, 0.11, 0, 0.0205, 0.0205, 0.005, 10, "iron")
		"hammer":                 # steam hammer, 0.17 high
			var leg := PackedVector2Array([Vector2(0.036, 0), Vector2(0.056, 0), Vector2(0.046, 0.05), Vector2(0.02, 0.096), Vector2(0.006, 0.096), Vector2(0.026, 0.05)])
			_extrude(st, leg, -0.012, 0.012, c)
			var other := PackedVector2Array()
			for q in leg:
				other.append(Vector2(-q.x, q.y))
			_extrude(st, other, -0.012, 0.012, c)
			_box(st, 0, 0.092, 0, 0.05, 0.01, 0.034, c)
			_prism(st, 0, 0.102, 0, 0.018, 0.018, 0.045, 10, "steel")
			_prism(st, 0, 0.147, 0, 0.021, 0.021, 0.006, 10, c)
			_box(st, 0, 0.066, 0, 0.007, 0.03, 0.007, "steel")
			_box(st, 0, 0.045, 0, 0.024, 0.024, 0.02, "steel")
			_box(st, 0, 0, 0, 0.034, 0.02, 0.03, "iron")
			_box(st, 0, 0.02, 0, 0.02, 0.01, 0.016, "ember")
		"millwheel":              # r 0.04, faces +z, axle at the origin
			for z in [-0.01, 0.01]:
				_wheel(st, Vector3(0, 0, z), 0.036, c)
			for i in 12:
				var d := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
				_beam(st, d * 0.028, d * 0.043, 0.019, "plank")
			_beam(st, Vector3(0, 0, -0.02), Vector3(0, 0, 0.016), 0.01, "dark")
		"pole":                   # telegraph pole, 0.13 high
			_box(st, 0, -0.02, 0, 0.007, 0.15, 0.007, c)
			for y in [0.1, 0.117]:
				_box(st, 0, y, 0, 0.044, 0.005, 0.006, c)
				for x in [-0.019, -0.009, 0.009, 0.019]:
					_box(st, x, y + 0.005, 0, 0.004, 0.006, 0.004, "white")
		"signal":                 # semaphore, 0.11 high
			_box(st, 0, -0.02, 0, 0.006, 0.13, 0.006, "white")
			_box(st, 0.018, 0.094, 0.003, 0.036, 0.011, 0.003, c)
			_prism(st, 0, 0.11, 0, 0.005, 0, 0.012, 6, "dark")
		"cross":                  # 0.03 high
			_box(st, 0, 0, 0, 0.005, 0.032, 0.005, c)
			_box(st, 0, 0.018, 0, 0.018, 0.005, 0.005, c)

		"stump":                  # broken column, 0.05 high
			_box(st, 0, -0.01, 0, 0.02, 0.016, 0.02, w)
			_slab(st, 6, 0.0085, 0.008, 0.006, [0.034, 0.045, 0.05, 0.042, 0.03, 0.028], w)
		"ruin_wall":              # 0.1 long along x, broken top, a hole for a window
			_extrude(st, PackedVector2Array([Vector2(-0.05, -0.02), Vector2(0.05, -0.02), Vector2(0.05, 0.014), Vector2(0.038, 0.02), Vector2(0.034, 0.036),
				Vector2(0.02, 0.038), Vector2(0.016, 0.026), Vector2(0.002, 0.026), Vector2(-0.002, 0.052), Vector2(-0.016, 0.06), Vector2(-0.024, 0.05),
				Vector2(-0.03, 0.072), Vector2(-0.05, 0.078)]), -0.008, 0.008, w)
		"rubble":
			for q in [[-0.024, 0.0, 0.02, 0.3], [0.0, 0.01, 0.026, 0.9], [0.026, -0.004, 0.016, 1.6], [-0.006, -0.02, 0.018, 2.2], [0.016, 0.022, 0.014, 0.5], [-0.028, 0.022, 0.012, 1.1]]:
				_box(st, q[0], -0.004, q[1], q[2], q[2] * 0.75, q[2] * 0.7, c, q[3])
		"rock":                   # unit sized boulder
			_slab(st, 7, 0.5, 0.36, 0.0, [0.8, 1.0, 0.94, 0.7, 0.62, 0.74, 0.86], c)
		"menhir":                 # standing stone, 0.08 high
			_slab(st, 5, 0.013, 0.009, -0.02, [0.074, 0.082, 0.078, 0.066, 0.064], c)

		"great_ring", "broken_ring":   # upright ring of cut stones, radius 0.5, standing on the ground, faces +z
			for i in 18:
				if part == "broken_ring" and i in [3, 4, 5, 9]:
					continue
				var a := TAU * (i + 0.04) / 18.0
				var b := TAU * (i + 0.96) / 18.0
				var stone := PackedVector2Array([Vector2.from_angle(a) * 0.5, Vector2.from_angle(b) * 0.5, Vector2.from_angle(b) * 0.39, Vector2.from_angle(a) * 0.39])
				for k in 4:
					stone[k].y += 0.5
				_extrude(st, stone, -0.055, 0.055, c if i % 3 else "stone")
		"broken_dome":            # a dome fallen in on one side, unit sized
			var ring: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.47, 0.4), Vector2(0.36, 0.72), Vector2(0.2, 0.93)]
			for i in 12:
				for k in [3, 2, 1, 1, 2, 3, 3, 3, 3, 3, 3, 3][i]:
					var a := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0))
					var b := Vector3(sin(TAU * (i + 1) / 12.0), 0, cos(TAU * (i + 1) / 12.0))
					var lo := Vector3.UP * ring[k].y
					var hi := Vector3.UP * ring[k + 1].y
					_quad(st, lo + a * ring[k].x, lo + b * ring[k].x, hi + b * ring[k + 1].x, hi + a * ring[k + 1].x, c)
					_quad(st, lo + b * ring[k].x, lo + a * ring[k].x, hi + a * ring[k + 1].x, hi + b * ring[k + 1].x, "stone2")
		"tear":                   # a rent in the ground, 0.24 x 0.11
			var rim := [[-0.12, 0.0], [-0.075, 0.024], [-0.05, 0.02], [-0.02, 0.05], [0.012, 0.034], [0.04, 0.052], [0.066, 0.018], [0.12, 0.006],
				[0.07, -0.02], [0.045, -0.052], [0.02, -0.03], [-0.02, -0.044], [-0.05, -0.022], [-0.078, -0.026]]
			for q in [[1.0, 0.006, w], [0.6, 0.009, c], [0.24, 0.012, "glow"]]:
				for i in rim.size():
					var a: Array = rim[i]
					var b: Array = rim[(i + 1) % rim.size()]
					_tri(st, Vector3(0, q[1], 0), Vector3(a[0] * q[0], q[1], a[1] * q[0]), Vector3(b[0] * q[0], q[1], b[1] * q[0]), q[2])
		"sawblade":               # upright, radius 0.5, faces +z
			var blade := PackedVector2Array()
			for i in 32:
				blade.append(Vector2.from_angle(TAU * i / 32.0) * (0.5 if i % 2 else 0.43))
			_extrude(st, blade, -0.03, 0.03, c)
			_beam(st, Vector3(0, 0, -0.1), Vector3(0, 0, 0.1), 0.16, "dark")

		"crop":                   # one furrowed strip, 0.14 long along x
			_box(st, 0, 0, 0, 0.14, 0.008, 0.026, "earth")
			for i in 9:
				_box(st, -0.06 + i * 0.015, 0.006, 0, 0.011, 0.011, 0.018, c)
		"fence":                  # 0.07 long along x
			for x in [-0.035, 0.0, 0.035]:
				_box(st, x, 0, 0, 0.006, 0.024, 0.006, c)
			_box(st, 0, 0.015, 0, 0.07, 0.004, 0.003, c)
		"jetty":                  # 0.12 long along z
			_box(st, 0, 0.006, 0, 0.032, 0.008, 0.12, c)
			for z in [-0.05, 0.0, 0.05]:
				for x in [-0.017, 0.017]:
					_box(st, x, 0, z, 0.006, 0.024, 0.006, "timber")
		"quay":                   # 0.12 long along x
			_box(st, 0, 0, 0, 0.12, 0.02, 0.028, c)
			for x in [-0.04, 0.0, 0.04]:
				_prism(st, x, 0.02, 0, 0.004, 0.004, 0.01, 6, "iron")
		"rails":                  # 0.22 long along x
			for i in 7:
				_box(st, -0.093 + i * 0.031, 0, 0, 0.012, 0.006, 0.05, "timber")
			for z in [-0.015, 0.015]:
				_box(st, 0, 0.006, z, 0.22, 0.006, 0.006, c)
		"boat", "sailboat":       # hull along z, 0.07 long
			_hull(st, 0.072, 0.028, 0.018, "timber", "plank")
			if part == "sailboat":
				_box(st, 0, 0.012, 0, 0.004, 0.08, 0.004, "dark")
				_two(st, Vector3(0, 0.09, -0.002), Vector3(0, 0.026, -0.002), Vector3(0, 0.026, -0.036), Vector3(0, 0.074, -0.022), c)
				_two(st, Vector3(0, 0.084, 0.002), Vector3(0, 0.028, 0.032), Vector3(0, 0.026, 0.004), Vector3(0, 0.03, 0.002), c)
		"hull":                   # a ship on the stocks, 0.18 long along z; c below the waterline, w above
			_hull(st, 0.18, 0.05, 0.03, c, c)
			_hull(st, 0.186, 0.052, 0.022, w, "plank", 0.026)
		"ribs":                   # bare frames of the same ship
			_beam(st, Vector3(0, 0.003, -0.088), Vector3(0, 0.003, 0.088), 0.008, c)
			_beam(st, Vector3(0, 0.003, 0.086), Vector3(0, 0.055, 0.094), 0.007, c)
			for i in 8:
				var z := -0.084 + i * 0.023
				var b := 0.026 * _beam_at(z / 0.18)
				for x in [-1.0, 1.0]:
					_beam(st, Vector3(0, 0.003, z), Vector3(x * b * 0.8, 0.013, z), 0.005, c)
					_beam(st, Vector3(x * b * 0.8, 0.013, z), Vector3(x * b, 0.054, z), 0.005, c)
		"steamer":                # 0.13 long along z, afloat
			_hull(st, 0.13, 0.036, 0.02, w, "plank")
			_box(st, 0, 0.018, -0.008, 0.022, 0.014, 0.05, "white")
			_box(st, 0, 0.032, 0.008, 0.02, 0.01, 0.014, "white")
			_prism(st, 0, 0.032, -0.012, 0.007, 0.007, 0.034, 8, c)
			_prism(st, 0, 0.066, -0.012, 0.0075, 0.0075, 0.006, 8, "dark")
			for z in [0.038, -0.045]:
				_box(st, 0, 0.015, z, 0.004, 0.06, 0.004, "timber")
		"loco":                   # along x, sits on rails, 0.075 long
			_box(st, 0.0, 0.014, 0, 0.074, 0.006, 0.026, "dark")
			_beam(st, Vector3(-0.012, 0.031, 0), Vector3(0.034, 0.031, 0), 0.021, c)
			_box(st, -0.024, 0.02, 0, 0.022, 0.028, 0.027, c)
			_box(st, -0.024, 0.048, 0, 0.028, 0.004, 0.032, "dark")
			_box(st, -0.018, 0.034, 0.0135, 0.008, 0.01, 0.002, "canvas")
			_prism(st, 0.026, 0.04, 0, 0.004, 0.007, 0.02, 8, "dark")
			_prism(st, 0.006, 0.04, 0, 0.005, 0.004, 0.009, 8, "brass")
			for x in [-0.022, 0.0, 0.02]:
				var disc := PackedVector2Array()
				for i in 8:
					disc.append(Vector2(x, 0.013) + Vector2.from_angle(TAU * i / 8.0) * 0.0105)
				_extrude(st, disc, -0.0155, 0.0155, "coal")
		"wagon":                  # along x, sits on rails, 0.06 long
			_box(st, 0, 0.012, 0, 0.06, 0.005, 0.026, "dark")
			_box(st, 0, 0.017, 0, 0.056, 0.024, 0.025, c)
			_box(st, 0, 0.041, 0, 0.06, 0.004, 0.028, "plaster2")
			for x in [-0.018, 0.0, 0.018]:
				_box(st, x, 0.026, 0.0125, 0.009, 0.01, 0.002, "canvas")
			for x in [-0.018, 0.018]:
				_box(st, x, 0.005, 0, 0.012, 0.01, 0.03, "coal")
		"tree":                   # 0.08 high
			_prism(st, 0, -0.02, 0, 0.005, 0.004, 0.055, 5, "timber")
			for q in [[0.0, 0.026, 0.0, 0.025], [0.014, 0.022, 0.008, 0.018], [-0.013, 0.03, 0.006, 0.018], [0.002, 0.044, -0.008, 0.017]]:
				_lathe(st, [[0.0, q[1]], [q[3] * 0.85, q[1] + q[3] * 0.45], [q[3], q[1] + q[3] * 0.95], [q[3] * 0.7, q[1] + q[3] * 1.55], [0.0, q[1] + q[3] * 1.85]], 7, c, q[0], q[2])
		"palm":                   # 0.085 high
			_beam(st, Vector3(0, -0.02, 0), Vector3(0.004, 0.035, 0), 0.007, "timber")
			_beam(st, Vector3(0.004, 0.035, 0), Vector3(0, 0.075, 0), 0.0055, "timber")
			for i in 7:
				var d := Vector3(sin(TAU * i / 7.0), 0, cos(TAU * i / 7.0))
				var n := Vector3(d.z, 0, -d.x) * 0.008
				var top := Vector3(0, 0.075, 0)
				var bend := top + d * 0.022 + Vector3.UP * 0.009
				_two(st, top - n * 0.3, top + n * 0.3, bend + n, bend - n, c)
				_two(st, bend - n, bend + n, top + d * 0.044 - Vector3.UP * 0.012 + n * 0.2, top + d * 0.044 - Vector3.UP * 0.012 - n * 0.2, c)
		"cypress": _lathe(st, [[0.005, -0.02], [0.013, 0.012], [0.014, 0.03], [0.008, 0.062], [0.0, 0.085]], 7, c)
		"horse":                  # 0.04 long, head towards +z
			_box(st, 0, 0.016, -0.002, 0.01, 0.012, 0.026, c)
			_beam(st, Vector3(0, 0.022, 0.008), Vector3(0, 0.037, 0.017), 0.008, c)
			_beam(st, Vector3(0, 0.037, 0.014), Vector3(0, 0.031, 0.027), 0.006, c)
			_beam(st, Vector3(0, 0.026, -0.014), Vector3(0, 0.012, -0.021), 0.004, "dark")
			for z in [-0.012, 0.008]:
				for x in [-0.003, 0.003]:
					_box(st, x, -0.004, z, 0.0032, 0.022, 0.0035, c)
		"cart":
			_box(st, 0, 0.01, 0, 0.022, 0.014, 0.038, c)
			for x in [-0.014, 0.014]:
				_box(st, x, 0, 0, 0.004, 0.018, 0.018, "dark")

		"logs":
			for p in [[-0.009, 0.008], [0.009, 0.008], [0.0, 0.022]]:
				_beam(st, Vector3(-0.034, p[1], p[0]), Vector3(0.034, p[1], p[0]), 0.015, c)
		"crates":
			_box(st, -0.012, 0, 0, 0.026, 0.024, 0.026, c, 0.2)
			_box(st, 0.016, 0, 0.006, 0.02, 0.018, 0.02, "timber", -0.3)
			_box(st, -0.01, 0.024, -0.002, 0.018, 0.016, 0.018, c, 0.6)
		"barrels":
			for p in [[-0.012, 0.0], [0.012, -0.004], [0.002, 0.018]]:
				_prism(st, p[0], 0, p[1], 0.01, 0.01, 0.024, 8, c)
		"sacks":
			for p in [[-0.012, 0.0], [0.011, -0.006], [0.0, 0.015]]:
				_prism(st, p[0], 0, p[1], 0.012, 0.007, 0.022, 6, c)
		"coins":
			for s in [[-0.012, 3], [0.012, 5]]:
				for i in s[1]:
					_prism(st, s[0], i * 0.006, 0, 0.011, 0.011, 0.005, 8, c)
		"beast":
			_box(st, 0, 0.01, 0, 0.015, 0.014, 0.026, c)
			_box(st, 0, 0.018, 0.017, 0.009, 0.009, 0.011, "dark")
			for z in [-0.008, 0.008]:
				for x in [-0.005, 0.005]:
					_box(st, x, -0.004, z, 0.004, 0.015, 0.004, "dark")
		"figure":                 # a little soldier or statue
			_prism(st, 0, 0, 0, 0.009, 0.007, 0.024, 6, c)
			_prism(st, 0, 0.024, 0, 0.007, 0.006, 0.01, 6, "plaster")
			_prism(st, 0, 0.034, 0, 0.008, 0, 0.008, 6, "dark")
		"flag":                   # 0.07 pole
			_box(st, 0, 0, 0, 0.005, 0.07, 0.005, "dark")
			_two(st, Vector3(0.002, 0.07, 0), Vector3(0.002, 0.044, 0), Vector3(0.044, 0.05, 0), Vector3(0.044, 0.064, 0), c)
		"crystal":                # 0.07 high
			_prism(st, 0, 0, 0, 0.001, 0.014, 0.022, 4, c)
			_prism(st, 0, 0.022, 0, 0.014, 0, 0.048, 4, c)


# ------------------------------------------------------------------ geometry (a, b, c counter-clockwise from outside)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: String) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-16:
		return
	n = Vector3.UP if colour in GLOWS else n.normalized()
	for v in [a, c, b]:
		st.set_normal(n)
		st.set_color(PALETTE[colour])
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: String) -> void:
	_tri(st, a, b, c, colour)
	_tri(st, a, c, d, colour)


static func _two(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: String) -> void:
	_quad(st, a, b, c, d, colour)
	_quad(st, d, c, b, a, colour)


static func _prism(st: SurfaceTool, x: float, y: float, z: float, r0: float, r1: float, h: float, n: int, colour: String,
		turn: float = 0.0, cap: bool = true) -> void:
	var b: Array = []
	var t: Array = []
	for i in n:
		var a := TAU * i / n + turn
		b.append(Vector3(x + sin(a) * r0, y, z + cos(a) * r0))
		t.append(Vector3(x + sin(a) * r1, y + h, z + cos(a) * r1))
	for i in n:
		var j := (i + 1) % n
		if r1 <= 0.0:
			_tri(st, b[i], b[j], Vector3(x, y + h, z), colour)
		else:
			_quad(st, b[i], b[j], t[j], t[i], colour)
			if cap:
				_tri(st, Vector3(x, y + h, z), t[i], t[j], colour)


static func _box(st: SurfaceTool, x: float, y: float, z: float, w: float, h: float, d: float, colour: String, a: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, a)
	var p: Array = []
	for k in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
		p.append(Vector3(x, y, z) + basis * Vector3(k[0] * w * 0.5, 0, k[1] * d * 0.5))
	var up := Vector3(0, h, 0)
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, p[i], p[j], p[j] + up, p[i] + up, colour)
	_quad(st, p[0] + up, p[1] + up, p[2] + up, p[3] + up, colour)


## Gabled roof, ridge along x.
static func _roof(st: SurfaceTool, x: float, y: float, z: float, w: float, h: float, d: float, colour: String, gable: String) -> void:
	var fl := Vector3(x - w * 0.5, y, z + d * 0.5)
	var fr := Vector3(x + w * 0.5, y, z + d * 0.5)
	var br := Vector3(x + w * 0.5, y, z - d * 0.5)
	var bl := Vector3(x - w * 0.5, y, z - d * 0.5)
	var l := Vector3(x - w * 0.5, y + h, z)
	var r := Vector3(x + w * 0.5, y + h, z)
	_quad(st, fl, fr, r, l, colour)
	_quad(st, br, bl, l, r, colour)
	_tri(st, fr, br, r, gable)
	_tri(st, bl, fl, l, gable)


## A square beam from p to q.
static func _beam(st: SurfaceTool, p: Vector3, q: Vector3, th: float, colour: String) -> void:
	var d := (q - p).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * th * 0.5
	var v := d.cross(u)
	var off := [u + v, -u + v, -u - v, u - v]
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, p + off[i], p + off[j], q + off[j], q + off[i], colour)
	_quad(st, q + off[0], q + off[1], q + off[2], q + off[3], colour)
	_quad(st, p + off[3], p + off[2], p + off[1], p + off[0], colour)


static func _wheel(st: SurfaceTool, at: Vector3, r: float, colour: String, axis := Vector3.BACK) -> void:
	var u := Vector3.UP
	var v := axis.cross(u)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		_beam(st, at + (v * cos(a) + u * sin(a)) * r, at + (v * cos(b) + u * sin(b)) * r, r * 0.22, colour)
	for i in 4:
		var d := (v * cos(PI * i / 4.0) + u * sin(PI * i / 4.0)) * r
		_beam(st, at - d, at + d, r * 0.1, colour)


## A turned shape: `profile` is [[radius, y], ...] from the bottom up, `n` sides.
static func _lathe(st: SurfaceTool, profile: Array, n: int, colour: String, x := 0.0, z := 0.0) -> void:
	for k in profile.size() - 1:
		for i in n:
			var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
			var b := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
			var lo := Vector3(x, profile[k][1], z)
			var hi := Vector3(x, profile[k + 1][1], z)
			_quad(st, lo + a * profile[k][0], lo + b * profile[k][0], hi + b * profile[k + 1][0], hi + a * profile[k + 1][0], colour)


## An outline in the xy plane, pulled out along z.
static func _extrude(st: SurfaceTool, outline: PackedVector2Array, z0: float, z1: float, colour: String) -> void:
	var poly := outline.duplicate()
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	if area < 0.0:
		poly.reverse()
	var at := func(q: Vector2, z: float) -> Vector3: return Vector3(q.x, q.y, z)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		_quad(st, at.call(a, z0), at.call(b, z0), at.call(b, z1), at.call(a, z1), colour)
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a := poly[idx[i]]
		var b := poly[idx[i + 1]]
		var c := poly[idx[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var x := b
			b = c
			c = x
		_tri(st, at.call(a, z1), at.call(b, z1), at.call(c, z1), colour)
		_tri(st, at.call(a, z0), at.call(c, z0), at.call(b, z0), colour)


## A stone with an uneven top: `tops` holds the height of each corner.
static func _slab(st: SurfaceTool, n: int, r0: float, r1: float, y: float, tops: Array, colour: String) -> void:
	var mid := 0.0
	for t in tops:
		mid += float(t) / n
	for i in n:
		var j := (i + 1) % n
		var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var b := Vector3(sin(TAU * j / n), 0, cos(TAU * j / n))
		var ta: Vector3 = a * r1 + Vector3.UP * float(tops[i])
		var tb: Vector3 = b * r1 + Vector3.UP * float(tops[j])
		_quad(st, a * r0 + Vector3.UP * y, b * r0 + Vector3.UP * y, tb, ta, colour)
		_tri(st, Vector3(0, mid, 0), ta, tb, colour)


## A four-sided roof whose top is `keep` of its base in x and `keep_z` in z.
static func _hip(st: SurfaceTool, w: float, h: float, d: float, keep: float, keep_z: float, colour: String) -> void:
	var b: Array = []
	var t: Array = []
	for k in [[-0.5, 0.5], [0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]:
		b.append(Vector3(k[0] * w, 0, k[1] * d))
		t.append(Vector3(k[0] * w * keep, h, k[1] * d * keep_z))
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, b[i], b[j], t[j], t[i], colour)
	_quad(st, t[0], t[1], t[2], t[3], colour)


## A point on the unit half-cylinder that runs along x, k = 0..6 over the top.
static func _on_vault(x: float, k: int) -> Vector3:
	return Vector3(x, sin(PI * k / 6.0), cos(PI * k / 6.0) * 0.5)


static func _vault(st: SurfaceTool, colour: String, ends: String) -> void:
	for k in 6:
		_quad(st, _on_vault(-0.5, k), _on_vault(0.5, k), _on_vault(0.5, k + 1), _on_vault(-0.5, k + 1), colour)
		_tri(st, Vector3(0.5, 0, 0), _on_vault(0.5, k + 1), _on_vault(0.5, k), ends)
		_tri(st, Vector3(-0.5, 0, 0), _on_vault(-0.5, k), _on_vault(-0.5, k + 1), ends)


## How wide a ship is at t = -0.5 (stern) .. 0.5 (bow), as a share of its beam.
static func _beam_at(t: float) -> float:
	return 1.0 - pow(clampf(t * 2.0, 0.0, 1.0), 2.2) if t > 0.0 else 1.0 - 0.35 * pow(-t * 2.0, 2.0)


## A ship's hull along z, bow towards +z.
static func _hull(st: SurfaceTool, long: float, wide: float, high: float, colour: String, deck: String, y := 0.0) -> void:
	var n := 7
	for i in n:
		var ta := -0.5 + float(i) / n
		var tb := -0.5 + float(i + 1) / n
		var a := wide * 0.5 * _beam_at(ta)
		var b := wide * 0.5 * _beam_at(tb)
		var ya := y + high * (1.0 + 0.9 * ta * ta)         # the deck rises towards both ends
		var yb := y + high * (1.0 + 0.9 * tb * tb)
		var za := ta * long
		var zb := tb * long
		_quad(st, Vector3(b * 0.45, y, zb * 0.94), Vector3(a * 0.45, y, za), Vector3(a, ya, za), Vector3(b, yb, zb), colour)
		_quad(st, Vector3(-a * 0.45, y, za), Vector3(-b * 0.45, y, zb * 0.94), Vector3(-b, yb, zb), Vector3(-a, ya, za), colour)
		_quad(st, Vector3(a, ya, za), Vector3(-a, ya, za), Vector3(-b, yb, zb), Vector3(b, yb, zb), deck)
		_quad(st, Vector3(a * 0.45, y, za), Vector3(b * 0.45, y, zb * 0.94), Vector3(-b * 0.45, y, zb * 0.94), Vector3(-a * 0.45, y, za), colour)
	var s := wide * 0.5 * _beam_at(-0.5)
	var top := y + high * 1.225
	_quad(st, Vector3(-s * 0.7, y, -long * 0.5), Vector3(-s, top, -long * 0.5), Vector3(s, top, -long * 0.5), Vector3(s * 0.7, y, -long * 0.5), colour)
