## Organic terrain from hex data. Each hex only says what it is (terrain) and how high it stands; the ground between
## hexes is blended from a hex and its six neighbours, then shaped by noise in world space, so coasts, woods, fields
## and ridges run across hex borders and nothing repeats. A hex's centre keeps its own height and terrain, which is
## what play needs. Changing a hex only affects ground within two hexes of it: rebuild that rect.
##   var f = FlowTerrain.new(radius, seed)
##   f.setup(mh, state, heights, map_rect, level_hexes); world.add_child(f.root)
##   f.paint(...) on owner, fog or highlight changes; f.draw_lines(state) on road changes; f.refresh(...) on terrain
## Two coordinate systems: world xz, and "hex space" where the hexes are regular. warp() goes from world to hex space.
extends RefCounted

const Ribbons := preload("res://map3d/tiles/road_ribbons.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")
const Cards := preload("res://map3d/ink/cards.gd")

const SEA := -0.02
const SEA_BED := -0.075
const PAD_IN := 0.17
const PAD_OUT := 0.30
const STEP := 0.036                 # ground mesh resolution
const LOWEST := 0.04                # no dry hex lies lower than this
## terrain: pigment, farmland, woodland, rock, marsh, relief (roll height, ridge height)
const KIND := {
	"plains": [Color("#c2bd84"), 1.0, 0.03, 0.0, 0.0, 0.020, 0.0],
	"steppe": [Color("#d3c08c"), 0.25, 0.0, 0.0, 0.0, 0.028, 0.0],
	"forest": [Color("#a3a973"), 0.0, 1.0, 0.0, 0.0, 0.030, 0.0],
	"jungle": [Color("#93a06a"), 0.0, 1.0, 0.0, 0.0, 0.030, 0.0],
	"hills": [Color("#bfb17e"), 0.0, 0.16, 0.15, 0.0, 0.110, 0.0],
	"mountains": [Color("#b3a994"), 0.0, 0.05, 1.0, 0.0, 0.060, 0.34],
	"marsh": [Color("#abb08c"), 0.0, 0.05, 0.0, 1.0, 0.006, 0.0],
	"urban": [Color("#c9b795"), 0.55, 0.04, 0.0, 0.0, 0.010, 0.0],
	"sea": [Color("#a9bcbd"), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
}

var cells := {}                      # Vector2i -> [terrain, height]; missing cells are water
var r: float
var tallies := {}
var pads := {}                       # Vector2i -> [world xz, height]: level clearings, see add_pad()
var _wx := FastNoiseLite.new()
var _wy := FastNoiseLite.new()
var _roll := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()


func _init(radius: float, seed_ := 1) -> void:
	r = radius
	for n in [[_wx, 1, 1.7, 3], [_wy, 2, 1.7, 3], [_roll, 3, 2.3, 3], [_ridge, 4, 1.55, 4]]:
		var f: FastNoiseLite = n[0]
		f.seed = seed_ * 31 + int(n[1])
		f.frequency = n[2]
		f.fractal_octaves = n[3]
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED


## Most ranges are low; here and there one towers: 0 low .. 1 full height.
func _lofty(p: Vector2) -> float:
	return smoothstep(0.12, 0.42, _wy.get_noise_2dv(p * 0.13 + Vector2(17, 41)))


func _cell(p: Vector2) -> Vector2i:
	var q := (0.57735027 * p.x - p.y / 3.0) / r
	var s := 2.0 / 3.0 * p.y / r
	var rq := roundf(q)
	var rr := roundf(s)
	var rs := roundf(-q - s)
	var dq := absf(rq - q)
	var dr := absf(rr - s)
	var ds := absf(rs + q + s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	var row := int(rr)
	return Vector2i(int(rq) + (row - (row & 1)) / 2, row)


## [height, colour, farm, wood, rock, marsh, hex-space point] at a world xz.
func sample(p: Vector2) -> Array:
	# hex borders are read through a bent lens, which turns them into natural edges
	var q := warp(p)
	var c := _cell(q)
	var odd := c.y & 1
	var total := 0.0
	var h := 0.0
	var col := Vector3.ZERO
	var farm := 0.0
	var wood := 0.0
	var rock := 0.0
	var marsh := 0.0
	var roll := 0.0
	var ridge := 0.0
	var pad_w := 0.0
	var pad_h := 0.0
	var pad_top := 0.0
	var reach := 1.0 / (r * r * 3.0625)
	for o in 7:
		var n := c
		match o:
			1: n = Vector2i(c.x + 1, c.y)
			2: n = Vector2i(c.x - 1, c.y)
			3: n = Vector2i(c.x + odd, c.y - 1)
			4: n = Vector2i(c.x + odd - 1, c.y - 1)
			5: n = Vector2i(c.x + odd, c.y + 1)
			6: n = Vector2i(c.x + odd - 1, c.y + 1)
		var pad = pads.get(n)
		if pad != null:
			var pw := 1.0 - smoothstep(PAD_IN, PAD_OUT, p.distance_to(pad[0]))
			pad_w += pw
			pad_h += pw * float(pad[1])
			pad_top = maxf(pad_top, pw)
		var dx := q.x - 1.7320508 * r * (n.x + 0.5 * (n.y & 1))
		var dy := q.y - 1.5 * r * n.y
		var w := 1.0 - (dx * dx + dy * dy) * reach
		if w <= 0.0:
			continue
		w *= w
		total += w
		var e = cells.get(n)
		var k: Array = KIND["sea"]
		if e == null:
			h += SEA_BED * w
		else:
			k = KIND.get(e[0], KIND["plains"])
			h += float(e[1]) * w
		var kc: Color = k[0]
		col += Vector3(kc.r, kc.g, kc.b) * w
		farm += k[1] * w
		wood += k[2] * w
		rock += k[3] * w
		marsh += k[4] * w
		roll += k[5] * w
		ridge += k[6] * w
	var inv := 1.0 / total
	h *= inv
	if roll > 0.0:
		h += (_roll.get_noise_2dv(p) * 0.5 + 0.25) * roll * inv
	if ridge > 0.0:
		var m := ridge * inv
		var up := m * (m / 0.34) * lerpf(0.55, 1.0, _lofty(p))
		h += maxf(0.0, _ridge.get_noise_2dv(p) * 0.5 + 0.35) * up
		h += maxf(0.0, _ridge.get_noise_2dv(p * 2.4 + Vector2(9, 3))) * up * 0.45     # spurs and gullies
	if pad_w > 0.0:
		h = lerpf(h, pad_h / pad_w, minf(pad_top, 1.0))
	return [h, col * inv, farm * inv, wood * inv, rock * inv, marsh * inv, q]


# ------------------------------------------------------------------ the whole map, in chunks
## Everything below needs setup() with a MiniHex (map3d's own grid).
const CHUNK := 4.0
const LINE_TEXEL := 0.03
const LINE_REACH := 0.15             # as in ink_cells.gdshaderinc

var mh
var rect := Rect2()
var root: Node3D
var ground_mat: ShaderMaterial
var _prop_mats := {}
var _props_on := true                # trees and rocks, which the plan leaves out
var _chunks := {}                    # Vector2i -> Node3D
var _tint_tex: ImageTexture
var _id_tex: ImageTexture
var _ids := PackedByteArray()      # what _id_tex holds
var _px := PackedInt32Array()      # hex index -> its pixel in both
var _base_px := PackedInt32Array() # _id_tex without fog and clearings
var _land_px := {}                 # territory id -> its pixels
var _terr_no := {}                 # territory id -> its number in id_tex
var _region_no := {}              # region -> its number in id_tex
var _sea_px := {}                  # sea id -> its pixels
var _laid := 0                     # the regions these were laid out for
var _drawing := -1                 # the worker task that works out new roads, -1 when there is none
var _drawn := {}                   # what it made
var _draw_next = null              # line sets that came up while it was busy
var _rivers: Array = []              # polylines in world space


## heights: one per mini-hex of mh. level_hexes: indices kept level (army places, towns).
func setup(mh_, state, heights: PackedFloat32Array, map_rect: Rect2, level_hexes: Array) -> void:
	mh = mh_
	rect = map_rect
	_read_cells(state, heights)
	for i in level_hexes:
		add_pad(mh.keys[i])
	root = Node3D.new()
	root.name = "FlowTerrain"
	root.add_child(InkLook.sheet(SEA))
	ground_mat = InkLook.ground({"sea_y": SEA, "bounds": Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)})
	_prop_mats = {"oak": Cards.mat("clump"), "fir": Cards.mat("trees"), "rock": InkLook.prop({"on_map": 1.0, "body": 0.0, "by_ruler": 1.0})}
	for m in _map_mats():
		m.set_shader_parameter("cells_lo", Vector2(mh.lo))
		m.set_shader_parameter("cell_r", r)
	_rivers = _river_lines(state)
	draw_lines(state)
	paint({}, PackedByteArray(), {}, {}, {})
	build_chunks()
	draw_ridges()


## 0: the painted country, 1: the plain political map seen from afar.
func set_plan(k: float) -> void:
	for m in _map_mats():
		m.set_shader_parameter("plan", k)
	if (k < 1.0) != _props_on:
		_props_on = k < 1.0
		for node in _chunks.values():
			_show_props(node)


func _show_props(node: Node3D) -> void:
	for i in range(1, node.get_child_count()):
		node.get_child(i).visible = _props_on


func _map_mats() -> Array:
	return [ground_mat] + _prop_mats.values()


func _read_cells(state, heights: PackedFloat32Array) -> void:
	cells.clear()
	for i in mh.keys.size():
		if mh.water[i] == 0:
			var kind: String = state.TT.get(mh.tid[i], "plains")
			var y := heights[i]
			if kind == "mountains":
				y *= lerpf(0.52, 0.76, _lofty(raw_centre(mh.keys[i])))
			cells[mh.keys[i]] = [kind, maxf(y, LOWEST)]


## Terrain or heights changed: rebuild only the chunks within reach of the changed hexes.
func refresh(state, heights: PackedFloat32Array) -> void:
	var before := cells.duplicate()
	_read_cells(state, heights)
	var dirty := {}
	for k in cells:
		var old = before.get(k)
		if old == null or old[0] != cells[k][0] or absf(old[1] - cells[k][1]) > 0.001:
			var c := raw_centre(k)
			for o in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				dirty[Vector2i(((c + o * r * 3.5 - rect.position) / CHUNK).floor())] = true
	for k in pads.keys():
		add_pad(k)
	if not dirty.is_empty():
		mh.quays.clear()
		build_chunks(dirty.keys())
		draw_ridges()


func raw_centre(c: Vector2i) -> Vector2:
	return Vector2(1.7320508 * r * (c.x + 0.5 * (c.y & 1)), 1.5 * r * c.y)


## Level ground for an army or a town around hex c.
func add_pad(c: Vector2i) -> void:
	pads.erase(c)
	var at := unwarp(raw_centre(c))
	pads[c] = [at, maxf(sample(at)[0], SEA + 0.03)]


func warp(p: Vector2) -> Vector2:
	return p + Vector2(_wx.get_noise_2dv(p), _wy.get_noise_2dv(p)) * r * 1.15


## The world point that the terrain's bent lens shows at hex-space point q.
func unwarp(q: Vector2) -> Vector2:
	var p := q
	for _i in 14:                 # damped: the plain iteration can swing between two points
		p += (q - warp(p)) * 0.6
	return p


func height(p: Vector2) -> float:
	return maxf(sample(p)[0], SEA)


## The hex a point of the drawn map belongs to: the strongest hex of the strongest territory, on the drawn side of
## the shore. -1 off the grid.
func pick(p: Vector2) -> int:
	var q := warp(p)
	var wet: bool = sample(p)[0] < SEA
	var sums := {}
	var best := {}
	var near := {}
	var home := _cell(q)
	var list: Array = [home]
	list.append_array(MiniHex.neighbours(home))
	for n in list:
		var i: int = mh.index.get(n, -1)
		if i < 0 or (mh.water[i] == 1) != wet:
			continue
		var w := 1.0 - q.distance_squared_to(raw_centre(n)) / (r * r * 3.0625)
		if w <= 0.0:
			continue
		w *= w
		var t: String = mh.tid[i] if not wet else str(mh.rid[i])
		sums[t] = sums.get(t, 0.0) + w
		if w > near.get(t, 0.0):
			near[t] = w
			best[t] = i
	var top := ""
	for t in sums:
		if top == "" or sums[t] > sums[top]:
			top = t
	return best[top] if not sums.is_empty() else mh.index.get(home, -1)



## Light up the territory and the region under the pointer, and the chosen ones ("" for none).
func light(under: String, chosen: String, under_region := "", chosen_region := "") -> void:
	ground_mat.set_shader_parameter("lit", Vector2i(_terr_no.get(under, -1), _terr_no.get(chosen, -1)))
	for m in _map_mats():
		m.set_shader_parameter("lit_region", Vector2i(_region_no.get(under_region, -1), _region_no.get(chosen_region, -1)))


## What a hex can be marked as while planning. Up to 8 the hexes themselves are meant: an army's reach and ground, and the
## spot where a building would stand. From 9 on the whole territory is: white, with a white line round it and none inside.
const MARK := {"range": 1, "spot": 3, "more": 4, "maybe": 5, "cover": 6, "lit_spot": 7, "order": 8, "site": 9, "lit": 10, "picked": 11}
var _mark_tex: ImageTexture

## V6.6: how firmly land is held. Claimed and disputed land is hatched, occupied land striped, integrated land painted full.
const PATTERN := {"": 0, "claimed": 1, "integrated": 2, "occupied": 3, "disputed": 4}
var _over_tex: ImageTexture


## over: territory -> [a PATTERN, the second colour]. `lens`: the wash is a lens's colour, without patterns.
func pattern(over: Dictionary, lens: bool) -> void:
	ground_mat.set_shader_parameter("staged", true)
	ground_mat.set_shader_parameter("lens", 1.0 if lens else 0.0)
	var a := PackedInt32Array()
	a.resize(mh.size.x * mh.size.y)
	for t in over:
		_wash(a, _land_px.get(t, PackedInt32Array()), [over[t][1], PATTERN[over[t][0]] / 255.0 + 0.0005])
	var img := Image.create_from_data(mh.size.x, mh.size.y, false, Image.FORMAT_RGBA8, a.to_byte_array())
	if _over_tex == null:
		_over_tex = ImageTexture.create_from_image(img)
		ground_mat.set_shader_parameter("over_tex", _over_tex)
	else:
		_over_tex.update(img)


## marks: grid key -> a kind of MARK. The ground draws them on itself, cut as the land is.
func mark(marks: Dictionary) -> void:
	for m in _map_mats():
		m.set_shader_parameter("marking", not marks.is_empty())
	if marks.is_empty():
		return
	var px := PackedByteArray()
	px.resize(mh.size.x * mh.size.y)
	for k in marks:
		if mh.index.has(k):
			px[(k.y - mh.lo.y) * mh.size.x + k.x - mh.lo.x] = MARK[marks[k]]
	var img := Image.create_from_data(mh.size.x, mh.size.y, false, Image.FORMAT_R8, px)
	if _mark_tex == null:
		_mark_tex = ImageTexture.create_from_image(img)
		for m in _map_mats():
			m.set_shader_parameter("mark_tex", _mark_tex)
	else:
		_mark_tex.update(img)


## owner / highlight: territory id or sea name -> [Color, strength]; fog as MiniHex.fog(); clear: hex index -> true.
## Both pictures hold one pixel a hex, written here as whole numbers: red in the lowest byte, alpha in the highest.
func paint(tints: Dictionary, fog: PackedByteArray, clear: Dictionary, holding_of: Dictionary, sea_tints: Dictionary) -> void:
	_lay_out(holding_of)
	var a := PackedInt32Array()
	a.resize(mh.size.x * mh.size.y)
	for t in tints:
		_wash(a, _land_px.get(t, PackedInt32Array()), tints[t])
	for n in sea_tints:
		_wash(a, _sea_px.get(n, PackedInt32Array()), sea_tints[n])
	var b := _base_px.duplicate()
	if fog.size() == _px.size():
		for i in _px.size():
			b[_px[i]] |= fog[i] << 24
	else:
		for o in _px:
			b[o] |= 2 << 24
	for i in clear:
		if i >= 0 and i < _px.size():
			b[_px[i]] |= 4 << 24
	_ids = b.to_byte_array()
	var ia := Image.create_from_data(mh.size.x, mh.size.y, false, Image.FORMAT_RGBA8, a.to_byte_array())
	var ib := Image.create_from_data(mh.size.x, mh.size.y, false, Image.FORMAT_RGBA8, _ids)
	if _tint_tex == null:
		_tint_tex = ImageTexture.create_from_image(ia)
		_id_tex = ImageTexture.create_from_image(ib)
		for m in _map_mats():
			m.set_shader_parameter("tint_tex", _tint_tex)
			m.set_shader_parameter("id_tex", _id_tex)
	else:
		_tint_tex.update(ia)
		_id_tex.update(ib)


static func _wash(into: PackedInt32Array, pixels: PackedInt32Array, tint: Array) -> void:
	var c: Color = tint[0]
	var v := c.r8 | c.g8 << 8 | c.b8 << 16 | int(tint[1] * 255.0) << 24
	for o in pixels:
		into[o] = v


## What stays the same from one paint to the next: each hex's pixel, and its region, territory and whether it is
## water. Done again only when a territory changes hands between regions.
func _lay_out(holding_of: Dictionary) -> void:
	var sig := hash(holding_of)
	if sig == _laid and not _px.is_empty():
		return
	_laid = sig
	var w: int = mh.size.x
	_px.resize(mh.keys.size())
	_base_px = PackedInt32Array()
	_base_px.resize(w * mh.size.y)
	_land_px = {}
	_sea_px = {}
	var regions := {}
	var terrs := {}
	_terr_no = terrs
	_region_no = regions
	for i in mh.keys.size():
		var at: Vector2i = mh.keys[i] - mh.lo
		var o: int = at.y * w + at.x
		var t: String = mh.tid[i]
		var wet: bool = mh.water[i] == 1
		var reg: String = "~%d" % mh.rid[i] if wet else str(holding_of.get(t, mh.rid[i]))
		if not regions.has(reg):
			regions[reg] = regions.size() % 255
		if not terrs.has(t):
			terrs[t] = terrs.size()
		_px[i] = o
		_base_px[o] = regions[reg] | (terrs[t] & 0xFFFF) << 8 | (8 << 24 if wet else 0)
		var group: Dictionary = _sea_px if wet else _land_px
		var name_: Variant = mh.rid[i] if wet else t
		if not group.has(name_):
			group[name_] = PackedInt32Array()
		group[name_].append(o)


## New fog for a few hexes (hex index -> 0..2) without painting the whole map again.
func lift_fog(changed: Dictionary) -> void:
	if _ids.is_empty():
		return
	for i in changed:
		var at: Vector2i = mh.keys[i] - mh.lo
		var o: int = (at.y * mh.size.x + at.x) * 4 + 3
		_ids[o] = (_ids[o] & ~3) | int(changed[i])
	_id_tex.update(Image.create_from_data(mh.size.x, mh.size.y, false, Image.FORMAT_RGBA8, _ids))


# ------------------------------------------------------------------ rivers, roads, rails
## Rivers follow the hex sides they are ruled along, eased into curves and bent with the terrain.
func _river_lines(state) -> Array:
	var spot := {}
	var adj := {}
	for i in mh.keys.size():
		if mh.water[i] == 1:
			continue
		var nb: Array = MiniHex.neighbours(mh.keys[i])
		for d in 6:
			var j: int = mh.index.get(nb[d], -1)
			if j <= i or mh.water[j] == 1 or mh.tid[i] == mh.tid[j] or not state.rivers.has(Terrain.ekey(mh.tid[i], mh.tid[j])):
				continue
			var ends := []
			for s in [-1.0, 1.0]:
				var c := raw_centre(mh.keys[i]) + Vector2.from_angle(-d * PI / 3.0 + s * PI / 6.0) * r
				var key := hash(Vector2i((c * 200.0).round()))
				spot[key] = c
				ends.append(key)
			for e in 2:
				if not adj.has(ends[e]):
					adj[ends[e]] = []
				adj[ends[e]].append(ends[1 - e])
	river_ways.clear()
	return _curves(adj, spot, 1, true, river_ways)


## The drawn ways piece by piece, so that what travels on them stays on the line: two neighbouring hexes, the lower index
## first -> the points between them. Of the rivers the same between the corners they run along.
var ways := {}
var river_ways := {}


func _net_lines(state, net: Dictionary, links: Dictionary, skip: Dictionary) -> Array:
	var spot := {}
	var adj := {}
	if state.mhex == null:
		return []
	for key in links:
		if not net.has(key.x) or not net.has(key.y) or skip.has(key):
			continue
		var i: int = mh.index.get(state.mhex.keys[key.x], -1)
		var j: int = mh.index.get(state.mhex.keys[key.y], -1)
		if i < 0 or j < 0:
			continue
		for e in [[i, j], [j, i]]:
			var c: Vector2 = mh.centre[e[0]]      # no road runs dead straight: each hex pulls it a little aside
			spot[e[0]] = c + Vector2(_wx.get_noise_2dv(c * 2.6 + Vector2(5, 60)), _wy.get_noise_2dv(c * 2.6 + Vector2(70, 8))) * r * 1.5
			if not adj.has(e[0]):
				adj[e[0]] = []
			adj[e[0]].append(e[1])
	return _curves(adj, spot, 1, false, ways)


## Smooth lines through chains of spots. `bent`: the spots are on the regular grid and the lines bend with the ground;
## otherwise they are already where they are drawn, and the lines keep their own easy curves.
func _curves(adj: Dictionary, spot: Dictionary, ease: int, bent := true, pieces := {}) -> Array:
	var out: Array = []
	for chain in Ribbons._chains(adj):
		var pts: Array[Vector2] = []
		for k in chain:
			pts.append(spot[k])
		for _pass in ease:
			var next := pts.duplicate()
			for k in range(1, pts.size() - 1):
				next[k] = pts[k - 1] * 0.25 + pts[k] * 0.5 + pts[k + 1] * 0.25
			pts = next
		var line := PackedVector2Array()
		for k in pts.size() - 1:
			for n in 6:
				var p := pts[k].cubic_interpolate(pts[k + 1], pts[maxi(k - 1, 0)], pts[mini(k + 2, pts.size() - 1)], n / 6.0)
				line.append(unwarp(p) if bent else p)
		line.append(unwarp(pts[-1]) if bent else pts[-1])
		out.append(line)
		for k in chain.size() - 1:
			var piece := line.slice(k * 6, k * 6 + 7)
			if chain[k] > chain[k + 1]:
				piece.reverse()
			pieces[Vector2i(mini(chain[k], chain[k + 1]), maxi(chain[k], chain[k + 1]))] = piece
	return out


func _line_sets(state) -> Array:
	ways.clear()
	return [_rivers, _net_lines(state, state.road, state.road_links, state.rail_links), _net_lines(state, state.rail, state.rail_links, {})]


func draw_lines(state) -> void:
	_show_raster(_raster(_line_sets(state), 5), "line_tex", "seg_tex")


## The same without holding up the game: the new roads appear a few frames later.
func draw_lines_later(state) -> void:
	_draw_next = _line_sets(state)
	poll()


## Called every frame: shows lines that are ready, and starts on newer ones.
func poll() -> void:
	if _drawing >= 0 and WorkerThreadPool.is_task_completed(_drawing):
		WorkerThreadPool.wait_for_task_completion(_drawing)
		_drawing = -1
		_show_raster(_drawn["made"], "line_tex", "seg_tex")
	if _drawing < 0 and _draw_next != null:
		var sets: Array = _draw_next
		var box := {}
		_draw_next = null
		_drawn = box
		_drawing = WorkerThreadPool.add_task(func(): box["made"] = _raster(sets, 5), true, "roads")


func busy() -> bool:
	return _drawing >= 0 or _draw_next != null


## Let the worker finish before the map goes.
func close() -> void:
	_draw_next = null
	if _drawing >= 0:
		WorkerThreadPool.wait_for_task_completion(_drawing)
		_drawing = -1


## Lines for the shader: a picture that names the nearest piece of line in each of three sets, and a table of the
## pieces, from which it works out exact distances. `reach`: how many texels round a line are filled in. Also run on a worker:
## it only reads `rect`.
func _raster(sets: Array, reach: int) -> Dictionary:
	var w := int(ceil(rect.size.x / LINE_TEXEL))
	var h := int(ceil(rect.size.y / LINE_TEXEL))
	var best := PackedFloat32Array()
	var ids := PackedFloat32Array()
	var segs := PackedFloat32Array()
	best.resize(w * h * 3)
	best.fill(LINE_REACH / LINE_TEXEL + 1.0)
	ids.resize(w * h * 3)
	for ch in sets.size():
		for line in sets[ch]:
			for k in line.size() - 1:
				segs.append_array([line[k].x, line[k].y, line[k + 1].x, line[k + 1].y])
				var id := segs.size() / 4
				var a: Vector2 = (line[k] - rect.position) / LINE_TEXEL - Vector2(0.5, 0.5)
				var b: Vector2 = (line[k + 1] - rect.position) / LINE_TEXEL - Vector2(0.5, 0.5)
				var ab := b - a
				var inv := 1.0 / maxf(ab.length_squared(), 1e-6)
				for y in range(maxi(0, int(minf(a.y, b.y)) - reach), mini(h, int(maxf(a.y, b.y)) + reach + 2)):
					for x in range(maxi(0, int(minf(a.x, b.x)) - reach), mini(w, int(maxf(a.x, b.x)) + reach + 2)):
						var p := Vector2(x, y)
						var v := p.distance_to(a + ab * clampf((p - a).dot(ab) * inv, 0.0, 1.0))
						var o := (y * w + x) * 3 + ch
						if v < best[o]:
							best[o] = v
							ids[o] = id
	var rows := maxi(1, ceili(segs.size() / 4096.0))
	segs.resize(rows * 4096)
	return {"size": Vector2i(w, h), "ids": Image.create_from_data(w, h, false, Image.FORMAT_RGBF, ids.to_byte_array()),
		"segs": Image.create_from_data(1024, rows, false, Image.FORMAT_RGBAF, segs.to_byte_array())}


func _show_raster(made: Dictionary, id_name: String, seg_name: String) -> void:
	var tex := ImageTexture.create_from_image(made["ids"])
	var seg_tex := ImageTexture.create_from_image(made["segs"])
	var drawn: Vector2 = Vector2(made["size"]) * LINE_TEXEL
	for m in _map_mats():
		m.set_shader_parameter(id_name, tex)
		m.set_shader_parameter(seg_name, seg_tex)
		m.set_shader_parameter("line_rect", Vector4(rect.position.x, rect.position.y, drawn.x, drawn.y))


# ------------------------------------------------------------------ ridges
const RIDGE_STEP := 0.04
const RIDGE_BEND := 3.0              # how sharply the ground must bend to be a crest, in 1/world unit
const RIDGE_LONG := 6                # crests of at least this many pieces get the full outline

## Pen lines along the crests and gullies of the mountains: where the slope across the sharpest bend is zero.
func draw_ridges() -> void:
	var near := {}
	for k in cells:
		if cells[k][0] == "mountains":
			near[k] = true
			for nb in MiniHex.neighbours(k):
				near[nb] = true
	var w := int(rect.size.x / RIDGE_STEP) + 1
	var n := int(rect.size.y / RIDGE_STEP) + 1
	var spots := PackedInt32Array()
	for k in near:           # the points of a square grid that fall in or by a mountain hex
		var c := unwarp(raw_centre(k))
		var lo := ((c - Vector2(r, r) * 1.3 - rect.position) / RIDGE_STEP).floor()
		var hi := ((c + Vector2(r, r) * 1.3 - rect.position) / RIDGE_STEP).ceil()
		for y in range(maxi(2, int(lo.y)), mini(n - 2, int(hi.y) + 1)):
			for x in range(maxi(2, int(lo.x)), mini(w - 2, int(hi.x) + 1)):
				spots.append(y * w + x)
	var seen := {}
	var list := PackedInt32Array()
	for o in spots:
		if not seen.has(o):
			seen[o] = list.size()
			list.append(o)
	var raw := PackedFloat32Array()
	raw.resize(w * n)
	raw.fill(-1.0)
	if not list.is_empty():
		var parts: Array = []
		parts.resize(ceili(list.size() / 400.0))
		var job := WorkerThreadPool.add_group_task(func(b: int):
			var got := PackedFloat32Array()
			for i in range(b * 400, mini(list.size(), b * 400 + 400)):
				got.append(sample(rect.position + Vector2(list[i] % w, list[i] / w) * RIDGE_STEP)[0])
			parts[b] = got, parts.size(), -1, true)
		WorkerThreadPool.wait_for_group_task_completion(job)
		for i in list.size():
			raw[list[i]] = parts[i / 400][i % 400]
	# a little smoothing, or every bump is a crest
	var h := raw.duplicate()
	for o in list:
		var sum := raw[o] * 4.0
		for d in [1, -1, w, -w]:
			sum += (raw[o + d] if raw[o + d] > -1.0 else raw[o]) * 2.0
		for d in [w + 1, w - 1, -w + 1, -w - 1]:
			sum += raw[o + d] if raw[o + d] > -1.0 else raw[o]
		h[o] = sum / 16.0
	var crest := {}          # grid point -> [direction of the sharpest bend, slope along it, how sharp]
	var gully := {}
	for o in list:
		var flat := false
		for d in [1, -1, w, -w, w + 1, w - 1, -w + 1, -w - 1]:
			flat = flat or h[o + d] <= -1.0
		if flat:
			continue
		var g := Vector2(h[o + 1] - h[o - 1], h[o + w] - h[o - w]) / (2.0 * RIDGE_STEP)
		var xx := (h[o + 1] + h[o - 1] - 2.0 * h[o]) / (RIDGE_STEP * RIDGE_STEP)
		var yy := (h[o + w] + h[o - w] - 2.0 * h[o]) / (RIDGE_STEP * RIDGE_STEP)
		var xy := (h[o + w + 1] + h[o - w - 1] - h[o + w - 1] - h[o - w + 1]) / (4.0 * RIDGE_STEP * RIDGE_STEP)
		var ang := 0.5 * atan2(2.0 * xy, xx - yy)        # the direction that bends up the most; across it, down the most
		var mid := (xx + yy) * 0.5
		var dev := sqrt((xx - yy) * (xx - yy) * 0.25 + xy * xy)
		var up := Vector2.from_angle(ang)
		var down := up.orthogonal()
		crest[o] = [down, g.dot(down), dev - mid]
		gully[o] = [up, g.dot(up), mid + dev]
	var crests := _zero_lines(crest, w, RIDGE_BEND)
	var gullies := _zero_lines(gully, w, RIDGE_BEND * 1.3)
	var major := crests.filter(func(l): return l.size() > RIDGE_LONG)
	var minor := crests.filter(func(l): return l.size() <= RIDGE_LONG and l.size() > 4)
	minor.append_array(gullies.filter(func(l): return l.size() > 6))
	_show_raster(_raster([major, minor], 2), "ridge_tex", "ridge_seg_tex")
	tallies["ridges"] = major.size()
	tallies["gullies"] = minor.size()


## Chains the zero crossings of a slope field into smooth lines, square by square.
func _zero_lines(field: Dictionary, w: int, sharp: float) -> Array:
	var spot := {}           # side of a square -> where the line crosses it
	var adj := {}
	for o in field:
		var ring := [o, o + 1, o + w + 1, o + w]
		var ok := true
		var bend := 0.0
		for c in ring:
			if not field.has(c):
				ok = false
				break
			bend += field[c][2]
		if not ok or bend * 0.25 < sharp:
			continue
		var cuts: Array = []
		for s in 4:
			var a: int = ring[s]
			var b: int = ring[(s + 1) % 4]
			var va: float = field[a][1]
			var vb: float = field[b][1]
			if field[a][0].dot(field[b][0]) < 0.0:       # a direction has no sign of its own: turn b's round to match
				vb = -vb
			if (va < 0.0) == (vb < 0.0):
				continue
			var side := Vector2i(mini(a, b), maxi(a, b))
			var pa := Vector2(a % w, a / w)
			spot[side] = rect.position + pa.lerp(Vector2(b % w, b / w), va / (va - vb)) * RIDGE_STEP
			cuts.append(side)
		if cuts.size() != 2:
			continue
		for e in [[cuts[0], cuts[1]], [cuts[1], cuts[0]]]:
			if not adj.has(e[0]):
				adj[e[0]] = []
			adj[e[0]].append(e[1])
	# a side belongs to two squares at most, so every chain is a plain line or a loop
	var out: Array = []
	var used := {}
	for pass_ in 2:          # lines from their ends first, then what is left: loops
		for k in adj:
			if used.has(k) or (pass_ == 0 and adj[k].size() != 1):
				continue
			var line := PackedVector2Array()
			var at = k
			while at != null:
				used[at] = true
				line.append(spot[at])
				var next = null
				for q in adj[at]:
					if not used.has(q):
						next = q
				at = next
			for _i in 3:
				var soft := line.duplicate()
				for i in range(1, line.size() - 1):
					soft[i] = line[i - 1] * 0.25 + line[i] * 0.5 + line[i + 1] * 0.25
				line = soft
			out.append(line)
	return out


# ------------------------------------------------------------------ chunks
func build_chunks(only: Array = []) -> void:
	var t0 := Time.get_ticks_msec()
	var keys: Array = only
	var nx := int(ceil(rect.size.x / CHUNK))
	var nz := int(ceil(rect.size.y / CHUNK))
	if keys.is_empty():
		for z in nz:
			for x in nx:
				keys.append(Vector2i(x, z))
	keys = keys.filter(func(k): return k.x >= 0 and k.y >= 0 and k.x < nx and k.y < nz)
	var made: Array = []
	made.resize(keys.size())
	var job := WorkerThreadPool.add_group_task(func(n: int): made[n] = _chunk_data(keys[n]), keys.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var tris := 0
	var props := 0
	for n in keys.size():
		if _chunks.has(keys[n]):
			_chunks[keys[n]].queue_free()
		var node := Node3D.new()
		var g: Dictionary = made[n]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g["arr"], [], g["lods"], Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		tris += g["arr"][Mesh.ARRAY_INDEX].size() / 3
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = ground_mat
		node.add_child(mi)
		for kind in g["props"]:
			var list: Array = g["props"][kind]
			props += list.size()
			for far in [false, true]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.use_custom_data = true
				mm.mesh = prop_mesh(kind + ("_far" if far else ""))
				mm.instance_count = list.size()
				for i in list.size():
					mm.set_instance_transform(i, list[i][0])
					mm.set_instance_color(i, list[i][2])
					mm.set_instance_custom_data(i, list[i][1])
				var pi := MultiMeshInstance3D.new()
				pi.multimesh = mm
				if kind != "rock":
					pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				pi.material_override = _prop_mats[kind.left(3) if kind != "rock" else kind]
				if far:
					pi.visibility_range_begin = PROP_LOD
				else:
					pi.visibility_range_end = PROP_LOD
				node.add_child(pi)
		root.add_child(node)
		_chunks[keys[n]] = node
		_show_props(node)
	tallies = {"chunks": keys.size(), "ground_tris": tris, "props": props, "ms": Time.get_ticks_msec() - t0}


## Runs on a worker thread: only reads the fields.
func _chunk_data(key: Vector2i) -> Dictionary:
	var from := rect.position + Vector2(key) * CHUNK
	var span := (rect.end - from).min(Vector2(CHUNK, CHUNK))
	var land := false
	var c0 := _cell(from - Vector2(r, r) * 3.0)
	var c1 := _cell(from + span + Vector2(r, r) * 3.0)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			if cells.has(Vector2i(x, y)):
				land = true
				break
		if land:
			break
	var n := int(round(CHUNK / STEP)) / 4 * 4 if land else 32
	var step := span / n
	var w := n + 3                   # one extra row all round, for normals that agree with the next chunk
	var pv := PackedVector3Array()
	pv.resize(w * w)
	var n1 := n + 1
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	cols.resize(n1 * n1)
	uv.resize(n1 * n1)
	uv2.resize(n1 * n1)
	cu.resize(n1 * n1 * 2)
	for j in w:
		for i in w:
			var p := from + Vector2(i - 1, j - 1) * step
			var s := sample(p)
			pv[j * w + i] = Vector3(p.x, maxf(s[0], SEA), p.y)
			if i > 0 and j > 0 and i <= n1 and j <= n1:
				var a := (j - 1) * n1 + i - 1
				var c: Vector3 = s[1]
				cols[a] = Color(c.x, c.y, c.z, s[2])
				uv[a] = Vector2(s[3], s[4])
				uv2[a] = Vector2(s[0], s[5])
				cu[a * 2] = s[6].x
				cu[a * 2 + 1] = s[6].y
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	v.resize(n1 * n1)
	nrm.resize(n1 * n1)
	for j in n1:
		for i in n1:
			var o := (j + 1) * w + i + 1
			v[j * n1 + i] = pv[o]
			nrm[j * n1 + i] = Vector3((pv[o - 1].y - pv[o + 1].y) / (2.0 * step.x), 1.0, (pv[o - w].y - pv[o + w].y) / (2.0 * step.y)).normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_INDEX] = _grid_index(n, 1)
	var lods := {0.008: _grid_index(n, 2), 0.030: _grid_index(n, 4)} if land else {}
	return {"arr": arr, "lods": lods, "props": _chunk_props(Rect2(from, span)) if land else {}}


static func _grid_index(n: int, s: int) -> PackedInt32Array:
	var idx := PackedInt32Array()
	var n1 := n + 1
	for j in range(0, n, s):
		for i in range(0, n, s):
			var a := j * n1 + i
			var b := a + s
			var c := a + n1 * s
			var d := c + s
			if ((i + j) / s) & 1:
				idx.append_array([a, b, c, b, d, c])
			else:
				idx.append_array([a, b, d, a, d, c])
	return idx


const PROP_GAP := 0.066
const PROP_LOD := 7.0                # beyond this distance props use their few-triangle stand-ins

func _chunk_props(area: Rect2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var xs := {}
	var inner := rect.grow(-0.6)
	for j in range(int(floor(area.position.y / PROP_GAP)), int(ceil(area.end.y / PROP_GAP))):
		for i in range(int(floor(area.position.x / PROP_GAP)), int(ceil(area.end.x / PROP_GAP))):
			rng.seed = absi((i * 73856093) ^ (j * 19349663))     # fixed to the world, whichever chunk is built
			var p := (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * PROP_GAP
			if not area.has_point(p) or not inner.has_point(p):
				continue
			var s := sample(p)
			if s[0] < SEA + 0.012:
				continue
			var wood: float = s[3]
			var clump: float = _roll.get_noise_2dv(p * 1.6 + Vector2(40, 7))
			var chance := smoothstep(0.35, 0.65, wood + clump * 0.25) * 0.92
			if chance < 0.05:
				chance = 0.012 + (0.45 if clump > 0.36 else 0.0) * (1.0 - s[4])
			var roll := rng.randf()
			var size := rng.randf_range(1.0, 1.55)
			var kind := ""
			if roll < chance and s[4] < 0.75 and s[5] < 0.6:
				kind = "fir" if s[4] > 0.25 or (wood > 0.5 and clump < -0.12) else "oak%d" % rng.randi_range(0, 2)
				if wood < 0.35:
					size *= 0.8
			elif s[4] > 0.45 and roll > 0.93:
				kind = "rock"
			if kind == "":
				continue
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(size, size * rng.randf_range(0.9, 1.15), size))
			if not xs.has(kind):
				xs[kind] = []
			xs[kind].append([Transform3D(b, Vector3(p.x, s[0] - 0.003, p.y)), Color(s[6].x, s[6].y, 0.0, 0.0), _leaf_colour(kind, p, s, rng)])
	return xs


const GREENS := [Color("#a9b36a"), Color("#8fa05a"), Color("#bcb86c"), Color("#7f9760")]
const AUTUMN := [Color("#d99a45"), Color("#c4703a"), Color("#dfb552"), Color("#bd6440"), Color("#c9a04c")]
const BLOSSOM := [Color("#f6bdb0"), Color("#fbe6cf"), Color("#ee9f98")]
const FIRS := [Color("#6f8a68"), Color("#5f7d6a"), Color("#7f9468")]

## Woods turn together: broad stretches of country are green, autumnal or in blossom, with strays among them.
func _leaf_colour(kind: String, p: Vector2, s: Array, rng: RandomNumberGenerator) -> Color:
	var list: Array = GREENS
	if kind == "rock":
		return Color.WHITE.darkened(rng.randf() * 0.35)
	if kind == "fir":
		return FIRS[rng.randi() % FIRS.size()].lerp(Color("#eef1f2"), smoothstep(0.42, 0.60, s[0]) * 0.8)
	var season := _wx.get_noise_2dv(p * 0.16 + Vector2(31, 5)) + rng.randf_range(-0.16, 0.16)
	if season > 0.16:
		list = AUTUMN
	elif season < -0.30 and float(s[3]) < 0.75:
		list = BLOSSOM
	return list[rng.randi() % list.size()]


# ------------------------------------------------------------------ props
static var _meshes := {}


static func prop_mesh(kind: String) -> ArrayMesh:
	var name := kind
	if _meshes.has(name):
		return _meshes[name]
	var far := kind.ends_with("_far")
	kind = kind.trim_suffix("_far")
	if kind == "rock":
		var g := _Blobs.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		g.blob(Vector3(0, 0.006, 0), Vector3(0.026, 0.020, 0.020), Color("#8f8d8a"), Color("#c9c6c0"), 0.35, 5, rng)
		_meshes[name] = g.mesh()
	elif kind == "fir":
		_meshes[name] = Cards.mesh([[Vector3.ZERO, 0.036, 0.074, Cards.cell(3), 0.5, 0.0]])
	else:      # a trunk, and clumps of leaves about it
		var list: Array = [[Vector3.ZERO, 0.022, 0.05, Rect2(0.13, 0.32, 0.24, 0.17), 1.0, 0.0]]
		for i in (3 if far else 7):
			var a := i * 2.399
			var out := 0.0 if i == 0 else 0.021
			var y := 0.030 + (0.026 if i == 0 else 0.018 * absf(sin(i * 1.7)))
			list.append([Vector3(cos(a) * out, y, sin(a) * out), 0.030 if far else 0.024, 0.052 if far else 0.042, Cards.cell(i % 4), 1.0 if y < 0.04 else 0.0, -0.02])
		_meshes[name] = Cards.mesh(list)
	return _meshes[name]


class _Blobs:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	func blob(at: Vector3, size: Vector3, low: Color, high: Color, rough: float, seg: int, rng: RandomNumberGenerator) -> void:
		var rows := seg - 2
		var first := v.size()
		var noise := FastNoiseLite.new()
		noise.seed = rng.randi()
		noise.frequency = 1.1
		for j in rows + 1:
			var th := PI * j / rows
			for i in seg:
				var ph := TAU * (i + 0.5 * (j & 1)) / seg
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				var k := 1.0 + noise.get_noise_3dv(d * 1.3) * rough * 2.0
				v.append(at + d * size * k)
				n.append((d / size).normalized())
				c.append(low.lerp(high, clampf(d.y * 0.6 + 0.5, 0.0, 1.0)))
		for j in rows:
			for i in seg:
				var a := first + j * seg + i
				var b := first + j * seg + (i + 1) % seg
				var e := a + seg
				var f := b + seg
				if j & 1:
					idx.append_array([a, b, f, a, f, e])
				else:
					idx.append_array([a, b, e, b, f, e])

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
