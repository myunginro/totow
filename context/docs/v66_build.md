# V6.6 build contract

Design: `context/V66_DESIGN.md` (the § numbers here). This file says where each rule lives, the shared state and the exact signatures. If code and this file differ, fix one of them at once. Paths are under `godot/`.

V4 and V6.5 must keep working unchanged. V6.6 is edition `v66`.

## Shape

- `core/v66/engine.gd` is the facade, held in `Rules.v66` (null in other editions). `rules.has_v66_rules()`.
- Parts, each `extends RefCounted`, `_init(engine)`, reaching others through `e.<part>`, state through `e.s`, rules through `e.rules`:

| Part | File | Does |
|---|---|---|
| `e.land` | `core/v66/land.gd` | Regions, sites, stages, claims, room, identity, ownership change |
| `e.eco` | `core/v66/economy.gd` | People's jobs, output, links and freight, food, plants, projects, growth, mood, migration |
| `e.stand` | `core/v66/standing.gd` | Four measures, Legacy, ending |
| `e.deck` | `core/v66/deck.gd` | Hand, three orders, Basic Orders, Dispatch, policies |
| `e.cards` | `core/v66/cards.gd` | Quotes and effects of every card |
| `e.est` | `core/v66/estates.gd` | Stances and petitions |
| `e.pol` | `core/v66/politics.gd` | Deals, contracts, buy orders, trust, independents, transit |
| `e.war` | `core/v66/warfare.gd` | Aims, occupation choice, settlement, regiments, reserves |
| `e.look` | `core/v66/look.gd` | Read-only view models for the map and the screens |

- Data: `data/v66/<part>.json`, read through `core/v66/data.gd` (`Data66.table("economy")`). It is filled once in `Content.load_all()`, never lazily, because rules run on threads.
- No nodes, no signals, no caches in static vars. Godot 4.8 strict: `var x := <untyped>` fails, so write the type or use `var x =`.
- Randomness: only `RandomNumberGenerator` seeded with `hash([s.secret_seed, s.turn, <words>])`.
- **Scarce things** are served in the order `e.seat_order()` (a shuffle from the secret seed and the turn). Never by id, name or creation.

## What is reused from V4 modules

`war` (with march and navy), `dip` (wars, treaties, war score), `won`, `veil`, `dev`, `ppl`, `con`, `king` stay loaded, because movement, fog, map models and seat views read them. In V6.6 `iss`, `est`, `morale`, `titles`, `score`, `disp`, `settle`, `spy` are **null**. Any V4 path V6.6 reaches must stand a null there: add a null check, never a behaviour change for V4/V6.5. `trade` stays loaded but `s.trade` stays empty.

