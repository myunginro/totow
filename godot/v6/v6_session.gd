class_name V6Session
extends RefCounted

const LAST_CHECKPOINT := 6
const SAVE_PATH := "user://v6-session.json"
const PROJECTS := {
	"industry": [3.6, 1.0, 2], "retrofit": [2.3, 0.65, 2],
	"extract": [2.3, 1.0, 1], "link": [2.6, 1.0, 1],
	"warehouse": [2.2, 1.0, 1], "repair": [2.0, 1.0, 1],
	"office": [2.6, 0.9, 1], "research": [2.4, 0.0, 2],
}
var world: Dictionary
var designs: Array
var economy: Dictionary
var jobs := []
var orders := [[], [], [], []]
var offers := [[], [], [], []]
var retained := [-1, -1, -1, -1]
var work := []
var history := []
var log := []
var notices := []
var actor := 0
var checkpoint := 0
var humans: int
var done := false


func _init(opening: Dictionary, human_seats := 1) -> void:
	world = opening
	humans = human_seats
	if world.is_empty():
		return
	designs = V6Content.designs()
	world["contracts"] = []
	world["proposals"] = []
	world["transit"] = []
	world["transit_fee"] = 0.12
	for formation_index in world.formations.size():
		# The exported station order is the live formation order at opening.
		world.formations[formation_index]["station"] = formation_index
	_advance()


func quote(seat: int, command: Dictionary, preview := false) -> Dictionary:
	var kind: String = command.get("kind", "")
	var design := int(command.get("design", -1))
	var site_id := int(command.get("site", -1))
	if not PROJECTS.has(kind) or design < -1 or design >= designs.size():
		return {}
	var item: String = command.get("item", "")
	var known: bool = design in world.nations[seat].known
	var temporary: bool = design in offers[seat] and not known
	var accelerated: bool = kind == "research" and command.get("accelerated", false)
	if kind == "research":
		if design < 0 or known or (accelerated and not temporary):
			return {}
	elif not _legal_site(seat, kind, site_id, design, item):
		return {}
	elif design >= 0 and not (known or temporary or preview):
		return {}
	var base: Array = PROJECTS[kind]
	var cost: float = base[0]
	var cash: float = base[1]
	var duration: int = base[2]
	if accelerated:
		cash += 0.5
		duration = 1
	if design >= 0 and kind not in ["industry", "retrofit", "research"]:
		cost *= 1.58
		cash *= 1.5
		duration = 2
	if temporary and kind != "research":
		cost *= designs[design].specialist.temporary_project_fee
		cash *= designs[design].specialist.cash_multiplier
	return {"work": cost / duration, "cash": cash, "duration": duration,
		"temporary": temporary and (kind != "research" or accelerated)}


func _legal_site(seat: int, kind: String, site_id: int, design: int, item: String) -> bool:
	if site_id < 0 or site_id >= world.sites.size():
		return false
	var site: Dictionary = world.sites[site_id]
	if site.owner != seat or not V6Economy.active(site):
		return false
	if kind != "repair" and V6Economy.condition(site) < 0.2:
		return false
	var bulk := design >= 0
	if bulk:
		var card: Dictionary = designs[design]
		if card.kind != kind and not (card.kind == "industry" and kind == "retrofit"):
			return false
		if not card.item.is_empty() and item != card.item:
			return false
	elif kind in ["industry", "retrofit"] and item != "standard":
		return false
	match kind:
		"industry":
			return site.factories < 3 and site.pending == 0
		"retrofit":
			return site.pending == 0 and not _old_recipe(site, item).is_empty()
		"extract":
			return item in V6Content.GOODS and (site.extraction[item] <= 0.4 + V6Routes.EPS if bulk else site.extraction[item] < 0.99)
		"link":
			if site.link + (2 if bulk else 1) > 2:
				return false
			for edge: Dictionary in world.edges:
				if (edge.a == site_id or edge.b == site_id) and (not bulk or (edge.kind == "sea") == (design == 11)):
					return true
		"warehouse":
			return site.warehouse + (2 if bulk else 1) <= 2
		"office":
			return site.link > 0 and site.get("office", 0) + (2 if bulk else 1) <= 2
		"repair":
			return site.damage > 0.01
	return false


