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
| `core.json` | `V4` (numbers), `LAND` (what territories give), `CARDS4`, `ISSUES4`, `MARKET` |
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
| `wars` | Hostile pairs, `"a|b"` -> `{"a", "b", "from", "last": round of the last hostile act, "att", "battles", "score": {"pid": n}, "why": {"pid": [[text, n]]}}`; `b` may be an old kingdom |
| `treaties` | Array of `{"id", "kind", "a", "b", "from", "until", "data"}`, all public. `Non-aggression` (`data.giver`: pids bound), `Open Border` (`data.giver`: pids whose land is open), `Spare` (`data.giver`), `Withdraw` (`data` {giver, region}), `Embargoed` (`data.against`), `Peace` (this round only) |
| `offers` | Array of offers, see section 7 |
| `payments` | Array of `{"from", "to", "what": {key: n}, "left": rounds, "why"}` paid at each Upkeep |
| `grievances` | `"holder|against"` -> `{"why", "round": first round it counts, "until": last round}` |
| `claims` | Array of `{"army", "pid", "tid"}` from the `claim` order; secret until the round resolves |
| `occ_since` | tid -> round its occupation began |
| `next_id` | int, for routes, treaties and offers |
| `playback` | Array of what the last resolve did, in order, for the map to act out (section 8) |

New `PlayerState` fields: `priority` (region name or ""), `harvest` (Grain brought in this round), `hunger` (rounds in a row people went short), `rail_cold` (bool), `favour` {estate: 0..5}, `objectives` {estate: `{"id", "progress"}`}, `estate_log` {estate: `{"rose": round,
"done": [ids], "fourth": bool, "five": bool}`}, `patronage` [estates at 5], `upgrades` {card: "draw"|"cheaper"|"plus"},
`unlocked` [development ids], `kept` {source: points}, `relics` [names], `dossiers` {rival pid: round}; relations stay in
`s.rel`. `reputation` starts at 5, max 10. `titles` (at most two names), `deeds` (counters for titles). `works`, `gold`, `stock`, `energy`, `hand`, `deck`, `discard`, `policies` (laws) stay. Energy and draw: `energy_spent`, `energy_next`, `stored`, `drawn`, `cards_played`, `held`.

A holding (`s.regions[n]`) gains `offer` [4 development ids], `charter` (id or ""), and keeps `terr`, `owner`, `imps`
(City, Fort), `rail`, and `morale` 0..4, `zero` (rounds at 0), `drift` (round of the last change), `ties` [{"kind": "trade"|"kin"|"frontier"|"heartland"|"faith", "with": pid or -1}]; unowned holdings have them too. A territory carries `s.T[tid]["claimed"] = {"by", "round"}` after a Claim. `level`, `enh`, `unrest`, `content`, `lean` are no longer read.

