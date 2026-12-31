extends Control

const MapView := preload("res://v6/v6_map.gd")
const ROLES := ["Nation 1", "Nation 2", "Nation 3", "Nation 4"]
var session: V6Session
var root: VBoxContainer
var selected := 0
var selected_tab := 0
var overlay := 0
var banner := ""
var passing := false


func _ready() -> void:
	theme = UIKit.theme()
	UIKit.backdrop(self)
	root = VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30
	root.offset_right = -30
	root.offset_top = 23
	root.offset_bottom = -23
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	render()


func render() -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.queue_free()
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := FM.title("Twilight of the Old World  /  V6", 36)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(UIKit.button("Main menu", func(): get_tree().change_scene_to_file("res://ui/landing.tscn")))
	if session == null:
		_setup()
	elif passing:
		_handoff()
	else:
		_board(header)


func _setup() -> void:
	root.add_child(FM.title("Six-checkpoint economy exercise", 30))
	_add_text(root, "Selective corridors · M geography\nSupply formations and industry from the same network. Plan with the work your economy produces and see how your projects change the next checkpoint.")
	var scenarios := OptionButton.new()
	for name: String in V6Content.SCENARIOS.values():
		scenarios.add_item(name)
	root.add_child(scenarios)
	var seats := OptionButton.new()
	seats.add_item("One player and three CPU nations")
	seats.add_item("Four-player hotseat")
	root.add_child(seats)
	root.add_child(UIKit.button("Open scenario", func():
		var opening := V6Content.opening(V6Content.SCENARIOS.keys()[scenarios.selected])
		if opening.is_empty():
			banner = "The scenario could not be loaded."
		else:
			session = V6Session.new(opening, 1 if seats.selected == 0 else 4)
			_select_capital()
		render()))
	var resume := UIKit.button("Resume V6 exercise", func():
		session = V6Session.load_game()
		if session == null:
			banner = "The V6 save is unreadable or uses a different revision."
		else:
			_select_capital()
			passing = session.humans == 4 and not session.done
		render())
	resume.disabled = not FileAccess.file_exists(V6Session.SAVE_PATH)
	root.add_child(resume)
	_add_text(root, banner)


func _handoff() -> void:
	root.add_child(FM.title("Pass to %s" % ROLES[session.actor], 34))
	_add_text(root, "Checkpoint %d. Open your planning view when you have the screen." % session.checkpoint)
	root.add_child(UIKit.button("Open planning view", func():
		passing = false
		render()))


