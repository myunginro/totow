# Building rulebook v4

`rulebook_v4.md` is the source of truth for play. This file is the build contract: where each rule lives in the code, the
shared data, and the rulings made where the rulebook is silent. Paths are relative to `godot/`.

## 1. What goes, what stays

**Cut from the code** (no toggle, delete the path once its replacement works): world market and prices, export orders, storage
limits and storage buildings, tiers (`level`) and tier upgrades, Taxes, hex resources as income, Cities, Famine, Summit and Global
Unrest and measures, Bazaar, petitions, Ministers, `est` support floats, mobilisation, v3 morale, formations and Double time,
wonders built from the row, concessions/invest, imports, 16 awards, Dominion/Development milestones, keenness peace stances,
turbulence, mages, spies as a currency, watchers, enhancements (`enh`), signature cards (`S:`), v3 nation perks,
organic growth, disposition and lean, city-state quests.

**Stays:** world generation, territories and holdings (`core/territories.gd`), mini-hexes, terrain, height, rivers, roads and
rail, fog, unit and ship lists, simultaneous planning on snapshots, order log and replay.

**Goods** are `Grain`, `Materiel`, `Luxuries`, `Fuel` (`Rules.GOODS`). `Steel` is `Materiel` everywhere.

## 2. Data

`Content.load_all()` loads `data/content.json`, then every `data/v4/*.json` in name order, whose top-level keys replace those of
content.json. New v4 content goes in `data/v4/<module>.json`. All tuning numbers go in a table there, never in code.

| File | Tables |
| --- | --- |
| `core.json` | `V4` (numbers), `TYPES` (territory types), `CARDS4`, `ISSUES4`, `MARKET` |
| `developments.json` | `DEVELOPMENTS`, `DEV_COST` |
| `war.json` | `WAR`, `GENERALS4`, `UNITS4` (name -> {works, goods, power, move, role, gate, tags, sea, guns, hull, note}) |
| `estates.json` | `ESTATES4` (28 estates: like, hate, grievance, patronage, tree) |
| `diplomacy.json` | `DIPLOMACY`, `OPERATIONS`, `ROUTES` |
| `world.json` | `WONDERS4`, `CIRCLES4`, `RELICS4`, `KINGDOMS`, `VOYAGES`, `STANCES` (nation -> magic stance) |

## 3. State

New `GameState` fields (all in `Snapshot.STATE_PROPS`):

| Field | Shape |
| --- | --- |
| `devs` | tid -> Array, in build order, of `{"id", "by": pid, "from": round it starts working, "ruin": bool, "cold": bool}`; read it through `rules.dev` (section 13) |
| `people` | tid -> int, for every land territory |
| `coal` | tid -> true: a Mine that gives Fuel instead of Materiel |
| `projects` | Array of `{"id", "pid", "kind": "develop"\|"build"\|"restore", "tid", "region", "what", "into", "cost", "left"}`, oldest first |
| `sieged_spent` | tid -> `{key: n}` spent this round inside a besieged territory |
| `prebuilt` | tid -> development id; came with the land, uses no slot |
| `occ` | tid -> pid of the occupier (the owner is unchanged) |
| `restless` | tid -> true |
| `wonders` | tid -> `{"name", "found": bool, "restored": bool}` |
| `trade` | Array of routes, see section 7 |
| `treaties` | Array of `{"id", "kind", "a", "b", "from", "until", "public", "surety": {pid: terms}, "data": {}}` |
| `offers` | Array of offers, see section 7 |
| `payments` | Array of `{"from", "to", "what": {key: n}, "left": rounds, "why"}` paid at each Upkeep |
| `grievances` | `"holder|against"` -> `{"why", "round", "spy": bool, "forever": bool}` |
| `next_id` | int, for routes, treaties and offers |
| `playback` | Array of what the last resolve did, in order, for the map to act out (section 8) |

New `PlayerState` fields: `priority` (region name or ""), `harvest` (Grain brought in this round), `hunger` (rounds in a row people went short), `rail_cold` (bool), `favour` {estate: 0..5}, `objectives` {estate: `{"id", "progress"}`}, `estate_log` {estate: `{"rose": round,
"done": [ids], "fourth": bool, "five": bool}`}, `patronage` [estates at 5], `upgrades` {card: "draw"|"cheaper"|"plus"},
`unlocked` [development ids], `kept` {source: points}, `relics` [names], `agents` {rival pid: n}, `relations` stays in
`s.rel`. `renown` starts at 3, max 10. `works`, `gold`, `stock`, `energy`, `hand`, `deck`, `discard`, `policies` (laws) stay.

