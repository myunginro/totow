# V6 strategic commitment and contested geography — candidate design

Extends [integrated systems](../v6_integration/DESIGN.md) and [political economy](../v6_political_economy/DESIGN.md). No final balance, no replacement of the existing Godot rules. See RESULTS.md for measured results.

**Subsequent V6 decision:** Default automated persistent offensives are superseded by [modular armies and directly commanded formations](../v6_formations/DESIGN.md). Other strategic hypotheses and historical results below remain useful; persistent defensive posture is still a candidate.

## 1. What players are actually optimizing

A nation builds productive, politically sustainable capacity which can be used in multiple ways. The value of an operation is its expected improvement in **relative economic standing** after expenditure, losses, disruption, integration and the opportunity given to neutral rivals. No war-count VP, army-count VP, or automatic reward for signing a treaty. A peaceful nation can win but should expose some contestable requirements.

The economic system supplies the common constraints:
- recurring production and delivery for food, fuel and industrial materials;
- installed and operated industrial capability;
- local reserves that buy time;
- limited development bandwidth and spending capacity;
- meaningful geography, political stability, integration and repair.

The structure is more important than exact resource count or turn cost. Starting subsistence must function without homogenizing fuel and industrial resources. A neutral site might be necessary to one nation for estate completion and another for fuel, logistics or a port. A nation should be able to compete for the specific capability without always requiring annexation.

## 2. War as an operation, not an action-card tax

Keep planning simultaneous. No player-facing timing reactions.

Three layers of defense:
- **Passive protection:** ownership and any existing garrison/terrain.
- **Prepared local defense:** physical formations and fortifications committed at locations.
- **Operational reserve:** a standing instruction issued in Plan, eligible from the following checkpoint. One reserve can respond to one attack in its legitimate owned movement range. Fuel already consumed at its staging area; movement/response fatigues it; participation is local. Other actions can revoke the standing commitment; response consumes it. It cannot occupy two threatened territories at once or teleport. Do not make reissuing the same standing order every round the main cost; maintenance and inability to use the unit elsewhere are meaningful costs.

Offensive operations distinguish **occupation** (control, then integration and development) and **denial** (temporary disruption or lasting damage, not control). Concentration and positioning matter. Doctrines are tools: line formations hold; mobile formations exploit and respond; siege helps sustained pressure but cannot occupy alone; fleets contest routes and access. Require actual local supply and attrition. Preserve attack/defense cost differences without artificial hard counters.

A standing army at the capital cannot project power automatically to a remote frontier. Give the player an operational objective and route preview, with continuing movement and attack intent until expiry, rather than requiring a click on every intermediate tile. For simulation, we test a limited longer-horizon staging policy and an additional paid operational order allowance. Neither grants extra money or industrial capacity. The eventual implementation could separate planning bandwidth for state-building and army commands while retaining a shared economic budget. Do not infer that one dedicated free military command is the final solution.

Raid/denial must be assessed over the full economic and strategic interval. A low-value raid that is fully repaired may be a bad investment even if militarily successful. A sustained blockade or occupation of a real bottleneck can have a larger payoff. Do not award generic damage VP; evaluate capacity lost, developments delayed, stock consumed, changed access and standing. Preserve choice to withdraw, negotiate or switch objectives.

## 3. Trade, resilience, and diplomacy

Contract a conservative recurring minimum; accept delivery risk where supplier, route, treasury or demand changes. Residual spot trade is a higher-price, physically routed way to cover unexpected deficits. No global magical market and no re-export of imported stock in the same checkpoint.

Resilience has distinct mechanisms:
- **Reserve:** time buffer, capacity/space and cash constrained; not recurring production.
- **Supplier diversification:** redundant sources and routes; depends on actual alternate production.
- **Substitution:** alternative industrial recipes; installation and capital costs.
- **Political/diplomatic insurance:** agreements, compensation, alternative transit or access.

Trade is not simply a source of Gold. It enables production and mutual leverage. A successful sanction may enrich a neutral supplier and harm the initiator's revenue; a redundant supply network can make it ineffective. Commercial offices and transit infrastructure create opportunities only if someone actually needs the route. A broker's fees are revenue to reinvest, not standing in themselves. Keep diplomatic decisions direct, rather than gating treaty acceptance on a card draw.

Territorial agreements may exchange a claim for compensation plus a time-limited resource supply commitment following integration. Record control, extraction and shipment separately. No guarantee of delivery, free access, automatic annexation or score merely for signing. Actual implementation needs consent, explicit escrow/terms, refusal, duration, alternative supplier and separate consequences for voluntary default versus physical disruption. Existing v4 proposals on binding in-Plan offers and surety are a useful starting point.

## 4. Map and expansion pacing

TOTOW has simultaneous planning, minihex/territory/region geometry, roads and rails, coasts and terrain; see repository context and Godot state/minihex/territory sources. Preserve this hierarchy. A critical factory, mine or link should eventually sit on one or a small number of hexes rather than a national aggregate. Region pool is a player-facing accounting abstraction; disconnected local territory components cannot teleport goods.

