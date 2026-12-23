#!/usr/bin/env python3
"""The eighteen nations of the world bible, and the shared pool of military units.

Lore comes from the bible (Twilight-Expanded.pdf, pages 5-77). Units are inspired by its player appendix
(pages 86-139) but this file is the source of truth for the game:
  * a COMMON pool of land and sea units; each nation may raise only the ones that make sense for it;
  * NATIONAL units, about half of each nation's roster (6 land + 3 sea);
  * nation-specific mechanics are NOT here yet (see the unique-mechanics proposal).
Run from the godot folder:  python3 tools/build_nations.py   (rewrites data/content.json in place)."""
import copy, json, os, re

P = os.path.join(os.path.dirname(__file__), "..", "data", "content.json")
LORE = "/tmp/lore.json"   # extracted from the bible by the session that wrote this; optional
c = json.load(open(P))
NL, SH, UD = c["NATIONAL_LAND"], c["SHIPS"], c["UNIT_DEFS"]

# ------------------------------------------------------------------ role -> template unit
ROLE_BASE = {"Militia": "Levy", "Line": "Conscripts", "Light": "Jager", "Scout": "Uhlans", "Horse": "Cuirassiers", "Gun": "Artillery",
             "Marine": "Marines", "Guard": "Grenadiers", "Engineer": "Sappers", "Specialist": "Balloon Corps", "Mage": "Battle Wizards",
             "Engine": "Landship"}
SHIP_BASE = {"Survey": "Survey Sloop", "Transport": "Transport", "Escort": "Frigate", "Line ship": "Ship of the Line",
             "Monitor": "Monitor", "Ironclad": "Ironclad"}


def root_of(t):
    while t in NL and "base" in NL[t]:
        t = NL[t]["base"]
    return t


def land(name, base, power, move, gate=1, works=3, steel=0, mages=0, note="", role="", flags=None, common=False):
    src = copy.deepcopy(UD.get(base) or NL.get(base) or {})
    src.pop("base", None)
    d = src
    d["base"] = root_of(base) if base not in UD else base
    if d["base"] == name:
        d.pop("base")
    d["build"] = [works, {"Steel": steel} if steel else {}, mages]
    d["move"] = move
    d["gate"] = gate
    d["role"] = role
    d["note"] = note
    if common:
        d["common"] = True
    for k, v in (flags or {}).items():
        d[k] = v
    NL[name] = d
    c["UNITS"][name] = power
    st = copy.deepcopy(c["STATS"].get(base) or c["STATS"].get(root_of(base)) or c["STATS"]["Conscripts"])
    c["STATS"][name] = st
    return name


def ship(name, base, guns, hull, speed, gate=1, works=4, steel=0, note="", flags=None, common=False):
    d = copy.deepcopy(SH[base])
    d.update({"guns": guns, "hull": hull, "speed": speed, "gate": gate, "build": [works, {"Steel": steel} if steel else {}], "note": note})
    if common:
        d["common"] = True
    for k, v in (flags or {}).items():
        d[k] = v
    SH[name] = d
    if name not in c["NATIONAL_SHIPS"] and not common:
        c["NATIONAL_SHIPS"].append(name)
    return name


# ------------------------------------------------------------------ the common pool
# Existing generic units keep their stats; new ones are cloned from them.
for t, (mv, gate, role, note) in {"Levy": (4, 1, "Militia", "Cheap local defenders."), "Conscripts": (4, 1, "Line", "The line infantry of every army."),
                                  "Jager": (5, 1, "Light", "Rifle-armed light infantry."), "Uhlans": (7, 1, "Scout", "Lancers for scouting and pursuit."),
                                  "Grenadiers": (4, 4, "Guard", "Picked assault infantry."), "Cuirassiers": (6, 4, "Horse", "Armoured heavy cavalry."),
                                  "Artillery": (3, 1, "Gun", "Field guns."), "Landship": (3, 10, "Engine", "A steam fortress on tracks."),
                                  "Battle Wizards": (4, 1, "Mage", "Needs an allied Circle; spends the Veil.")}.items():
    UD[t].update({"move": mv, "gate": gate, "role": role, "note": note, "common": True})

