# TOTOW V6 — minimal integrated ruleset (reference v0.1)

Status: executable design laboratory, not production Godot implementation or final balance. Supersedes the broad candidate lists for purposes of the **first playable mechanics slice**; keeps earlier labs as evidence. Two configurations remain available: `reference` (all retained candidate modules) and the lean calibration rules. The final `minimal_config()` preset combines the lean floor with 30% higher settlement cost and refined crisis; `fixed=True` isolates economy and conflict. Individual modules are admitted only where a clear strategic decision needs them. No new estate minigame, card economy or science/culture track.

## 1. Objective and map

Develop a nation capable of maintaining economic and military power. The winner has the highest National Standing at the final resolved checkpoint. War can change this standing by securing, destroying or denying useful capabilities; battles, army size, raw money, warehouses full of stock, signed treaties and the act of starting a war are not direct points.

Use the existing territory/region topology: the synthetic map has 6–12 organic-rendered hexes per territory and three territories per region, with actual land adjacency and abstract maritime connections. Nations initially own a viable homeland, with population, a small productive apparatus and local military force. The frontier start leaves neutral regions open; developed start is an explicit later-state stress case. Do not mistake a synthetic maritime shortcut for a complete ocean/sea-zone model. Actual sovereignty, neutral polities and global formation footprints remain engine work.

## 2. Turn / checkpoint

Actions are chosen after the checkpoint economy is resolved, by all nations from the same prior state. In the simulator, commitments are then resolved by the inherited phased engine. There is no attack automation. The player chooses each new military order, with routine movement along routes and recruitment transit automatically resolved.

1. Advance construction, claims, integration, unit recovery/movement, recruitment delivery and treaty expiry.
2. Preview material conditions. Update access/peace arrangements, respecting actual physical routes and consent.
3. Resolve regional production, domestic needs, imports/exports, inventories, recurring upkeep, and available production capacity. Apply real shortages to the groups concerned; money buys actual deliverable surplus, not goods created ex nihilo. Collect taxes.
4. Resolve permitted additional freight services using residual transport capacity. Update local welfare and national will; calculate standing and check maturity/endgame.
5. Select orders from the existing map. Up to three national investment orders and one explicit order per formation. Both consume their actual shared production capacity and money. Optional emergency procurement is capped (1.5 generic capacity, two cash per additional unit); no second commodity charge for the equipment already represented by the capacity. Two simultaneous expansion projects and two recruitments in flight are trial caps; no duplicate mutually exclusive project at the same site or on the same formation.
6. Resolve paid projects, diplomatic choices and military orders. Record changed control, losses and damage for the next economic checkpoint. Ordinary orders cannot be randomly refused by a faction or card draw.

The experimental initial peace lasts three checkpoints, after which coercive orders become possible. A production game may replace the hard grace with an explicit diplomatic opening; this is a tuning control, not a historical rule. Fixed calibration horizon 26 checkpoints; crisis mode below.

## 3. Nation economy

- Four player-facing concepts: recurring **material supply**, finite **stocks**, **productive capacity**, and **cash**. Population, integration, life and local welfare are geographic prerequisites, not a separate worker-placement minigame.
- Trial raw inputs: food, ore, oil. Produce and consume locally/regionally; pool only through intact connections. Import or retain reserves using real money, available throughput, warehouse space and reserves. Scarcity lowers or stops actual operations, rather than imposing a global percentage debuff.
- Industrial recipes offer alternative material mixes (standard, heavy, motor, agro). A new project installs an actual plant that becomes productive after preparation. Any unpowered plant is unpowered, not equivalent to actual production. No separate generic equipment-good ledger in this slice.
- Industrial output generates usable generic capacity with a diminishing curve and cash through taxation. Army/fleet work consumes recurring resources and upkeep, and recruitment/investment compete for capacity. Existing solver also provides subsistence capacity; not every action is funded solely from industrial output.
- Development actions: improve extraction, build industry (choose process), build a connection or warehouse, repair, administer/integrate. Use specific asset location and readable local shortage estimates. Country totals are summaries, not an unlimited national stockpile.
- Finite manpower cohorts, detailed equipment replacement, exact private ownership and manual staffing are not simulated. Recruitment preparation and delivery are paid, but no conserved human roster ledger yet.