Opening pacing must be calibrated against actual maps, not a linear diagnostic. Exported six-player graphs in this experiment contain roughly 150 named regions; even a crop around homelands and nearby regions has 66–67 regions and ~200 three-territory proxies. This is a radically different opportunity set than the small synthetic geography. Actual current hex movement and topology have not been run; the imported graphs approximate a uniform three-territory division and sea links.

Design branch to investigate: **uncontested claims are rapid, contested claims become a process**. The same initial expansion instruction can resolve quickly if no rival disputes it. Simultaneous overlapping claims incur staged commitments, then charter/integrate or negotiate. Preserve labor, population migration, treasury, extraction investment, and delayed integration. Don't burden every unopposed frontier with a multi-step ritual. Allow multi-target expansion under one declarative plan if the player can pay real costs, rather than arbitrary one-site global limit. This is still not enough on large maps by itself: we need territorial demand, access, staging, more meaningful strategic resources and actual finite settlement opportunity. A faster settlement system that merely produces more expansion without conflict is not success.

## 5. National asymmetry from shared mechanisms

The actual repository's existing unique-nation proposal gives each nation a distinctive decision axis. Treat these as hypotheses, not V6 commitments. Do not balance 18 separate currencies. First test approximately equivalent starting state and shared mechanisms, then introduce distinctive constraints/advantages with tradeoffs.

Examples using the existing project lore:
| Nation concept | Shared mechanism to specialize | Vulnerability / counterplay |
|---|---|---|
| Aurebor's princes | Pledged operational formations; estate agendas create targets | Dependence on favour and commitments rather than free army spam |
| Jubal's harbours | Foreign port access, transit and supported overseas operations | Treaty withdrawal, loss of physical access and route interdiction |
| Haus Rang de Fre's ledger | Credit, contracts, warehouses and brokerage | Defaults, collateral exposure, alternative routes, reinvestment need |
| Kahedriya's moving granary | Subsistence, sponsored settlement, food surplus and regional access | Less industrial autonomy, political commitments, competing claims |
| Gyomori's works | Industrial output and alternative inputs, with costly degradation/recovery | Persistent local damage and insurance/repair opportunity cost |

Commercial brokerage in a curated scenario creates income and can support reinvestment, but by itself is not a competitive archetype yet. Initial package experiments (factory, office/link, food extraction, warehouse) are not budget-matched in realized value and do not prove nation balance. Traits must change a decision, not merely provide stronger statistics. Test mirrored starts, geography and real action alternatives.

## 6. Card-driven play after the strategic core

Existing v4 distinguishes region cards, Dispatch, improvements, estate patronage, and treaties. V6 should exploit the useful parts without making every baseline action a card.
- Baseline: protect, move, prepare, negotiate, maintain, repair, settle and satisfy basic needs without drawing a specific card.
- Highest deck influence: development investments, industrial recipes, extraction/logistics specializations, regional economic efficiencies and unusual opportunities.
- Medium influence: persistent national policies, estate patronage, mobilization and equipment programs.
- Low influence: tactical operation enhancements, exceptional actions and changing doctrine, not permission to respond.
- Minimal/no diplomacy gating: offers and accept/refuse remain available by rule, cards may unlock types of concessions or investment programs.

Future limited player test should compare a persistent tableau plus a rotating opportunity hand against a true draft-built action deck. Assess compulsory maintenance lockout, meaningful early survival picks that later synergize, number of genuinely useful decisions, late-game flexibility and whether a nation's economy remains legible. No finalized card pool yet; this round shows the map/incentive problem needs more work first.

## 7. Endgame and next decision gates

Retain active and mature capability standing plus limited permanent milestones and shared optional multi-route crisis. A temporary shock can vanish from last-checkpoint standing if recovered, especially in a fixture with no investment orders; this is not a reason to directly score attacks. Test foregone projects, maturity streaks, duration of disruption, rolling robustness measures and the timing of the shared crisis. Use the same mechanics for all paths.

Advance now:
1. Prototype a player-facing operation with objective, staging route, force commitment, capacity/fuel cost, risk, reserve coverage and repair consequence.
2. Calibrate 4–8 seat maps/length and actual contact dates with a future map export from initialized Godot minihex state (Godot was unavailable here). Test whether a smaller competitive frontier, bigger expansion actions, overlapping estate/resource interests or more concentrated resource fields provides meaningful midgame without universal bottlenecks.
3. Use compact curated three- and four-player bargaining cases for commercial and national branches, including third-party benefit and explicit concessions.
4. Only then conduct a limited synthetic human-like decision test on a thin playable round and evaluate deck/tableau designs.

No production Godot rule changes in this work. The imported region-source graphs and Python test maps diagnose constraints; they are not visual/rendered maps or evidence of human playability.