COMMON_LAND = ["Levy", "Conscripts", "Jager", "Uhlans", "Grenadiers", "Cuirassiers", "Artillery", "Landship", "Battle Wizards",
    land("Marines", "Conscripts", 4, 4, 1, 4, note="Land from a transport without the landing penalty.", role="Marine", flags={"marine": True}, common=True),
    land("Sappers", "Conscripts", 2, 3, 4, 3, 1, note="Build forts and roads; dig siege works.", role="Engineer", flags={"engineer": True}, common=True),
    land("Riflemen", "Jager", 3, 4, 3, 3, note="Steady long-range fire from cover.", role="Light", common=True),
    land("Mountain Troops", "Jager", 3, 5, 1, 3, note="Climb without the rough-ground cost.", role="Light", flags={"alpine": True}, common=True),
    land("Hussars", "Uhlans", 3, 8, 1, 3, note="Fast raiders; pillage and screen.", role="Scout", flags={"raider": True}, common=True),
    land("Dragoons", "Uhlans", 4, 6, 2, 4, note="Mounted infantry: ride, then fight on foot.", role="Horse", common=True),
    land("Camel Corps", "Uhlans", 3, 7, 1, 3, note="Cross dry country and plains without tiring.", role="Scout", flags={"desert": True}, common=True),
    land("Horse Artillery", "Artillery", 3, 5, 2, 4, 1, note="Light guns that keep up with cavalry.", role="Gun", common=True),
    land("Siege Mortars", "Artillery", 4, 2, 4, 4, 1, note="Heavy siege guns: +1 siege progress.", role="Gun", flags={"siege": 1}, common=True),
    land("Machine Gun Company", "Artillery", 4, 3, 6, 4, 1, note="Murderous in defence; poor in the attack.", role="Gun", common=True),
    land("Balloon Corps", "Balloon Corps", 1, 3, 3, 4, note="Observation: +1 sight and +1 edge in its first battle each round.", role="Specialist", common=True),
    land("Armoured Train", "Rail Guns", 7, 2, 8, 7, 2, note="Moves only on rails; heavy guns in armoured cars.", role="Engine", flags={"rail_only": True}, common=True),
]
COMMON_SEA = ["Survey Sloop", "Transport", "Frigate", "Steam Corvette", "Ship of the Line", "Monitor", "Ironclad",
    ship("Torpedo Boat", "Steam Corvette", 1.8, 2, 3, 8, 4, 1, "Fast and fragile; deadly to big hulls.", common=True),
    ship("Privateer", "Pirate Brig", 1.0, 3, 3, 1, 3, 0, "Commerce raider: steals from enemy routes.", {"raider": True}, common=True)]
for t, g in {"Survey Sloop": 1, "Transport": 1, "Frigate": 1, "Steam Corvette": 5, "Ship of the Line": 1, "Monitor": 10, "Ironclad": 10}.items():
    SH[t]["gate"] = g
    SH[t]["common"] = True


def speed_of(v):
    return max(1, min(3, round((v - 1) / 2)))


def U(name, role, cost, pv, gate=1, note="", **flags):
    """A national land unit, written as in the bible's rosters: cost '3W+1M', P/V '3/4'."""
    w = int(re.search(r"(\d+)W", cost).group(1)) if "W" in cost else 0
    m = int(re.search(r"(\d+)M", cost).group(1)) if "M" in cost else 0
    p, v = [int(x) for x in pv.split("/")]
    base = ROLE_BASE[role]
    return land(name, base, p, max(v, 1), gate, w, m, 1 if role == "Mage" else 0, note, role, flags)


def S(name, role, cost, gh, v, gate=1, note="", **flags):
    w = int(re.search(r"(\d+)W", cost).group(1))
    m = int(re.search(r"(\d+)M", cost).group(1)) if "M" in cost else 0
    g, h = [float(x) for x in gh.split("/")]
    return ship(name, SHIP_BASE[role], g, int(h), speed_of(v), gate, w, m, note, flags)