**Cards** are strings: `R:<holding>`, `C:<court card>`, `I:<issue>@<where>`. An upgrade applies to every copy of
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
| `morale` | `core/v4/morale.gd` | region morale and ties | `setup()`, `factor(region)`, `of(region)`, `mood(region)`, `change(name, n, why)`, `tied_act(pid, other, _)`, `national(p)`, `low(p)`, `on_event`, `upkeep()`, `ties_text(region)` |
| `titles` | `core/v4/titles.gd` | titles | `check(p)` at Upkeep, `has(pid, title)`, `points(p)`, `view(p) -> [{name, text, earn, held, progress, need}]`, `on_event` |
| `est` | `core/v4/estates.gd` | favour, objectives, rewards | `setup()`, `on_event(kind, pid, data)`, `upkeep(p)`, `has_patronage(p, estate)`, `mood(p, estate)` |
| `dip` | `core/v4/diplomacy.gd` | deals, treaties, Hostility, war score, causes, reputation, peace | `hostile_act(pid, other, what, tid)` (the one door into war), `attack_cost(pid, other)` (read-only), `cause(pid, other)`, `free_to_attack`, `hated(pid)`, `grievance`, `add_grievance(holder, against, why, from_round)`, `add_score`, `war_score`, `spend_score`, `non_aggression`, `open_border(host, guest)`, `sees(pid, other)`, `spares`, `barred(pid, region)` (Withdraw), `borders`, `can_deal`, `check(o, accepted)`, `propose`, `answer(p, id, yes)`, `reactions(p, o)`, `make_peace`, `transfer(giver, taker, tid, "claim"\|"gift")`, `reputation(p, n, why)`, `cpu_value`, `cpu_answers(pid)`, `refusal_reason`, `upkeep()` |
| `spy` | `core/v4/spies.gd` | intrigue operations | `check(p, op, target)`, `odds(p, op, target) -> int` percent, `run(p, op, target) -> "success"\|"exposed"\|""`, `routes_into(p, pid)` |
| `trade` | `core/v4/trade.gd` | routes | `destinations(p, r) -> Array`, `open(p, r, dest)`, `slots(p)`, `upkeep()`, `embargoed(a, b)`, `active(p) -> Array` |
| `war` | `core/v4/war.gd` | armies, orders, movement, battles, occupation, sieges, navy missions | `resolve_movement()`, `upkeep()`, `set_order(...)`, `odds(...)`, `new_army(pid, tid)`, `supply(a)`, `claim_check(p, a)`, `claim_price(tid)`, `home_ground(pid, tid)` |
| `con` | `core/v4/contest.gd` | the one contest formula | `odds(att_strength, def_strength, att_edge, def_edge) -> float`, `roll(...)` |
| `won` | `core/v4/wonders.gd` | wonders | `setup()`, `find(tid, pid)`, `holder(tid) -> int`, `restore(p, tid)`, `power(pid, name) -> int` (0, 1 held, 2 restored) |
| `veil` | `core/v4/veil.gd` | Reserve, circles, rites, strain, Rifts, Horrors | `setup()`, `court(p, r)`, `rite(p, r, over, target)`, `upkeep()`, `spend(n)` |
| `king` | `core/v4/kingdoms.gd` | old kingdoms: relations, arrears, Patron, annex, decline | `setup()`, `pay_arrears(p, k)`, `patron(k) -> int`, `annex(p, k)`, `upkeep()` |
| `ppl` | `core/v4/people.gd` | people, food, growth, staffing, Fuel, projects, besieged land | section 13 |
| `settle` | `core/v4/settle.gd` | Expand by land and sea, homesteaders, races for land, first landings (section 16) | `range_of(p, r, target) -> [lo, hi]`, `expand(p, r, target)`, `headings(p, r)`, `voyage(p, r, heading)`, `upkeep()` |

Not a module on `rules`: `core/v4/foresight.gd` (static, read-only) predicts what a play or order would raise and what the estates would say to it, for the notes under their portraits: `of_play(rules, p, card, action, arg)`, `of_order(rules, p, kind, args)`, `reactions(rules, p, deeds)`. A new event, objective check or order that estates care about needs a line there too.

**What the estates say** is data: `data/v4/estate_lines.json` (table `ESTATE_LINES`), read by `core/v4/estate_voice.gd` (`line`, `vars_of`, `after_key`, `mood_key`, `salt`). To add lines, fill the lists under `estates.<name>.lines`, following the file's `_guide`; `moments` says what each key means and which `{slots}` it has; an empty list falls back to `defaults`. After estates or objectives change, run `godot --headless --path . -s tools/sync_estate_lines.gd` (`-- --check` only reports, exit 1 on problems): it adds and removes slots and sets written lines that no longer apply aside under `unused`. A new event that `foresight.gd` predicts also needs a line in the tool's `FORETOLD` and `OF_EVENT` tables.

