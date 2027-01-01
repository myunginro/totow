## The V6.6 facade, held in Rules.v66: the state, the parts and the few places the conductor calls into them.
## Contract: context/docs/v66_build.md. A part that is missing or broken is null.
extends RefCounted

## member -> file in core/v66
const PARTS := {"land": "land", "eco": "economy", "stand": "standing", "deck": "deck", "cards": "cards",
	"est": "estates", "pol": "politics", "war": "warfare", "look": "look"}
const UNIT_ORDERS := ["march", "hold", "entrench", "rename", "sail", "mission", "embark"]
const OPENING := "res://core/v66/opening.gd"

var s: GameState
var rules
var land
var eco
var stand
var deck
var cards
var est
var pol
var war
var look


func _init(state: GameState, r) -> void:
	s = state
	rules = r
	for key: String in PARTS:
		set(key, _load_part(PARTS[key]))


func _load_part(file: String):
	var path := "res://core/v66/%s.gd" % file
	if not ResourceLoader.exists(path):
		return null
	var script = load(path)
	return script.new(self) if script != null and script.can_instantiate() else null


## Break the engine <-> part cycles so a throwaway clone is freed.
func dispose() -> void:
	for key: String in PARTS:
		var part = get(key)
		if part != null:
			part.set("e", null)
		set(key, null)
	rules = null


# ================================================================== setup and the round
## The empty V6.6 state, so that a part (or a screen) finds every key even before the opening has run.
func blank() -> void:
	s.v66 = {"regions": {}, "sites": {}, "links": {}, "nations": [], "projects": [], "contracts": [], "buy": {},
		"free": {}, "aims": [], "occupy": {}, "trust": {}, "kept": {}, "transit": {}, "causes": {}, "agents": {},
		"claimed": [], "depend": {}}
	for p in s.players:
		s.v66["nations"].append({"profile": "", "orders": [], "keep": "", "field": "Industry",
			"estates": p.estates.duplicate(), "stance": {}, "petition": {}, "ignored": {}, "legacy": {},
			"legacy_private": [], "marks": {}, "history": [], "loans": [], "supply": ["armies", "rail", "plants"],
			"favoured": "", "mods": {}, "report": {}, "leads": [], "programs": 0})


func setup() -> void:
	blank()
	var opening = load(OPENING) if ResourceLoader.exists(OPENING) else null
	if opening != null and opening.can_instantiate():
		opening.apply(self)
	else:
		rules._setup_homes()          # without the opening there is still a table to sit at
	for key: String in PARTS:
		var part = get(key)
		if part != null and part.has_method("setup"):
			part.setup()
	mirror()


func mirror() -> void:
	if land != null:
		land.mirror()


func start_turn(p: PlayerState) -> void:
	if p.pid < s.v66.get("nations", []).size():
		s.v66["nations"][p.pid]["orders"] = []
	p.drawn = 0
	p.cards_played = 0
	if deck != null:
		deck.draw_up(p)


## Every V6.6 order. false: illegal, state unchanged.
func order(p: PlayerState, kind: String, args: Dictionary) -> bool:
	if UNIT_ORDERS.has(kind):
		if rules.war == null:
			return false
		if kind == "rename":
			return rules.war.rename_general(p, int(args.get("army", -1)), String(args.get("name", "")))
		# a reserve cannot attack
		if kind == "march" and war != null and not war.may_march(p, args):
			return false
		return rules.war.set_order(p, kind, args)
	match kind:
		"card":
			return cards != null and cards.play(p, String(args.get("card", "")), args.get("at", {}))
		"basic":
			return deck != null and deck.basic(p, String(args.get("card", "")), String(args.get("what", "")), args.get("at", {}))
		"keep":
			return deck != null and deck.keep(p, String(args.get("card", "")))
		"field":
			return deck != null and deck.set_field(p, String(args.get("field", "")))
		"choice":
			return deck != null and deck.choose(p, int(args.get("index", -1)), args.get("picks", []))
		"favour":
			return eco != null and eco.set_favour(p, String(args.get("rn", "")))
		"supply":
			return eco != null and eco.set_supply(p, args.get("order", []))
		"project_first":
			return eco != null and eco.project_first(p, args.get("id", -1))
		"exchange":
			return eco != null and eco.exchange(p, String(args.get("give", "")), String(args.get("get", "")))
		"drop_claim":
			return land != null and land.drop_claim(p, String(args.get("rn", "")))
		"petition":
			return est != null and est.answer(p, bool(args.get("yes", false)))
		"reserve":
			return war != null and war.set_reserve(p, int(args.get("army", -1)), bool(args.get("on", false)))
		"aim":
			return war != null and war.set_aim(p, int(args.get("on", -1)), String(args.get("aim", "")), String(args.get("at", "")))
		"occupy":
			return war != null and war.set_occupy(p, String(args.get("rn", "")), String(args.get("how", "")))
		"buy":
			return pol != null and pol.set_buy(p, String(args.get("good", "")), int(args.get("n", 0)), int(args.get("price", 0)))
		"sell":
			return pol != null and pol.sell(p, int(args.get("to", -1)))
		"end_contract":
			return pol != null and pol.end_contract(p, args.get("id", -1), bool(args.get("now", false)))
		"offer":
			return pol != null and pol.offer(p, args.get("offer", args))
		"answer":
			return pol != null and pol.answer(p, int(args.get("id", -1)), bool(args.get("yes", false)))
	return false


## 1 deals, 2 orders, 3 claims, 5 marches. A card may name its own step in its data.
func step_of(kind: String, args: Dictionary) -> int:
	match kind:
		"buy", "sell", "end_contract", "offer", "answer":
			return 1
		"drop_claim":
			return 3
		"march", "hold", "entrench", "sail", "mission", "embark":
			return 5
		"card":
			var card := String(args.get("card", ""))
			var d: Dictionary = cards.data(card) if cards != null else {}
			return int(d.get("step", 3 if card == "C:Settlement Charter" else 2))
	return 2


## Called by Rules.resolve_round when every order of `step` has been carried out.
func after_step(step: int) -> void:
	if step == 3 and land != null:
		land.settle_claims()


## §17 step 5, in order.
func upkeep() -> void:
	if war != null:
		war.settlement()
	if eco != null:
		# Partisans: the occupier can requisition nothing there this Upkeep
		var risen := {}
		for rn: String in s.v66["occupy"].keys():
			if s.v66["occupy"][rn] == "requisition" and int(s.v66["regions"][rn]["mods"].get("partisans", -1)) == s.turn:
				risen[rn] = "requisition"
				s.v66["occupy"].erase(rn)
		eco.run()
		s.v66["occupy"].merge(risen)
	if land != null:
		land.stages()
	if est != null:
		est.tick()
	if pol != null:
		pol.tick()
	if war != null:
		war.tick()
	if stand != null:
		stand.close()
	mirror()
	# each seat remembers what it saw this round; the screens draw old land from it
	if look != null:
		for pid: int in s.players.size():
			look.remember(pid)


## Every nation's Dispatch offer, put on its pending choices.
func dispatch() -> void:
	if deck == null:
		return
	# one forecast for all, taken before the first offer: what an offer writes the Upkeep does not read
	var flows: Dictionary = eco.forecasts() if eco != null else {}
	for pid: int in seat_order():
		if not s.owned(pid).is_empty():
			deck.offer(s.players[pid], flows.get(pid, {}).duplicate(true))


## Who is served first when something is scarce: shuffled anew each round from the hidden seed.
func seat_order() -> Array:
	var out: Array = range(s.players.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, "seats"])
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out
