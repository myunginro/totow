## Knock the white box out from behind paintings that have no transparency: flood in from the edges over near-white,
## with a soft rim.   godot --headless --path . -s tools/cut_alpha.gd -- res://art/fm/units
extends SceneTree


func _process(_d: float) -> bool:
	for dir in OS.get_cmdline_user_args():
		var done := 0
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".png"):
				done += int(_cut(ProjectSettings.globalize_path(dir.path_join(file))))
		print(dir, ": cut ", done)
	return true


func _cut(path: String) -> bool:
	var img := Image.load_from_file(path)
	if img.detect_alpha() != Image.ALPHA_NONE:
		return false
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var seen := {}
	var front: Array[Vector2i] = []
	for x in w:
		front.append(Vector2i(x, 0))
		front.append(Vector2i(x, h - 1))
	for y in h:
		front.append(Vector2i(0, y))
		front.append(Vector2i(w - 1, y))
	while not front.is_empty():
		var p: Vector2i = front.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen.has(p):
			continue
		var c := img.get_pixelv(p)
		var pale := minf(c.r, minf(c.g, c.b))
		if pale < 0.86:
			continue
		seen[p] = true
		img.set_pixelv(p, Color(c.r, c.g, c.b, clampf((0.95 - pale) / 0.09, 0.0, 1.0)))
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			front.append(p + d)
	img.save_png(path)
	return true
