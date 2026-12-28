# V6 integrated systems — candidate architecture
Status: experimental; no production game changes. Extends [political economy](../v6_political_economy/DESIGN.md) and [National Ascendancy](../v6_mechanics/ENDGAME_DESIGN.md). The operating economy should determine the consequences of every other subsystem, but no subsystem should require exhaustive economy micromanagement.

## 1. Build order: vertical slices, not finished silos

The previous economy experiments establish a shared ledger: recurring flows, partial industrial output, physical stockpiles, capacity, population thresholds/soft labor constraints, persistent holdings, and regional routing. That is sufficient to design actions on top. Do not finalize recipes and resource counts before knowing what formations, infrastructure and trade actually do. Nor should we design a standalone military system and retrofit supply. Maintain one shared model:
- Economy: decides what can be built, supported and recovered.
- Military: selectively changes control, physical condition, and transport access.
- Diplomacy: changes legal access, delivery commitments and the opportunity cost of coercion.
- Expansion: changes the resource base and logistics burden with lag and political obligations.
- Standing: measures working and matured capabilities, with limited historical permanence. Victory timing observes those same capabilities instead of granting separate route VP.

Validate a small action vocabulary at each layer and revisit costs after interaction tests.

## 2. Economic foundations and the geography of vulnerability

Keep regional aggregation with explicit vulnerable connections, alternative industrial input mixes, local finite stocks and gradual utilization. The underlying map in this diagnostic is a two-site region; map onto TOTOW's 2–4 territories per region, 6–12 organic-rendered hexes per territory without requiring players to route every consignment. Particular improvements and high-value resources occupy contestable hexes; supply overlays reveal the handful of links that really matter. Where an important internal connection is severed, even regional pooling should not magically bypass it.

Starting territory needs adequate food and at least some industrial inputs. Guarantee a viable base by distributing existing geography, not equalizing all resource richness. Newly integrated settlement should provide subsistence extraction but require real investment to unlock commercial scale. Territorial expansion then creates an opportunity instead of an automatic famine trap. A workforce threshold and automatic soft allocation remain sufficient until a compelling scarce-labor decision emerges; no separate manual workplace assignment in this slice.

Resource stocks are insurance against discrete delivery interruptions, not substitutes for long-run recurring supply. Purchases take money, transport and warehousing capacity; accumulated stock itself does not yield victory standing. Procurement and production capacity must not create free commodities. Suppliers can offer alternatives; physical disruption can affect both sides of a relationship. The industrial economy should present actionable dependency information (what, how much, when the reserve runs out, available substitutes), not bookkeeping.

## 3. Military: operations rather than stat accumulation

Baseline investment loop: mobilize at a connected site -> wait for formation activation -> move or prepare -> execute limited operation -> maintain supply, reinforce, withdraw or repair. Combat is local, sustained operations damage assets, and integration delays their exploitation after capture. Active defense is committed before contact and costs useful capacity; passive control is not free invulnerability. Multiple formations must be able to coordinate on one target. A credible occupier can rapidly secure truly undefended territory, while occupied/fortified targets require continued pressure. Retreat and positional loss should matter without automatic elimination.

Distinct families are functional, not hard-coded bonuses to a faction:
| Family | Main role | Exposure / response |
|---|---|---|
| Line infantry | Hold, occupy, defend, general purpose | Slower operational reach; costs capacity and supplies |
| Mobile/mechanized | Shift rapidly between weak points and exploit exposure | More fuel; less effective entrenched defense |
| Siege/artillery | Persistent pressure against defenses, damage denial | Cannot occupy alone; destruction can undermine prize |
| Fleet | Access coastal routes, support overseas settlement, contest deliveries | Dependent on fuel and ports; blockade alone cannot occupy |
| Fortress strategy | Precommitted local defenses and defended industrial hubs | Idle investment and bypassable objectives; cannot protect everything |
| Trench/grinding strategy | Sustain local pressure or entrench under repeated contest | Attrition, repair, industrial opportunity cost; vulnerable at another front |

These are archetypes of force composition and geography, not six exclusive national unit trees. Current prototype only approximates trench warfare via entrenchment/siege and naval power via route throughput, not full sea zones, naval combat, air power, equipment losses or hex-level maneuver. Do not infer doctrine balance. Next test supply denial vs assault, raids vs sustained occupation, replacement equipment, terrain, mobile breakthrough, and multi-front concentration. Limit player orders to an operation intent rather than micromanaging each unit. If two formations each require the same order, bundle them in a player-facing operation.

## 4. Diplomacy: enforce physical exchange, then allow negotiation