A holding (`s.regions[n]`) gains `offer` [4 development ids], `charter` (id or ""), and keeps `terr`, `owner`, `imps`
(City, Fort), `rail`. `level`, `enh`, `unrest`, `content`, `lean` are no longer read.

**Cards** are strings: `R:<holding>`, `C:<court card>`, `I:<issue>@<where>`, `T:<treaty id>`. An upgrade applies to every copy of
that card the player holds.

## 4. Modules

Each is `extends RefCounted`, no `class_name` (load with `preload`), `var s: GameState`, `var rules` (untyped), `func _init(state, r)`.
`rules` holds them under the given name and clears them in `dispose()`.

| `rules.` | File | Does | Called by rules |
| --- | --- | --- | --- |
| `dev` | `core/v4/developments.gd` | offers, cost, build, output, riders, capture, raze | `setup()`, `territory_output(tid) -> Dictionary`, `region_output(r)`, `on_play(p, r, action)`, `cost(r)`, `can_build(p, r, id, tid)`, `build(p, r, id, tid, free := false)`, `refill(r)`, `raze(army)` |
| `iss` | `core/v4/issues.gd` | Issues: add, penalties, resolve | `add(p, name, where := "")`, `can_resolve(p, card)`, `resolve(p, card)`, `penalties(p)` at end of Plan |
| `disp` | `core/v4/dispatch.gd` | the Dispatch and Markets | `offer(p)`, `take(p, index)`, `market(p) -> Array`, `buy(p, ware, arg)` |
| `score` | `core/v4/score.gd` | live scoring, race | `breakdown(p) -> {source: points}`, `total(p)`, `check_race()` |
| `est` | `core/v4/estates.gd` | favour, objectives, rewards | `setup()`, `on_event(kind, pid, data)`, `upkeep(p)`, `has_patronage(p, estate)`, `mood(p, estate)` |
| `dip` | `core/v4/diplomacy.gd` | offers, treaties, grievances, renown, war score, peace | `propose(p, offer)`, `answer(p, id, yes, counter := {})`, `cpu_answers(pid)`, `upkeep()`, `break_treaty(p, id)`, `allied(a, b)`, `treaty(a, b, kind)`, `grievance(holder, against)`, `add_grievance(...)`, `renown(p, n, why)`, `declare(p, q)`, `play_treaty(p, id)` |
| `spy` | `core/v4/spies.gd` | agents, operations, Watch, Sweep | `place(p, rival)`, `odds(p, op, target) -> {"success","quiet","exposed"}`, `run(p, op, target)`, `sweep(p)` |
| `trade` | `core/v4/trade.gd` | routes | `destinations(p, r) -> Array`, `open(p, r, dest)`, `slots(p)`, `upkeep()`, `embargoed(a, b)`, `active(p) -> Array` |
| `war` | `core/v4/war.gd` | armies, orders, movement, battles, occupation, sieges, navy missions | `resolve_movement()`, `upkeep()`, `set_order(...)`, `odds(...)`, `new_army(pid, tid)` |
| `con` | `core/v4/contest.gd` | the one contest formula | `odds(att_strength, def_strength, att_edge, def_edge) -> float`, `roll(...)` |
| `won` | `core/v4/wonders.gd` | wonders | `setup()`, `find(tid, pid)`, `holder(tid) -> int`, `restore(p, tid)`, `power(pid, name) -> int` (0, 1 held, 2 restored) |
| `veil` | `core/v4/veil.gd` | Reserve, circles, rites, strain, Rifts, Horrors | `setup()`, `court(p, r)`, `rite(p, r, over, target)`, `upkeep()`, `spend(n)` |
| `king` | `core/v4/kingdoms.gd` | old kingdoms: relations, arrears, Patron, annex, decline | `setup()`, `pay_arrears(p, k)`, `patron(k) -> int`, `annex(p, k)`, `upkeep()` |
| `ppl` | `core/v4/people.gd` | people, food, growth, staffing, Fuel, projects, besieged land | section 13 |
| `settle` | `core/v4/settle.gd` | Expand by land and sea, border disputes, first landings | `range_of(p, r, target) -> [lo, hi]`, `expand(p, r, target)`, `headings(p, r)`, `voyage(p, r, heading)`, `upkeep()` |

