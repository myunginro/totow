# V6 candidate rules — player-facing research draft, iteration 4
Parent 3a47411. These rules describe tested alpha game architecture and
explicit candidate choices, not final balance. Iteration-4 source and
evidence must be recovered from the executor before promotion. See
ITERATION4_RECOVERY.md. No production edits. Rule values below correspond
to the tested configuration unless marked proposed, optional or unresolved.

## Teaching the game in 90 seconds
You govern a nation on the verge of an industrial transition. Build a
working national economy, not a collection of points cards. Food supports
people, oil and ore support real operations and recipes, factories create
the effort that develops and maintains your country. The map determines
what you can get, how you can move it and whom you depend on.

In each round inspect what your country can currently do. Negotiate real
terms with others; select up to two major new national investments and a
paid order for each available formation. Previously started projects take
their specified effort and time. Development is directed: learn a design
permanently and build it wherever legal. Occasionally a specialist
offers a temporary project or quicker research opportunity; you need not
accept it. No draw gates ordinary actions.

When the world resolves, produce and ship actual material, maintain forces,
finish paid projects, update physical control and local welfare. The next
checkpoint shows the consequences. An invasion, contract or design is
good only if it helps your overall national position. Protect and challenge
the networks that keep nations productive.

A publicly visible Final Crisis starts a common countdown. All nations
continue taking turns. At its end compare the same realized national
standing for every nation; highest wins. No points for battles, wealth
hoards, signed agreements, playing cards or declaring crisis.

## Choose one of the three ending models
### A — Industrial Sovereignty (fast, responsive)
Current realized mature territory, finished output, exports and actual
third-party carriage define national power. A qualified nation can
announce the Final Crisis from checkpoint 15; every nation has seven
further checkpoints. Fallback at 19, finish no later than 26.
Qualification must be sustained for four checkpoints. Earlier actions and
investment time matter; you may choose to wait if others are recovering.
A has aggregate formation maintenance and certified supply compacts.
Foreign investment as a general action is off in this alpha, existing
negotiated access remains. A's direct warfare and trade are means to
current national power; late outright capture is still dormant unless
connected and integrated before the final checkpoint.

Tutorial TLDR: "Build an operating nation. If you have achieved enough
industrial, territorial, commercial or military maturity, you may set a
shared finishing date. Everyone can still respond. Don't announce before
your own long projects have paid off, and don't let a hostile rival do so
while your economy is vulnerable."

### B — Secured Commonwealth (persistent, resilient)
Inhabited territory counts to the degree that it is functioning. Current
value is capped by the average of the last three checkpoints: losses
hurt immediately, lasting gains need time. A newly taken province does
not mature when cut off or badly damaged/contested. Regional maturity
requires a complete region including at least two viable developed sites.
Two independently qualified nations initiate the shared crisis
automatically after 15, otherwise start at 19, finish after seven
further checkpoints (maximum 26).
B uses typed maintenance for actual heavy/light supplies and a two-
checkpoint certified trial accord. Paid reserve supply contracts are
a challenger, not validated default. General foreign investment off.
B may favour development and lasting territorial security, but can
penalize a legitimate late recovery; compare uncapped and alternate
clock before committing.

Tutorial TLDR: "Build places that people can live and work in, and
keep them functioning. A newly captured or repaired site is worth less
until it is secure and operates consistently. When two powers mature
the world enters its final contest; no single player chooses the date."

### C — Negotiated Transition (explicit horizon and interdependence)
Same current finished-output measure as A, but Final Crisis is scheduled
from the start: checkpoint 19 through 26. The fixed horizon makes
remaining investment returns and limited settlements easier to price.
Certified trial compacts; optional host-approved investment rights,
plus conditional return of captured sites after actual supply delivery.
Typed maintenance, actual regional trade, common military operations.
General foreign investment repeatedly underdelivered, so remains
a research challenger rather than a required subsystem.

Tutorial TLDR: "Everyone knows when the game will end. Secure the
supply you need by developing, trading, financing or taking control.
If a local conflict can be resolved through real access, you needn't
fight an expensive campaign for permanent ownership."