**Mirrors**, written by `e.land.mirror()` after setup, after orders and after Upkeep, so that the map and march work:
- `s.people[tid]`: the region's people spread over its territories, most in the Capital or urban land.
- `s.devs[tid]`: buildings as V4 developments (`Data66 "economy".buildings[id].model_dev`), `cold` when idle.
- `s.TTYPE[tid]`: `Harbour` for a Port, `Market` for a Market Hall; `imps` `"Fort"` for a Fort.
- `s.rail`/`s.road` hexes along built links (use Terrain's road path finder), then `s.epoch += 1`.

## State

Player goods stay on `PlayerState`: `gold`, `works`, `stock` with keys `Grain, Materiel, Fuel, Luxuries, Machines, Arms`. **Materiel is shown as "Ore".** Cards stay in `deck` (last element = top), `hand`, `discard` as `"C:<name>"`; `upgrades["C:<name>"] = "plus"`; `policies` = {seat: policy id}. `vp`, `vp_src` hold standing.

A region's legal owner is `s.regions[rn]["owner"]` (pid or -1), an independent's `["npc"]`. Occupation is `s.occ[tid]`.

Everything else is in one dictionary, `s.v66` (in `Snapshot.STATE_PROPS`; filtered in `net/view.gd`). Plain values only.

```
s.v66 = {
 "regions": {rn: {"stage": 0..3, "since": round it reached Secured, "people": int, "mood": 0..4, "why": [[words, step]],
     "prize": "" | name, "claims": [pids], "cut": rounds, "hungry": rounds, "built": bool, "fair": int,
     "short": {good: n}, "net": {good: n}, "left": {good: n lost to a full link}, "idle": [[tid, id, cause]], "mut": rounds Mutinous,
     "mods": {name: value}}},
 "sites": {tid: {"good": "" | good, "level": int, "limit": int, "slots": int,
     "builds": [{"id", "level": 1|2, "state": "ok"|"idle"|"damaged", "why": "", "ran": batches last Upkeep}], "mods": {}}},
 "links": {"a|b" (names sorted): {"a", "b", "kind": "track"|"barge"|"road"|"sea"|"rail", "river": bool, "bonus": int,
     "cut": last round it is cut, "used": int, "cap": int, "goods": {good: n}, "way": {region it goes to: {good: n}}, "foreign": int}},
 "nations": [per pid: {"profile": id, "orders": [{"card", "what", "at"}], "keep": "", "field": "Industry", "estates": [3],
     "stance": {estate: -1|0|1}, "petition": {}, "ignored": {estate: n}, "legacy": {id: round}, "legacy_private": [2 ids],
     "marks": {}, "history": [[I, P, C, D], ... last 2], "loans": [[rounds, gold]], "supply": ["armies", "rail", "plants"],
     "favoured": rn | "", "mods": {}, "report": {}, "leads": [{"card", "why", "at"}], "programs": int}],
 "projects": [{"id", "pid", "card", "what", "rn", "tid", "link", "arg": {}, "left": Works, "total", "program": bool}],
 "contracts": [{"id", "from", "to", "good", "n", "price", "until": last round, "extra": int, "sent": int, "used": int, "notice": bool}],
 "buy": {pid: {"good", "n", "price"}},
 "free": {name of independent: {"want", "offer", "gold", "infl": [per pid], "prot": -1|pid, "since": round, "character": ""}},
 "aims": [{"by", "on": pid, "aim", "at": rn|link|tid, "from", "held": Upkeeps in a row, "done": bool}],
 "occupy": {rn: "requisition"|"administer"},
 "trust": {"a|b" (a<b): -1|0|1}, "kept": {"a|b": rounds}, "transit": {"host|guest": last round},
 "causes": {"pid|on": last round}, "agents": {"pid|rn": last round}, "claimed": [[pid, rn]] this round,
 "depend": {"buyer|seller|good": rounds}}
```

Stages: 0 Unclaimed, 1 Claimed, 2 Secured, 3 Integrated. Moods: 0 Mutinous, 1 Sullen, 2 Steady, 3 Content, 4 Eager.

## Engine

```
setup()                                    after Rules._setup_world and players; places everything of §16
start_turn(p)                              draws; clears orders
order(p, kind, args) -> bool               every V6.6 order; false = illegal, state unchanged
step_of(kind, args) -> int                 1 deals, 2 orders, 3 claims, 5 marches; resolves in that order
after_step(step)                           called by Rules.resolve_round
upkeep()                                   §17 step 5, in that order; then e.stand, then mirror()
dispatch()                                 every nation's offer, as p.pending {"kind": "dispatch66", ...}
seat_order() -> Array
```

`Rules.setup/start_turn/order/step_of/resolve_round/owner_of/territories_of/income` branch once on `v66 != null`. Orders of V6.6 (also in `Commands.SHAPES`):

| Kind | Args |
|---|---|
| `card` | `card` ("C:Housing"), `at` {tid?, rn?, link?, army?, pid?, good?, unit?, what?, tids?, rns?, links?, cards?, name?} |
| `basic` | `card`, `what` (labour, militia, repair, scout), `at` |
| `keep` | `card` ("" = none) |
| `field` | `field` |
| `undo` | `index` in `nations[pid].orders` (handled by `Match`: re-plans without that entry) |
| `favour` | `rn` |
| `supply` | `order` [3 words] |
| `project_first` | `id` |
| `reserve` | `army`, `on` |
| `aim` | `on` pid, `aim`, `at` |
| `occupy` | `rn`, `how` |
| `drop_claim` | `rn` |
| `buy` | `good`, `n`, `price` (n 0 = none) |
| `sell` | `to` pid (fills that nation's buy order) |
| `end_contract` | `id`, `now` bool |
| `offer`, `answer` | `{to, give: [term], get: [term]}`; `id, yes`. Act at once, like V4 |
| `petition` | `yes` |
| `exchange` | `give`, `get` (Commodity Exchange) |
| `choice` | `index`, `picks` |
| `march`, `hold`, `entrench`, `rename`, `sail`, `mission`, `embark` | as V4 |

A Dispatch choice: `options` = up to 4 `{"card", "slot": "direction"|"situation"|"wildcard", "why"}`; index ≥ 0 takes; `picks` `["improve", "C:x"]` or `["remove", "C:x"]` with index -2; -1 declines.

Deal terms: `{"t": "goods", "good", "n"}` (good may be gold), `{"t": "contract", "good", "n", "price", "rounds"}` (giver sells), `{"t": "transit", "rounds"}`, `{"t": "nap", "rounds"}`, `{"t": "guarantee"}`, `{"t": "region", "rn"}`, `{"t": "claim", "rn"}`, `{"t": "peace"}`, `{"t": "map", "rounds"}`. Accepted offers from the deal screen go through `e.pol`, stored in `s.offers`.

## Part signatures

```
land:  region(rn) -> Dictionary · site(tid) · regions_of(pid) -> Array[String] · neighbours(rn) -> Array · link(a, b) -> Dictionary
       room(rn) · free_slots(tid) · identity(rn) -> String · is_town(rn) · secure(rn) -> bool (own, no occupied territory)
       held(rn, pid) -> bool (all of it occupied by pid) · give(rn, to_pid, stage, mood) · stages() · settle_claims() · mirror()
       stage_need(rn) -> Array of words still missing for the next stage · add_people(rn, n) · mood(rn, step, why)
eco:   upkeep_output() … called by run(): the whole of §17 step 5 up to stages
       jobs(rn) -> {"deposits", "plants", "soldiers", "free", "works"} · out(rn) -> {good: n} at full supply
       forecast(pid) -> {"goods": {good: {"now", "make", "use", "in", "out", "after", "rounds": left or -1}}, "works", "gold", "stops": [[words, rn]], "grow": [rn], "move": [[from, to]]}
           made by running run() on a clone (Snapshot.clone_rules), so that it cannot disagree with the rules
       path(from_rn, to_rn, pid, goods_ok := false) -> Array of link keys ([] = none; from == to is also []) · cap(key) -> int
       reach(pid) -> {rn: true} regions joined to the store · pay(p, price) · can_pay(p, price) -> bool
       project(p, d: Dictionary) · finish(project) calls e.cards.finish(project)
cards: data(card) -> {name, family, kind, rarity, price, text, effect, target, plus…} with the improvement merged in for p: data_for(p, card)
       targets(p, card) -> Array of `at` dictionaries (all legal) · check(p, card, at) -> {"why", "price", "now", "before", "after": [words], "tid", "rn", "marks", "uses", "project"}
         marks: the few results to show, first things first: {icon, text, tone 1|0|-1, tip}; uses: people taken up; project: Works paid at Upkeep.
         Every screen draws a quote with ui/v66/kit.gd cost() and result(); the `after` sentences are tooltips.
       play(p, card, at) -> bool · finish(project) · usable_soon(p, name) -> bool · leads(p) -> Array
deck:  orders_left(p) · legal(p) · draw_up(p) · offer(p) · choose(p, index, picks)
est:   event(pid, kind, data) · reaction(pid, kind, data) -> [[estate, -1|1, words]] · tick() · backing(pid, estate) · opposed(pid, estate)
pol:   may_cross(guest_pid, rn) -> bool · peace(a, b) · trust(a, b) · shift_trust(a, b, n, why) · contract_room(pid) · price(good, buyer_pid)
       deliveries() -> [{contract, want: n}] for eco to carry · delivered(contract, n, used) · check_offer(o) -> String · suggest(a, b) -> offer or {}
       tick() (independents, contracts, dependence, transit, trust)
war:   aims_against(by, on) · aim_targets(pid, on) -> [{aim, at, words}] · on_hostile(by, on) · settlement() at Upkeep · raise(p, unit, rn) -> bool
       ready(a) -> bool · upkeep_units(pid) -> {"grain", "gold", "fuel"} · tick()
stand: metrics(pid) -> [I, P, C, D] now · score(pid) -> {"Industry", "Prosperity", "Commerce", "Dominion", "Legacy"} · rising(pid) -> same
       shares(pid, measure) -> {rn: points} · legacy_list(pid) -> [{id, name, text, done, progress}] · close()
look:  see below
```

`e.est.event` kinds: plant_built, plant_idle, contract_kept, contract_broken, treaty_kept, treaty_broken, region_gained, region_lost, battle_won, hunger, fed_and_housed, housing, survey, school, wonder, rite, circle_sealed, amnesty, second_shift, mobilised, policy, peace.

## View models (`e.look`)

Pure functions; `pid` is who looks. They hide what §14 says is hidden. The map and every screen use these and nothing else for V6.6 facts.

```
know(pid, rn) -> 0 unknown | 1 remembered | 2 seen | 3 inside
region(pid, rn) -> {"rn", "name", "owner": pid|-1, "npc", "who": words, "know", "round_seen", "stage", "stage_name", "next": words, "need": [words],
    "identity", "icon", "people", "room", "mood", "mood_name", "why": [[words, step]], "jobs": {}, "makes": {good: n}, "needs": {good: n}, "net": {good: n},
    "main": [good, n], "alert": {} | {"icon", "words", "short", "fix": [{"label", "cmd" or "lens" or "card"}]}, "alerts": [...], "prize",
    "sites": [site(...)], "links": [link(...)], "claims": [pids], "occupied": {tid: pid}, "could": [words], "projects": [...]}
site(pid, tid) -> {"tid", "rn", "name", "ground", "place", "good", "level", "limit", "slots", "free", "builds": [{"id", "name", "level", "state", "why", "takes": {}, "makes": {}, "staff"}],
    "gives": {good: n}, "state": "working"|"idle"|"damaged"|"occupied"|"empty", "why", "occupier", "project": {} | {"name", "done": 0..1, "left"}, "can": [words]}
link(pid, key, g = {}, ahead = false) -> {"key", "a", "b", "kind", "used", "cap", "goods", "way", "planned", "left", "full": bool, "cut": bool, "why"}
traffic(pid) -> {"links": [link views with "from"/"to" territories], "feeds": [{"from", "to", "goods"}], "planned": bool}   # what the map shows on the move
army(pid, id) -> {"id", "owner", "general", "spec", "units": [{unit, hp}] or count only, "size", "power" or range, "ready", "supplied", "order", "aim"}
plaque(pid, rn, lens) -> {"title", "ring": 0..3, "progress": 0..1, "icon", "number": words, "alert": icon|"", "tone": "own"|"rival"|"free"|"npc"|"old", "faded": bool, "col": Color|null}
lens(pid, lens) -> {"regions": {rn: Color}, "legend": [[Color, words]], "links": bool, "arrows": [[from_rn, to_rn, words]]}
tip(pid, kind, id) -> [title, line, line, line]      kind: site, region, link, army, good, measure, estate
good_users(pid, good) -> {tid: +n|-n} · store(pid) -> forecast with words · slips(pid) -> [{"icon", "words", "rn", "tid", "weight", "fix"}] at most 4
nation(pid, other) -> {"civ", "trust", "war", "aim", "score", "depends", "contracts", "treaties", "standing", "rising", "wants", "spare"}
report(pid) -> {"you": [{"words", "rn", "icon"}], "world": [...]}
```

Lenses: `realm`, `supply`, `trade`, `people`, `war`, `future`.

## The screen

V6.6 has its own game screen, `ui/v66/table.tscn` with `ui/v66/table.gd`; `ui/app.gd` opens it instead of `ui/game.tscn` for edition `v66`. `ui/game.gd` and the V4 panels stay for V4 and V6.5 and are not used, but these parts are shared: `FMHand`, `FMCard`, `FM`, `Bits`, `Tips`, `Feel`, `IconText`, `ui/region_map.gd`, `ui/unit_card.gd`, `ui/game_menu.gd`, `ui/online_bar.gd`, `ui/loading.gd`. A shared part that reads something of `game.gd` gets the same field name on the table.

The map look is done: `Map3D.set_realm_map(paint)`, `map3d/realm_marks.gd` (plaques, links, arrows, places; its head says what each callable returns), `flow.pattern()`. Set `map.realm.ask`, `ask_links`, `ask_site`, `show_links`, `arrows`, `chosen`, `glow`, then `map.realm.forget()`. `map.realm.under(point)` says what sign lies there.

```
table.gd    m, me, online, map3d, hand, seal_btn, clock_lbl, phase_lbl, hint, handover, game_menu, fog_on, menu     as in game.gd
    e -> m.rules.v66 (read again on every use: the planning copy changes) · look -> e.look
    lens: String · sel: {"kind": "" | "region" | "site" | "army" | "link", "id"} · picked: card in hand being placed, or ""
    select(kind, id) · set_lens(name) · lend_lens(name) and give_back_lens() for drags and armies · focus(rn_or_tid)
    send(cmd: Dictionary) — the only way to act; goes through App.submit · my_turn() -> bool · refresh()
    pick_place(card, how) — how "card" or a Basic Order's name; lights legal places, then click or drop
    light({id: words}) — makers, users or parts of a measure glow on the map; light({}) clears
    open_sheet(name, arg = null) · close_sheet() · say(words) — a short red line above the hand
hud.gd      Control over the table: refresh(). Standing bars, estates, store, slips, lens buttons, order seals, forecast line
panel.gd    PanelContainer on the right: refresh(). Region (no tabs), army, link; empty and hidden without a selection
tip.gd      hover tips over the map, 0.3 s, at most four lines; Alt pins. ask(point) -> Control
sheets.gd   Control over everything: open(name, arg), close(), is_open(). dispatch, trade, deal, nations, armies, deck, battle, report, end

Screen words: sheets, HUD and hover tips show icons and numbers; sentences are in `tooltip_text`. Beside its sentences `look` gives the short forms they are drawn from: `slips()` rows carry `place`, `short` (and `good`/`n`, `rounds`, `who`), `forecast_bits(pid)` the chips over the seals, `tip_marks(pid, kind, id)` the icon rows of a tip's lines. Every icon explains itself on hover: `ui/tips.gd` reads `data/v66/icon_tips.json` first in V6.6 (`good_machines`/`good_arms` for the borrowed pictures); `tests/test_v66_icons.gd` lists icons and pictures that say nothing.
pick_pop.gd every choice of table.ask(): square picture cards in a popup (a kind, then a place, when both are open); UNIT_ART and BUILDING_ART name the paintings
march.gd    plotting a march for the selected army (map path, cover, aim and cost of a hostile act)
```

Everything shown comes from `e.look`, `e.cards.check()` and `e.est.reaction()`; the screens work out no rule. Every order is sent with `send()` and can be undone from its seal. All text is short and plain; icons first (`Bits`). Sizes hold at 1600×900 and 1280×720.

### Battles after a round
- `playback` `battle` and `sea_battle` events carry `sides` (`att`, `def`: one plain entry per army or fleet, taken before losses: id, owner, name, units or ships, lost, `lost_units`, gone; a garrison is one entry with id -1 and `garrison`), `edges`, and `tid` for land.
- `View.battle_seen(event, pid)` (`core/net/view.gd`) cuts a rival's unit types and general, and the edges of any side but one's own. The host's view and the sheet both go through it.
- `table._flow()` opens `sheets/battle.gd` once per seat and round, before the report (and before the end sheet): one's own battles first, others only in sight. "Show on map" skips the rest; the flow waits until that territory's panel is closed.

### Goods on the move, and highlights
- `map3d/traffic.gd` (made in `set_realm_map()`) asks `look.traffic()` and draws it **in the trade lens only** (`traffic.on`): thin arrowheads in the goods' colours (`flow_line.gdshader`), at every distance. Call `traffic.forget()` when the state changes. The vehicles (`pieces/carriers.gd`: wagon, lorry, train, freighter, barge) are put away for now: `Traffic.vehicles = true` brings them back near the ground, with their size setting.
- They follow the drawn roads (`flow.ways`, `flow.river_ways`). `traffic.under(point)` gives the link under the pointer, for the tip.
- Armies (`pieces/army_mass.gd`): one small group for each unit, three men, two riders, or one gun or machine, dealt over the army's hexes by `Map3D._shares()`. Only the army in hand (`Map3D.chosen_army`) has its flag and the line round its men; zoomed far out `plan_marks.gd` still draws its small flags. A rival's units all show as infantry, since only their number is known.
- What is shown is what the last Upkeep carried (`way`); before the first Upkeep it is the forecast (`planned`).
- A rival's `way` is blanked in `net/view.gd`. A rival's supply order is blank on an online copy too, so `economy._turns()` falls back to the usual one in forecasts.
- Highlights: `MARK` site (on offer), lit (under the pointer), picked (chosen) cover a whole territory: a white wash and a bold white border (`lifted()` in `ink_ground.gdshader`). No lines round the small hexes. Only an army's reach and cover are still marked by hex.

## Shared names

Buildings (`builds[].id`): `power`, `machine`, `arsenal` (plants); `housing`, `garden` (no slot), `granary`, `market`, `port`, `depot`, `fort`, `school`, `combine` (no slot). A Fort's level is `level`. A Granary's food is `regions[rn].mods.stock`.

Lasting effects go in `mods`. A name not listed here must be added here first. "until" values are the last round it holds.

| Where | Name | Set by | Read by |
|---|---|---|---|
| region | `charcoal` 1 own forests, 2 also neighbours; `saving` 1; `combine` plant id; `schools` 1; `stock` n; `silence` until; `reformed` 1 | cards | eco, land, look |
| site | `shift` 1 (extra batch this Upkeep); `plenty` 4 (extra output this Upkeep); `stopped` until (Sabotage) | cards | eco |
| link | `stopped` until (Sabotage, Raiders set `cut` instead) | cards, war | eco |
| nation | `company` 1; `exchange` 1; `exchanged` round; `engines` 1; `staff` 1; `reform` 1; `corner` {good, until}; `exhibit` 1 (next Dispatch); `reshuffled` round; `smuggle` {good, n}; `amnesty_used` 1; `guard` [pids or names guaranteed] | cards, est | eco, deck, pol, war |
| army (`a[...]`) | `reserve` bool; `ready_at` round; `boost` n (V4); `siege_train` levels; `passage` 1 (Rite of Passage); `hits` per unit as V4 `hp` | cards, war | war, march |

`e.deck.policy(pid, id) -> bool` says whether a policy is in force. Policy ids: `factory_act`, `long_hours`, `open_settlement`, `free_trade`, `tariffs`, `domestic_first`, `conscription`, `professional`, `provisioning`, `central_control`, `local_charters`, `emergency`. The part that owns a number applies the policy to it (eco: mood, Works, taxes; pol: contracts; war: regiments; deck: orders and kept cards; land: integration).

Unit ids: `Militia`, `Infantry`, `Guards`, `Cavalry`, `Guns`, `Engineers`, `Engine`. `data/v66/war.json` maps each to the V4 unit that the V4 battle and models use; armies hold V4 ids.

## Who writes what

| Owner | Files |
|---|---|
| foundation | `core/v66/engine.gd`, `core/v66/data.gd`, `core/game_edition.gd`, `core/content.gd`, `core/snapshot.gd`, `core/commands.gd`, `core/match.gd`, `core/net/*`, `core/rules.gd`, null checks in `core/v4/*`, `core/terrain.gd`, `core/territories.gd`, edition choice in `ui/{setup,lobby,landing,world_options}.gd` |
| land | `core/v66/opening.gd`, `core/v66/land.gd`, `data/v66/land.json`, `data/v66/nations.json` |
| economy | `core/v66/economy.gd`, `data/v66/economy.json` |
| cards | `core/v66/cards.gd`, `core/v66/deck.gd`, `data/v66/cards.json`, `data/v66/policies.json` |
| politics | `core/v66/politics.gd`, `core/v66/warfare.gd`, `data/v66/politics.json`, `data/v66/war.json` |
| look | `core/v66/look.gd` |
| table | `ui/v66/table.gd`, `ui/v66/table.tscn`, `ui/v66/march.gd`, the V6.6 branch in `ui/app.gd`, `ui/fm_hand.gd` |
| panels | `ui/v66/hud.gd`, `ui/v66/panel.gd`, `ui/v66/tip.gd` |
| sheets | `ui/v66/sheets.gd` and files it needs under `ui/v66/sheets/` |
| lead | `map3d/*` |
| standing | `core/v66/standing.gd`, `core/v66/estates.gd`, `data/v66/standing.json`, `data/v66/estates.json` |

Working rules for every writer:
- Edit only your own files and your own test. If you need a change elsewhere, finish without it and name it in your report.
- The tree holds someone else's uncommitted V6.5 work. Never run git checkout, restore, stash, reset, clean, add or commit.
- Never run computer-player games, `tools/batch.gd` or `tests/test_core.gd`. Stop only processes you started.
- Other parts may be missing or half written while you work. `e.<part>` can be null: guard at the call. Until `engine.gd` exists, test against a small stand-in kept in the scratchpad.
- A choice the design leaves open: take the simplest reading, note it in one line under "Rulings" in your report. Never drop a rule silently.
- Comments say why, briefly. Match the style of the file next to yours.

## Tests

`tests/test_v66_<part>.gd`, each `extends SceneTree`, prints `ok`/`FAIL`, exits 1 on failure, runs in under 60 seconds. `tests/test_v66_round.gd` plays eight scripted rounds with four human seats through `Commands.apply`, then replays the log and compares state. No computer players, no batch runs, no `test_core.gd`.

## Left for after the first playtest

Three-beat battle (the V4 battle is used), ships and sea missions (no ship card yet; Ports and sea lanes work), computer players for V6.6, national estates.

## Rulings where the design is silent

- **Works:** at Upkeep, Works left after orders go into projects in the player's order; the rest are lost. The new Works arrive for the next planning.
- **Growth** takes its Grain from the store and uses no link capacity. It only spends Grain not needed next round.
- **Contracts:** a seller feeds its own people first, then delivers, then supplies its armies, rail and plants (Domestic First: all its own needs first).
- **Depot:** an entrance only while some route reaches the Capital. It relieves full links, not cuts.
- **Rail** without Fuel moves 4.
- **Undo** remakes the planning copy, so screens must read `m.rules` again.
- **Failed orders** cost nothing and are named in the log; the card goes to the discard pile.
- **Independent land** won in battle is occupied, not annexed.
- **Occupied for nobody** means all of a region's territories are held.
- **Opening:** a ring of seats, each pair with one region between them; a "shortage" is the good marked None, plus Grain for Qolla.
- **Estates:** Kahedriya Workers, Clergy, Army; Aurebor Nobility, Industrialists, Merchants; Qolla Industrialists, Army, Workers; Haus Rang de Fre Merchants, Crown, Academy.
- **Editions:** the title screen starts on V6.6; code that names no edition gets V6.5 (`GameEdition.UNNAMED`). V6.6 takes exactly 4 seats; a computer seat stays idle.

More state: `s.v66` also has `opening_faults`, `opening_report`, `ways`; a link has `left`; a region has `mut` itself, not in `mods`; `nations[pid].report.bought` is the ledger of bought goods; `nations[pid].marks` holds what Legacy goals count.

## Known balance question

Eight rounds with no orders at all score Kahedriya 19, Aurebor and Haus Rang de Fre 5, Qolla 0, nearly all from people growing by themselves. Design section 1 wants idleness to earn next to nothing. To be judged at the first playtest; the first thing to try is a higher Prosperity goal, or growth only in the favoured region.

## Later rulings

- **Finds wait.** Surveys, scouting, prospecting, agents and rites show nothing on a planning copy (`rules.planning`); the replay reveals. Undo can therefore never be used to peek.
- **Cabinet Reshuffle** does draw while planning. Its order depends only on the secret seed, round, seat and count; the host deals. Cards used this round are not shuffled back until a later one.
- **Wonders** (`data/v66/wonders.json`): owning the region reveals its Wonder at Upkeep; an unfound one gives nothing. "Found" is shared by all nations.
- **Circles** are shown to all from Veil 8 (`cards.show_circles()`).
- **War aims:** the default is Annex of the region attacked, or Reparations if that is a capital. Enforcing is automatic and spends the score. "Open the way" covers only the named link, port or pass.
- **Rebellion:** after two Mutinous Upkeeps a region becomes free land with its people; a capital loses a stage instead.
- **Siege Train improved** gives +1 battle edge until the three-beat battle exists.

Names added: `army.passage`, `army.siege_gun`, `army.siege_train`, `regions[rn].mods.partisans`, `nations[pid].mods.staff`, `stats["battle|" + tid]`, `orders[i].note`.

## Open

- Points for doing nothing (above), and petitions that come true by themselves.
- Online: the deal sheet can offer a contract the host then refuses, because a client cannot see another nation's contract places. The reason is shown.
- A reshuffle paid for with Gold that only arrives later in the round fails at resolve.
- Private discovery of Wonders. Machines and Arms use borrowed icons.
- Stage 7: three-beat battle, ships and sea missions, computer players, more than four nations, national estates.

## Named starts
A setup may carry `"scenario": "<name>"`. `Match.create` then calls `core/v66/scenario.gd` `apply()` after
`Rules.setup()` and before the first round, so a save of such a game replays like any other (the save format is
unchanged). It must draw only on its own generator, seeded from the setup, and work through the parts' own
functions. Unknown names and `""` change nothing. One start so far, `war_test`: round 6 of 20, four developed
nations with roads, rail, ports, a sea lane and contracts, the first two seats at war with armies in reach of each
other, the other two at war as well. `tools/make_war_save.gd` checks it and writes "War test, one seat" and
"War test, hot seat" into the V6.6 save folder (nothing is written if a check fails); `tests/test_v66_scenario.gd`
covers it. The saves replay from the setup, so a change to the opening or the rules changes what they load:
run the tool again after such changes.

## What a frame and a click cost
- A still map is not redrawn every frame: `Map3D._pace()` draws at full speed for a second after any input or change of state, then about 8 times a second (30 with an army in hand). Code that changes the map without either calls `Map3D.wake()`. Anything overlooked shows within 120 ms.
- Draw calls are the cost, not resolution or antialiasing. All buildings' pen lines are baked into a few meshes (`Structures._bake_lines()`); the bodies are not, as their hatching hangs on where each stands. A UI frame is one call (`Ink.Strokes`).
- `eco.forecast()` plays a whole Upkeep on a clone. One run is kept, keyed on a hash of everything the clone is made from. `forecasts()` is read-only, `forecast(pid)` a copy.
- `App._open()` calls `Match.dispose()` on the last game once its screen is gone, and the map lets go of its terrain when it closes: rules and terrain hold themselves in circles and are never freed otherwise.

## Tutorial
"Learn to play" on the title screen (V6.6 only) offers three lessons: Your first round, Trade and land, War. Finished ones are ticked (`App.settings["tutorial_done"]`). It is not reachable from the game menu.
- Steps are data in `data/v66/tutorial.json`: `id`, `title`, `text` (at most 22 words), `target` (the first is what the arrow points at), `allow` (more that takes clicks), `do` (what ends the step; none = look at it and press Next), `open` (`sheet`, `lens`, `select`, `army`, `focus`, `zoom`, applied on entering), `sheet`/`auto` (a step on an automatic screen, skipped if it does not come) and `back` (`no_picker`, `no_sheet`, `no_pin`).
- Targets: `hud:Store/Grain`, `panel:People`, `sheet:<node name>`, `pop:<node name>`, `plate:Go`, `seal`, `hand:<card>`, `hand:*`, `ter:`, `region:`, `link:`, `army:`, `hex:` and `places`. `$home $grain $free $offer $link $army $hex` are found in the game.
- `ui/v66/tutor.gd` is the overlay, made by the table only if `App.setup["tutorial"]` names a lesson. It only opens and selects; it changes no rule. A target missing for 1 s, or an order the rules would not take, brings the bubble to the middle with Next. "Leave lesson" removes it and the game plays on.
- Lessons 1 and 2 use the named start `tutorial` (`core/v66/scenario.gd`: world seed 6, Qolla's draw order, Grain store 2, Kahedriya's standing Grain offer open through round 2). Lesson 2 begun on its own submits lesson 1's orders first. Lesson 3 uses `tutorial_war` (`war_test` with the army facing Qolla's first one cut to one Conscripts) with Qolla in seat 0; `war_test` itself is unchanged. Its march goes to a hex beside the enemy: the planning odds do not count the halt when a march is aimed onto an army (`core/v4/march.gd` `preview`), so aiming there would show better odds than are fought.
- No autosave while a lesson runs; after "Play on" or "Leave lesson" it works again (`ui/app.gd`). A save from a lesson loads without the tutor.
- Test: `tests/test_v66_tutorial.gd` plays all three lessons. It writes no settings file, and it backs the autosave up and puts it back.