**Helpers on `rules`:** `gain(p, key, n)` for every resource change (`gold`, `works`, `energy`, `reputation`, or a good; never below 0,
no upper limit but reputation 10), `can_pay(p, {key: n})`, `pay(p, {key: n})`, `event(kind, pid, data)`, `at_war(a, b)`,
`owner_of(tid) -> int`, `holder_name(tid)`, `territories_of(pid) -> Array` of tids.

**Military buildings** (`"family": "military"`, `"effect": {"trains": [roles]}` in `developments.json`): `war.why_not_raise(p, r, t)` and `war.trainer(t)` in `core/v4/war.gd` (roles raised anywhere: `FREE_ROLES`), enforced in `war._may_raise_at` and `rules._check_muster`. Hired mercenaries (card or Market) need none. `dev.refill()` keeps `dev_offer` (core.json, 4; the Dispatch keeps `offer_size`) on offer, one of them military when it fits; `dev.estate_family()` shows the estates a Rider. Computers: `Cpu.arms_value()`, weights `arms*` in `ai.json`. The muster list is `ui/game.gd` `_muster_view` / `_muster_locked`.

## 5. Events

Modules never call the estates directly; they call `rules.event(kind, pid, data)`. Objectives and likes listen to these.

`treaty_signed` `treaty_kept` `peace_signed` `word_broken` `territory_gained {tid, how}` `territory_lost {tid, how}` `rift_closed`
`issue_resolved {name}` `rite_cast_in {tid, by}` `battle_won {against}` `battle_lost {against}` `upkeep_peace {rounds}`
`warship_built` `sea_battle_won` `harbour_blockaded` `route_opened {to, sea}` `route_cut` `hostile {on, what}` (when a pair turns Hostile, and at every burn or raze)
`war_with_partner {on}` `built {id, tid, family, type}` `town_grown {tid}` (reaches 6 people) `rail_built` `restored {wonder}` `occupied {tid, type}`
`grain_spare` `hunger` `turned_restless {tid}` `razed {tid}` `operation_won {op}` `intrigue_exposed {in}` `claimed {tid}` `deal_with_hated {with}` `upkeep {}` (once a player a round)
`mustered {unit}` `coast_landed` `kingdom_paid` `paid {key, n}`

## 6. The round in code

| Step | What |
| --- | --- |
| Start | draw to 5; energy; standing |
| Plan | plays apply at once on the player's own snapshot and are logged; armies only store their order; offers act at once on the real state |
| End of Plan | Issue penalties for Issues still in hand |
| 1 Home | Levy, Develop, build, muster, laws, issues, courting circles, rites |
| 2 Expansion | Expand, voyages |
| 3 Intrigue | operations |
| 4 Diplomacy | old kingdoms: arrears, annexing |
| 5 Movement | `war.resolve_movement()`: sea, then marches, hostile acts, battles, land; `claim` orders written into `s.claims` |
| 6 Deliveries | nothing to do: deals pay at once or at Upkeep |
| Upkeep | in this order: leftover Works into projects, the rest lost; base output and Yields paid; routes; payments; treaties; people eat, armies eat, growth or loss; Fuel burns; Gold upkeep (army supply included; Debt Due); wars (sieges, occupations, Claims, war score, blockades, supply morale); Veil; kingdoms; estates; score and race |
| Dispatch | offer 3 cards |

Works paid at Upkeep are next round's labour. At setup each player is paid one round of base Works.

## Energy, cards, Issues and relics

