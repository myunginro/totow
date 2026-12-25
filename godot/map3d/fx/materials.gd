## Ready-made materials for the field-manual look. Load with preload("res://map3d/fx/materials.gd").
## Materials share one noise texture; prop() materials are cached, so ask for them freely.
extends RefCounted

const TILE := preload("res://map3d/fx/tile.gdshader")
const WATER := preload("res://map3d/fx/water.gdshader")
const PROP := preload("res://map3d/fx/prop.gdshader")
const PAPER := preload("res://map3d/fx/paper.gdshader")
const INK := preload("res://map3d/fx/ink.gdshader")

static var _grain: ImageTexture
static var _cache := {}
static var _edge := {}


## The map rect for the parchment edge: om.origin, Vector2(om.nx, om.nz) * om.step. Call it before making
## materials; materials already made by prop() are updated too.
static func set_map_rect(origin: Vector2, size: Vector2) -> void:
	_edge = {"map_origin": origin, "map_size": size}
	for m in _cache.values():
		for k in _edge:
			m.set_shader_parameter(k, _edge[k])


## For unshaded line meshes (Tiles.border_mesh, roads): vertex colours, faded at the sheet's edge.
static func ink() -> ShaderMaterial:
	return _make(INK, {})


## The bare paper out to the horizon: add one to the world. It sits just under the sea.
static func paper_sheet(y: float = -0.075) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	var mi := MeshInstance3D.new()
	mi.name = "PaperSheet"
	mi.mesh = plane
	mi.material_override = _make(PAPER, {})
	var c: Vector2 = _edge.get("map_origin", Vector2.ZERO) + _edge.get("map_size", Vector2.ZERO) * 0.5
	mi.position = Vector3(c.x, y, c.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Seamless noise: r = fine paper grain, g = broad watercolour blots.
static func grain() -> ImageTexture:
	if _grain == null:
		var fine := _noise(11, 0.085, 3)
		var broad := _noise(23, 0.022, 3)
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				img.set_pixel(x, y, Color(fine.get_pixel(x, y).r, broad.get_pixel(x, y).r, 0.5))
		img.generate_mipmaps()
		_grain = ImageTexture.create_from_image(img)
	return _grain


static func _noise(seed_: int, freq: float, octaves: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = octaves
	return n.get_seamless_image(256, 256)


static func _make(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("grain_tex", grain())
	for k in _edge:
		m.set_shader_parameter(k, _edge[k])
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## For MultiMesh terrain tiles (use_colors on with white, custom = Color(fog / 2, tint.r, tint.g, tint.b)).
static func tile(params: Dictionary = {}) -> ShaderMaterial:
	return _make(TILE, params)


## Pass {"fog_mode": 0} for a plain plane with no fog of war (the default, 1, reads INSTANCE_CUSTOM).
static func water(params: Dictionary = {}) -> ShaderMaterial:
	return _make(WATER, params)


## A prop or structure material. Mesh vertex colours (and MultiMesh instance colours) multiply `color`.
## Defaults to fog_mode 3 (fog_value = 1, in sight); MultiMesh props with per-instance fog pass {"fog_mode": 1}.
static func prop(color: Color = Color.WHITE, params: Dictionary = {}) -> ShaderMaterial:
	var key := str(color) + str(params)
	if not _cache.has(key):
		var p := {"albedo": color, "fog_mode": 3}
		p.merge(params, true)
		_cache[key] = _make(PROP, p)
	return _cache[key]


## Re-dress every StandardMaterial3D under `node` with the prop shader, keeping its colour and texture.
static func convert_props(node: Node, params: Dictionary = {}) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			if src is BaseMaterial3D:
				var p := params.duplicate()
				if src.albedo_texture != null:
					p["albedo_tex"] = src.albedo_texture
				mi.set_surface_override_material(i, prop(src.albedo_color, p))
			elif src == null:
				mi.set_surface_override_material(i, prop(Color.WHITE, params))
	for c in node.get_children():
		convert_props(c, params)


## Coast-distance texture for water.gdshader. `land` is a callable (Vector2 xz) -> bool.
## Returns the shader parameters: merge them into water() params.
static func shore_texture(land: Callable, origin: Vector2, size: Vector2, texel: float = 0.08, reach: float = 1.5) -> Dictionary:
	var w := clampi(int(ceil(size.x / texel)), 2, 1024)
	var h := clampi(int(ceil(size.y / texel)), 2, 1024)
	var sx := size.x / w
	var sy := size.y / h
	var d := PackedFloat32Array()
	d.resize(w * h)
	for y in h:
		for x in w:
			d[y * w + x] = 0.0 if land.call(origin + Vector2((x + 0.5) * sx, (y + 0.5) * sy)) else 1e6
	# two-pass chamfer distance
	for pass_ in 2:
		var s := 1 if pass_ == 0 else -1
		for yy in h:
			var y := yy if s > 0 else h - 1 - yy
			for xx in w:
				var x := xx if s > 0 else w - 1 - xx
				var i := y * w + x
				var v := d[i]
				var px := x - s
				var py := y - s
				if px >= 0 and px < w:
					v = minf(v, d[y * w + px] + sx)
				if py >= 0 and py < h:
					v = minf(v, d[py * w + x] + sy)
					if px >= 0 and px < w:
						v = minf(v, d[py * w + px] + Vector2(sx, sy).length())
					var qx := x + s
					if qx >= 0 and qx < w:
						v = minf(v, d[py * w + qx] + Vector2(sx, sy).length())
				d[i] = v
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var v := clampf(d[y * w + x] / reach, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return {"shore_tex": ImageTexture.create_from_image(img), "shore_origin": origin, "shore_size": size, "shore_range": reach}
