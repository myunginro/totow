# V6 research consolidation and playable-alpha roadmap
2026-12-30. Research branch only; supersedes the acquisition workstream in
the supplied Dec 29 handoff. The minimal RULESET is the historical reference,
not a complete specification of the newer prototype. No Godot rules changed.

## Decision status
- Retain ordinary direct actions, physical local resources and assets, shared
  paid effort, flexible emergency foundation, deliberate permanent knowledge,
  simultaneous planning, direct diplomacy and formation orders.
- Working acquisition candidate: G plus sparse contextual opportunities.
  Visiting specialists (A) buy one physical project at a premium; research
  missions (B) accelerate paid permanent learning. Evaluate a shared stream
  (not two hands), with B rare; not yet tested as one unified nation ruleset.
  Keep pure G as control. No deck management unless it earns its own value.
  See prototypes/v6_hybrid/RESULTS.md for actual evidence and limitations.
- Reject mandatory cards for essential actions, free knowledge/stock/slots,
  score for card use, rigid sector wallets, separate culture/science scores,
  and forced combat points. No finalized costs, catalogue size or cadence.
- Earlier finalist, national and agent labs are evidence, not alternative
  production modes. No human sessions have yet been run.

## Dependency map and unresolved work
| System | Maturity | Next decisive question |
|---|---|---|
| Turn/effort/economy | Integrated trial | Exact checkpoint, timing and competing commitments; human readable cost/forecast and shortages |
| Industrial recipes, goods, assets | Integrated experimental | Which stocks/facilities have recurring demand, e.g. works/arms/naval vs merged equipment? Local delivery, upkeep, repair, capture |
| Acquisition/knowledge | Preferred hypothesis | Combined A/B stream vs G; mixed/manual offers, retention/expiry, exact host/queue timing; no-opportunity rule |
| Regional trade | Integrated spot solver | Canonical firm-delivery pass (not legacy ignored contracts), bilateral rights, residual freight, transit/convoy, consent, sanctions and breach |
| Land/sea/map | coarse functional abstraction | Persistent footprints, chokepoints, route capacities, occupation, neutral claims and contested simultaneous commitments; sea zones/ports |
| Military | paid aggregate templates | Distinct unit depletion/equipment/recruitment/training/delivery, reinforcement and rout; army and fleet operational interaction |
| FFA diplomacy and conflict | partially modeled | Real bargaining, multi-party interests, coercion/peace, enforcement, third-party gains and credible victory after war |
| Estates/institutions | isolated prototypes/read-only lean integration | 2–3 concrete alignment/coordination mechanisms linked to paid actions; test with/without; no loyalty-spending mini-game |
| Will and culture | derived proxy | Welfare, strain, alignment and goals visibly alter sustained operations and willingness to settle; culture through institutions |
| National profiles | synthetic geography/knowledge experiments | National identity from actual inherited resources, expertise, connections and constituencies; rotate seats, no prescribed role |
| Standing/crisis | provisional coefficients and gates | Operating capability attribution, incentives to fight/defend or stay neutral, terminal kingmaking, crisis timing, clear win forecast |
| Intelligence / human interface | incomplete | public vs private facts, scouting, project-first screen, route preview, asynchronous simultaneous locks and readable aftermath |
| Full rules + pacing | absent | playable rules alpha, exact examples, 4/6/8-seat timing and human teach-back |
| Production | legacy v3 Godot, research Python | versioned content schema, golden replay parity, port only with design approval |

## Work packages and exit gates
1. Baseline integration: write V6.0-alpha specification and canonical config,
   label accepted vs provisional vs excluded; rules for checkpoint order,
   capacity reservation, starting setup, physical inventory, legal actions,
   simultaneity and information. Integrate A/B in one stream and fix firm
   trade in canonical regional solver, retain G control. Verify conservation,
   blocked route, breached agreements, occupation, no duplicate work and
   deterministic replay. Develop a minimal playable interface using existing
   engine, not a second implementation.
2. Decisive military/trade/war and victory loop: unit lifecycle at useful
   resolution; bounded naval/terrain rules; physically deliverable pacts,
   access and contracts; contested expansion and territorial denial; mixed
   manual policies. Compare peace, opportunistic limited wars, protracted
   and multi-front wars under matched maps and actor/role swaps. Measure
   victor and neutral opportunity cost, settlements, casualties/recovery,
   leading/lagging scenarios and terminal response. Avoid artificial score
   for war. Keep fixed horizon control vs crisis variants. No requirement
   for artificially equal archetype win rates.