## 4. Expansion, control and military

- Select an adjacent viable neutral territory and sponsoring population/source. Normal uncontested claim fast-tracks to charter; overlapping claims create a contested investment/bid and possible standoff. The final candidate raises the trial expansion cost by 30% rather than adding a mandatory second action to every uncontested claim. Actual settlement relocates some population and takes time to integrate. Until integration the land is not a mature economic asset. Hostility is not required for expansion; routes support wider development.
- The map army is a formation. The implemented roster is a template of rifle, artillery, engineer, cavalry, mechanized and armored components under a common paid recruitment budget; reinforcement restores size, not a detailed tracked unit-by-unit casualty ledger. Fleet is a separate abstract actor. Custom roster UI and true separate strength/equipment for every constituent unit are future work.
- Core military actions: recruit/reinforce/demobilize; deploy; scout; entrench or commit a reserve; change footprint; prepare an operation; attack, raid or blockade. A successful attack can occupy; raid/blockade are material disruption alternatives. A reserve reacts automatically only under a prior explicit order; it is not an automated attack. Repositioning uses connected owned land (or modeled sea access). No free pursuit.
- Preparation and readiness matter. Composition affects mobility, holding, support, occupation and fuel use. Cohesion loss can force local withdrawal to a reachable safe site; the victor must pay for exploitation and have sufficient readiness/mobility. Attrition reduces formations; retreat is neither guaranteed immunity nor arbitrary destruction.
- Local contested asset hexes may deny the corresponding resource, factory or transport connection before whole-territory control changes. Damage reduces the later economic prize, even for the victor. Territory-scale control and local footprint proxies are implemented; fully persistent hex-level simultaneous movement, separate per-asset destruction and detailed naval warfare are not.
- Formation groups use direct orders, not cards that decide whether orders are legal. Operations may later be bundled in UI without changing the shared resource ledger.

## 5. Regional commerce, diplomacy and national will

- Markets source actual surplus into actual need using quoted route costs. Shipping operators earn a share of actual delivery, not a free tax on all nations. Existing commercial offices/links support transit agreements; a nation may specialize in a productive shipping/export economy, but pure gross trade or money is not a winning strategy by default.
- Open trade with nonhostile contact is the lean reference. Negotiated access is a tested alternative; access and transit rights determine which paths are lawful. No individual recurring goods negotiations. Sanctions, blockade and hostility sacrifice/deny actual trade. Diplomacy should later expose direct offers for rights, transit and truce; fixture consent is heuristic, not human bargaining.
- For a war, identify the actual contested territory or resource access need. Goal achievement is physically held access or actual delivered goods, not a VP quest. National will derives from welfare, previous material burden/loss, and goal progress; strain can recover in peace. Will affects AI commitment/peace value, not legality of ordinary actions. Human-facing system should surface the costs and consent tradeoffs; do not pretend AI preference alone is a mechanical war-ending constraint.
- Reciprocal settlement may accept status quo, return a controlled site, or supply access where actual material surplus and routes exist. No force-surrender button and no separate diplomacy score. Historical agreements and estate preferences can be explained from the material state, not spent as currencies.
- Derived estate profiles are read-only signals of industrial output, agrarian production, real export/services and integrated civic population. They do not create discounts, compulsory pledges or random action refusal. National asymmetry is intentionally not final; policy roles in the lab are AI weights only.
- Institutions (academy serving a specific paid operation), foreign productive concession and applied technical expertise are individually switchable modules. They are not required to run the lean mechanics. When admitted, use existing specific paid preparation/training/rights/freight and alternate recipe services, not a standalone national strength track.

## 6. Standing (experimental values, not final scale)

Use one score. An operating capability can be destroyed, captured or become inactive. Durable achievements are small and one-time.