| Rule | Where |
| --- | --- |
| Prices of region actions, the 6 Energy a round, draw 8 a round | `core.json` V4 `region_energy`, `energy_max_spent`, `draw_max`; `rules.region_cost(p, r, action)` is the one price of a region card, `rules.card_cost(p, card, action, arg)` of any card (`Rules.X_CARD` = -3: an X card before X is chosen) |
| Spending | `rules.why_no_energy(p, n)`, `spend_energy(p, n)`; `can_pay`/`pay` hold an `energy` cost to the same cap (courting a circle) |
| Start and end of the hand | `rules.start_turn` (budget = `energy_max` + `p.stored` + `p.energy_next`; `p.held` = cards held over; General Strike), `end_turn` (Standing Orders, Treasury Seal, Austerity), `discard_card` (`when_discarded`) |
| Cards cost 0 never draw | `rules._discounted` (a drawing card never below 1), `upgrades_for` |
| Bending cards | effects `refund`, `cycle`, `muster_x`, `works_x`, `store`, `austerity`, `held_off` (law), `ally_energy`, `when_discarded`; card keys `x`, `or` {energy, cost}, `unplayable`; `rules._court_budget` |
| Play arguments | `{"x": n}`, `{"pay": "goods"}`, `{"discard": card}`, `{"discards": [cards]}`, `{"region", "units", "tid", "army"}`, `{"project": [kind, tid, what]}`, `{"pid"}` |
| Relics that bend Energy | `RELICS4` effects `energy`, `energy_every`, `energy_keep`, `favour_fast` (`estates.fall`), `retain_hand`, `card_limit`; one of the first three per nation (`wonders.grant_relic`) |
| Issues | `iss.words(p, card)`: the penalty, then the price now; `on_draw` (General Strike) |
| Card faces | `ui/icon_text.gd` draws plain card text with icons; choices of a card's own are `ui/game.gd` `_budget_view` |

Rulings where the rulebook is silent: a card's refund value is the cost on its face (a region card: its cheapest action); Issues
can't be discarded; General Mobilisation is limited by X, not by the region's people; Public Works goes to one open project and
can finish it; Allied Supply picks a nation whose border is open to you; Emergency Levy raises 3 Militia; Contingency Plans
can't be played and pays each time it is discarded; a General Strike arrives when 2 of your territories are Restless (one at a
time) and costs 3 Gold to resolve; two different actions from one card cost the dearer of the two; a failed order still spends
its Energy.

## Morale, titles, scoring

| Rule | Where |
| --- | --- |
| Output by morale | `rules.income()` multiplies each region's positive output and rounds the nation's total per good once (wonders are not multiplied); `rules.morale_share()` is the ledger's "Morale" line. Levy and besieged land are unaffected |
| Morale events | `morale.on_event`: `peace_signed` +1 everywhere; `territory_lost` (Heartland), `rite_cast_in` (Old faith), `hunger {tids}` -1; `battle_won` +1 where it was fought and next to it (Frontier: 2 steps); `claimed` +1 for Frontier within 2; `tied_act` -1 for Trade partner and Kin |
| Morale at Upkeep | after the war: -1 for a region with land occupied, besieged or burned (once); drift; Disorder after 2 rounds at 0; War Weariness while Low and Hostile |
| Ties | `morale.setup()`, from the world seed and each region's surroundings |
| Titles | `TITLES` in core.json; checked at Upkeep before the score. Effects: points in `score`; Merchant Prince in `trade._standing`; Militarist in `people._feed_armies`; Conqueror in `war`; Oathbreaker and Tyrant in `diplomacy` |
| Score | Conquest: `claimed` land held `conquest_after` (3) Upkeeps; a Claim lapses in `score.check_race()` once the owner changes. Reputation 1 at 7, 2 at 9 |
| Estates | likes can filter per event (`only`, with `min`); `deal_with_hated` costs the Crown (else the own estate) 1 favour; the 4th Energy needs favour 3 and round 4 |

Rulings where the rulebook is silent: national morale weighs all of a region's people; a rite in your land angers your Old faith regions whoever casts it; "hunger in a region" is where people left or died; an End War cheers both signers; a Frontier region gets at most +1 from one battle; titles are "earned last" in the order they were met; Peace Broker counts every `peace_signed`.

## 7. Orders and offers

Orders go through `Rules.order(p, kind, args: Dictionary)`; `args` holds plain values only and is logged as it is, so `replay()` is just
`order()` again on the real state. Commands from the interface are `{"type": kind, ...args}` and pass straight through.

