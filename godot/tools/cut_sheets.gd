## Cuts the picture sheets from context/art_out into the game: the white ground goes, each picture is taken whole (also
## where it reaches a little into the next cell) and saved on a square of its own.
##   godot --headless --path . -s tools/cut_sheets.gd                 every sheet, the newest version of each
##   godot --headless --path . -s tools/cut_sheets.gd -- icon-d-orders generals      only these
## Then open the project once (or --import), so that Godot takes the new files in.
extends SceneTree

const FROM := "res://../context/art_out/"
const PINNED := {"icon-a-counters": "icon-a-counters-v2"}      # where the newest is not the best
## sheet -> [folder, columns, rows, size, names in reading order ("" = leave out)]
const SHEETS := {
	"icon-a-counters": ["icons", 4, 4, 160, ["gold", "works", "grain", "steel", "lux", "fuel", "people", "energy", "vp", "reputation", "veil", "timer", "men", "card", "favour", "agent"]],
	"icon-b-marks": ["icons", 4, 4, 128, ["up", "down", "short", "idle", "locked", "building", "occupied", "besieged", "restless", "hungry", "cutoff", "secret"]],
	"icon-c-card-actions": ["icons", 4, 4, 192, ["levy", "muster", "expand", "develop", "voyage", "caravan", "resolve", "rite"]],
	"icon-d-orders": ["icons", 4, 4, 160, ["hold", "dig", "storm", "raze", "burn", "embark", "patrol", "escort", "raid"]],
	"icon-e-battle-numbers": ["icons", 4, 4, 160, ["strength", "move", "sight", "siege", "front", "morale", "edge", "walls", "guns", "hull", "carry", "ship"]],
	"icon-f-unit-kinds": ["icons", 4, 4, 160, ["infantry", "militia", "cavalry", "engine", "engineer", "mage", "marine", "ironclad"]],
	"icon-g-nations": ["icons", 4, 4, 160, ["war", "peace", "alliance", "trade", "pact", "embargo", "offer", "honours", "land", "dossier", "steal", "sabotage", "incite", "sweep", "broken", "debt"]],
	"icon-h-menus-map": ["icons", 4, 4, 160, ["goods", "nations", "estates", "wonders", "score", "log", "alerts", "fog", "hexgrid", "pin", "railway", "route", "kingdom", "house", "options", "upgrade"]],
	"icon-i-places": ["places", 4, 4, 256, ["Capital", "Farmland", "Pasture", "Mine", "Forest", "Plantation", "Mill Town", "Foundry", "Market Town", "Harbour", "Garrison Town", "University Town", "Cathedral Town", "Wilds", "Circle", "Rift"]],
	"buildings-1": ["buildings", 4, 4, 384, ["Granary", "Seed Drills", "Watermill", "Steam Mill", "Deep Shaft", "Sawmill", "Drying Sheds", "Counting House", "Tenements", "Stud Farm", "Barracks", "Telegraph Office", "Customs House", "Settlers Hall", "Chapel", "Blast Furnace"]],
	"buildings-2": ["buildings", 4, 4, 384, ["Botanical Garden", "Exchange", "Charcoal Kilns", "Drydock", "Proving Ground", "Steam Hammer", "Public School", "Coastal Battery", "Observatory", "Governors Palace", "Rail Junction", "Grand Terminus", "Assembly Hall", "Free Port", "Arsenal", "Botanic Archive"]],
	"generals": ["generals", 4, 4, 384, ["Cavalier", "Drillmaster", "Quartermaster", "Sapper", "Stalwart", "Pathfinder", "Marshal", "Admiral"]],
	"crest-delavresse": ["crests", 1, 1, 512, ["Delavresse"]],
	"crest-vask": ["crests", 1, 1, 512, ["Vask"]],
	"leader-delavresse": ["leaders", 1, 1, 512, ["Delavresse"]],
	"leader-vask": ["leaders", 1, 1, 512, ["Vask"]],
	"icon-j-land-deals": ["icons", 4, 4, 160, ["settlers", "city", "exchange", "plans", "fort", "spent", "keep", "fleeting", "claim", "withdraw", "border", "forgive", "spare", "reparations", "threat", "frontier"]],
	"units-common": ["units", 4, 4, 512, ["Riflemen", "Mountain Troops", "Hussars", "Dragoons", "Camel Corps", "Horse Artillery", "Siege Mortars", "Machine Gun Company", "Armoured Train", "../ships/Steam Corvette", "../ships/Torpedo Boat", "../ships/Privateer"]],
	"buildings-military": ["buildings", 4, 4, 384, ["Remount Depot", "Artillery Park", "Military Academy", "Engine Works"]],
	"estates-nations-1": ["estates", 4, 4, 320, ["Industrialists", "Great Houses", "Caravan Masters", "Shareholders", "Spire Wardens", "Holy Sisterhood", "Undying Court", "Archivists of the Great See", "Vault-Keepers", "Calculating Foundries"]],
	"estates-nations-2": ["estates", 4, 4, 320, ["Earthmover Guild", "Conductors Union", "Masquerade", "Pact-Holders", "Templar Conclave", "Speakers", "Clan Council", "Directorate", "Diet of Holds"]],
	"ui-seals": ["ui", 3, 2, 384, ["seal", "seal_spent", "seal_dear", "seal_small", "stamp", "seal_orders"]],
	"ui-controls": ["ui", 4, 4, 128, ["person", "person_none", "person_new", "person_gone", "tick_off", "tick_on", "plus", "minus", "tri_down", "tri_up", "tri_left", "tri_right", "cross", "knob", "grip", "info"]],
}