func _old_recipe(site: Dictionary, replacement: String) -> String:
	var choices: Dictionary = site.recipes.duplicate()
	var standard: float = site.factories
	for count: float in choices.values():
		standard -= count
	choices["standard"] = choices.get("standard", 0) + standard
	var names: Array = choices.keys()
	names.sort()
	var best := ""
	var maximum := -1.0
	for recipe: String in names:
		if recipe == replacement or choices[recipe] <= 0:
			continue
		var pressure := 0.0
		for good: String in V6Content.GOODS:
			pressure += economy.nations[int(site.owner)].short[good] * world.recipes[recipe][good]
		if pressure > maximum:
			best = recipe
			maximum = pressure
	return best


func submit(input: Dictionary) -> String:
	var command := _normalize(input)
	if command.is_empty():
		return "Malformed order."
	var failure := _validate(command)
	if not failure.is_empty():
		notices.append("Rejected seat %d • %s" % [actor + 1, failure])
		return failure
	log.append(command.duplicate(true))
	if command.kind == "undo":
		orders[actor].pop_back()
	elif command.kind == "seal":
		actor += 1
		if actor == world.nations.size():
			_resolve_orders()
			_advance()
	else:
		orders[actor].append(command.duplicate(true))
	return ""


func _normalize(input: Dictionary) -> Dictionary:
	var kind: Variant = input.get("kind")
	if not kind is String:
		return {}
	var fields := []
	match kind:
		"undo", "seal": pass
		"research", "retain": fields = ["design"]
		"propose", "offer_transit": fields = ["buyer", "duration"]
		"accept": fields = ["id"]
		"move": fields = ["unit", "site"]
		_:
			if not PROJECTS.has(kind):
				return {}
			fields = ["site"]
			if input.has("design"):
				fields.append("design")
	var command := {"kind": kind}
	for field: String in fields:
		var value: Variant = input.get(field)
		if not (value is int or value is float) or not is_finite(value) or absf(value) > 1000000 or float(value) != floorf(value):
			return {}
		command[field] = int(value)
	for field: String in ["quantity", "price"]:
		if kind == "propose":
			var value: Variant = input.get(field)
			if not (value is int or value is float) or not is_finite(value):
				return {}
			command[field] = float(value)
	for field: String in ["item", "good"]:
		if input.has(field):
			if not input[field] is String:
				return {}
			command[field] = input[field]
	if input.has("accelerated"):
		if not input.accelerated is bool:
			return {}
		command.accelerated = input.accelerated
	return command