Do not combine the three final standing formulas in one game. All seats
use the selected model, and all three use the same shared physical rules
and nation data. Differences are in settlement, score persistence,
crisis authority and (experimental) access mechanisms, not different
faction win conditions. A/B are currently the simplest complete rival
bundles; C remains a serious challenger. No final selection.

## Setup and components
4–8 players; mapped sites grouped into territories/regions with land/sea
adjacency; each site has owner, condition, population, local will,
food/oil/ore deposits and extraction, plants and installed recipes, storage
and links. Nations begin with distinct home regions, initial stock, cash,
knowledge and forces. Some start more developed or geographically isolated.
Use actual profile and map generator (developed, island_asym, maritime,
eight), not flat bonuses. Production prototype is coarse region/territory
hex proxy, not a finalized global simultaneous movement map. Initial peace
window through checkpoint 3; attacks/prepare/raid/blockade unavailable.
Cards: 24 existing design IDs in v6_integrated3/starter_designs.json;
permanent knowledge and temporary opportunity cards distinct from
physical installation tokens. Formation roster, depot inventory, pending
work/delivery queue, trade and political agreement ledger, current
national standing and visible crisis clock. No independent VP decks.

## Detailed round chronology
The engine's actual loop is authoritative, not an extra minigame phase.
1. Start checkpoint R: apply elapsed transit, training, previous work
   effects, integration and disruptions; operate viable maintained assets.
2. Preview actual economic allocation, show public prior standing, conduct
   bilateral negotiations on exact terms. Agreed conditions affect applied
   same-checkpoint solver. Players must be able to distinguish forecast
   (not a guarantee) from the last realized checkpoint.
3. Apply one economic checkpoint: local and domestic supplies first,
   then lawful concession and firm obligations, residual spot and existing
   stock release. Finite freight, cash, storage and inputs. Pay real
   equipment maintenance and update local welfare/national will; apply
   standing and check crisis maturity. This is the public decision state.
4. If this is the actual final checkpoint, compare standings and stop.
   Otherwise privately commit orders from that state. Two new major
   national investment starts (trial configuration), one new research job
   in relevant rules, one operation per available formation, at most two
   outstanding delivery jobs in the prototype. Research/projects progress
   from actual paid effort; no equal-cost free second job from cards.
5. Reveal plans together, pay valid costs, resolve contested claims, orders
   and local combat. Completed engineering knowledge is available next
   decision state, and newly built assets operate under next checkpoint
   physical prerequisites. Record real losses/ownership. Next round.

Human UI may place negotiations before order confirmation, but should not
silently reprice or change privately planned costs. The current code
approximates simultaneous resolution through sorted/seeded conflict order;
cannot claim exact player-facing simultaneous tactical movement.
Do not require a player to click separate phases just to maintain units.

## Industry and production
- Site population and powered factories create work capacity. Factories
  run only on actual local inputs, actual regional imports and stock
  release. Recipes differ physically. Build extraction, logistics and
  processing to remove bottlenecks; installed but idle production does
  not count as powered output.
- Cash pays actual costs and procurement; taxes follow territory and
  production, trade and carriage charge actual bilateral transfers.
- Capacity pays national work and military commitments together. Existing
  soft elastic specialization and limited paid conversion; no independent
  agriculture/army mana. Ongoing work has cost/time, can pause or fail
  when site captured. No routine card gating.
- Raw reserve room and manufactured bins are physical local capacity,
  distinct types. Manufactured works, arms, naval equipment used for
  relevant projects, paid upkeep and replacement. No free material from
  signing a contract. Unused physical production may be stored or wasted;
  avoid mandatory spending for its own sake.
- Basic extraction, factory, link, storage, repair, office and administration
  actions available subject to site legality, paid work/cash, geography
  and prerequisites. Actual legal action quote is cost authority; do not
  print a fixed cost for geography-dependent orders. Starter fixed-price
  facility designs 13–23 have trial base values in starter_designs.json.
