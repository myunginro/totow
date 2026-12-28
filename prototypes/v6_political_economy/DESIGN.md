# V6 political economy — proposed architecture after experiments

Status: experimental direction, not final rules, card balance or production implementation. The existing V6 design philosophy and National Ascendancy remain the north star.

## Desired outcome

Power arises from productive capabilities which create dependencies. War, trade and political actions contest those dependencies; military activity is valuable only insofar as it changes the economic and strategic situation. Peacetime growth must establish a viable economy before specialized constraints start binding. A nation cannot solve every dependency with unlimited internal growth, but scarcity cannot be so severe that it has no ability to expand, trade or mobilize.

## Five economic levers

1. **Recurring resource flow**: inputs produced at sites and delivered through the map. Actual operation, not ownership of an abstract stock of points, depends on them.
2. **Installed vs usable productive capacity**: factories and other productive assets persist even if inputs are interrupted; partial operation is possible. Relatively different recipes allow specialization and resource substitution; a universal recipe creates a universal bottleneck.
3. **Strategic reserves**: finite physically located stocks with withdrawal/throughput limits. Buying, retaining, building storage and holding inventory must carry opportunity costs. Recurring reliable supply remains valuable. The model only stores leftover production after trading or retains toward a target; intentional reserve procurement and contracts remain next steps.
4. **Population and workforce**: an opening constraint for settlement/manpower, plus mobilization opportunity cost as aggregate workforce pressure. Avoid per-factory manual assignments for now. A viable opening needs basic welfare; tested soft labor often did not bind, so no evidence yet for additional workforce detail.
5. **Treasury**: commercial exchange, limited procurement, investment. It must buy useful choices rather than substitute for all physical inputs. Prevent late-game gold from being valueless; model uses limited generic procurement and tax income, not a mature finance system.

## Map and routing

Preferred working candidate: **automatically resolved regional logistics over a physical transport graph**, with strategically exposed hex-level assets and a few important junctions/ports. Regions are economical pooling/management boundaries, NOT immunity from a physically meaningful cutoff. National pooling hides geographic dependencies; territory-level routing detects more cutoffs but can add complexity. Simulations are territory-site proxies: the implementation needs to generalize to the project's actual 6–12 hex territories and 2–4 territory regions. Only model internal region links that have meaningful strategic significance; no need for players to schedule each shipment. National output is still a shared construction budget in this diagnostic; local construction and military supply limits can be considered separately.

Generate maps with distributed baseline essentials (especially food) and clustered, complementary specialist inputs. Validate viable starts, meaningful expansion options, multiple sourcing paths with different economic/military costs, and different strategic bottlenecks. Separate geographical concentration from total abundance. A badly isolated start can be unplayable, not interesting asymmetry.

## Adaptive industrial specialization

Keep a few input families initially (the prototype uses food, oil, ore). Explore alternative industrial recipes: resource-heavy vs energy-heavy vs agriculture-linked, with comparable outputs, different inputs, regional constraints and investment lead times. Players may choose a recipe, not an immutable national archetype. Cards can provide new conversion efficiencies, recipes, storage or routing capabilities. They should be useful immediately and create long-term dependencies. A choice to specialize must have downside when inputs are interrupted. Don't assign unconditional bonuses to predefined national classes; the observed investment distributions are still narrow and no full commercial, institutional or naval economy has been demonstrated.

## Economic contestability

| Economic structure | Exposed dependence | Counterplay and cost |
| --- | --- | --- |
| Concentrated industry | Developed sites, key input supply, workforce | Dispersal/redundancy, alternative recipes, repair; loss of efficiency |
| Trade-reliant | Counterparties, connected ports and routes | Alternative suppliers/routes, short reserves, binding contracts; higher cost |
| Resource-rich exporter | Concentrated extraction and buyers | Domestic industry, diverse customers, storage; foregone trade revenue |
| Extensive territory | Transport and integration, distributed defense | Localized development and selective protection; lower economies of scale |
| Defensive self-sufficiency | Slower exploitation of specialist inputs | Pay upkeep/defense opportunity cost; specialization or trade when safe |
| Mobilized economy | Continuing inputs, replacements, readiness | Reserves, industrial depth, limited campaigns, demobilization; investment forgone |

Political unrest harms local productive capability, welfare and possibly effective links; diplomacy alters actual access, market opportunities and risk. Do not add a separate diplomacy VP game. Real trade dependency can make a bilateral embargo costly to both sides rather than an effortless veto. Alternate suppliers preserve refusal and shift alliances. Contract duration alone cannot force a mutually beneficial transaction. Trade is still automated in this experiment, not negotiated.

## Capacity and conflict

Avoid blanket reductions to all starting production or upkeep on minimum starting forces: these choked expansion in new seeds. Prototype a healthy baseline allowance, diminishing marginal usable capacity for developed economies, ongoing mobilized-force capacity cost, and modest order growth (two vs three, or larger batch orders instead of more clicks). No final action count chosen. Developed capacity should mean larger investments, more maintenance or harder allocation choices, not merely unused numbers.

Preserve the strategic triangle; the posture tests did not establish it. Defense local and costly enough to make simultaneous industrial growth a choice; preparedness should matter under fog. Campaigns need economic goals, not direct VP for attacks. Test persistent pressure and limited objectives with opportunities for defender response (repair, reinforce, negotiate or counter). Defeating a rival should not make acquisition immediately equivalent to an undamaged integrated site. In this experiment, limited campaigns plus persistent progress sometimes made completed captures worthwhile, while initiation was usually a losing proposition. This is a conditional, non-causal diagnostic, not proof of rational warfare.

Test distinct game warfare mechanics against different dependencies, including maritime access, regional assets, maneuver and long attrition. Models here include only abstract land/sea operations; the exogenous shock experiments show potential, not actual doctrine balance.

## Standing and next steps

Standing should emerge from functioning, mature regional/economic capabilities and a smaller permanent milestone component; resource hoards, attacks and army size are not themselves victory scoring. Use fixed horizons while testing economic architecture, then reattach prior optional, shared National Ascendancy crisis after the economic timing stabilizes.

Next:
- Focus on a small set of alternative industrial recipes and regional graph access, with realistic but legible economic choices and partial output.
- Implement genuine commercial infrastructure, trade proposals/contracts, finite stocks with explicit purchase/retention, and alternative sources. Model short disruption and recovery without last-checkpoint binary kingmaking.
- Test defenses that require commitment, military maintenance, multi-axis contest and peaceful specialization in matched scenarios; compare whether the *decision to fight* improves expected relative position, not simply more battles.
- Use curated scenarios and limited independent synthetic agents to verify whether players can read the dependencies and find alternatives without excessive analysis paralysis.
- Only then decide the economic card families, national asymmetry, scoring and the endgame's final timing.

No original Godot game rules are changed by these experiments.