3. Politics/asymmetry: compare static derived estate control, sector
   execution/reliability and longer-term institutional investment; directly
   trace effects on recruitment, freight, production, research and diplomacy.
   Compare no politics control. Will/welfare/goal progress must have readable
   material and policy consequences, not arbitrary order refusal. Four
   materially different national profiles first, then add two and scale to
   8. Do not invent 18 country-specific subsystems. Use canon after mechanics.
4. Starter catalogue, schema and human slice: parallel with steps 2–3 only
   for stable dependencies. Small baseline + specialist package set with
   ordinary action, inherited knowledge and temporary access separated.
   Distinguish offer subtype from technical capability; same design ID for
   permanent knowledge and temporary construction. Test broad alternative
   effects, prune dominated, redundant, universally optimal or unused content;
   show actual incremental local consequences. Avoid art-first production.
   4-seat complete session, rulebook, quickstart, player aids and scenario
   setup, then 6/8; blind teachback, actual choices, time, regret, plan,
   rival response, preference and replay interest. Agents useful for
   stress, not evidence of fun. Freeze content only after coherent replay.
5. Production port: shared machine-readable data, parity fixtures from
   Python to Godot, authoritative simultaneous resolution, accessible
   forecasts/aftermath and save/replay. Add 18 nations, full catalogue and
   art in staged releases after alpha gate; not now.

## Suggested first content population (targets, not approved numbers)
- 6–10 distinct specialist physical/technical families, roughly 12–20
  capability definitions (including alternate industrial methods and bulk
  scope only if independently meaningful). Start from oil/ore/food
  extraction, low-input/alternate process, equipment manufacturing, rail/port
  freight, reserves/depot. No standalone bureau/institute until demonstrated.
  A/B offers are generated from eligible capability IDs, not two separate
  copies of every card. 1–2 offers at sparse windows; compare exact cadence.
- 10–15 direct action families grouping site-level targets (basic extraction,
  build/repair, infrastructure, storage, integrate/claim, research,
  recruit/reinforce, movement/scout, prepare/entrench/reserve, attack/raid,
  blockade, direct diplomacy). Never gate essential actions with draws.
- 5–7 formation profiles: infantry/holding, mobile/exploitation, artillery/
  siege, engineer/logistics/fortification, mechanized/armor, fleet functions;
  derive from unit roles, not unconditional counters. Test unit roster
  granularity and cost rather than lock these as exclusive doctrines.
- Four national setups: fuel exporter, food exporter, import-dependent
  industrial geography, transit hub. Rotate starting knowledge and location;
  add historical national names only against lore and tested viability.
- 4–6 estate/institution roles as hypotheses, not extra decks. Agrarian,
  industrial, military, commercial, civic and cultural/religious where
  justified. Test concrete shared functions; no independent scoring.
- 2–3 curated maps/scenarios: open frontier, developed border/corridor,
  maritime chokepoints/import dependency. Include contested sites, useful
  targets, alternative logistics, recovery and no resource lockout.
- Player aids: turn and costs, market/war/knowledge outcomes. A small set
  of transparent crises/shocks for tests only; event deck requires its own
  proof, not default content.

## Capability record contract
Stable design ID; family; lore name; ordinary target and site/route
prerequisites; base and incremental work/cash/resources; time/slots and
reservation; physical effect and operating inputs; sustainable output,
maintenance, damage/capture/repair; eligibility and explanation; normal
research requirements and timing; permitted A/B offer terms; expiry/retention;
visibility and resolution phase; machine-readable invariants and fixtures.
No duplicate effects masquerading as cards. Numbers remain provisional.

## Alpha acceptance 
A game can be completed from setup to victory without designer intervention;
no invalid states or stock/effort/gold creation; every order has a readable
opportunity cost and outcome; recovery never requires a lucky draw; meaningful
trade, limited war, defense, expansion and rebuilding; players can state
why an offer matters or why they skip it; victory criteria not gamed by
passive hoarding; 4-seat humans understand and finish, followed by 6/8-seat
tests. These are acceptance criteria, not demonstrated results.