- Specific assets: workshops/assembly/dry dock reduce paid manufacture
  cost only while operating; irrigation/drilling/oreworks raise actual
  extraction; transport terminals raise real edge capacity; depot raises
  room; bureau advances actual connected integration; institute service
  is a research option not a guaranteed global bonus. They take physical
  slots and recurring cash. No duplicate site installation.

## Directed development and specialist card rules
Permanent knowledge: choose legal design to study, 2.4 work total,
two paid checkpoints in current configuration. One job, actual cost and
prerequisites. Completed design supports legal construction repeatedly;
direct routine order remains available independent of draw.

Contextual opportunity: at checkpoints 2,5,8,11,14,17,20,23, and 26 only
if not final before planning, generate up to two currently feasible
unknown designs, contextual weights on actual opportunities. Choose
one unspent opportunity to retain for the very next checkpoint only.
Known or infeasible design no longer offered. Retention preserves subtype.
No pile of permanent retained offers, no mandatory choice.
Usually temporary project authorization: pay normal project work x1.12
and cash x1.25; no permanent research from using the contractor; same
national slot and completion requirements. Every third fresh window one
eligible new offer becomes an engineering mission: same 2.4 work total
in one paid checkpoint, additional .5 cash; permanent knowledge only
upon paid completion; construction paid separately. No free work, card
mana, score or extra turn. Compare pure directed G control (no random
opportunities) and old acquisition controls.
Teach: "Choose what you want to learn. A visiting specialist lets you
try something without learning it, or occasionally lets you learn faster
at greater immediate commitment. Never take a card just for points."

## Commerce, diplomacy and real access
- Local allocation first; foreign contracts consume actual remaining
  surplus and finite residual route space. Seller and buyer need lawful
  access; transit via third nation requires applicable mutual permission,
  no unilateral route. Freight fee paid to actual leg operators. Spot
  chooses cheap reachable transactions; no manual freight micromanagement.
- Ordinary firm term names both parties, commodity, quantity/checkpoint,
  price excluding actual freight, duration (trial max six), start and
  end. Both must affirm EXACT terms. No duplicate active buyer-seller-good
  obligation, overcommitted seller or unlawful route. Trade settlement
  priority after specific concession rights, before spot. It is not a
  guaranteed production promise. Actual delivery <= demand, available
  surplus, residual freight and buyer cash. Failure reason visible.
- A certified access-for-peace compact previews actual solver with proposed
  pact and contract; requires >= half first due amount. If not certified,
  no signature, no transfer, no truce. Preview cannot guarantee future
  environment or simultaneous terms. Real delivered goods only.
- B/C trial: same certification, two actual checkpoint probation; if total
  paid actual >= 75% of ONE normal checkpoint quantity, extend to agreed
  end; otherwise expire without forced war, cancel own contract only.
  This threshold is a trial, deliberately not 75% of both promises.
  Separate previously existing peace rights must survive expiry.
- Reserve supply challenger: a paid reserve-plan allows specific
  warehouse-dependent reserve terms. After current input/civilian demand
  including residual spot, buy real surplus over residual legal routes
  with cash, into actual open storage, no same-market re-export. No
  direct consumption or score from stored commodity; reserve usable later
  through existing stock release. Physical waste possible; future supply
  not guaranteed. Test whether use improves resilience before making it
  mandatory. No additional token, virtual quota or reserve VP.
- C foreign project: consenting host permits location-bound paid
  extraction improvement; construction delayed; off-take rights limited
  to host-available output, paid actual shipment, route/cash/demand.
  No guaranteed title, no reward for signature. Real observed delivery
  weak; screen exact incremental surplus and route before promotion.
- C phased return: named previously captured site, safe legal withdrawal,
  exact mutual term for material exchange. Holder retains title during
  two-checkpoint trial. Only paid actual material from former owner's
  currently owned sites counts. If delivery threshold and conditions hold,
  return site on next checkpoint, withdraw local formations to adjacent
  active owned ground; no healing, stock creation or automatic return
  where a third party controls site. Same physical integration and repair
  on return. Capital and sea-occupied sites excluded in test. No guarantee
  a rational holder will ever return; status quo and ordinary pact legal.