const CARDS := ["land", "court", "war", "intrigue", "law", "rite", "issue"]

## Frames, buttons and slips keep their proportions: sheet -> [scale, {name: place on the sheet}]. "wash" sheets become white
## patches whose strength is in the alpha, to be tinted in the game.
const STRIPS := {
	"ui-frame-main-v2": [0.55, {"frame_main": Rect2i()}],      # an empty rect: all that is drawn
	"ui-frame-light-v2": [0.5, {"frame_light": Rect2i(266, 38, 1004, 947)}],
	"ui-buttons": [0.6, {"plate_plain": Rect2i(29, 123, 876, 170), "plate_over": Rect2i(925, 123, 878, 170), "plate_down": Rect2i(29, 358, 876, 171),
		"plate_shut": Rect2i(925, 358, 878, 170), "plate_red": Rect2i(29, 596, 876, 170), "plate_blue": Rect2i(925, 596, 877, 172)}],
	"ui-slips": [0.5, {"slip_urgent": Rect2i(30, 44, 2100, 192), "slip_notice": Rect2i(30, 283, 2100, 172), "slip_note": Rect2i(30, 512, 2110, 175)}],
	"ui-washes-v3": [0.8, {"wash_1": Rect2i(48, 233, 375, 164), "wash_2": Rect2i(434, 240, 375, 156), "wash_3": Rect2i(826, 235, 378, 165),
		"wash_4": Rect2i(52, 551, 366, 168), "wash_5": Rect2i(438, 550, 375, 171), "wash_6": Rect2i(832, 553, 375, 179)}],
}


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var jobs: Array = SHEETS.keys().filter(func(s): return only.is_empty() or only.has(s))
	var group := WorkerThreadPool.add_group_task(func(i): _cut(jobs[i]), jobs.size(), 4)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for s in STRIPS:
		if only.is_empty() or only.has(s):
			_strips(s)
	for kind in CARDS:
		if only.is_empty() or only.has("cards"):
			_card(kind)
	quit()


## A card frame fills its file: the white round its outer line is cut away, so that it lies exactly on the card.
func _card(kind: String) -> void:
	var path := _newest("card-" + kind)
	var img := Image.load_from_file(path)
	if img == null:
		print(path, ": not there")
		return
	img.convert(Image.FORMAT_RGBA8)
	var px := img.get_data()
	_clear_ground(px, img.get_width(), img.get_height())
	var clean := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px)
	var one := img.get_region(clean.get_used_rect())
	one.resize(640, 920, Image.INTERPOLATE_LANCZOS)
	one.save_png(ProjectSettings.globalize_path("res://art/fm/ui/card_%s.png" % kind))


func _strips(sheet: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(FROM + sheet + ".png"))
	if img == null:
		print(sheet, ": not there")
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var px := img.get_data()
	var wash := sheet.contains("wash")
	if wash:
		for at in w * h:
			var pale := (px[at * 4] + px[at * 4 + 1] + px[at * 4 + 2]) / 3
			px[at * 4 + 3] = clampi((250 - pale) * 4, 0, 255)
			for i in 3:
				px[at * 4 + i] = 255
	elif img.detect_alpha() == Image.ALPHA_NONE:
		_clear_ground(px, w, h)
	else:
		_drop_haze(px)
	var clean := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)
	for name in STRIPS[sheet][1]:
		var at_: Rect2i = STRIPS[sheet][1][name]
		var one := clean.get_region(at_ if at_.has_area() else clean.get_used_rect())
		if not wash:
			one.fix_alpha_edges()
		one.resize(roundi(one.get_width() * STRIPS[sheet][0]), roundi(one.get_height() * STRIPS[sheet][0]), Image.INTERPOLATE_LANCZOS)
		one.save_png(ProjectSettings.globalize_path("res://art/fm/ui/%s.png" % name))
	print("%s: %d pieces" % [sheet, STRIPS[sheet][1].size()])