Not a module on `rules`: `core/v4/foresight.gd` (static, read-only) predicts what a play or order would raise and what the estates would say to it, for the notes under their portraits: `of_play(rules, p, card, action, arg)`, `of_order(rules, p, kind, args)`, `reactions(rules, p, deeds)`. A new event, objective check or order that estates care about needs a line there too.

**What the estates say** is data: `data/v4/estate_lines.json` (table `ESTATE_LINES`), read by `core/v4/estate_voice.gd` (`line`, `vars_of`, `after_key`, `mood_key`, `salt`). To add lines, fill the lists under `estates.<name>.lines`, following the file's `_guide`; `moments` says what each key means and which `{slots}` it has; an empty list falls back to `defaults`. After estates or objectives change, run `godot --headless --path . -s tools/sync_estate_lines.gd` (`-- --check` only reports, exit 1 on problems): it adds and removes slots and sets written lines that no longer apply aside under `unused`. A new event that `foresight.gd` predicts also needs a line in the tool's `FORETOLD` and `OF_EVENT` tables.

**Helpers on `rules`:** `gain(p, key, n)` for every resource change (`gold`, `works`, `energy`, `renown`, or a good; never below 0,
no upper limit but Renown 10), `can_pay(p, {key: n})`, `pay(p, {key: n})`, `event(kind, pid, data)`, `at_war(a, b)`,
`owner_of(tid) -> int`, `holder_name(tid)`, `territories_of(pid) -> Array` of tids.

**Military buildings** (`"family": "military"`, `"effect": {"trains": [roles]}` in `developments.json`): `war.why_not_raise(p, r, t)` and `war.trainer(t)` in `core/v4/war.gd` (roles raised anywhere: `FREE_ROLES`), enforced in `war._may_raise_at` and `rules._check_muster`. Hired mercenaries (card or Market) need none. `dev.refill()` keeps `dev_offer` (core.json, 4; the Dispatch keeps `offer_size`) on offer, one of them military when it fits; `dev.estate_family()` shows the estates a Rider. Computers: `Cpu.arms_value()`, weights `arms*` in `ai.json`. The muster list is `ui/game.gd` `_muster_view` / `_muster_locked`.

## 5. Events

Modules never call the estates directly; they call `rules.event(kind, pid, data)`. Objectives and likes listen to these.

`treaty_signed` `treaty_kept` `peace_signed` `word_broken` `territory_gained {tid, how}` `territory_lost {tid, how}` `rift_closed`
`issue_resolved {name}` `rite_cast_in {tid, by}` `battle_won {against}` `battle_lost {against}` `upkeep_peace {rounds}`
`warship_built` `sea_battle_won` `harbour_blockaded` `route_opened {to, sea}` `route_cut` `war_declared {on}`
`war_with_partner {on}` `built {id, tid, family, type}` `town_grown {tid}` (reaches 6 people) `rail_built` `restored {wonder}` `occupied {tid, type}`
`grain_spare` `hunger` `turned_restless {tid}` `razed {tid}` `operation_won {op}` `agent_exposed` `upkeep {}` (once a player a round)
`mustered {unit}` `coast_landed` `kingdom_paid` `paid {key, n}`

## 6. The round in code

| Step | What |
| --- | --- |
| Start | draw to 5; energy; standing |
| Plan | plays apply at once on the player's own snapshot and are logged; armies only store their order; offers act at once on the real state |
| End of Plan | Issue penalties for Issues still in hand |
| 1 Home | Levy, Develop, build, muster, laws, issues, courting circles, rites |
| 2 Expansion | Expand, voyages |
| 3 Intrigue | operations, Watch, Sweep |
| 4 Diplomacy | declarations; treaties that end |
| 5 Movement | `war.resolve_movement()` |
| 6 Deliveries | nothing to do: deals pay at once or at Upkeep |
| Upkeep | in this order: leftover Works into projects, the rest lost; base output and Yields paid; routes; payments; treaties; people eat, armies eat, growth or loss; Fuel burns; Gold upkeep (Debt Due); wars; Veil; kingdoms; estates; score and race |
| Dispatch | offer 3 cards |