# ------------------------------------------------------------------ the eighteen nations
# key: (full name, motto, plans, estates, magic, colour, commander,
#        common land, common sea, national land, national sea, play, strengths, weaknesses)
N = {}
N["Aurebor"] = ("Kingdom of Aurebor", "Coal · Iron · Princes", ["build", "trade"], ["Nobility", "Industrialists", "Merchants", "Army", "Great Houses"],
    "none", "#3c5a8a", "Knight Captain",
    ["Levy", "Conscripts", "Jager", "Marines", "Artillery", "Siege Mortars", "Machine Gun Company"], ["Survey Sloop", "Frigate", "Monitor"],
    [U("Household Grenadiers", "Guard", "5W", "5/4", 4, "+1 Power with a second house present."),
     U("Light Brigade Dragoons", "Scout", "4W", "4/8", 1, "−1 morale away from a road."),
     U("Iron Lancers", "Horse", "5W", "5/6", 4, "+1 Power charging from a road."),
     U("Estate Guns", "Gun", "4W+1M", "4/3", 1, "Cheaper in a capital region."),
     U("Pit Sappers", "Engineer", "3W+1M", "2/3", 4, "Build a free road on a friendly Mine."),
     U("Chartered Engine", "Engine", "9W+3M", "9/3", 10, "Cheaper while the Houses are content.", engine=True)],
    [S("House Corvette", "Escort", "4W", "1/3", 7, 1, "Extra guns escorting a transport."),
     S("Coal Squadron", "Line ship", "8W", "2.4/6", 5, 1, "+1 Move from a Mill region."),
     S("King's Foundry", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns while the Houses are content.")],
    "An elective monarchy of coal and iron. Great factories and fine regiments, but every army belongs to a prince who must be kept sweet.",
    ["Strong industry from mills and foundries", "Good heavy infantry and cavalry", "Rich sea trade in arms"],
    ["Short of grain; depends on sea routes", "Princes squabble over command", "No magic at all"])
N["Jubal Haikhor"] = ("Order of Jubal Haikhor", "Harbour · Road · Expedition", ["explore", "war"], ["Army", "Admiralty", "Workers", "Academy", "Caravan Masters"],
    "none", "#2f6f73", "Caravan Master",
    ["Levy", "Conscripts", "Riflemen", "Hussars", "Camel Corps", "Artillery", "Sappers"], ["Survey Sloop", "Steam Corvette", "Privateer"],
    [U("Harbour Companies", "Line", "3W", "3/4", 1, "+1 Power defending a Waystation."),
     U("Beach Guides", "Light", "3W", "3/5", 1, "Chart a visible coast after landing."),
     U("Strand Raiders", "Marine", "4W", "4/4", 1, "A landing victory steals 1 Gold.", marine=True),
     U("Strider Lancers", "Horse", "5W+1M", "4/7", 2, "Ignore rough ground. Eats Materiel."),
     U("Pack Mortars", "Gun", "4W+1M", "3/4", 1, "+1 Move on coastal roads."),
     U("Station Builders", "Engineer", "3W+1M", "2/3", 4, "First Waystation costs less.", engineer=True)],
    [S("Raid Barque", "Escort", "5W", "1/3", 6, 1, "Carries three; can launch a voyage.", raider=True, carry=3),
     S("Brotherhood Flagship", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull per escort, up to two."),
     S("Harbour Breaker", "Ironclad", "10W+3M", "3.2/9", 5, 10, "+1 Move hunting a blockade.")],
    "Harbour towns bound by old oaths of rescue. Brilliant at sea and along the coast, but every march inland strains the roads and the stores.",
    ["Fast landings and coastal raids", "Excellent ships and sailors", "Roads and waystations carry armies inland"],
    ["Armies far from a port go hungry", "Weak interior", "No magic"])
N["Haus Rang de Fre"] = ("Haus Rang de Fre", "Credit · Cargo · Contract", ["trade", "build"], ["Merchants", "Admiralty", "Chancery", "Academy", "Shareholders"],
    "brokers", "#7a2e3a", "Paymaster",
    ["Levy", "Jager", "Marines", "Uhlans", "Artillery", "Horse Artillery", "Sappers"], ["Survey Sloop", "Frigate", "Torpedo Boat"],
    [U("Contract Regulars", "Line", "3W", "3/4", 1, "+1 morale while the Haus is debt free."),
     U("Customs Runners", "Light", "3W", "3/5", 1, "+1 sight on an active route."),
     U("Collection Riders", "Scout", "3W", "3/7", 1, "Gain 1 extra Gold on pillage.", raider=True),
     U("Grand Sunga", "Guard", "6W", "5/4", 3, "The army ignores its first two rough costs."),
     U("Partner Cavalry", "Horse", "5W", "5/6", 4, "+1 Power with 15+ Gold."),
     U("Armoured Treasury", "Engine", "9W+3M", "9/3", 10, "+1 Power with 20+ Gold.", engine=True)],
    [S("Merchant Warship", "Escort", "6W", "2/4", 6, 1, "Collects arrears off a debtor's port."),
     S("Shareholder Fleet", "Line ship", "8W", "2.4/6", 5, 1, "Can be bought with Gold."),
     S("Debt Receiver", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns against a defaulter.")],
    "A trading company that governs a kingdom. It lends, insures and warehouses the world's goods, and its armies are hired by the season.",
    ["Huge income from routes and markets", "Lends money to rivals for profit", "Hires mercenaries cheaply"],
    ["Shareholders demand dividends", "Small, expensive army", "Sells magic but cannot cast"])
N["Gyomori Tal'ad"] = ("Gyomori Tal'ad", "Spire · Seam · Engine", ["war", "build"], ["Industrialists", "Army", "Workers", "Academy", "Spire Wardens"],
    "none", "#6b4a3a", "Lift Marshal",
    ["Conscripts", "Mountain Troops", "Sappers", "Uhlans", "Artillery", "Siege Mortars", "Machine Gun Company"], ["Survey Sloop", "Steam Corvette", "Monitor"],
    [U("Ash Levies", "Militia", "1W", "1/4", 1, "+1 Power on wasted land."),
     U("Hontejkt Corps", "Line", "4W", "3/4", 1, "+2 Power entrenched on hills."),
     U("Shaft Cannon", "Gun", "4W+1M", "4/3", 1, "+1 Power attacking downhill."),
     U("Lift Guard", "Guard", "5W", "5/4", 4, "+2 morale in a Spire region."),
     U("Quarry Tractors", "Horse", "5W", "5/6", 4, "No shock penalty in hills."),
     U("Treaded Terror", "Engine", "7W+3M", "6/4", 4, "+1 Power on barren ground.", engine=True)],
    [S("Cinder Escort", "Escort", "4W", "1/3", 7, 1, "+1 Move from an industrial port."),
     S("Blast Furnace", "Line ship", "8W", "2.4/6", 5, 1, "Extra guns when raiding."),
     S("Mountain Foundry", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Cheaper with two working Spires.")],
    "Mountain cities that eat the mountains they stand on. Enormous output and early war engines, paid for with ash-grey wasteland around every spire.",
    ["Early, powerful war engines", "Unmatched industry from mines and spires", "Hard to dislodge from hills"],
    ["Overworking spires turns land barren", "Always short of clean water and grain", "No magic"])
N["Kahedriya"] = ("Kahedriya", "Seed · Furrow · Faith", ["explore", "war"], ["Workers", "Clergy", "Army", "Merchants", "Holy Sisterhood"],
    "sparing", "#9a7a2a", "Seed Warden",
    ["Levy", "Conscripts", "Jager", "Uhlans", "Artillery", "Sappers", "Battle Wizards"], ["Survey Sloop", "Frigate", "Ship of the Line"],
    [U("Faithful Levy", "Militia", "1W", "1/4", 1, "+1 morale in a farming region."),
     U("Granary Companies", "Line", "3W", "3/4", 1, "+1 Power with 4 Grain stored."),
     U("Seed Riders", "Scout", "3W", "3/7", 1, "Pillage gives 1 extra Grain."),
     U("Procession Guard", "Guard", "5W", "5/4", 4, "+1 Power beside a Harvester."),
     U("Ox Guard", "Horse", "5W", "5/6", 4, "+1 Power defending Pasture."),
     U("Harvester", "Specialist", "3W", "1/4", 1, "Local Produce +1 Grain; one Veil blessing doubles a farm.")],
    [S("Commune Ark", "Transport", "3W", "0/3", 5, 1, "Carries six militia.", carry=6, civil=True),
     S("White Pennant", "Escort", "4W", "1/3", 7, 1, "Extra guns escorting a voyage."),
     S("Pilgrim Bastion", "Ironclad", "10W+3M", "3.2/9", 5, 10, "+1 hull with a Harvester aboard.")],
    "A federation of farming communes led by a zealous Sisterhood. More grain than anyone, crowds of militia, and settlers who never stop moving.",
    ["Huge grain surplus and fast settling", "Masses of cheap militia", "Seed diplomacy wins foreign farms"],
    ["Weak heavy troops and industry", "Hungry armies cost Support", "Casts rarely, by choice"])
N["Abnite Kingdom"] = ("Abnite Kingdom", "Throne · Chain · Lamp", ["build", "war"], ["Crown", "Nobility", "Academy", "Clergy", "Undying Court"],
    "casts", "#5b3f7a", "Chain Commandant",
    ["Conscripts", "Jager", "Uhlans", "Cuirassiers", "Artillery", "Siege Mortars", "Battle Wizards"], ["Survey Sloop", "Frigate", "Steam Corvette"],
    [U("Mooring Levy", "Militia", "1W", "1/4", 1, "+2 Power defending a mooring."),
     U("Court Foot", "Line", "3W", "3/4", 1, "+1 morale at Renown 6+."),
     U("Royal Messengers", "Scout", "3W", "3/7", 1, "+2 Move between active moorings."),
     U("Undying Guard", "Guard", "5W", "5/4", 4, "+1 Power at the capital."),
     U("Lampbearer", "Mage", "3W", "4/4", 1, "Fire mage; needs no Circle. Can burn a neighbouring territory."),
     U("Winch Tractor", "Engine", "9W+3M", "9/3", 10, "+2 Power beside an active mooring.", engine=True)],
    [S("Royal Standard", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull at Renown 6+."),
     S("Anchor Monitor", "Monitor", "5W+2M", "2.2/7", 3, 4, "+1 gun below a chained city."),
     S("Crown Vessel", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns near the capital.")],
    "The oldest court in the world, under a king said never to die. Floating cities that cannot be stormed, the last fire schools, and a decadent nobility.",
    ["Chained cities resist assault", "Renown and Summit votes", "The last fire mages"],
    ["Moorings must be paid every round", "Decadence clogs the hand", "Slow to grow"])
N["Ascended Emperor"] = ("Peoples of the Ascended Emperor", "Roll · Ruling · Ascension", ["build", "explore"], ["Academy", "Industrialists", "Clergy", "Crown", "Archivists of the Great See"],
    "none", "#b08a2e", "Reader of Orders",
    ["Levy", "Conscripts", "Jager", "Uhlans", "Artillery", "Horse Artillery", "Machine Gun Company"], ["Survey Sloop", "Frigate", "Torpedo Boat"],
    [U("Clockwork Legion", "Line", "4W", "3/4", 1, "Automaton: ignores morale; runs on Materiel."),
     U("Brass Boarders", "Marine", "4W", "4/4", 1, "Automaton marines.", marine=True),
     U("Pendulum Horse", "Horse", "5W", "5/6", 4, "Automaton cavalry."),
     U("Encoding Guard", "Guard", "5W", "5/4", 4, "+2 morale near an Encoding Engine."),
     U("Interpreter Cadre", "Specialist", "3W+1M", "2/4", 4, "+1 Power per encoded mind, up to two."),
     U("Saint-Engine", "Engine", "9W+3M", "8/3", 9, "Automaton colossus; first victory gives Renown.", engine=True)],
    [S("Canon Ship", "Line ship", "8W", "2.4/6", 5, 1, "Extra guns with an encoded mind."),
     S("Reckoning Tower", "Monitor", "5W+2M", "2.2/7", 3, 4, "+1 hull in a program round."),
     S("Communion Hull", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns per encoded mind.")],
    "An empire ruled by the recorded judgement of its first emperor, run on punched rolls. Clockwork soldiers and changing programs of state.",
    ["Automata need no grain", "Programs give flexible bonuses", "Strong scholarship"],
    ["Automata stop without Materiel", "Rigid: programs change slowly", "Rejects magic"])
N["Adrora Coalition"] = ("Adrora Coalition", "Treaty · Vault · Leviathan", ["trade", "war"], ["Merchants", "Admiralty", "Workers", "Academy", "Vault-Keepers"],
    "casts", "#2e6b4f", "Auxiliary Liaison",
    ["Levy", "Jager", "Mountain Troops", "Hussars", "Artillery", "Sappers", "Battle Wizards"], ["Survey Sloop", "Frigate", "Monitor"],
    [U("Coalition Auxiliaries", "Line", "2W", "2/4", 1, "Choose hill or forest when raised: +1 Power there."),
     U("Shore Interpreters", "Light", "3W", "3/5", 1, "+1 sight along a host border."),
     U("Landing Compact", "Marine", "4W", "4/4", 1, "+1 morale per Marine, up to two.", marine=True),
     U("Keeper Guard", "Guard", "5W", "5/4", 4, "+1 Power while a vault seal remains."),
     U("Treaty Lancers", "Horse", "5W", "5/6", 4, "No shock penalty in the host region."),
     U("Thunder Cannon", "Engine", "9W+3M", "9/3", 10, "Siege gun from the vaults. Cannot storm.", engine=True)],
    [S("Auxiliary Escort", "Escort", "4W", "1/3", 7, 1, "Extra guns per patronage."),
     S("Charter Broadside", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull while a seal remains."),
     S("Bronze Leviathan", "Ironclad", "12W+4M", "4/10", 4, 1, "The refugee flagship. Carries four. Only one.", carry=4, unique=True)],
    "Refugees from a swallowed continent, living by treaty among many small peoples. A great bronze fleet, sealed vaults of lost machines, and fragile unity.",
    ["Friends among the old kingdoms", "The Bronze Leviathan", "Vaults of old-world machines"],
    ["Fragile hold on its own provinces", "Opening vaults angers the coalition", "Diverse but thin army"])
N["Qolla"] = ("Qolla", "Gauge · Gun · Ledger", ["war", "build"], ["Industrialists", "Army", "Workers", "Academy", "Calculating Foundries"],
    "suppress", "#8a3b22", "Survey Chief",
    ["Levy", "Conscripts", "Jager", "Sappers", "Uhlans", "Siege Mortars", "Machine Gun Company", "Armoured Train"], ["Survey Sloop", "Monitor", "Torpedo Boat"],
    [U("Works Battalions", "Line", "3W", "3/4", 1, "+1 Power on connected rail."),
     U("Range Battery", "Gun", "4W+1M", "4/3", 1, "+1 Power against entrenched troops."),
     U("Master Gunners", "Guard", "5W", "5/4", 4, "+1 Power with artillery in contact."),
     U("Rail Dragoons", "Horse", "5W", "5/6", 4, "+1 Move starting on track."),
     U("Null Engine", "Specialist", "5W+2M", "0/3", 4, "Mobile ward: hostile rites nearby fail."),
     U("Grand Bombard", "Engine", "9W+4M", "9/1", 8, "Move 1 off track. +2 siege progress.", engine=True, siege=2)],
    [S("Gauge Frigate", "Escort", "4W", "1/3", 7, 1, "Extra guns at a connected port."),
     S("Iron Broadside", "Line ship", "8W", "2.4/6", 5, 1, "Extra guns while blockading."),
     S("Foundry Ram", "Ironclad", "10W+3M", "3.2/9", 5, 10, "+1 hull under army priority.")],
    "A republic of foundry guilds that measures everything. Railways, the biggest guns in the world, and engines that switch magic off.",
    ["Rail network moves armies free", "Siege artillery without equal", "Null Engines block rites"],
    ["Network cut means lost Support", "Few cavalry", "Can never ally a Circle"])
N["Pashar"] = ("Pashar Empire", "River · Lock · Whisper", ["trade", "war"], ["Merchants", "Chancery", "Workers", "Crown", "Earthmover Guild"],
    "none", "#b0602a", "Bank Commander",
    ["Conscripts", "Marines", "Camel Corps", "Cuirassiers", "Artillery", "Siege Mortars", "Sappers"], ["Survey Sloop", "Frigate", "Privateer"],
    [U("Lock Wardens", "Militia", "1W", "1/4", 1, "+1 Power at a lock."),
     U("Canal Foot", "Line", "3W", "3/4", 1, "+1 morale near navigable water."),
     U("Reed Scouts", "Light", "3W", "3/5", 1, "Ignore marsh costs."),
     U("Towpath Cavalry", "Scout", "3W", "3/7", 1, "+2 Move along a canal bank."),
     U("Palace Bargemen", "Guard", "5W", "5/4", 4, "+1 Power defending a river."),
     U("Iron Burrower", "Engine", "8W+3M", "6/3", 8, "Steam excavator: digs canals and moats.", engine=True, engineer=True)],
    [S("Grain Barge", "Transport", "3W", "0/3", 5, 1, "Sails inland waters. Carries three.", carry=3, civil=True, inland=True),
     S("Canal Monitor", "Monitor", "5W+2M", "2.2/7", 3, 4, "Carries two. +1 Move inland.", inland=True),
     S("Delta Ironclad", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns in a coastal siege.")],
    "A river empire of locks, tolls and bazaar rumour. Its steam excavators cut new canals and canal cities wherever the guild can raise the money.",
    ["Canals carry trade and boats inland", "Spies everywhere in the bazaars", "Rich toll income"],
    ["Closing locks angers partners", "Weak away from water", "No magic"])
N["Amoridad"] = ("Amoridad", "Storm · Pillar · Herd", ["build", "war"], ["Academy", "Industrialists", "Workers", "Army", "Conductors' Union"],
    "none", "#3f7a8a", "Field Conductor",
    ["Levy", "Jager", "Camel Corps", "Hussars", "Horse Artillery", "Sappers", "Machine Gun Company"], ["Survey Sloop", "Frigate", "Monitor"],
    [U("Herd Patrol", "Militia", "1W", "1/4", 1, "+1 Power at a working Pillar."),
     U("Galvanic Fusiliers", "Line", "3W+1M", "4/4", 1, "+1 Power against engines."),
     U("Range Herdsmen", "Scout", "3W", "3/7", 1, "+1 Move on plains."),
     U("Coil Cannon", "Gun", "4W+1M", "4/3", 1, "Spend a charge for +2 Power."),
     U("Charged Lancers", "Horse", "5W", "5/6", 4, "A charge cancels the rough-ground shock penalty."),
     U("Storm Carriage", "Engine", "9W+3M", "9/3", 10, "+2 Power in storm rounds.", engine=True)],
    [S("Static Escort", "Escort", "4W", "1/3", 7, 1, "A charge adds guns."),
     S("Conductor Ship", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull near a wired coast."),
     S("Lightning Rod", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns during a storm.")],
    "A savannah republic that draws lightning from sacred copper pillars. Herds, wires and storms: the more the grid grows, the more it can do.",
    ["Storm charge powers works and battles", "Fast plains cavalry", "Never conquered"],
    ["Pillars are targets", "Thin outside the grid", "No magic, only physics"])
N["Savona"] = ("Savona", "Mask · Yard · Carnival", ["trade", "explore"], ["Merchants", "Chancery", "Nobility", "Clergy", "Masquerade"],
    "relics", "#a33b5a", "Master of Masks",
    ["Levy", "Conscripts", "Jager", "Uhlans", "Artillery", "Horse Artillery", "Marines"], ["Survey Sloop", "Steam Corvette", "Privateer"],
    [U("Yard Companies", "Line", "3W", "3/4", 1, "+1 Power guarding a ship-sale port."),
     U("Stage Hands", "Light", "3W", "3/5", 1, "+1 sight in foreign towns."),
     U("Pier Duellists", "Marine", "4W", "4/4", 1, "+1 Power landing from an escort fleet.", marine=True),
     U("Masked Duellists", "Guard", "5W", "5/4", 4, "On a decisive win the enemy general may fall."),
     U("Patrician Horse", "Horse", "5W", "5/6", 4, "+1 morale under the Patrons."),
     U("Carnival Troupe", "Specialist", "2W", "0/5", 1, "No combat. Travels in foreign land without war.")],
    [S("Smuggler", "Escort", "4W", "1/3", 7, 1, "Carries one troupe."),
     S("Golden Gallery", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull under the Shipwrights."),
     S("Masque Ironclad", "Ironclad", "10W+3M", "3.2/9", 5, 10, "+1 gun against a blockader.")],
    "A city of shipyards and masks where politics is theatre. It builds and sells the best ships, and its carnivals turn foreign towns its way.",
    ["Cheap, saleable ships", "Luxury trade and smuggling", "Carnivals sway foreign towns"],
    ["Small army", "Masks can be exposed", "Trades relics but does not cast"])
N["Lords of Sirepis"] = ("Lords of Sirepis", "Rent · Pact · Favour", ["war", "explore"], ["Nobility", "Clergy", "Chancery", "Army", "Pact-Holders"],
    "casts", "#4a4a5a", "County Bailiff",
    ["Conscripts", "Jager", "Hussars", "Cuirassiers", "Artillery", "Siege Mortars", "Battle Wizards"], ["Frigate", "Steam Corvette", "Ship of the Line"],
    [U("Rent Levy", "Militia", "1W", "1/4", 1, "No home morale bonus where taxed."),
     U("Manor Foot", "Line", "3W", "3/4", 1, "+1 Power in a Restless county."),
     U("Night Bailiffs", "Light", "3W", "3/5", 1, "+1 sight in occupied territory."),
     U("Pale Guard", "Guard", "5W", "5/4", 4, "+1 Power per Favour spent here, up to two."),
     U("Pactbound Knights", "Horse", "5W", "5/6", 4, "Once a game, the general escapes capture."),
     U("Bound Horror", "Specialist", "0W", "6/4", 1, "Called with a Favour. Leaves after three Ledgers.", horror=True)],
    [S("Black Sail", "Survey", "2W", "0/2", 6, 1, "+1 sight near Rifts."),
     S("Chain Hulk", "Monitor", "5W+2M", "2.2/7", 3, 4, "+1 gun on a blockade."),
     S("Inheritance", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Extra guns after the last Favour.")],
    "Counts and dukes whose deeds were signed with beings from beyond the Veil. Hard rents, loyal knights, and a dwindling purse of old favours.",
    ["Favours save armies and call Horrors", "Strong noble cavalry", "Rents fill the treasury fast"],
    ["Taxed land grows restless", "Favours never come back", "Fortunes fade with the Veil"])
N["Khasadar"] = ("Khasadar", "Archive · Seal · Templar", ["build", "war"], ["Academy", "Clergy", "Crown", "Chancery", "Templar Conclave"],
    "rationed", "#24466b", "High Lord",
    ["Levy", "Conscripts", "Mountain Troops", "Uhlans", "Artillery", "Siege Mortars", "Battle Wizards"], ["Survey Sloop", "Frigate", "Monitor"],
    [U("Gate Brothers", "Line", "3W", "3/4", 1, "+1 Power against magical units."),
     U("Field Readers", "Light", "3W", "3/5", 1, "+1 sight near a Circle."),
     U("Khastodian Templars", "Guard", "6W+1M", "6/3", 4, "Ignore up to 2 enemy gun Power when defending."),
     U("Highland Chapter", "Horse", "5W", "5/6", 4, "+1 Power in a pass."),
     U("Veil Templars", "Specialist", "5W+1M", "5/4", 3, "Ignore enemy rites aimed at this unit."),
     U("Archive Bastion", "Engine", "9W+3M", "9/3", 10, "+1 Power at a University.", engine=True)],
    [S("Diver Tender", "Escort", "4W", "1/3", 7, 1, "Helps nearby fleet sabotage."),
     S("Expurgator", "Line ship", "8W", "2.4/6", 5, 1, "Extra guns by sabotaged land."),
     S("Censor Ship", "Ironclad", "10W+3M", "3.2/9", 5, 10, "+1 gun against damaged ships.")],
    "Templar scholar-lords who guard the old world's knowledge and ration the last magic. They steal the world's inventions, and sabotage the rest.",
    ["Archives turn into works and wider drafts", "Saboteurs and spies", "Elite Templar infantry"],
    ["Exposure costs Support", "Slow, defensive army", "Every rite is rationed"])
N["Hierarchy of Dyspek"] = ("Hierarchy of Dyspek", "Cohort · Terrace · Order", ["build", "war"], ["Workers", "Industrialists", "Chancery", "Crown", "Speakers"],
    "none", "#5f6b2e", "Speaker",
    ["Levy", "Conscripts", "Jager", "Sappers", "Dragoons", "Artillery", "Machine Gun Company", "Armoured Train"], ["Survey Sloop", "Monitor", "Torpedo Boat"],
    [U("Terrace Reserve", "Militia", "1W", "1/4", 1, "+1 Power on Terraces."),
     U("Drone Columns", "Line", "2W", "2/5", 1, "Two count as one for footprint."),
     U("Dispatch Riders", "Scout", "3W", "3/7", 1, "+2 Move starting within Spire range."),
     U("Reagent Guns", "Gun", "4W+1M", "4/3", 1, "Spend a soma for +2 Power."),
     U("Inspectorate", "Guard", "5W", "5/4", 4, "+1 Grip on a Terrace."),
     U("Process Engine", "Engine", "9W+3M", "9/3", 10, "+2 Power with a labour cohort.", engine=True)],
    [S("Relay Frigate", "Escort", "4W", "1/3", 7, 1, "Extra guns within Spire range."),
     S("Terrace Squadron", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull in home waters."),
     S("Composite Hull", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Resists the first fleet sabotage.")],
    "Terraced cities where every child is assigned a caste at birth and orders travel by chemical telegraph. Vast, obedient columns of infantry.",
    ["Huge armies (twelve units)", "Instant formation changes near Spires", "Planned labour boosts industry"],
    ["Cohorts must be planned a round ahead", "No mercenaries", "No magic"])
N["Mari Dorion"] = ("The Mari Dorion", "Herd · Hunt · Saddle", ["explore", "war"], ["Army", "Merchants", "Nobility", "Workers", "Clan Council"],
    "none", "#7a5a2e", "Hunt Leader",
    ["Levy", "Conscripts", "Jager", "Hussars", "Uhlans", "Camel Corps", "Horse Artillery"], ["Survey Sloop", "Frigate", "Privateer"],
    [U("Herd Defenders", "Militia", "1W", "1/4", 1, "+2 Power defending a Pasture."),
     U("Frontier Marksmen", "Light", "3W", "3/5", 1, "+1 Power at a hunt marker."),
     U("Clan Riders", "Scout", "4W", "3/8", 1, "Earn 1 Gold on a successful hunt."),
     U("Saddle Guns", "Gun", "4W+1M", "3/5", 1, "Move 5 if all others are mounted."),
     U("Trophy Guard", "Guard", "5W", "5/4", 4, "+1 Power per trophy held, up to two."),
     U("Banner Lancers", "Horse", "5W", "5/6", 4, "+1 Power with a veteran general.")],
    [S("Horse Ship", "Transport", "3W", "0/3", 5, 1, "Carries six cavalry.", carry=6, civil=True),
     S("Contract Cutter", "Escort", "4W", "1/3", 7, 1, "Extra guns during paid scout service."),
     S("Toll Ship", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull next to a home road.")],
    "Horse clans and walled cities of a fallen empire. The best riders in the world, who hire out as scouts and dream of one chief over all.",
    ["Superb, fast cavalry", "Hires out scouts for gold", "Old roads link pastures and cities"],
    ["Weak siege and industry", "Raiding costs Support", "No magic"])
N["Delavresse"] = ("The Crowns of Delavresse", "Liberty · Levy · Fervour", ["war", "build"], ["Army", "Workers", "Industrialists", "Chancery", "Directorate"],
    "casts", "#c0392b", "People's General",
    ["Conscripts", "Jager", "Sappers", "Hussars", "Artillery", "Machine Gun Company", "Landship", "Armoured Train"], ["Survey Sloop", "Monitor", "Torpedo Boat"],
    [U("Citizens' Levy", "Militia", "1W", "1/4", 1, "+1 Power at Fervour 4+."),
     U("Republican Line", "Line", "3W", "3/4", 1, "+1 morale with a veteran general."),
     U("Flying Batteries", "Gun", "5W+1M", "4/5", 2, "Fast guns that unlimber at once."),
     U("Republican Guard", "Guard", "5W", "5/4", 4, "+2 Power defending the capital."),
     U("Old Volunteers", "Horse", "5W", "5/6", 4, "+1 Power in the first fight of a war."),
     U("Commissioners", "Specialist", "3W+1M", "2/4", 4, "Militia abroad ignore morale penalties.")],
    [S("Volunteer Frigate", "Escort", "4W", "1/3", 7, 1, "Extra guns at Fervour 4+."),
     S("Union Squadron", "Line ship", "8W", "2.4/6", 5, 1, "+1 hull in military mode."),
     S("Directorate Ship", "Ironclad", "10W+3M", "3.2/9", 5, 10, "A victory raises Fervour.")],
    "Fourteen peoples who threw out their kings within living memory. Revolutionary fervour fills the ranks, as long as the victories keep coming.",
    ["Mass conscript armies", "Factories built for war", "Fervour makes militia fight like line"],
    ["Defeats drain Fervour", "Generals grow dangerously popular", "Magic costs Fervour"])
N["Vask"] = ("The Confederated Holds of Vask", "Pass · Workshop · Wing", ["explore", "build"], ["Academy", "Army", "Industrialists", "Merchants", "Diet of Holds"],
    "none", "#5a7a9a", "Pass Warden",
    ["Levy", "Conscripts", "Jager", "Uhlans", "Sappers", "Artillery", "Machine Gun Company", "Balloon Corps"], ["Survey Sloop", "Frigate", "Monitor"],
    [U("Hold Rifles", "Line", "3W", "3/4", 1, "+1 Power defending high ground."),
     U("Mountain Guides", "Light", "3W", "3/5", 1, "Mountains cost 2.", alpine=True),
     U("Pass Dragoons", "Horse", "5W", "5/6", 4, "No shock penalty on hills."),
     U("Mountain Batteries", "Gun", "4W+1M", "4/3", 1, "Use passes at cost 1."),
     U("Summit Guard", "Guard", "5W", "5/4", 4, "+1 Power near a friendly airfield."),
     U("Aerokorps", "Specialist", "4W+2M", "0/0", 3, "Aircraft: one sortie a round from an Aerodrome (air rules not built yet).", aircraft=True)],
    [S("Rescue Cutter", "Escort", "4W", "1/3", 7, 1, "Once a game, cancels a grounding nearby."),
     S("Cliff Broadside", "Line ship", "8W", "2.4/6", 5, 1, "Extra guns near friendly high ground."),
     S("Observation Ship", "Ironclad", "10W+3M", "3.2/9", 5, 10, "Spotting gives extra guns.")],
    "Mountain holds that share roads and passes, and now the sky. Precision workshops build the first powered aircraft, and licence them abroad.",
    ["The first aircraft", "Mountain troops hold the passes", "Workshops from mines and mills"],
    ["Small army", "Selling licences arms rivals", "No magic"])

lore = json.load(open(LORE)) if os.path.exists(LORE) else {}
old = c.get("NATIONS", {})
defaults = {"perks": [], "sig": "Imperial Firman", "tags": [], "unique": None, "favoured": ["gold", "military", "cycle"]}
CUSTOM_BASE = {"Great Houses": "Nobility", "Caravan Masters": "Workers", "Shareholders": "Merchants", "Spire Wardens": "Industrialists",
               "Holy Sisterhood": "Clergy", "Undying Court": "Crown", "Archivists of the Great See": "Academy", "Vault-Keepers": "Academy",
               "Calculating Foundries": "Industrialists", "Earthmover Guild": "Workers", "Conductors' Union": "Workers", "Masquerade": "Chancery",
               "Pact-Holders": "Clergy", "Templar Conclave": "Academy", "Speakers": "Chancery", "Clan Council": "Army", "Directorate": "Chancery",
               "Diet of Holds": "Merchants"}
for e, b in CUSTOM_BASE.items():
    for t in ["ESTATE_CARDS", "ESTATE_ISSUE", "ESTATE_WANTS"]:
        if e not in c[t]:
            c[t][e] = copy.deepcopy(c[t][b])

nations, nunits = {}, {}
for key, (full, motto, plans, est, magic, col, cmdr, cl, cs, nl, ns, play, strong, weak) in N.items():
    o = old.get(key, {})
    lo = lore.get(full) or lore.get(full.replace("'", "’")) or {}
    txt = lo.get("text", "")
    sents = re.split(r"(?<=[.])\s+", txt)
    imp_n = 2
    nations[key] = {
        "name": full, "motto": motto, "plans": plans, "estates": est, "magic": magic, "colour": col, "commander": cmdr,
        "common": cl + cs, "national": nl + ns,
        "impression": " ".join(sents[:imp_n]), "origins": " ".join(sents[imp_n:]), "caption": lo.get("caption", ""),
        "play": play, "strengths": strong, "weaknesses": weak,
        "perks": o.get("perks", defaults["perks"]), "sig": o.get("sig", defaults["sig"]), "tags": o.get("tags", defaults["tags"]),
        "unique": o.get("unique", defaults["unique"]), "favoured": o.get("favoured", defaults["favoured"])}
    nunits[key] = nl + ns
c["NATIONS"] = nations
c["NATION_UNITS"] = nunits
c["COMMON_UNITS"] = COMMON_LAND
c["COMMON_SHIPS"] = COMMON_SEA
json.dump(c, open(P, "w"), indent=1, ensure_ascii=False)
tot = {k: (len(v["common"]), len(v["national"])) for k, v in nations.items()}
print(len(nations), "nations;", len(COMMON_LAND), "common land,", len(COMMON_SEA), "common sea")
print(tot)