func _newest(sheet: String) -> String:
	var dir := ProjectSettings.globalize_path(FROM)
	if PINNED.has(sheet):
		return dir + PINNED[sheet] + ".png"
	for v in range(20, 1, -1):
		if FileAccess.file_exists("%s%s-v%d.png" % [dir, sheet, v]):
			return "%s%s-v%d.png" % [dir, sheet, v]
	return dir + sheet + ".png"


func _cut(sheet: String) -> void:
	var path := _newest(sheet)
	if not FileAccess.file_exists(path):
		print(sheet, ": not there")
		return
	var spec: Array = SHEETS[sheet]
	var img := Image.load_from_file(path)
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var px := img.get_data()
	if img.detect_alpha() == Image.ALPHA_NONE:
		_clear_ground(px, w, h)
	else:
		_drop_haze(px)
	# whole pictures: every patch of ink goes to the cell its middle lies in
	var cols: int = spec[1]
	var rows: int = spec[2]
	var mark := PackedInt32Array()       # pixel -> 1 + cell
	mark.resize(w * h)
	var boxes := {}
	var stack := PackedInt32Array()
	for start in w * h:
		if mark[start] != 0 or px[start * 4 + 3] < 24:
			continue
		var patch := PackedInt32Array()
		stack.push_back(start)
		mark[start] = -1
		var sx := 0
		var sy := 0
		var lo := Vector2i(w, h)
		var hi := Vector2i.ZERO
		while not stack.is_empty():
			var at := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			patch.push_back(at)
			var x := at % w
			var y := at / w
			sx += x
			sy += y
			lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
			hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var nx: int = x + d[0]
				var ny: int = y + d[1]
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var n := ny * w + nx
				if mark[n] == 0 and px[n * 4 + 3] >= 24:
					mark[n] = -1
					stack.push_back(n)
		if patch.size() < 12:            # dust
			continue
		var cell := (sy / patch.size()) * rows / h * cols + (sx / patch.size()) * cols / w
		for at in patch:
			mark[at] = 1 + cell
		var box := Rect2i(lo, hi - lo + Vector2i.ONE)
		boxes[cell] = boxes[cell].merge(box) if boxes.has(cell) else box
	var out: String = "res://art/fm/%s/" % spec[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var done := 0
	for cell in spec[4].size():
		if spec[4][cell] == "" or not boxes.has(cell):
			continue
		var b: Rect2i = boxes[cell]
		var side := int(maxi(b.size.x, b.size.y) * 1.04) + 2
		var one := Image.create(side, side, false, Image.FORMAT_RGBA8)
		var off := (Vector2i(side, side) - b.size) / 2
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				var at := y * w + x
				if mark[at] == 1 + cell:
					var q := Vector2i(x, y) - b.position + off
					one.set_pixelv(q, Color8(px[at * 4], px[at * 4 + 1], px[at * 4 + 2], px[at * 4 + 3]))
		one.fix_alpha_edges()
		one.resize(spec[3], spec[3], Image.INTERPOLATE_LANCZOS)
		if spec[0] == "icons":
			_deepen(one)
		one.save_png(ProjectSettings.globalize_path(out + spec[4][cell] + ".png"))
		done += 1
	print("%s: %d of %d from %s" % [sheet, done, spec[4].size(), path.get_file()])


## Near-white that is joined to the edge of the sheet turns clear; its last shade before the ink turns see-through.
func _clear_ground(px: PackedByteArray, w: int, h: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in w:
		stack.append_array([x, (h - 1) * w + x])
	for y in h:
		stack.append_array([y * w, y * w + w - 1])
	while not stack.is_empty():
		var at := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		if seen[at] != 0:
			continue
		seen[at] = 1
		var pale := mini(px[at * 4], mini(px[at * 4 + 1], px[at * 4 + 2]))
		if pale < 226:
			continue
		px[at * 4 + 3] = clampi((247 - pale) * 255 / 21, 0, 255)
		var x := at % w
		if x > 0: stack.push_back(at - 1)
		if x < w - 1: stack.push_back(at + 1)
		if at >= w: stack.push_back(at - w)
		if at < w * (h - 1): stack.push_back(at + w)


## Shown at 16 to 30 pixels thin ink fades to grey: darker middle tones and firmer edges hold it.
func _deepen(one: Image) -> void:
	for y in one.get_height():
		for x in one.get_width():
			var c := one.get_pixel(x, y)
			if c.a > 0.0:
				var v := c.get_luminance()
				var k := pow(maxf(v, 0.001), 0.45)              # the darker, the darker still
				one.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, pow(c.a, 0.6)))


func _drop_haze(px: PackedByteArray) -> void:
	for at in px.size() / 4:
		if px[at * 4 + 3] < 24:
			px[at * 4 + 3] = 0