func _board(header: HBoxContainer) -> void:
	header.add_child(UIKit.button("Save exercise", func():
		banner = "Exercise saved." if session.save_game() else "The exercise could not be saved."
		render()))
	var nation: Dictionary = session.world.nations[session.actor]
	var status := "Exercise complete" if session.done else "%s   ·   Checkpoint %d of %d   ·   %.2f cash   %.2f work" % [
		_nation_name(session.actor), session.checkpoint, V6Session.LAST_CHECKPOINT, nation.gold, session.work[session.actor]]
	root.add_child(FM.title(status, 27))
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	root.add_child(split)
	var map_panel := VBoxContainer.new()
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(map_panel)
	var controls := HBoxContainer.new()
	map_panel.add_child(controls)
	var modes := OptionButton.new()
	modes.add_item("Territory and routes")
	modes.add_item("Route utilization")
	modes.select(overlay)
	modes.item_selected.connect(func(index: int):
		overlay = index
		render())
	controls.add_child(modes)
	var legend := FM.italic("Gateway ring  ·  Formation square", 17)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(legend)
	var map := MapView.new()
	map.world = session.world
	map.result = session.economy
	map.selection = selected
	map.overlay = overlay
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size.y = 270
	map.picked.connect(func(id: int):
		selected = id
		selected_tab = 0
		render())
	map_panel.add_child(map)
	var ledger := HBoxContainer.new()
	map_panel.add_child(ledger)
	for i in session.world.nations.size():
		var n: Dictionary = session.economy.nations[i]
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ledger.add_child(column)
		var label := _add_text(column, _nation_name(i))
		label.add_theme_color_override("font_color", MapView.COLORS[i].darkened(0.55))
		var indicators := HBoxContainer.new()
		column.add_child(indicators)
		_indicator(indicators, "grain", "%.0f%%" % (100 * n.food), "Civilian food supplied")
		_indicator(indicators, "works", "%.2f" % n.power, "Powered industrial capacity")
		_add_text(column, "Shortages  %s\nImports  %s" % [_goods(n.short), _goods(n.imports)])
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 500
	split.add_child(frame)
	var aside := VBoxContainer.new()
	frame.add_child(aside)
	var tabs := OptionButton.new()
	for name: String in ["Site and construction", "Specialists", "Delivery agreements", "Plan and formations", "Developer inspector"]:
		tabs.add_item(name)
	tabs.select(selected_tab)
	tabs.item_selected.connect(func(index: int):
		selected_tab = index
		render())
	aside.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aside.add_child(scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(details)
	match selected_tab:
		0: _site(details)
		1: _development(details)
		2: _agreements(details)
		3: _plan(details)
		4: _trace(details)
	var footer := HBoxContainer.new()
	root.add_child(footer)
	var feedback := _add_text(footer, banner if not banner.is_empty() else "   ".join(session.notices.slice(0, 2)))
	feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not session.done:
		footer.add_child(UIKit.button("Undo last order", func(): _send({"kind": "undo"})))
		footer.add_child(UIKit.button("Seal orders", func():
			session.submit({"kind": "seal"})
			session.run_cpus()
			banner = ""
			passing = session.humans == 4 and not session.done
			_select_capital()
			render()))


func _site(box: VBoxContainer) -> void:
	var site: Dictionary = session.world.sites[selected]
	_add_text(box, "Site %d   ·   %s" % [selected, _nation_name(int(site.owner))])
	_add_text(box, "Population %.2f  ·  Condition %.0f%%  ·  Link level %d\nPlants %d  ·  Warehouse level %d" % [
		site.population, V6Economy.condition(site) * 100, site.link, site.factories, site.warehouse])
	_add_text(box, "Deposits  %s\nLocal stocks  %s" % [_goods(site.geology), _goods(site.stock)])
	if not site.recipes.is_empty():
		var installed := PackedStringArray()
		for recipe: String in site.recipes:
			if site.recipes[recipe] > 0:
				installed.append("%s ×%d" % [recipe.capitalize(), site.recipes[recipe]])
		_add_text(box, "Installed recipes  " + ", ".join(installed))
	var g: Dictionary = session.economy.groups.get(session.economy.keys.get(selected, -1), {})
	if not g.is_empty():
		_add_text(box, "Supply area %d  ·  %d sites\nProduced  %s\nDelivered to demand  %s\nConsumed  %s\nUnused and lost  %s" % [
			session.economy.keys[selected], g.sites.size(), _goods(g.production), _goods(g.got), _goods(g.consumed), _goods(g.waste)])
	for command: Dictionary in session.site_commands(session.actor, selected):
		if command.kind in ["industry", "retrofit"]:
			_add_text(box, "Recipe inputs  " + _goods(session.world.recipes[command.item]))
		_project_button(box, command)


func _development(box: VBoxContainer) -> void:
	var known: Array = session.world.nations[session.actor].known
	_add_text(box, "Known designs can be built from the site panel. Temporary access can fund one project or accelerate research. Retain an unused offer for the next checkpoint.")
	for design: Dictionary in session.designs:
		var id := int(design.id)
		_add_text(box, design.name + ("  ·  Known" if id in known else "  ·  Opportunity" if id in session.offers[session.actor] else ""))
		_add_text(box, design.physical_effect)
		if id in known:
			continue
		_project_button(box, {"kind": "research", "design": id})
		if id in session.offers[session.actor]:
			_project_button(box, {"kind": "research", "design": id, "accelerated": true})
			_action_button(box, {"kind": "retain", "design": id}, "Retain for next checkpoint")


func _agreements(box: VBoxContainer) -> void:
	_add_text(box, "Buyers accept offers at the next checkpoint. Signed deliveries use remaining surplus and route capacity before spot trade. Buyers pay for delivered material and freight.")
	for term: Dictionary in session.world.proposals:
		if term.buyer == session.actor:
			_action_button(box, {"kind": "accept", "id": term.id}, "Accept " + _term(term))
		elif term.seller == session.actor:
			_add_text(box, "Awaiting consent  " + _term(term))
	_add_text(box, "Transit through a third nation requires that nation to grant access to both trading partners.")
	for term: Dictionary in session.world.transit:
		if term.a == session.actor or term.b == session.actor:
			_add_text(box, "%s  ·  Checkpoints %d–%d" % [_term(term), term.start, term.end])
	for term: Dictionary in session.world.contracts:
		if term.seller == session.actor or term.buyer == session.actor:
			_add_text(box, "%s  ·  Checkpoints %d–%d" % [_term(term), term.start, term.end])
			for delivery: Dictionary in session.economy.firm:
				if delivery.id == term.id:
					_add_text(box, "Delivered %.2f of %.2f needed this checkpoint" % [delivery.delivered, delivery.due])
	var buyer := OptionButton.new()
	for id in ROLES.size():
		if id != session.actor:
			buyer.add_item(_nation_name(id), id)
	box.add_child(buyer)
	var material := OptionButton.new()
	for good: String in V6Content.GOODS:
		material.add_item(good.capitalize())
	box.add_child(material)
	var quantity := _spin(box, "Units per checkpoint", 0.1, 1.5, 0.1, 0.6)
	var price := _spin(box, "Cash per unit before freight", 0.1, 3, 0.1, 0.9)
	var length := _spin(box, "Delivery checkpoints", 1, 6, 1, 2)
	var button := UIKit.button("Offer delivery", func():
		_send({"kind": "propose", "buyer": buyer.get_selected_id(), "good": V6Content.GOODS[material.selected],
			"quantity": quantity.value, "price": price.value, "duration": int(length.value)}))
	button.disabled = session.done
	box.add_child(button)
	var transit := UIKit.button("Offer mutual transit access", func():
		_send({"kind": "offer_transit", "buyer": buyer.get_selected_id(), "duration": int(length.value)}))
	transit.disabled = session.done
	box.add_child(transit)


func _plan(box: VBoxContainer) -> void:
	_add_text(box, "Private orders")
	for order: Dictionary in session.orders[session.actor]:
		_add_text(box, session.label_for(order))
	_add_text(box, "Ongoing projects")
	for job: Dictionary in session.jobs:
		if job.owner == session.actor:
			_add_text(box, "%s  ·  %d more work installments" % [session.label_for(job.command), job.remaining])
	_add_text(box, "Redeploy to selected site %d" % selected)
	for formation: Dictionary in session.world.formations:
		if formation.owner != session.actor:
			continue
		var group: Dictionary = session.economy.groups.get(session.economy.keys.get(int(formation.site), -1), {})
		var composition := PackedStringArray()
		for element: String in formation.composition:
			composition.append("%.2f %s" % [formation.composition[element] * formation.size, element])
		_add_text(box, "%s %d  ·  Site %d  ·  %.0f%% fuel readiness\n%s" % [
			formation.kind.capitalize(), formation.id, formation.site, 100 * group.get("readiness", 0.0), ", ".join(composition)])
		_action_button(box, {"kind": "move", "unit": int(formation.id), "site": selected}, "Redeploy  ·  1 work, 0.2 cash")


func _trace(box: VBoxContainer) -> void:
	for i in session.history.size():
		var step: Dictionary = session.history[i]
		_add_text(box, "Checkpoint %d  ·  %.2f traded  ·  Power %s" % [i + 1, step.trade, str(step.power)])
	for event: Dictionary in session.economy.trace:
		_add_text(box, "%s  ·  %.3f %s  ·  %d → %d\nPath %s  ·  Unit price %.3f  ·  Freight %.3f" % [
			event.kind.capitalize(), event.quantity, event.good, event.source, event.destination,
			str(event.path), event.unit_price, event.unit_freight])


func _project_button(box: VBoxContainer, command: Dictionary) -> void:
	var q := session.quote(session.actor, command)
	if not q.is_empty():
		_action_button(box, command, "%s  ·  %.2f work × %d  ·  %.2f cash" % [
			session.label_for(command), q.work, q.duration, q.cash])


func _action_button(box: VBoxContainer, command: Dictionary, title: String) -> void:
	var button := UIKit.button(title, func(): _send(command))
	var reason := session._validate(command)
	button.disabled = not reason.is_empty()
	button.tooltip_text = reason
	box.add_child(button)


func _send(command: Dictionary) -> void:
	var result := session.submit(command)
	banner = "Plan updated. Review it under Plan and formations." if result.is_empty() else result
	render()


func _select_capital() -> void:
	selected = int(session.world.nations[session.actor].capital)


func _nation_name(id: int) -> String:
	return "Unclaimed" if id < 0 else "%s · %s" % [ROLES[id], session.world.nations[id].role.capitalize()]


func _term(term: Dictionary) -> String:
	if term.type == "transit":
		return "Transit  ·  Nations %d and %d  ·  %d checkpoints" % [term.seller + 1, term.buyer + 1, term.duration]
	return "%.2f %s  ·  Nation %d → %d  ·  %.2f cash per unit" % [
		term.quantity, term.good, term.seller + 1, term.buyer + 1, term.price]


func _goods(vector: Dictionary) -> String:
	return "%.2f food  /  %.2f oil  /  %.2f ore" % [vector.food, vector.oil, vector.ore]


func _add_text(parent: Control, content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _indicator(parent: Control, icon: String, value: String, meaning: String) -> void:
	var emblem := TextureRect.new()
	emblem.texture = FM.icon(icon)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(23, 23)
	emblem.tooltip_text = meaning
	emblem.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(emblem)
	var label := Label.new()
	label.text = value
	label.tooltip_text = meaning
	parent.add_child(label)


func _spin(box: VBoxContainer, caption: String, minimum: float, maximum: float, step: float, initial: float) -> SpinBox:
	_add_text(box, caption)
	var input := SpinBox.new()
	input.min_value = minimum
	input.max_value = maximum
	input.step = step
	input.value = initial
	box.add_child(input)
	return input
