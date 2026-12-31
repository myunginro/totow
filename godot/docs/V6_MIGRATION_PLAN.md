# Twilight of the Old World — V6 Godot migration plan

Status: proposed implementation roadmap, 2026-12-30. No production code
changed by this plan. Research baseline: v6-economy-lab commit
1e69f8d326aeb06efff9e784af3924a595125ad7. Preserve legacy/V4 track in the
same application; V6 selectable experimental game mode, not separate app.

## 1. Scope, current state and source of truth

The legacy Godot project targets 4.6. README and context/CONTEXT.md describe
the executable as primarily V3, V4 as an extensively developed but not
fully implemented design. Do not relabel unimplemented V4 rules as shipped.
Keep the existing default, saves, simulations, settings, UI behavior and
networking. Preserve future V4 development independently.

Verified repository files: godot/project.godot, ui/app.gd, ui/landing.gd,
ui/landing.tscn, ui/game.gd, core/match.gd, core/commands.gd,
core/content.gd, data/content.json, tests/test_core.gd. Existing App
autoload owns Match, setup, command log, Net, scene switching and saves.
Match owns Rules and GameState; Commands.apply is typed to Match.
UI/game.gd directly reads Match and GameState and passes state to Map3D.
Content is a static cache backed by legacy content.json. App save schema
version 1 stores setup, local_seats and accepted command log; replay builds
legacy Match; state_hash currently covers a limited summary of legacy
state. Existing simulation and map renderer are not automatically V6
compatible. These are specific integration seams, not a reason to
rewrite the legacy match.

Research precedents (all in this branch):
- prototypes/v6_network7/RULESETS.md, DESIGN.md, RESULTS.md:
  L open regional interdependence, M selective corridors, N sovereign
  gateways; native A/B endings and exact physical economy.
- prototypes/v6_network8/ALPHA.md, RESULTS.md, starter_manifest.json:
  13 core design IDs, optional public engineering, reserve variants,
  player teaching and 200 integrated campaigns.
- prototypes/v6_network8/prepared.py, catalogue.py and upstream research
  engine: executable reference. Use it for deterministic truth fixtures;
  not as required runtime dependency of shipped V6.
- context/V6_RESEARCH_ROADMAP.md: original gates, content contract,
  production parity and human playtest expectations.
- context/world_bible_expanded.pdf and canonical design docs: nation lore.
  Four initial archetypes need lore review before assigning historical names.

Research is not a finalized specification. Pin exact formulas, stage
ordering, eligible actions, fixtures and content revision. Mark decisions
as accepted, provisional or excluded in V6 rules registry. Use M with A
for first vertical slice only, not an irrevocable design selection.
Implement L/M/N and A/B as coherent configuration modules after parity.
Do not combine stock-first, discretionary export controls, engineering
and reserve delivery variants indiscriminately.

## 2. Branch strategy and isolation

Same Godot project: new explicit experimental mode on the landing/setup
path. No project-wide mode global that changes existing legacy rules,
no copy of the entire Godot directory, no migration of existing saves.
Git feature branch v6-godot (proposed name) from verified
v6-economy-lab research head after reconciling any newer main commits
by review. Keep main and current legacy path usable. Future merge via PR
only after legacy regression and V6 acceptance. No merge now.

Minimal shell changes:
1. Landing adds "V6 experimental" action next to existing new game.
2. New V6 setup scene selects scenario, human/CPU seats, research preset,
   seed, allowed experimental toggles. Advanced presets hidden until
   implemented and tested, with plain unsupported labels.
3. Separate V6 session/command controller; existing App.match_ stays
   typed Match. Shell can navigate to V6 scene or legacy unchanged.
   Keep V6 save/load separate at first; shared settings read-only or
   via existing App settings API. Return to legacy landing without
   stale state, callbacks or autosave crossover.
4. Legacy new game, continue, load, lobby, replay and CPU lab remain
   routed as today. Later introduce a small shared session facade only
   when both implementations need it; no premature broad refactor.