Spot market is a useful control and fallback, not the entire system. A bilateral term contract specifies good, quantity, price and duration. No actual delivery without sufficient surplus, routes and payment. Partial delivery and non-delivery have different consequences from voluntarily cancelling a promise. Commercial offices expand feasible throughput/number of offers and terms but do not create goods. Physically stored imports cannot be re-exported immediately. Transit rights allow one intermediary and compensate their role. Nonaggression commitments and ceasefires are reciprocal, limited-duration commitments; they preserve options to trade or change alliances rather than impose permanent teams. A sanction sacrifices commerce, can compensate cancelled commitments and constrains real flows. No diplomatic VP for signing empty deals.

Modelled policies propose and accept based on needs, money, expected reciprocity and relative standing, not human negotiation. Need test true bargaining including deliberate refusal, partial delivery/default, switching supplier, credible embargo, defensive pacts, negotiated claims, neutral beneficiaries and sanctions. Consider shorter firm contracts or contracted minimum plus spot top-up; do not require one deal per commodity per turn. An industrial or naval broker must become a viable specialized path, not mandatory treaty spam or a tax farm.

## 5. Expansion and territory

Neutral frontier: survey/claim -> charter -> integrate -> develop. Claims are public commitments rather than momentary territorial purchase. Rival claims may create competing investments, bids, a standoff or negotiated settlement. Population relocation is drawn from a sponsoring territory rather than generated from nothing; overseas claims require operating naval access. Integration is delayed and depends on connection and political stability. Local suffering and infrastructure destruction change value of acquisition. Fighting over mutually useful oil, industry, trade access and estate completion is the goal; arbitrary bare area VP is not.

The prototype gives latent unclaimed sites preexisting population; it is not a model of empty land or colonial history. Site-level acquisition is coarse; actual game should distinguish inhabited neutral polities, settlement, political incorporation, and conquest. Need explicit overlapping claims, richer estate needs, uneven accessibility, contested maritime access, political consent and alternate peaceful ways to realize the same objective. Compare staged claim friction with a one-action settle baseline; retain stages only if bargaining, foresight or opposition comes from them.

## 6. National standing and endgame

Keep the existing active/mature plus limited durable milestone score from the economy lab to avoid inventing a second reward for military actions. Use a fixed horizon for tuning. Pilot optional industrial, territorial, commercial, and operational military ascendancy; these are sustained predicate checks on actual economy/map state. The shared irrevocable crisis countdown can be invoked by a qualified player; declare while ahead or behind, or wait. Fixed fallback. Use timing only after normal decision incentives are sound. Early qualification from preseeded frontiers and scarcity of commercial triggers are failures of the experimental gates, not proof of a preferred route. We must eventually test qualification under actual deck-constrained development, and keep endgame windows responsive to operation/integration length.

## 7. Cards and cognitive load: do not build the deck yet

Baseline actions must always allow mobilizing, moving, preparing/attacking, defense, trade negotiation, repair and settlement. A bad draw should not make it impossible to honor an agreement or defend the capital. Deck choices mostly change economic and development capabilities, with explicit persistent specializations and limited military operational cards. Diplomacy is mostly a direct decision. Start with candidate families: agriculture/subsistence; extraction/energy; industrial input mixes; logistics/warehousing; commerce/finance; mobilization/maintenance; regional administration. Later test draft/building deck against a tableau of persistent policies and a small rotating opportunity hand. Rarity should offer context-dependent unusual advantages, not simply higher throughput or bypassing counters. Measure the number of meaningful choices, not card count. Only map proven action decisions to cards after a small playable vertical slice with the actual hex map.

## 8. Decision gates for the next iteration

1. A prepared attack should substantially improve a player's relative position against exposed valuable assets; active defense should change that calculation and greed should outperform unnecessary defensive expenditure. Demonstrate under both opening and developed states, competing with neutrals.
2. Military operations must interact with economy without collapsing into basic food starvation. Test kinetic and non-kinetic resource denial/repair using matched cases and positive/negative externalities to third parties.
3. At least one commercial and one regional expansion strategy should be capable of winning versus alternatives, not just provide universal incremental value. Trade denial must be costly to both sides but effective when dependency is real. Territory must create actual non-overlapping and conflicting needs; add alternative objective completion, claim concessions and integration strain.
4. Demonstrate distinctions between military force composition through access, movement, duration and upkeep, not just win rates or combat modifiers.
5. Keep manual actions lean and declarative; then run a limited synthetic player test with incomplete map information and genuine negotiation, before designing deck card pools or production 4X rules. Use agents to challenge and critique options, not as a substitute for later human playtests.