func _validate(command: Dictionary) -> String:
	if done:
		return "The exercise has ended."
	var kind: String = command.get("kind", "")
	if kind == "seal":
		return ""
	var pending: Array = orders[actor]
	if kind == "undo":
		return "There are no orders to remove." if pending.is_empty() else ""
	if kind == "retain":
		var design := int(command.get("design", -1))
		if design not in offers[actor] or design == retained[actor]:
			return "Only a new opportunity can be retained."
		for previous: Dictionary in pending:
			if previous.kind == "retain" or previous.get("design", -1) == design:
				return "Retention requires one unused opportunity."
		return ""
	if kind == "propose":
		var buyer := int(command.get("buyer", -1))
		var quantity := float(command.get("quantity", 0))
		var price := float(command.get("price", 0))
		var duration := int(command.get("duration", 0))
		if buyer < 0 or buyer >= world.nations.size() or buyer == actor or command.get("good") not in V6Content.GOODS:
			return "Select another nation and a material."
		if not is_finite(quantity) or not is_finite(price) or quantity <= 0 or quantity > 1.5 or price < 0.1 or price > 3 or duration < 1 or duration > 6:
			return "Terms exceed the trial delivery range."
		var offices := 0
		for site: Dictionary in world.sites:
			if site.owner == actor and V6Economy.active(site):
				offices += int(site.office)
		var outgoing := pending.filter(func(order: Dictionary) -> bool: return order.kind == "propose")
		if outgoing.size() >= 1 + mini(2, offices):
			return "All delivery proposal slots are planned."
		if outgoing.any(func(order: Dictionary) -> bool: return order.buyer == buyer and order.good == command.good):
			return "A proposal for this buyer and material is already planned."
		return ""
	if kind == "offer_transit":
		var partner: int = command.buyer
		if partner < 0 or partner >= world.nations.size() or partner == actor or command.duration < 1 or command.duration > 6:
			return "Select another nation and a duration from one to six checkpoints."
		if pending.any(func(order: Dictionary) -> bool: return order.kind == "offer_transit"):
			return "One transit proposal per checkpoint."
		return ""
	if kind == "accept":
		for term: Dictionary in world.proposals:
			if term.id == command.get("id") and term.buyer == actor:
				if not pending.any(func(order: Dictionary) -> bool: return order.kind == "accept" and order.id == term.id):
					return ""
		return "No matching offer awaiting this nation's consent."
	if kind == "move":
		return _validate_move(command)
	var q := quote(actor, command)
	if q.is_empty():
		return "The project is unavailable at this site or requires specialist access."
	if checkpoint + q.duration > LAST_CHECKPOINT:
		return "There is too little time to complete this project."
	var available: float = work[actor]
	var cash: float = world.nations[actor].gold
	var slots := 0
	for job: Dictionary in jobs:
		if job.owner == actor and _same_project(job.command, command):
			return "This work is already underway."
	for previous: Dictionary in pending:
		if _same_project(previous, command):
			return "This project is already planned."
		if previous.kind == "retain" and previous.design == command.get("design", -1) and q.temporary:
			return "That opportunity has been set aside."
		var cost := quote(actor, previous)
		if not cost.is_empty():
			if cost.temporary and q.temporary and previous.design == command.design:
				return "A temporary opportunity can be used once."
			slots += 1
			available -= cost.work
			cash -= cost.cash
		elif previous.kind == "move":
			available -= 1.0
			cash -= 0.2
	if slots >= 2:
		return "Both national project slots are planned."
	if available + V6Routes.EPS < q.work or cash + V6Routes.EPS < q.cash:
		return "Insufficient work or cash this checkpoint."
	return ""


func _same_project(a: Dictionary, b: Dictionary) -> bool:
	if not PROJECTS.has(a.kind) or not PROJECTS.has(b.kind):
		return false
	if a.kind == "research" and b.kind == "research":
		return true
	var a_kind: String = "industry" if a.kind == "retrofit" else a.kind
	var b_kind: String = "industry" if b.kind == "retrofit" else b.kind
	return a_kind == b_kind and a.get("site") == b.get("site")


func _validate_move(command: Dictionary) -> String:
	var unit := int(command.get("unit", -1))
	var target := int(command.get("site", -1))
	if unit < 0 or unit >= world.formations.size() or target < 0 or target >= world.sites.size():
		return "Unknown formation or site."
	var formation: Dictionary = world.formations[unit]
	if formation.owner != actor or world.sites[target].owner != actor or not V6Economy.active(world.sites[target]):
		return "Redeployment requires a friendly active destination."
	var station: Array = world.stations[int(formation.station)]
	var group: Dictionary = economy.groups.get(economy.keys.get(int(formation.site), -1), {})
	if group.get("readiness", 0.0) < 0.35:
		return "The formation lacks fuel to redeploy."
	var connected := false
	for edge: Dictionary in world.edges:
		if V6Routes.pair(int(edge.a), int(edge.b)) == V6Routes.pair(int(formation.site), target):
			connected = (edge.kind == "sea") == (station[1] == "sea")
	if not connected:
		return "Choose an adjacent site on a compatible route."
	var available: float = work[actor]
	var cash: float = world.nations[actor].gold
	for order: Dictionary in orders[actor]:
		if order.kind == "move":
			if order.unit == unit:
				return "The formation already has an order."
			available -= 1.0
			cash -= 0.2
		var cost := quote(actor, order)
		if not cost.is_empty():
			available -= cost.work
			cash -= cost.cash
	return "" if available >= 1.0 and cash >= 0.2 else "Insufficient work or cash to redeploy."