| kind | args |
| --- | --- |
| `play` | `card`, `action` (`levy`, `muster`, `expand`, `voyage`, `develop`, `caravan`, `card`, `resolve`), `arg` (action's own dictionary) |
| `build` | `what` (`fort`, `rail`, `road`, `wilds`), `tid`, `into` |
| `march` | `army`, `hex` [x, y], `cover` [[x, y], ...], `storm` bool |
| `hold`, `entrench`, `burn` | `army` |
| `raze` | `army`, `id` (which development; left out = the newest) |
| `priority` | `region` ("" clears it) |
| `sail` | `fleet`, `to`; `mission` | `fleet`, `mission` (`patrol`, `escort`, `raid`) |
| `embark` | `army`, `fleet`, `to` tid |
| `claim` | `army`: instead of moving; step 5 |
| `arrears`, `annex` | `kingdom` |
| `court` | `tid`; `restore` | `tid` |
| `choice` | `index` (-1 declines) |
| `offer` | `offer` (below) |
| `answer` | `id`, `yes` |

A choice waiting for a human (`p.pending`) is `{"kind", "options", "ctx"}`: `general`, `reward`, `dispatch`, `market`, `card`.

**An offer:** `{"id", "from", "to", "give": [terms], "get": [terms], "threat": ""|"war", "state": "open"|"accepted"|"refused", "round", "why"}`.
A term is one dictionary: `{"t": "goods", "good", "n", "rounds"}`, `{"t": "nap"|"border", "rounds"}`, `{"t": "end_war", "peace": [peace terms]}`,
`{"t": "land", "tid"}`, `{"t": "forgive"}`, `{"t": "withdraw", "region"}`, `{"t": "spare"}`, `{"t": "merchant", "id"}`. Peace terms, granted by the
side listing `end_war` and paid from the other's war score: `{"p": "claim", "tid"}`, `{"p": "reparations", "good"}` (good optional), `{"p": "honours"}`,
`{"p": "settle", "tid"}`, `{"p": "embargo", "against"}`. Numbers: `DIPLOMACY` and `OPERATIONS` in `data/v4/diplomacy.json`.

While a player plans, `Match` applies an offer or an answer to the real state and to the planner's snapshot alike. A computer answers at once.
Stores are secret, so `dip.check(o)` says nothing about what the other side can pay; `check(o, true)`, used on accepting, does. Online, with a
clock running, the host takes no new offer in the last 45 seconds and no answer in the last 15.

Rulings where the rulebook is silent: Grievances last until they fade (`grievance_rounds`) or are forgiven; peace clears none. Beginning a hostile act ends every Non-aggression and
Open Border between the two; only a Non-aggression binding the one who begins is broken, and it costs that on top of the price of no cause.
Burning and razing cost 1 reputation each time, against nations only. A treaty kept gives its +1 and `treaty_kept` to each nation it bound.
Claim and other peace terms need the upper hand in war score. Treaties of one kind between two nations merge. A demand (nothing given) is
everything but a bare End War. Withdraw sends the armies in that region to the capital. A route is cut by an army standing on its path away from
home (not under an Open Border): a hostile act by that army's owner. A border dispute won by contest is no hostile act. An offer to a person
stays open until that round's Upkeep; a computer's arrives with the round and stays through the next. Intrigue reaches a nation by a running,
uncut route or a shared land or sea border.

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

### Open war

| Rule | Where |
| --- | --- |
| Hostile acts | `war.act()` -> `dip.hostile_act`: `march._attacks` (ordered onto a seen army), `_invade` (a march or landing ends on their land), `_hostile_acts` (every battle), assaults and sieges, `war.burn`, `march._raze`, `navy._raids` (a Raid fleet ordered into a sea). Trade's `cut_route` is in `trade.gd` |
| Attack order | `march` stores `order.attack`: army ids of nations at peace that the frontage lies on and the owner sees |
| Open Border, End War, Withdraw | `war.passes(pid, host)`, `war.sees(pid, other)`, `war.shut_out(pid, other)` (the "Peace" treaty) and `war.barred(pid, tid)` (Withdraw): marches and landings stop at those borders |
| Home ground | +1 edge "Home ground" (`march._home_edges`, `_garrison_edges`) |
| Supply | `war.supply(a) -> {distance, gold, morale}`, `supply_of(pid)`, `upkeep_costs()["supply"]`, ledger "Army supply"; `WAR.supply_*` |
| War score | `war.score(pid, other, row)`, `score_battle()`, `_war_scores()`; weights and reasons in `WAR_SCORE` (war.json) |
| Claim | order `claim` {army}; `war.claim_check`, `claim_price`, `_settle_claims` -> `dip.transfer(.., "claim")`; prices in `CLAIM` |
| Conqueror title | +1 Militia in a neighbour's garrison against them (`war.garrison(tid, people, foe)`) |

Rulings where the rulebook is silent: armies at peace fight only when a march is ordered onto one that is seen and stays or goes there;
two that merely aim at the same free ground, or an unseen army met there, stop the later march short. Only an ordered march that
reaches its end (or a landing) starts hostility over land: a halted, retreating or holding army doesn't. A retreat keeps off the land
of nations at peace unless it is the only way. Ending a march under an Open Border is no hostile act. Holding an occupation is not a
new hostile act; a siege is, each round. A wonder occupied scores its 2 on top of the territory. Claimed old-kingdom land doesn't
exist (it is taken at once, and wars with kingdoms keep no score). Supply counts territories over land only: a landing with no
home ashore is "4 or more"; rail adds nothing, being in one's own land already. Kingdom garrisons get no Home ground. The
"+1 war score a round" of occupied developments is the table's occupation row, not a second point.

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

`MiniHex.fog(state, pid)`: own land (and one hex round it), foreign armies within 2 hexes of one's border (the army's own hexes
only), armies, fleets, the sight of a nation whose Open Border is open to you, the path of own trade routes, and lookouts (`sight`
of a working development or a held wonder). An army sees 2 hexes, +1 with cavalry or balloons, +1 under a Pathfinder, +1 from high
ground.