- Sanctions, blockades, peace, transit and paid trade pressure alter
  actual legal routing and available stock. Alleged failure must distinguish
  physical unavailability from breach. Collateral/intentional cancellation
  not in mature test yet. No treaty or sanctions score.

## Military and territory
Formation command direct; roster is persistent paid-budget elements, not
exact crew and individual equipment counts. Rifles/engineers hold, guns
support/siege, cavalry/mobile concentration, mechanized/armour pay fuel/
works costs, fleet acts on maritime edges. Formation footprint, readiness,
cohesion and fatigue affect actual local engagements; paid replacements
restore missing elements toward intended mix. Wiped formation removed.
Training/muster and delivery require owned active route and real work;
displaced units retreat adjacent or are lost, no teleport. Fleet and
ground force distinguish domains; shipyards and naval supply real.
No arbitrary K/D points; per-element upkeep type in B/C only local combat
uses actual delivered heavy/light fraction without double readiness.
Screens/retreat still use aggregate approximation; no separate crew
population/gear cohort. No tested demobilization salvage benefit.
Player sees legal target, readiness, cost, route, preparation and expected
effects. A formation can take one direct order: deploy, scout, prepare,
attack, limited advance, hold, recover contested site, fortify/entrench,
reserve/exploit, raid/blockade where legal, reinforce or demobilize.
Recruitment/reinforce may be national commitment, not a free formation
command; actual paid slot/cost quotes prevail.

- Neutral claim: staged survey then charter, existing sponsor geography
  and material payment, contested bids; settlement not instantaneous
  reward. New title integrates if viable connected.
- Full annex: prepare target, paid advance into connected local cells,
  threshold involving control of center and connected fraction, then
  transfer title damaged/unintegrated, occupying formation actually
  moves. No occupation by pure artillery. Current threshold .28 of cells
  and central control, trial. Site is not productive until activated;
  no separate battle VP.
- Limited denial: choose exact resource asset rather than annexing,
  paid advance uses same constraints. Reaching ordinary annex threshold
  does not transfer title. Local controlled cells prevent host using
  corresponding resource/factory/link. No physical output credited to
  claimant merely by occupying cells. Keep legal formation commitment
  and pay hold order each phase (.85 work/.15 cash trial) or release.
  Defender can choose recovery attack at own site, normal attack cost,
  real local combat vs claimant, remove occupied cell and disconnected
  footholds. A genuine pact releases bilateral limited claims immediately;
  a third party claim persists. Cannot maintain indefinitely by mere
  adjacency. Test phase gated R10 for paired experiments, not final
  player restriction (opening grace and preparation still apply).
  Generic automated denial was usually unprofitable; retain as optional
  player command only if humans value it; no separate points.
- Raid/blockade disrupt actual operating assets/transport; no free direct
  stock teleport. Existing sea restrictions and finite edges. Territorial
  repair and administration compete for work with growth and military.

## Domestic politics and national will
National will derived from real welfare, local food, active operations,
losses, goal progress and war strain; not spendable morale currency.
Low will adds one checkpoint to new muster in test, not random veto.
Institutions are paid location-specific military, civil, logistics and
commercial services, dependent on condition/ownership and derived
agrarian/industrial/civic/commercial/military support. Actual execution
effects on training/integration/logistics/project preparation, never
flat score. No estate money or loyalty minigame. Some services rare
under heuristics; do not claim complete unique government forms.
Nations' material geography and inherited project/knowledge set
shape priorities rather than locking them into one archetype. No permanent
asymmetric victory target.

## Standing and Final Crisis exact alpha mathematics
Current original formula (control) = .35 * active sites + 1.55 * powered
plants + .40 * useful raw throughput + .70 * whole regions + maintained
capability awards (1.25 per 3-checkpoint active family and .40 per ever
matured family). B original adjusts inhabited region contribution and
caps by 3-checkpoint mean. Earlier legacy score is separate control.

New finished-output candidate (A/C) = .35 * active sites +
1.55 * powered plants + .40 * local-origin export proxy +
.40 * actual third-party physical freight service + .70 * whole regions.
No active/durable capability points, no counting local raw consumed by
plants as separate output. Export proxy min(group production, actual
export) is explicitly an approximation, not exact provenance/value added.
Actual carrier service from real freight flows; no repeated paper VP.
No points for raw stocks, gross cash, units, promises, or unbuilt sites.