func _resolve_orders() -> void:
	notices.clear()
	var next_proposals := []
	var carry := [-1, -1, -1, -1]
	for seat in orders.size():
		for command: Dictionary in orders[seat]:
			match command.kind:
				"retain":
					carry[seat] = int(command.design)
				"move":
					world.nations[seat].gold -= 0.2
					var unit: Dictionary = world.formations[int(command.unit)]
					unit.site = int(command.site)
					world.stations[int(unit.station)][0] = unit.site
				"propose", "offer_transit":
					var term := command.duplicate()
					term.id = (checkpoint - 1) * 16 + seat * 4 + next_proposals.filter(func(p: Dictionary) -> bool: return p.seller == seat).size()
					term.seller = seat
					term.type = "transit" if command.kind == "offer_transit" else "delivery"
					term.erase("kind")
					next_proposals.append(term)
				"accept":
					for term: Dictionary in world.proposals:
						if term.id == command.id:
							var contract := term.duplicate()
							contract.start = checkpoint + 1
							contract.end = checkpoint + int(term.duration)
							if term.type == "transit":
								contract.a = term.seller
								contract.b = term.buyer
								world.transit.append(contract)
							else:
								world.contracts.append(contract)
				_:
					var q := quote(seat, command)
					world.nations[seat].gold -= q.cash
					jobs.append({"owner": seat, "command": command, "work": q.work, "remaining": q.duration - 1})
		orders[seat].clear()
	world.proposals = next_proposals
	retained = carry


func _advance() -> void:
	checkpoint += 1
	actor = 0
	V6Economy.settle(world)
	for job: Dictionary in jobs.duplicate():
		if job.remaining == 0:
			_complete(job)
	economy = V6Economy.new(world, checkpoint).resolve()
	for g: Dictionary in economy.groups.values():
		# The previous checkpoint's flow report must remain stable.
		g.sites = g.sites.map(func(site: Dictionary) -> int: return int(site.id))
	history.append({"power": economy.nations.map(func(n: Dictionary) -> float: return n.power),
		"trade": economy.totals.trade})
	work = economy.nations.map(func(n: Dictionary) -> float: return n.capacity)
	for job: Dictionary in jobs:
		var seat: int = job.owner
		if work[seat] + V6Routes.EPS >= job.work:
			work[seat] -= job.work
			job.remaining -= 1
	done = checkpoint >= LAST_CHECKPOINT
	if not done:
		for seat in orders.size():
			_refresh_offers(seat)


func _complete(job: Dictionary) -> void:
	var c: Dictionary = job.command
	jobs.erase(job)
	if c.kind == "research":
		world.nations[job.owner].known.append(int(c.design))
	else:
		var site: Dictionary = world.sites[int(c.site)]
		var steps := 2 if c.get("design", -1) >= 0 else 1
		match c.kind:
			"industry":
				site.factories += 1
				site.recipes[c.item] = site.recipes.get(c.item, 0) + 1
			"retrofit":
				var old := _old_recipe(site, c.item)
				if not old.is_empty():
					if site.recipes.get(old, 0) > 0:
						site.recipes[old] -= 1
					site.recipes[c.item] = site.recipes.get(c.item, 0) + 1
			"extract":
				site.extraction[c.item] = minf(1.0, site.extraction[c.item] + 0.3 * steps)
			"link", "warehouse", "office":
				site[c.kind] = site.get(c.kind, 0) + steps
			"repair":
				site.damage = maxf(0.0, site.damage - 0.45)
	notices.append("Seat %d completed %s." % [job.owner + 1, label_for(c)])


func _refresh_offers(seat: int) -> void:
	var old: int = retained[seat]
	var chosen := []
	var eligible := []
	for design: Dictionary in designs:
		var id := int(design.id)
		if id in world.nations[seat].known or jobs.any(func(job: Dictionary) -> bool:
			return job.owner == seat and job.command.kind == "research" and job.command.design == id):
			continue
		for site: Dictionary in world.sites:
			if _legal_site(seat, design.kind, int(site.id), id, design.item) or (design.kind == "industry" and _legal_site(seat, "retrofit", int(site.id), id, design.item)):
				eligible.append(id)
				break
	if old in eligible:
		chosen.append(old)
		eligible.erase(old)
	if checkpoint >= 2 and (checkpoint - 2) % 3 == 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(world.seed) * 1000 + checkpoint * 10 + seat
		while chosen.size() < 2 and not eligible.is_empty():
			chosen.append(eligible.pop_at(rng.randi_range(0, eligible.size() - 1)))
	offers[seat] = chosen