## 11. Rulings

Where the rulebook is silent or disagrees with itself. Change them here and in the rulebook together.

1. **Territory types** are the 14 in the table. The world's Fishery becomes Harbour on a coast that has none, else Pasture; Vineyard becomes
   Plantation; Quarry and Prospect become Mine; Post Town becomes Market Town; Marsh becomes Wilds.
2. **Works** paid at Upkeep are for the next round, so leftovers flow into projects first and the rest is lost.
3. **Reputation** (1 point at 7+, 2 at 9+) is in the scoring table.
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
| Nations | `panels/nations.gd` | the web of relations (`relations_web.gd`), a card for each nation; `panels/offer.gd` is the deal sheet, `diplomat.gd` the diplomat and his report slip |
| Estates | `panels/estates.gd` | `rules.est.view(p)` |
| Wonders | `panels/wonders.gd` | wonders, relics, circles and rites, the Veil and Rifts, old kingdoms |
| Score | `panels/score.gd` | the race: `vp_src`, targets, countdown, awards |
| Log | in game.gd | dispatches |

What panels may use of `g`: `g.m.rules`, `g.m.state`, `g.me`, `g.send(cmd)` (the only way to change anything), `g.refresh()`, `g._my_turn()`,
`g._open_menu(name)`, `g._close_menu()`, `g._columns(box, ratios)`, `g._h(box, text, size)`, `g._line(box, text, size, colour, kind)`,
`g._empty(box, set, picture, caption)`, `g._emblem(civ)`, `g.show_place(tid)` (closes the menu, moves the map there and selects the region) and
`g.pick_place(hint, allowed: Callable, then: Callable)` (closes the menu; the next click on a territory with `allowed.call(tid)` true calls
`then.call(tid)`; Escape or a right click cancels). Build with `FM.*`; look at `context/docs/ui_review.md` for the style guide.