B new secure candidate = .35 * inhabited-functioning value +
1.55 * powered plants + .40 * export proxy + .40 * actual freight
service + .70 * secure complete regions. Inhabited value sums per active
site min(1.5,population/world mean site population) * local food
satisfaction * condition. Secure region requires all sites active
under one owner and >=2 sites with link/working plant at condition>=.45.
Current result capped at average of current and previous two checkpoints
(use available history at opening). No extra track. B protected active
integration requires no hostile local hold and damage <=.65; connected
actual route, adequate local will also inherited.

Maturity qualification (used for declaration/collective, not VP):
industry: powered output >= max(3,1.15*map width,1.35*opening output),
>=.70 installed, food>=.90. Territory: complete and developed regions
>= max(2,ceil(.65*width)), >=2 added active sites since opening,
sufficient productive sites and food>=.90. Commerce: exports>=
max(1.3,.45*width) or service>=.8, partners>=min(2,actors-1),
powered output>=1.5. Military: operational mass>=max(3.6,1.05*width),
forward readiness mass>=2, food>=.85, powered output>=1.5.
Any one route sustained for four checks qualifies. A voluntary regardless
of rank (automated policy has rank heuristic); B any two distinct actors,
each sustaining any route. C ignores maturity for clock. All fallback
R19, declared earliest R15, common response seven further checkpoints,
R26 max. No hidden extra orders at end. Tie handling in prototype
lowest-index max: NOT final player rule, propose shared victory unless
human tests prefer a transparent physical tie-break. Do not claim fair
tie-break from array ID.

## Example of one turn, using common laws
Fuel-poor nation has functioning factories but marginal oil deficit.
Choice A: allocate the major project slot to extraction or retrofit;
effect after paid work and site capacity. Choice B: pay a supplier and
freight from already produced surplus; route may be blocked in the
next checkpoint. Choice C: pay reserve-plan and arrange stock while
there is surplus for later shortage. Choice D: prepare a formation for
a resource objective, knowing recruitment/maintenance and attack consume
the same effort. A limited advance may deny rival output without transfer;
annexing requires integration. Choice E: negotiate price/peace or return
a prior capture for paid access. The meaningful test is not "which has
more VP" but which produces the stronger realized country in the same
remaining time against other self-interested nations.

## Content and human teach-back
Minimum prototype pack: current 24 design catalogue, geography-based
nation sheets, legal order definitions, unit template recipes/element
types, exact agreement ledger, project and delivery queue, score
breakdown and clock. No artwork/production card balance yet.
A player should answer without assistance:
1. Why can I build a known design with no matching offer? What did I pay?
2. Why did a signed firm agreement deliver less than promised?
3. What changes if the railway is blocked or the site is occupied?
4. What is the difference between denial, capture, and integration?
5. How do I recover a contested part of my own territory?
6. In A vs B, when can we enter crisis, why is temporary success worth
   differently, and what can I do in the seven further checkpoints?
7. What would make a peaceful bargain or a targeted operation better than
   building? Which actual bottleneck changed?
Teach these by one shared opening with four different material profiles:
industrial fuel importer, agrarian exporter, coastal transit hub, and
land-rich contested border nation. Switch roles and map, not fixed role
buffs. Do not infer learnability or replay value from simulations alone.

## Limits and decision gate
Iteration 4 observed all full bundles run setup-to-victory, including
fresh 4/6/8-seat stress fixtures, but raw evidence and final test output
need recovery. New finished/secure metrics are candidates, not validated
final balance. Off-take and active denial rarely give better relative
standing; do not hide this with points. Need adaptive public-state
strategic policy branch against exact same-prefix peace/war/bargain
and reserve control, test defender counter-occupation naturally, and
document initial playable content with exact legal quotes. A/B/C share
coarse simulation abstraction; human learning and competitive depth
remain unverified. Keep research-only and do not pick one yet.