Proposed paths (not yet created except this document):
godot/
  core/                  # legacy unchanged
  ui/                    # minimal landing entry; existing screens stay
  map3d/                 # reuse renderer via adapter, not domain rules
  v6/
    core/                # V6State, V6Match, V6Commands, V6Resolver
    economy/             # physical ledger, route graph, market, production
    development/         # capabilities, offers, paid jobs and reservations
    military/            # formations, territorial control, logistics
    diplomacy/           # firm terms, transit, hostility/peace, restrictions
    politics/            # population, institutional effects
    crisis/              # standings, qualification and endgame strategies
    ai/                  # distinct policy; same public commands as humans
    ui/                  # V6 setup, player board, map adapter, ledger
    content/             # versioned scenario loader and validation
    fixtures/            # compact synthetic truth fixtures
    tests/               # independent headless SceneTree test runner
  data/v6/               # versioned definitions and scenario assets
  tools/v6/              # exporters, parity runner, trace decoder
  docs/V6_MIGRATION_PLAN.md

Use prefixed class names (V6Match etc.) because Godot's class_name
registry is project-wide. Do not add V6 fields to legacy Snapshot
property lists or overload legacy Commands with new semantics.
No duplicate copy of textures, fonts or common reusable art.

## 3. Reuse / adapter / replace decisions

| Area | Reuse / adapt | V6 implementation boundary |
|---|---|---|
| App, theme and navigation | landing, Settings, FM/UIKit, fonts, textures, camera/input | V6 session/scene routes; no alteration of legacy Match field |
| Nation lore, world art | canonical nation, leaders, art; neutral map geometry | independent mechanical profile and versioned opening data |
| Map | map3d mini-hex rendering, draw/camera/hit tests, terrain, region shapes | V6 map presentation DTO; site/control/title/gateway/route layers |
| Cards | FM card frame, hand layout, hover, art | V6 capability definition, directed knowledge, offers, retained rights, project lifecycle |
| Match / command | design pattern (setup + logs), UI interaction conventions | new V6 state, seed, phased resolver, validated commands |
| Economy | UI styles and concept of displayed resource ledger only | native physical food/oil/ore, work, manufactured goods, markets, local stocks |
| Military | formation display, path geometry, selected unit art | V6 compositions, local occupation/readiness/maintenance and economic denial |
| Diplomacy | offer dialogue presentation | exact signed firm terms, consent, legal routes, compacts, targeted restrictions |
| Politics | lore and reusable views | actual supply, welfare, institutions, stability and integration rather than legacy Estate/Energy mechanics by default |
| Victory | countdown display | A/B crisis and functioning standing; no legacy VP or fixed race logic |
| CPU, replay | test/batch patterns | V6-only policy using same validated commands, versioned replay and hashes |

Legacy map currently reads GameState. Start with a simple 2D graph/hex
debug view in V6 and an adapter that emits geometry + stable site IDs +
owner, controller, group, route capacity and selection. After parity,
make existing renderer accept read-only presentation data through a
narrow seam or V6 wrapper. Do not construct a fake legacy GameState
containing V6 economy or reuse geographic IDs merely by name.
Existing map generation's region/territory/minihex distinctions are a
separate migration problem: first import research maps with explicit
site-level nodes and edges, then map to canonical detailed geometry
via stable IDs; no assumption Python site equals Godot region.

## 4. Versioned data, commands and state contracts

Content is separate from legacy static Content cache. V6Content loads
and validates one immutable manifest per match. Import 24 research
design IDs with statuses; expose only IDs 0–12 in Core (IDs 13–21
experimental engineering, 22–23 excluded). Single capability ID for
known, borrowed/temporary and research delivery; no multiplicative
nation/deck copies. Runtime definitions include recipe vector, legal
targets, time, cash/work/material quote, scope, facility/route effect,
prerequisites, loss/damage and permitted access terms. No final fixed
price merely from a baseline quote. Unit definitions include physical
movement, composition, equipment and upkeep.

Example planned setup envelope:
```json
{
  "ruleset": "v6-alpha",
  "rules_revision": "v6a.1",
  "content_revision": "core13.1",
  "scenario_id": "corridor-4-v1",
  "scenario_hash": "<sha256>",
  "seed": 901,
  "seats": 4,
  "seat_kinds": [{"kind":"human"},{"kind":"human"},{"kind":"cpu"},{"kind":"cpu"}],
  "geography": "M",
  "endgame": "A",
  "catalogue": "core",
  "reserve_delivery": false
}
```
Illustrative schema, not live runtime. Explicit older rules revision
should map to its frozen implementation or be rejected with clear
message; never silently re-run an old save under latest pricing.