- Show only what the player may know: other nations' hands and goods stay hidden unless a Dossier shows them.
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

## 15. After the first playtest (Dec 26)

- Neglect: `est.upkeep()` drops one estate a check, the one whose favour rose longest ago (ties: the nation's order). A Rebellious estate sends no second Grievance while one is in the deck.
- `+1 Energy` comes once: taking it replaces the same reward in other choices that wait (`est._take`).
- `score.award_least` (core.json): what an award needs. `territories_per_gold`: land upkeep beyond `free_territories`.
- A new region's card goes on top of the deck (`tm.take_territory`, `rules.take_region`).
- `settle._report()`: a private `settle` event with what the settlers claimed. A failed attack emits a `battle` event ("is thrown back").

## 16. Land rewrite (Dec 26): the plan everyone builds to

The rules are in rulebook_v4.md ("What land gives", "City-states", "Expansion and building", "Developing regions", "The Exchange"). Where older sections
of this file disagree, this one wins. Good keys everywhere: `works`, `gold`, `Grain`, `Materiel`, `Fuel`, `Luxuries`.

### Land (core/terrain.gd, core/rules.gd setup, core/v4/developments.gd, data/v4/core.json "LAND")
- `s.land_out: {tid: {good: n}}`: what each territory gives, rolled from `world_seed` in setup, never changed after. In `Snapshot` and `net/view.gd` beside `TTYPE`.
- `s.TTYPE[tid]` is now only the **place**: `""`, `"Harbour"`, `"Market"`, `"University"`, `"Cathedral"`, `"Garrison"` or `"Capital"`. The old types, `TYPE_CONVERT`, Wilds, `s.coal` and `dev.is_coal` are gone.
- Rolled by `ter.assign_land()` (after the hex grid). A city-state set up later gives its land with `s.land_out[tid] = ter.roll_out(tid, points)` (seat 6, others 4) and sets its place in `TTYPE`; a seat already in `s.cities` at the roll gets 6 and a place by itself.
- `dev.look(s, tid)` (static) is the old type name the pictures and models go by.
- `dev.base_out(tid)` = a copy of `land_out`. `dev.makes(tid, good) -> bool`. `dev.main_good(tid) -> String` (the largest; ties by the order of the keys above).
- `dev.rank(tid)` -> `"seat"`, `"Capital"`, `"place"`, `"rich"` or `"land"`: capacity and slots read it (`PEOPLE.base`, `PEOPLE.slots`).
- A development's `types` holds goods and places (`"Grain"`, `"Harbour"`), or `"*"`, or `"charter"`. `dev.fits(id, tid)`: any of them in the land's goods or its place.
- Estate objectives: `own_type` becomes `{"check": "makes", "good": g, "n": n}` (output a round from land and buildings), and `developed` takes `"goods": [...]`.

### Settling (core/v4/settle.gd, data/v4/world.json "EXPAND")
- `settle.targets(p, r) -> [tid]`; `settle.price(p, r, tid) -> int` Works; `settle.expand(p, r, tids, bonus) -> bool`, order `play`/`expand` with `arg {"tids": [1 or 2]}`. Bonus: `{"works_off": n}`.
- `settle.parties(p) -> {"n": int, "tids": [tid]}`: the homesteaders the next Upkeep would send, for the ledger, the map and the computers. `settle.homestead()` in Upkeep sends them for every nation at once.
- Order `homestead {"tid"}` marks where they go first (`p.homestead`, "" = nowhere special); an empty tid clears it.
- `s.settled: {tid: [pid, turn]}`: who took free land, and when. A second nation taking it in the same round rolls through `rules.con`.
- `hown`, `hclaim`, half-held land and border disputes are gone, with the peace term `settle` and `dip.disputed`.
- Order `exchange {"give": good, "get": good}`: once a round, `p.exchanged = turn`. Rates in core.json `"exchange": {"give": 3, "get": 1}`.

### City-states (core/v4/kingdoms.gd, data/v4/world.json "CITIES")
- `s.cities: {seat tid: name}`, set in setup, static. A holding of one has `kind "city"` and `npc` = its name; `minor_info` works as for a kingdom.
- `king.is_city(name)`, `king.city_of(tid) -> String` (its name if this is a seat). Score source `"City-states"`.
- The name is `"<region id> (city)"`: `Names.kingdom` shows it as "the Free City of <title>", and `is_city` needs no state. `"city"` is one of `king.KINDS`, so `kingdom_of`, `minors`, standing, arrears, Patrons, friends, routes and annexing (6 a territory) cover it; decline does not, and a rebel never joins one.
- `king.place_cities()` runs after `assign_land` and before the roads; `king.furnish_cities()` (developments with `"by": -1`, people) after the other setups. Wonders and circles keep off city land.
- Placement: 2 to 4 free-land steps from the nearest nation (farther only if no such land is left), most new nations in reach first, then the most even pair of neighbours. No two cities touch, one a region.
- Walls 2 and the 2 guard Line Infantry hold only while the city is free. Conquest adds a Disorder for each territory taken. A conquered seat keeps scoring for whoever holds it.

### Develop (core/v4/developments.gd)
- Order `play`/`develop` with `arg {"what": "plans"}`, `{"what": "fort", "tid"}` or `{"what": "rail"}`. The offer on a card, the `extra` slot, the order `build` and `why_no_build` are gone.
- `"plans"` pays, then puts `{"kind": "plans", "options": [{"id", "tids": [where it may stand]}], "ctx": {"region", "price", "free"}}` first in `p.pending`. Answer: order `choice {"index", "picks": [tid]}`; it can't be declined. Unanswered at the end of Plan: the first, on its first land.
- The log entry of the order keeps the drawn options (`"plans"`) and the choice's entry the draw it answers (`"answers"`), so the replay finds them.
- `dev.plans(p, r, nth)`: seeded with `secret_seed`, turn, nation, region and the how-manieth draw there this round, so planning, replay and the host agree.
- `dev.check(p, r, what, tid) -> {"price", "why", "project"}` is what screens and computers ask first.

### Action cards (data/v4/core.json CARDS4, core/rules.gd)
- `"does": "levy" | "muster" | "expand" | "develop" | "any"` marks a court card as an action card; a Dispatch offer always holds exactly one. `"fleeting": true`: gone if unplayed when the hand is discarded.
- Each runs the same code as the region action (`dev.check`, `settle.expand`, muster checks) with a bonus dictionary, never a copy of it.
- Gone, replaced by these: Call-up, Emergency Levy, Engineers' Survey stays at 1 Energy.


### The interface for land (ui/)
- `ui/land_marks.gd`: how every screen shows a territory: goods icons with numbers, the place's emblem, the city-state's shield.
- `ui/panels/expand.gd`: settling in the side panel (card_group "expand"; picks in `game.gd settle_picks`); map clicks go to it.
- Develop: `ui/panels/develop_pop.gd` (plans, Fort, Rail), then `ui/panels/plans_pop.gd` turns the pending "plans" choice over in the choice overlay (also free developments, Market, Survey, Crash Programme).
- Court cards that do a region action are played in the side panel by `ui/panels/act_view.gd`, with the region card's popups and the boxes of `ui/pick_box.gd`; card faces carry signs for Spent, Keep, Fleeting and the action (`fm_card.gd _draw_marks`).
- `map3d/settle_marks.gd`: homesteaders' wagons, the marked land's pin, picks and rival crests over the map.
- The Exchange is in `ui/panels/goods.gd`; "Homesteaders first" (`game.gd _homestead_row`) sits on top of a free neighbour's region panel.