Works paid at Upkeep are next round's labour. At setup each player is paid one round of base Works.

## 7. Orders and offers

Orders go through `Rules.order(p, kind, args: Dictionary)`; `args` holds plain values only and is logged as it is, so `replay()` is just
`order()` again on the real state. Commands from the interface are `{"type": kind, ...args}` and pass straight through.

| kind | args |
| --- | --- |
| `play` | `card`, `action` (`levy`, `muster`, `expand`, `voyage`, `develop`, `caravan`, `card`, `resolve`, `treaty`), `arg` (action's own dictionary) |
| `build` | `what` (`fort`, `rail`, `road`, `wilds`), `tid`, `into` |
| `march` | `army`, `hex` [x, y], `cover` [[x, y], ...], `storm` bool |
| `hold`, `entrench`, `burn` | `army` |
| `raze` | `army`, `id` (which development; left out = the newest) |
| `priority` | `region` ("" clears it) |
| `sail` | `fleet`, `to`; `mission` | `fleet`, `mission` (`patrol`, `escort`, `raid`) |
| `embark` | `army`, `fleet`, `to` tid |
| `declare` | `on` pid or kingdom name |
| `break` | `treaty` id |
| `arrears`, `annex` | `kingdom`; `annex` with `tid` forces the annexation of an occupied territory |
| `court` | `tid`; `restore` | `tid` |
| `choice` | `index` (-1 declines) |
| `offer` | `offer` (below) |
| `answer` | `id`, `yes`, `counter` (an offer, or left out) |
| `claim_rebel` | `tid`, one of `rules.claimable(p)` |

A choice waiting for a human (`p.pending`) is `{"kind", "options", "ctx"}`: `general`, `reward`, `dispatch`, `market`, `card`.

**An offer:** `{"id", "from", "to", "give": terms, "get": terms, "treaty": {"kind", "rounds", "public", "against"}, "surety": {"from": terms, "to": terms},
"state": "open"|"accepted"|"refused"|"countered", "round"}`. Terms: `{"gold", "Grain", "Materiel", "Luxuries", "rounds", "cede": [tids],
"spare": bool, "settle": tid, "merchant": id, "dossier": pid, "honours": 1, "reparations": 1, "embargo": pid}`. `treaty.kind`: `Trade Pact`, `Defensive Alliance`,
`Non-Aggression Pact`, `Embargo`, `Peace`.

While a player plans, `Match` applies an offer or an answer to the real state and to the planner's snapshot alike. A CPU answers at once. An
offer to a person stays open until the end of their next Plan (hot-seat players plan one after another). Stores are secret, so
`dip.check(o)` says nothing about what the other side can pay; `check(o, true)`, used on accepting, does.

**A route:** `{"id", "owner", "from" tid, "to" tid, "sea", "state": "journey"|"standing"|"captured", "left" rounds, "pay", "gain", "path": [[x,y],...], "cut": bool}`.

## 8. Movement, for the war module and the map

An army is `{"id", "owner", "reg", "ter", "hex", "cover", "units": [{"t","hp"}], "general", "order", "dug": 0..3}`.
`general` holds `spec`, `vet`, `name` and `nth` (the how-manieth general of the nation: it seeds the offer and the name, since an army's id in a plan
is not its id at resolution). Names: `data/v4/general_names.json`; order `rename` {army, name}.
Planning never moves it: `march` stores `a["order"] = {"kind": "march", "hex", "cover", "path", "storm"}`, and the map draws it as an arrow and
a ghost frontage. A new order replaces the old one; no order means Hold.

`resolve_movement()` moves everyone together, one move point at a time. It appends to `s.playback`:
`{"t": "march", "army", "path": [[x,y],...], "cover": [...]}`, `{"t": "battle", "hex", "att", "def", "odds", "won", "losses"}`, `{"t": "retreat", ...}`,
`{"t": "occupy", "tid", "by"}`, `{"t": "sail", ...}`, `{"t": "sea_battle", ...}`, `{"t": "horror", ...}`. Fog lifts along the path (`MiniHex.scout`).

## 9. Bases and outlines on the map

- An army has no base: `map3d/pieces/army_mass.gd` fills each hex it covers with small men (or a stack of counters), and one outline
  (`army_ring.gdshader`) runs round them all. Unit bodies are men, horses and guns only,
  with their feet at `BASE_H`: never a base of their own. Only the lead piece has the banner and the count.
- A building in `Structures.PLOTS` (and every wonder and landmark) gets a level paved plot with a pen line round it, made from its own footprint.
  Add a new important building to that list; don't model a plinth.
- Lines round low things are ribbons: `InkLook.edge_mesh(loops)` with `InkLook.edge()`. `ink_post` draws only lines at breaks in depth.

Pieces, orders and the replay (`map3d.gd`):

- `UnitBodies.kind_of(unit)` / `ShipBodies.kind_of(unit)` choose the figures. Each hex of one's own army shows another of its kinds of unit;
  a rival's army is always plain infantry, because rivals can count units but not tell them apart.
- `show_state()` acts out `state.playback` once per round and viewer (`round_play.gd`): marches and sailings together, battles, retreats.
  Hot-seat sets `hold_play` until the handover is dismissed, then calls `play_round()`. `is_playing()` is true meanwhile; a click ends it.
  Pieces being moved are "held", so `_sync_armies` / `_sync_fleets` leave them alone.
- The state is changed in place by a round, so anything the map remembers from before must be a deep copy (`_last_seen`, `_last_ships`).
- Fleets lie at `_sea_spot(sea, k)`, in open water: the middle of a sea can be on land. Courses go round the coast (`_course`).
- `_draw_signs()`: trade routes, occupied and Restless land. `show_orders()`: planned moves. Both are drawn from the state on refresh.
- `rules.ter.holder(tid)` is an int, an old kingdom's name or null: compare with a player through `rules.owner_of(tid)`.

## 10. Fog

`MiniHex.fog(state, pid)`: own land (and one hex round it), armies, fleets, allies' sight (Defensive Alliance), the path of own trade
routes, and lookouts (`sight` of a working development or a held wonder). An army sees 2 hexes, +1 with cavalry or balloons, +1 under a
Pathfinder, +1 from high ground. Agents no longer give sight.

## 11. Rulings

Where the rulebook is silent or disagrees with itself. Change them here and in the rulebook together.

1. **Territory types** are the 14 in the table. The world's Fishery becomes Harbour on a coast that has none, else Pasture; Vineyard becomes
   Plantation; Quarry and Prospect become Mine; Post Town becomes Market Town; Marsh becomes Wilds.
2. **Works** paid at Upkeep are for the next round, so leftovers flow into projects first and the rest is lost.
3. **Renown** (1 point at 6+, 2 at 9+) belongs in the scoring table.
4. **A contest:** chance = `A^1.5 / (A^1.5 + D^1.5)`, plus 8 points per edge, each side's edge at most 3, kept within 3 and 97 per cent.
5. **Restless and occupied** are marks on a territory, not on a region. A region card costs 1 more if any of your territories in it is Restless.
6. **A rebel territory** goes to the nearest old kingdom that borders it, else it turns wild.
7. **Garrison:** 1 Militia per 3 people (at least 1), +1 Line with a Fort, Garrison Town or capital.
8. **Offers** sent to a person last until the end of their next Plan.
9. **National mechanics** wait for their own design. National units exist with their stats; v3's nation perks are gone.
10. **Old saves** do not load.

## 12. The interface

`ui/game.gd` (`g` below) is the shell: head plate, resources, hand, drag boxes, side panel, choices, map clicks, march orders. Each menu popup is
its own file in `ui/panels/`, `extends RefCounted`, with `static func fill(g, box: Control, p: PlayerState) -> void`, called on every refresh
with an empty `box`. State that must outlive a refresh (a half-written offer, an open tab) lives in `static var`s of the panel, keyed by pid.

| Menu | File | Shows |
| --- | --- | --- |
| Units | in game.gd | the army list, fleets |
| Goods | `panels/goods.gd` | the ledger (`rules.ledger(p)`), trade routes, payments owed |
| Nations | `panels/nations.gd` | nations, Renown, wars and war score, treaties, offers, grievances, agents and operations |
| Estates | `panels/estates.gd` | `rules.est.view(p)` |
| Wonders | `panels/wonders.gd` | wonders, relics, circles and rites, the Veil and Rifts, old kingdoms |
| Score | `panels/score.gd` | the race: `vp_src`, targets, countdown, awards |
| Log | in game.gd | dispatches |

What panels may use of `g`: `g.m.rules`, `g.m.state`, `g.me`, `g.send(cmd)` (the only way to change anything), `g.refresh()`, `g._my_turn()`,
`g._open_menu(name)`, `g._close_menu()`, `g._columns(box, ratios)`, `g._h(box, text, size)`, `g._line(box, text, size, colour, kind)`,
`g._empty(box, set, picture, caption)`, `g._emblem(civ)`, `g.show_place(tid)` (closes the menu, moves the map there and selects the region) and
`g.pick_place(hint, allowed: Callable, then: Callable)` (closes the menu; the next click on a territory with `allowed.call(tid)` true calls
`then.call(tid)`; Escape or a right click cancels). Build with `FM.*`; look at `context/docs/ui_review.md` for the style guide.

- Show only what the player may know: other nations' hands, goods, secret treaties and agents stay hidden unless a Dossier shows them.
- An action that can't be done is shown greyed with the reason (`check` / `why_not` / `check_play()["why"]`), never hidden without a word.
- `trade.destinations()` takes up to 30 ms: call it only for the card or region being shown, never in a loop over the hand.
- Names of places, kingdoms and log lines go through `Names`.

**Shortage picker** (`ui/panels/supply.gd`): the "supply" choice of section 14. **Alerts:** `ui/alerts.gd` `gather(rules, p, log)` returns what needs attention
(`urgent`, `notice`, `news`; one function each, listed in `checks`), `ui/alert_slips.gd` draws the slips, `ui/panels/alerts.gd` the full list. News is read from the
wording of log lines: whoever rewords a line in core must check `_news`. Sealing asks first while an urgent alert is open (setting `confirm_alerts`).

**Unit, army and fleet cards** come from `ui/unit_card.gd` (`unit`, `chip`, `army`, `fleet`): name plate, trait labels, headcount, then icon + label +
number + bar. Use it wherever a unit or army is described; don't write its numbers as text. A trait is listed in `TRAITS` only if a rule reads its tag.

## 13. People, food, labour, Fuel

`core/v4/people.gd` (`rules.ppl`). Its numbers are the table `PEOPLE` in `core.json`; a development has `"housing": n` and, if it has a running cost, `"upkeep": {good: n}` (section 14).

| Call | Gives |
| --- | --- |
| `count(tid)`, `capacity(tid)`, `base_capacity(tid)` | ints. Capacity = base by type + housing of every standing development, `prebuilt` included |
| `staffing(tid)` | Array of `{"id", "housing", "staff"}` for its Yields in build order (`prebuilt` first) |
| `share(tid, n, housing, staff)` | a Yield's number after staffing: all, half rounded away from zero, or 0 |
| `region_people(r)`, `muster_cap(p, r)` | people in the region that count (not occupied); units one Muster may raise: `max(1, people / 3)`, + the `muster_more` Rider |
| `off_land(tid)` | people here who feed themselves: `PEOPLE.off_land` (2), at most the base capacity |
| `total(pid)` | people who count for Prosperity |
| `food(p)` | `{"harvest", "people", "armies", "eaten", "spare", "short"}` expected at the next Upkeep |
| `forecast(p)` | `{"arrive": [tids], "leave": [tids]}`: the same seeded draw the Upkeep will make |
| `add(tid, n)`, `lose(tid, n)` | the only ways people change |
| `besieged(tid)` | an army's `siege.tid` is tid |
| `can_pay_at(p, tid, cost)`, `pay_at(p, tid, cost)` | like `rules.can_pay/pay`, but a besieged territory pays from its own output, less `s.sieged_spent` |
| `fuel(p)` | `{"rail", "devs", "units", "need", "short"}` |
| `projects(p)`, `may_start(p, tid, cost) -> why`, `start(p, project)` | open projects; "" if this cost could become one; pays the goods and adds it |
| `upkeep_projects()`, `upkeep_food()`, `upkeep_goods()` | the Upkeep steps, called by rules |

`rules.dev`: `built(tid)` standing entries, `ruined(tid)`, `slots(tid)`, `free_slot(tid)` (open projects count as taken), `newest(tid)`, `wreck(tid, id := "")` (ruins one and drops projects there),
`base_out(tid)` (base output with base Works and coal). `territory_output(tid)` is base + staffed, fuelled Yields, and {} for occupied, Restless or besieged land; `raw_output(tid)` ignores the siege.

- `check_play()` and `check_build(p, what, tid, into) -> {"price", "why", "project": bool}`: `project` is true when it can only be started as a project. The order is the same either way.
- **Muster:** `arg = {"units": [names], "tid", "army"}`; every unit is paid for and takes one place, ships too. `army`: `War.NEW_ARMY` (-1), or the id of an army in the region; left out (computers), the units join whatever army is at hand, else form one. Mercenaries, rewards and rites still place their units that way. Armies and fleets formed in a plan get other ids at resolution: the log entry lists them under `made`, and `Rules.alias` translates later orders.
- **Armies** gain `morale` 0..3 (missing = 3) and `hungry` (rounds unfed). A unit that went without its running cost, `u["cold"] = true`, has half power and move. `war.running(t)`: its `upkeep`; `war.burns(t)`: whether that has Fuel in it.
- **Old kingdoms'** land starts at its base capacity and stays there. Wild land has no people; a territory newly owned by a nation has at least 1.

Rulings: 11. When Grain is short, people eat first, then armies in the order they were raised. 12. `harvest` counts what land, Levies, cards and deals brought in, less Grain given away, so passing
Grain back and forth grows nobody. 13. A new development goes in the place of a ruin if there is one, at half price. 14. The same development can't stand twice in one territory. 15. Units, caravans and
settlers can't be projects. 16. A besieged territory's project gets only the labour made there.
17. The Disorder of hunger comes on the second hungry round and each one after, one card a territory. 18. Rail Fuel is rounded up: 1 rail burns 1. 19. A territory never loses its last
person. 20. Mines in Coal and Oil regions give Fuel, and 25% of the others. 22. A besieged territory feeds only its people above `off_land` from its own Grain; land below `off_land` recovers 1 a round,
outside the growth limit, and may get a settler from spare Grain in the same round. 21. Wonders' fixed goods are paid with income, before anyone eats.

## 14. Running costs and shortages

- **Data:** `"upkeep": {good: n}` on a development (`developments.json`) or a unit or ship (`war.json`), with any of `gold, Grain, Materiel, Luxuries, Fuel`. No entry = free.
  Rail costs 1 Fuel per 2, rounded up. An army's Grain (1 per 2 units) and mercenaries' wages are separate and come first.
- **Sinks:** `ppl.sinks(p)` -> Array of `{"key", "kind", "tid", "name", "need": {good: n}, "on": bool}`, sorted by territory. `kind`: `dev` (one building), `army` and `fleet` (all its units with a
  running cost together), `rail` (the whole network). `key`: `"dev|tid|id"`, `"army|id"`, `"fleet|id"`, `"rail"`. Besieged land's buildings are left out: they pay from their own output, oldest first.
- **Upkeep:** `ppl.upkeep_goods()`. If the stores cover every sink, all are paid. Else each sink that needs none of the scarce goods is paid, and the others go cold and wait for the choice.
- **The choice:** `p.pending` gets `{"kind": "supply", "options": [sinks], "ctx": {"short": {good: missing}}}`, first in line. Answer: order `choice` with `{"index": 0, "picks": [keys]}`; index -1 supplies nothing.
  Picks are paid in the order given, as long as the stores last. A computer answers during Upkeep through `brain.decide(rules, p, "supply", options, ctx)`, which returns the keys.
- **Forecast:** `ppl.running(p)` -> `{good: {"rail", "devs", "units", "need", "short"}}` for the next Upkeep; `ppl.fuel(p)` is its Fuel entry.
- The code is `core/v4/supply.gd`, called through `rules.ppl`. While a pick that needs Gold waits, land and wages can't take that Gold. An unanswered choice lapses when the round resolves.
- Not charged: developments on a region card (charter and extra slots), which have no idle state.
- An idle sink keeps the old marks (`s.prebuilt_cold` for buildings that came with the land): `cold` on a building or a unit, `p.rail_cold`. A cold unit has half power and move, whichever good it lacks.
