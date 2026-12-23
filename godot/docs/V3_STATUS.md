# Rules v3 in Godot: status

## In (behind rule flags, all on by default)

| Feature | Where | Flag |
|---|---|---|
| Mini-hex map: terraced heights, water hexes, clean territories (4+ hexes), outlines only | map3d/minihex.gd, map3d.gd, terrain.gdshader | `Map3D.minihex` (0.19) |
| Territory types (19) assigned at worldgen | core/terrain.gd `assign_types` | always |
| Fog of war per player (unexplored blank and flat, explored greyed, units hidden) | map3d/minihex.gd `fog`, `Map3D.viewer` | viewer >= 0 |
| Mini-hex ownership in the rules (`s.hown`), synced from territory owners | core/rules.gd `init_hexes`, `sync_hexes` | `minihex_rules` |
| Random land expansion: 3-7 hexes, priorities, majority takes a territory, border disputes | `expand_hexes` | `minihex_rules` |
| Region actions: Produce (Works + territory-type yields), Muster, Trade, Expand; Sway and covert ops are intrigue plays paid with spies | `legal_plays`, `play_intrigue`, `produce_types` | `v3_actions` |
| Court cards spent when played | `play` | `court_spent` |
| End-of-round draft of 3 cards, skip pays or costs by deck size | `draft` | `draft` |
| Storage from territory types | `type_storage` | with types |
| Generals (3 offered, specialty effects in battle) | `pick_general`, `army_edge` | always |
| Formations (line, column, cordon, massed, entrenched): battle edge; change takes a round | `army_edge`, `cpu_formations` | always |
| Global Unrest meter, Summits with attend/boycott and 6 measures | `world_round`, `summit` | `v3_world` |
| Old kingdoms decline: outlying provinces break free | `world_round` | `v3_world` |
| Race to target (40 at 4-5 seats, 36 at 6-8) with a 3-round countdown, cap 24 rounds | `world_round`, Match | `race`, `race_target` |

| Movement in mini-hexes: slowest unit's move stat, formation bonus, terrain x hex distance, roads/rails | core/terrain.gd `army_mp`, `step_cost` | `minihex_rules` |
| Footprints: Cordon blocks neighbouring territories; enemy armies cut routes at their far end | `enemy_near`, `route_cut` | `minihex_rules` |
| The 16 new nations in data (estates incl. own estate cloned from a base estate, special units cloned from close v2 units, perks approximated) | data/content.json, /tmp/nations_v3.py | always |

| Finite Veil Reserve (40 + 6 per seat): rites spend it, dearer below half, magic ends at 0; never-cast nations | `veil_spend`, magic.gd `rite` | `veil_reserve` |
| Voyages drift to a random free coast near their heading (Tavaru excepted) | `voyages_round` | `v3_voyages` |
| War by marching in; no attack on a Defensive Ally (relations 9+ stands in) | `march_declares`, military.gd `attack` | `v3_war` |
| Coastal Battery (built on coasts; shells enemy fleets in adjacent seas each round) | `build_options`, `coastal_round` | always |
| Peace talks inside the round, before battles: offer, one counter each, accept | military.gd `peace_talks_v3` | `v3_peace` |
| Battle odds estimate for the UI | military.gd `battle_odds` | - |
| Fog of war for CPU planning (unseen enemy armies removed from its snapshot) | match.gd `_apply_fog` | `cpu_fog` |
| Nation powers beyond perks (Adrora, Abnite, Amoridad, Aurebor, Khasadar, Kahedriya, Mari Dorion, Qolla, Ascended Emperor) | `nation_setup`, `nation_round`, hooks | - |
| Simultaneous play with human seats: begin_plan / submit_plan on a private copy, Commands logged as orders; round modes (timed / ready, last-player clock) | match.gd | `round_mode` |

| Support 0-6, petitions in rounds 4/8/12/16 by the least content estate (+1 VP / -1 Support) | `Society3.petitions_round` | `v3_society` |
| Ministers: Appoint Minister offered in the draft at Support 5+; one seat (two with 4 Cities); estate powers | `Society3.seat_minister` | `v3_society` |
| 4th-Energy roads, one per generic estate, Support 3+ (nation estates' roads: not yet) | `Society3.roads_round` | `v3_society` |
| The Bazaar: four court cards for 2-5 Gold, one rotates each round | `Society3.bazaar_round`, order `bazaar` | `v3_society` |
| Defensive Alliances as a record: relations 7+, 6 rounds, 1 Gold/round, shared sight, calls to arms, Stand Ready | `Society3` | `v3_society` |
| Border disputes and same-hex settling: odds from the factors, then a roll; Claim Dispute card | `Society3.contest` | `v3_society` |
| Double time (1 Energy or Forced March), formation orders, footprints | `Society3.double_time`, order `formation` | - |
| Summit called a round ahead; people set attend / Aye-Nay / Renown | `call_summit`, order `summit` | `v3_society` |
| Draft skip pays the person correctly; declare war as an order | `apply_choice`, order `declare` | - |
| Field-manual UI: resource bar, card faces, army panel, hand-over screen, draft dialog, timers, odds, fog toggle, territory emblems | ui/fm*.gd, ui/game.gd, tools/gen_fm_ui.py | - |

| 18 nations from the world bible (lore, estates, magic stance, plans); common unit pool (21 land, 9 sea) with per-nation access; 6 land + 3 sea national units each | tools/build_nations.py, military.gd `_roster` | - |
| Nation deal (3 offered at up to 6 seats, 2 at 7-8) and the choosing screen with field-manual nation plates | match.gd `deal`, ui/choose.gd | - |
| Roads generated with the world on mini-hexes (spanning tree of towns); rails laid along roads when built; roads/rails wear out after 3 battles on a hex; build-roads option | terrain.gd roads section, map3d `build_roads` | - |
| One height per territory; neighbours differ by at most one level; decorative relief inside mountain and hill territories | minihex.gd `_flatten` | - |

## Not yet

- Nation-specific mechanics: proposed in the unique-mechanics doc, not built. National unit effects are text only.
- Real card paintings (the card pictures are drawn placeholders; see the art prompt pack).
- Online simultaneous planning (hot-seat works; online peers still plan one at a time).
- Balance pass: nobody reaches the 42-point race target at 4 players (mean 29), alliances never form (relations rarely reach 7), border disputes almost never happen (few rival hexes meet).
