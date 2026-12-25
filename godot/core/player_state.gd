## One nation's state. Plain data: only the rules change it.
class_name PlayerState
extends RefCounted

var pid: int
var civ: String
var focus: String                  # its plan: war, explore, build or trade
var is_cpu: bool = true
var color: Color = Color.WHITE
var personality: Dictionary = {}   # CPU personality
var memory: Dictionary = {}        # CPU memory

var capital: String                # the name of its capital region
var estates: Array = []

# cards
var deck: Array[String] = []
var hand: Array[String] = []
var discard: Array[String] = []
var upgrades: Dictionary = {}      # card -> "draw" | "cheaper" | "plus"
var keep_cards: Array = []         # cards whose order failed: they come back next round
var policies: Dictionary = {}      # laws on the table: card name -> what it names
var boons: Dictionary = {}         # what a card promised the next Expand or voyage
var unlocked: Array = []           # developments added to this player's offers

# resources
var gold: float = 0.0
var works: float = 0.0
var energy: int = 0
var renown: int = 0
var stock: Dictionary = {"Grain": 0.0, "Materiel": 0.0, "Luxuries": 0.0, "Fuel": 0.0}
var works_penalty: int = 0         # taken from the next Works paid

# people
var priority: String = ""          # the region new people settle first
var harvest: int = 0               # Grain brought in this round, less what was given away
var hunger: int = 0                # rounds in a row that people went short
var rail_cold: bool = false        # no Fuel for the rail this round

# score
var vp: int = 0
var vp_src: Dictionary = {}
var kept: Dictionary = {}          # source -> points that can't be lost
var relics: Array = []

# estates
var favour: Dictionary = {}        # estate -> 0..5
var objectives: Dictionary = {}    # estate -> {"id", "progress"}
var estate_log: Dictionary = {}    # estate -> {"rose", "done", "fourth", "five"}
var patronage: Array = []          # estates at favour 5
var peace_rounds: int = 0

# dealings
var agents: Dictionary = {}        # rival pid -> 0..3
var dossiers: Dictionary = {}
var routes: Dictionary = {}        # read by the fog
var networks: Dictionary = {}      # read by the fog
var wonders: Array = []            # read by the map's buildings

var pending: Array = []            # choices waiting for a human: {kind, options, ctx}
var ledger: Dictionary = {}        # notes on this round: "works" lists what each order took or added


func _init(p_pid: int, p_civ: String, p_focus: String) -> void:
	pid = p_pid
	civ = p_civ
	focus = p_focus
	estates = Content.table("NATIONS")[civ]["estates"].duplicate()


func all_cards() -> Array:
	return deck + hand + discard