- Active base trial: .35 per integrated usable territory; 1.55 per actual industrial output unit; .40 per unit of useful produced food/ore/oil (capped by realized regional consumption plus exports); .70 per entirely integrated controlled region. Useful raw accounting is a diagnostic proxy, not traced commodity provenance.
- Each of five capability families held continuously for three checkpoints earns 1.25 **current** points and a one-time .40 **durable** milestone. Industrial: >=3 output and >=65% utilization. Territorial: >=2 complete regions, >=3 productive sites, adequate food. Energy: >=2.2 useful oil. Agrarian: >=3.4 useful food and >=95% satisfaction. Commercial: >=1.2 exports or >=.8 verified intermediary throughput, a real partner and >=2 productive sites.
- Losing a prerequisite removes active points immediately; regaining them requires three fresh checkpoints. The one-time milestone stays. Score is not accumulated each turn. Raw stocks or mere investment completion do not directly score. The old formula remains an A/B option; coefficient choice is provisional and co-rewarding raw input and output can double-weight vertically integrated industry. No claim of archetype parity.

The prior five capabilities remain useful score families (industry, territory, commerce, energy, agrarian); institutions and military facilitate or contest them. The commercial term rewards useful mature economic capability, not a parallel race. Test single-game attribution/UI and deliberate exploit policies before finalizing.

## 7. Endgame

Fixed length for balance testing. The executable entrypoint `python prototypes/v6_minimal/reference.py --seed 2 --actors 4 --trace` runs the candidate with a complete action/event trace; append `--fixed` to disable declarations. The optional **Final Crisis** mode uses the same score and an irrevocable shared response window. No declaration bonus or automatic war; all existing diplomatic agreements remain in force. Any qualified nation may declare or wait. AI waits unless leading by a margin or holding a current objective against a nearby leader. No hard requirement to be leading in the game rule itself.

Four independently sustainable eligibility routes, checked at the same economic checkpoint:
- Industry: actual powered output relative to map and opening base, good utilization and food.
- Territory: sufficient whole regions with real developed sites, gained integrated land above opening, viable food. The refined gate requires both whole and actually developed regions rather than just unopposed area acquired.
- Commerce: sustained actual exports/transport services, multiple partners where available and productive capacity.
- Military: supplied operating force including forward deployment, adequate food and industrial support. No direct army VP.

The first experimental gate (11 earliest, 3 sustained, 6 response) started the endgame too soon, often before developed armies could matter. Refined gate tests earliest 15, four sustained checkpoints, seven response checkpoints, fallback by checkpoint 26. This is a fixed-clock safety net, not a compulsory single-path race. If no one declares, the final horizon remains unchanged. Do not lock these absolute numbers until pace is understood under cards and player decisions.

## 8. Card boundary — next vertical slice, not another parallel economy

Every baseline action remains legal independently of a hand. Development cards should primarily control attractive opportunities to invest, convert processes, improve actual freight, specialize recruitment or enact institutional arrangements with an actual cost. Military cards should affect operational preparation/logistics, not disallow moving/defending/attacking; diplomacy is direct. No card point tracks, science/culture currency, specified deck size or rarity economy in this test. Compare a small draft, persistent opportunity tableau and circulating development hand on the same rules next; distinguish cards from the inherent national ability to act. Do not build hundreds of cards yet.

## 9. What must pass before claiming a playable ruleset

- Useful competition for scarce resources without opening lockout. Starting viable subsistence and low-fuel military options; test how imports, reserve stock, lower-input production and alternative resource access change plans.
- Multiple credible military approaches, real geography-dependent defense, controlled withdrawal and sensible fatigue. No proof of tactical balance from this model.
- Meaningful neutral expansion and contested claims; no universal free expansion sprint. Test simultaneous demand on truly valuable frontier assets.
- Existing economic, combat and trade ledger invariants; player action previews concise, no duplicate incompatible projects; use action families in UI, not every generated site-level candidate.
- Human or synthetic decision trace should expose reason for war, alternatives, risk and payoff — not just macro averages. Later integrate real human playtesting.