State model:
- World: stable site/region/minihex IDs, geography, terrain, deposits,
  territory title versus controller, integration/damage, plants and
  recipes, local population, warehouse quantities, actual stock,
  edges and residual path capacity by checkpoint, route permissions.
- Nation: treasury, knowledge, transient offers, retained opportunity,
  project queue, typed output/work availability, material equipment,
  formations, relations, standing history, visible/private state.
- Session: phase, round, setup, deterministic RNG streams, submitted
  private plans and sealed readiness status, active agreements, crisis
  state, phase ledger, resolved events, trace and final score breakdown.
- Distinguish physical commodity flow from money and labor; do not
  create a second inventory to support UI. Supply is computed from actual
  world once per phase. Forecast works on clones, never mutates live state.

Commands carry type, actor from authorized seat, round, phase, unique ID,
target stable ID(s), capability ID/temporary offer ID where relevant,
parameters and expected quote revision; UI does not determine costs.
Examples: start_project, research_capability, retain_offer, recruit,
assign_formation_order, propose_term, accept_term, declare_crisis,
seal_plan. No client-supplied score, inventory, price or battle outcome.
Legality/affordability checked during plan entry, again at resolution;
deterministic collision/failed-order behavior documented; no hidden
double payment or silent replacement. Hotseat seals private plans,
does not expose previous players' selections. CPU submits same commands.

