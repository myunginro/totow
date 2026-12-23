## One nation's state (mirrors v8 Player). Plain data: only the rules change it.
class_name PlayerState
extends RefCounted

var pontoon_t := -1
var alpine_t := -1
var pid: int
var civ: String
var focus: String
var plan: String
var secondary: Array = []
var is_cpu: bool = true
var color: Color = Color.WHITE
var personality: Dictionary = {}   # CPU personality (agenda, boldness, ...)
var memory: Dictionary = {}        # CPU memory: grudges, trust, past wars

# nation
var estates: Array = []
var favoured: Array = []
var unique: String = ""
var perks: Dictionary = {}
var capital: String

# cards
var deck: Array[String] = []
var hand: Array[String] = []
var discard: Array[String] = []
var prepare: int = 0
var surged := false

# currencies
var gold: float = 6.0
var renown: int = 0
var spies: int = 1
var vp: int = 0
var discovery: int = 0
var mages: int = 0
var hedge: int = 0
var subs: int = 0
var vp_src: Dictionary = {}
var stock: Dictionary = {"Grain": 2.0, "Steel": 0.0, "Fuel": 0.0, "Luxuries": 0.0}

# estates
var est: Dictionary = {}
var stand: Dictionary = {}
var tier: Dictionary = {}
var petitions: Array = []

# state
var mob: int = 0
var fourth: Dictionary = {}
var first_four: int = -1
var routes: Dictionary = {}          # foreign region -> "land" | "sea"
var route_f: Dictionary = {}
var extra_slots: int = 0
var concessions: Array = []
var conc_t: Dictionary = {}
var conc_vp: int = 0
var claims: Dictionary = {}          # region -> [holder, until]
var known_awards: Array = []
var dossiers: Dictionary = {}
var security_until: int = -1
var imports_seen: Dictionary = {}
var import_vp: int = 0
var enh_vp: int = 0
var held_credit: Array[String] = []
var bwins: int = 0
var last_war: int = 0
var issue_log: int = 0
var covert_log: Dictionary = {}
var wonders: Array = []
var legends: int = 0
var trade_ms: Dictionary = {}
var orders: Dictionary = {}          # export orders this round
var export_bonus: int = 0
var seen_price: Dictionary = {}
var policies: Dictionary = {}
var temp_store: int = 0
var overflow_last: float = 0.0
var foresee := false
var wiz_discount := false
var bonus_works: int = 0
var ballistics := false
var blast := false
var pentagramaticon := false
var penta_used := false
var magic_round: float = 0.0
var cs_cool: Dictionary = {}
var cs_quests: Array = []
var steel_short := false
var fuel_short := false
var front_need: Dictionary = {}
var front_short: Dictionary = {}
var blockaded := false
var ministers: Array = []           # v3: estates seated as Minister
var v3: Dictionary = {}             # v3 counters and stances (sea_wins, peace_won, stand_ready, summit, ops...)
var bonds: Array = []
var ration_until: int = -1
var last_offer: int = -9
var contact_t: int = -1
var claim_t: int = 0
var draft_q: Array = []
var ledger: Dictionary = {}
var pending: Array = []              # choices waiting for a human: {kind, options, ctx}
var war_bias := 0.0
var _os_key := ""
var _os: Dictionary = {}
# per turn
var energy: int = 0
var works: float = 0.0
var orders_turn: Array = []          # regions Ordered this turn (build sites)
var expanded_this_turn: int = 0
var sailed_this_turn := false
var cur: Dictionary = {}


func _init(p_pid: int, p_civ: String, p_focus: String) -> void:
	pid = p_pid
	civ = p_civ
	focus = p_focus
	plan = p_focus
	var N: Dictionary = Content.table("NATIONS")[civ]
	estates = N["estates"]
	favoured = N["favoured"]
	unique = N["unique"] if N["unique"] != null else ""
	for k in N["perks"]:
		perks[k] = true
	seen_price = Content.table("PRICE").duplicate()
	for e in estates:
		est[e] = 0.5
		stand[e] = 0.0
		tier[e] = 0


func t(e: String) -> int:
	return tier.get(e, 0)


func add_vp(src: String, k: int) -> void:
	if k == 0:
		return
	vp += k
	vp_src[src] = vp_src.get(src, 0) + k


func all_cards() -> Array:
	return deck + hand + discard