func site_commands(seat: int, id: int) -> Array:
	var commands := []
	for kind: String in ["industry", "link", "warehouse", "repair", "office"]:
		var command := {"kind": kind, "site": id, "item": "standard" if kind == "industry" else ""}
		if not quote(seat, command).is_empty():
			commands.append(command)
	for good: String in V6Content.GOODS:
		var command := {"kind": "extract", "site": id, "item": good}
		if not quote(seat, command).is_empty():
			commands.append(command)
	for design: Dictionary in designs:
		var types: Array = ["industry", "retrofit"] if design.kind == "industry" else [design.kind]
		for kind: String in types:
			var command := {"kind": kind, "site": id, "item": design.item, "design": int(design.id)}
			if not quote(seat, command).is_empty():
				commands.append(command)
	return commands


func label_for(command: Dictionary) -> String:
	var kind: String = command.kind
	if kind in ["propose", "offer_transit", "accept"]:
		return {"propose": "Propose delivery", "offer_transit": "Offer transit", "accept": "Accept agreement"}[kind]
	if kind == "move":
		return "Redeploy to site %d" % command.site
	var design: int = int(command.get("design", -1))
	var design_name: String = "" if design < 0 else designs[design].name
	if kind == "research":
		return ("Accelerate " if command.get("accelerated", false) else "Research ") + design_name
	if kind == "retain":
		return "Retain " + design_name
	var name: String = design_name if design >= 0 else {
		"industry": "Standard plant", "warehouse": "Build warehouse", "link": "Improve transport",
		"repair": "Repair site", "office": "Build market office", "extract": "Expand " + command.get("item", ""),
	}.get(kind, kind.capitalize())
	return ("Retrofit to " if kind == "retrofit" else "") + name


func run_cpus() -> void:
	while not done and actor >= humans:
		var seat := actor
		var best := {}
		var score := 0.0
		for site: Dictionary in world.sites:
			if site.owner != seat:
				continue
			for command: Dictionary in site_commands(seat, int(site.id)):
				if command.kind not in ["extract", "industry", "repair"]:
					continue
				if not _validate(command).is_empty():
					continue
				var value := 0.0
				if command.kind == "extract":
					value = (0.25 + economy.nations[seat].short[command.item]) * site.geology[command.item]
				elif command.kind == "repair":
					value = 2.0 * site.damage
				elif command.get("design", -1) < 0:
					value = 1.0 / (1 + economy.nations[seat].short.oil + economy.nations[seat].short.ore)
				if value > score:
					best = command
					score = value
		if not best.is_empty():
			submit(best)
		for term: Dictionary in world.proposals:
			if term.buyer == seat and term.type == "delivery" and economy.nations[seat].short[term.good] > 0.15 and term.price <= 1.1:
				submit({"kind": "accept", "id": term.id})
		submit({"kind": "seal"})


func save_game(path := SAVE_PATH) -> bool:
	var pending := path + ".new"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"schema": 1, "revision": V6Content.REVISION,
		"content": V6Content.CONTENT, "scenario": world.id, "hash": world.scenario_hash,
		"humans": humans, "commands": log}, "", true, true))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return false
	return DirAccess.rename_absolute(pending, path) == OK


static func load_game(path := SAVE_PATH) -> V6Session:
	var save: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not save is Dictionary or save.get("schema") != 1 or save.get("revision") != V6Content.REVISION or save.get("content") != V6Content.CONTENT:
		return null
	if not save.get("scenario") is String or not save.get("commands") is Array or save.get("humans") not in [1.0, 4.0]:
		return null
	var opening := V6Content.opening(save.scenario)
	if opening.is_empty() or opening.scenario_hash != save.get("hash"):
		return null
	var session := V6Session.new(opening, int(save.humans))
	for command: Variant in save.commands:
		if not command is Dictionary or not command.get("kind") is String or not session.submit(command).is_empty():
			return null
	return session