V6 save schema and directory separate (e.g. user://saves/v6/), autosave
slot independent of legacy. Persist setup + accepted commands + snapshot
as appropriate; log includes phase, sequence, seed/RNG checkpoints,
schema/content/rules revisions, scenario hash. Replay validates identical
final state. Canonical digest over sorted full authoritative state
(including quotes/agreements/stock/knowledge/jobs/units/crisis/RNG), not
legacy summary hash. Use explicit numeric tolerance/rounding strategy:
initially double math and fixture tolerance 1e-6 where appropriate,
require deterministic ordered traversal, integer IDs, stable tie-break,
no dictionary order or platform hash dependency. For network lockstep
require proved canonical serialization & deterministic math or choose
host-authoritative resolution. Do not claim existing Net solves this.
Unknown or mode-mismatched save rejected politely; no cross-mode imports.

## 5. First end-to-end playable slice (not every system independently)

Why: prove assets, material delivery, paid work, opportunity selection,
deployment, diplomacy and consequences are connected. Avoid a beautiful
card browser that does not play, or 6 months porting isolated systems.

M/A baseline, four seats; one corridor/coastal hybrid or actual tested
developed map opening. Scenario generator reproduces exact frozen
reference opening including site data, all edges, raw stocks and
manufactured stock, installed recipes, formation compositions/location,
knowledge, treasury, RNG seed and national starting conditions.
Other presets disabled until parity. No imported reserve contracts,
no full facility layer, no new event deck, no V6 online yet.
First short scripted 4–6 checkpoint scenario for teachback (not falsely
labelled full game); then unrestricted full A/M game with earned ending.
Single seat + CPUs for initial UX, hotseat after shared package.

Scenario modules (templates, final exact data to generate/validate):
- Border industrial corridor: fuel exporter, ore-rich industrial
  importer, agricultural supplier, transit/intermediate gateway.
  Principal choices: industrial recipe vs alternative supply/access,
  build or protect a key crossing, refuse costly commitment or accept.
- Maritime interdependence: asymmetric port capacity, domestic alternate
  rail routes, fuel dependence, mixed military positions; route choice,
  commercial diversification, coastal/land contest.
- Frontier and security: develop productive core or integrate nearby
  contested site; defense/limited denial vs economic growth and treaty
  settlement. Avoid forced scripted conflict and guaranteed wins.

Opening package: machine-readable exact state plus player-facing sheet
with qualitative asymmetry, visible known knowledge and formation info,
2–3 plausible paths not prescriptions, raw map sheet, facilitator
questions, content revision and start fingerprint. Roles are design
archetypes; lore names after canon check. Ensure underdog has recovery
path, no forced early surrender/lockout, actual relevant alternative
moves, meaningful resource scarcity (not arbitrary nerfs), no mandatory
draw to fix basic functioning. Export once, load in both Python and
Godot while validating site/route/role/stock equality. These are not
created by this planning document.

## 6. Ordered implementation milestones and gates

Each milestone leaves legacy runnable, V6 branch coherent, and has a
written acceptance gate. Order reflects dependencies; overlapping UI
and fixture work is fine. No calendar promises before source checkout.

### 0 — Baseline and migration contract
Obtain full working checkout of same tree, confirm Godot 4.6, run existing
headless tests, hotseat and screenshot smoke; record existing failures
without masking. Freeze a baseline save/replay, sample world and UI shot.
Document rules registry and data schema; build fixture exporter and
validate one exact 4-seat opening from reference. Test loader/schema,
fixed scenario asset hash and legacy unchanged diff. Gate: signed-off
baseline and exact reproducible schema; no broad legacy refactor.
Godot executable not verified in current workspace (partial export).

### 1 — Mode entry, native state, map and first economy
New V6 setup/session, view-only map and nation ledger. Native grouping,
routing and deterministic production solver; local fresh material,
domestic delivery, paid firm terms (first fixture), reachable market
with actual freight/cash, trade-first residual and stock release,
physical recipe consumption/output. Start with exact simple fixtures:
2-node supply/demand, exhausted corridor, no free re-export, insufficient
cash, damaged warehouse, same route carrying multiple commodities,
domestic priority. Then golden full opening. Support M and L grouping
through separate strategy, M gateway selection from verified topology;
test route capacity, ownership and connected-component changes.
Gate: commodity and monetary conservation, resolved transactions explain
price/path/volume/shortfall; native engine matches pinned fixture
within tolerance; legacy launch and save work unchanged.
Do not turn reference snapshots into fake playable economy.

### 2 — Decisions and specialist development
Finish first playable loop: budget actual work/equipment, ordinary
construction/extraction/repair/rail/depot, directed knowledge, temporary
access and retention, paid ongoing jobs, one account/reservation,
capacity and slot checks, deterministic completion/loss. Expose actual
card quote + why unavailable + result preview. Add legal move/holding
orders for existing formations and real fuel/equipment readiness.
Diplomatic ordinary firm delivery signed by both; no automatic hidden
human consent. UI shows local and national budget, upcoming jobs,
transport bottleneck, actual outcome/changed quantities, no bot policy
score. Start with example project and real alternative. Gate: played
4–6 checkpoints on reference opening with actual choices changing state,
save/reload same outcome, no double spend, no card required for repair
or basic route. Native GDScript authoritative; no mandatory Python.

### 3 — Full military, territory, diplomacy, politics integration
Port actual formation composition, physical movement, support,
supply, maintenance, fatigue, defensive footprint, combat, denial,
clear/withdraw, owner/controller distinction, integration and repair.
Test neutral routes, transit agreements, occupation vs title transfer,
peace, betrayal, scarcity and recovery. Diplomacy must affect actual
deliveries/permissions; not independent VP track. Implement national
institutions/legitimacy/population outcomes only with material effects
and explanatory feedback. Jointly reconcile canonical peace-cession
rule and research capture/integration before locking state transitions:
compare limited pressure, negotiated cession and restricted conquest;
do not silently decide based on legacy engine. No irreversible
annexation assumption until design approval. Route disruption derives
from game decisions, not scripted crisis shock by default.
Gate: at least one complete deterministic limited campaign/settlement,
conservation and capture/rebuild fixtures, no illegal title change,
clear player-facing why a route/contract failed.

### 4 — Full endgame candidates and all-six comparison
Port A native crisis declaration/qualification, standing and aggregate
maintenance; B multi-qualified trigger, secured persistence/trailing
standings, typed upkeep and trial compacts. Confirm qualification windows
and fallback/end timing from research, not old 24-round race. Both share
endgame contract and breakdown. Add N paid selective public oil/ore spot
restriction with three-checkpoint expiry, one active seller restriction,
preserved existing firm obligations; distinguish total hostility.
L/M/N and A/B are supported presets (6), not six code forks. Optional
reserve delivery only as independent fixture and clearly labeled
experiment; no universal stock-first default. Compare same exact
opening and seed, per-phase ledger and victory trajectories. 
Gate: native 4-seat six combinations can finish without designer
intervention; score explainable and parity with pinned mechanical
reference for identical commands (not same bot winner). Human crossover
two tables, same map, counterbalanced order, measure pacing, teachback,
choices, counterplay, regret, desire to replay. Tune after evidence.

### 5 — Expand scenarios and complete native content
Port 4 archetypes then 6/8 seats, actual maps/site ownership, formations,
starter content, named nations only when lore and asymmetry validated.
Iterate full gameplay, not just balance. Use tested 13 base design IDs;
advanced facilities separate challengers; retain two excluded IDs only
as schema records. Add cards, units, art and content through manifest
not arbitrary scripts. Keep scenario export, facilitator materials,
decision log and seed fixtures for comparisons. 
Gate: human 4-seat finish and unaided teachback, then 6/8 performance
and player sessions. Do not assume two-hour target achieved.

### 6 — Multiplayer and hardening
After local parity and hotseat tests, enable V6 lobby negotiation of
exact mode, schema/rules/content revision and scenario fingerprint.
Host/peer authority, phase/seal privacy, version mismatch refusal,
reconnect, save/rehydrate, command idempotence and deterministic
resolution required. Existing legacy Net untouched until adapter
proven. No production migration from V4 saves. Profile graph/route
algorithms for 4/6/8; UI readability, accessibility, map overlays,
scene unload and autosave tests. 
Gate: reproducible multi-peer authoritative state, desync recovery,
matching local/remote results; regression legacy all green. Default
remains legacy until designer explicitly chooses to promote V6.

## 7. Test, replay and observability plan

Legacy: existing tests/test_core.gd, tools/hs_test.gd and existing CPU
batch; fixed seed summaries, saved game replays and existing scene
smokes. Record before/after; V6 mode path must not alter legacy setup,
command log, RNG, content, existing saves or settings. Return to menu
and launch both repeatedly.

V6 native:
- Headless unit tests on scalar/route/group/stock/recipe/formation and
  contract kernels; malformed commands, phase/order checks, no NaN,
  negatives or leaked information. Validate serialization schemas.
- Golden JSON fixtures exported via Python reference for same starting
  state and *same decisions*, capture per-phase observable and ledger.
  Work reservation, commodity/cash conservation, deterministic
  tie-breaking, time to completion, actual trade and fees, military
  composition and readiness, title/control, crisis timing and standing.
  Small fixture first, then campaign trace. On mismatch identify first
  divergent phase and state field, not just compare final winner.
- Test forecasts immutable, path capacity shared across commodities,
  stock handling limit and storage capacity, cash/escrow conservation,
  no duplicate contracts or use, no same-round research benefits, stale
  quote handling, simultaneous contested target, settlement, typed
  maintenance, market restrictions and expiration.
- Distinguish engine correctness, parity and balance. Native AI policy
  can differ from Python; cross-engine replay uses explicit commands,
  not same-seed bot win as parity. No requirement to keep exact legacy
  AI valuations. Human tests decide meaningfulness and learnability.
- Native tests invoked e.g. godot --headless --path godot --editor --quit
  then -s res://v6/tests/test_runner.gd (planned paths). Add CI job once
  full repo/runner verified. Keep Python reference test suites and
  experimental comparisons. Export compact synthetic fixtures only;
  not massive raw campaign logs.
- Debug overlay/session inspector: show each phase, accepted/rejected
  commands and reasons, actual physical transactions with source/dest,
  legal path/fees, goods consumed and stock changed, readiness and
  standing cause breakdown. Offer targets and opportunity cost visible;
  player view omits private plans/composition unless authorized.
  Separate developer omniscient debug inspector from actual player view.

## 8. Concrete first implementation backlog (in order)

1. Branch/checkout and legacy baseline, no existing mode change.
2. Create V6 rules revision registry, strict schema, scenario exporter
   for tested opening and 13-design data; minimal fixtures.
3. V6 setup and session, return to existing menu, independent save
   directory, map graph read-only scenario view (first screen).
4. Native economy & route/group kernel, golden parity tests + ledger.
5. Native project jobs & command pipeline, actual construction/recipe
   changes visibly feed next checkpoint.
6. Show context opportunities and research, ordinary action list,
   simple playable slice with stationary/readiness and paid firm terms.
7. Expand real deployment, territory/diplomacy/integration and endgame
   as gates 3–4, not premature port of all 18 nations.
8. Actual human play and refine six candidates before default promotion.

Recommended first PR = items 1–3 only with baseline tests; second = 4–6
with vertical loop; subsequent PRs staged per gates. Scope increments
can be small and independently reviewed. Priority is a truthful
end-to-end V6 experience with native state, not a disconnected screen
mockup or a complete rewrite. No implementation, branch creation,
legacy migration or final ruleset selection approved by this plan.
