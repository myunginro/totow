# Simultaneous turns: stage 1 (engine)

Rules v2 build order, step 2 (engine). See the design doc "Twilight of the Old World: holistic redesign v2.0".

## How a round runs now (all-CPU games, `Match.simultaneous`)

1. `Match.play_round()` stores each seat's Standing (`p.ledger["standing"]` = VP at the round start), then draws every hand (`start_turn`).
2. **Plan:** each seat's CPU plays on its own snapshot (`Snapshot.clone_rules`, `planning = true`). Every action goes through `Rules.order()`, which acts on the clone and logs a reference-free entry (`plan_log`).
3. **Resolve:** `Rules.resolve_round(plans)` replays the logged orders on the real state, grouped by step: 1 Home, 2 Claims, 3 Influence, 4 Movement and battles, 5 Market (`Rules.step_of`). Inside a step, each seat's orders keep their planned order and seats alternate by the **tie ladder** (`Rules.ladder_key`: lower Standing, then fewer regions, then a rotation logged as a stand-off).
4. **Failed orders:** an order whose target is gone or illegal fails (`orders_failed`, `failed_<kind>`). Nothing is spent; a failed card play returns to hand next round (`card_returned`).
5. `end_turn` for every seat, then `end_round` (upkeep) as before.

Games with human seats still use the sequential flow until the planning UI lands (build-order step 11). Set rule `simultaneous: false` to force the old flow in batches.

## Interim parts (replaced by later steps)

- Collisions are settled by the ladder order inside each step. Steps 5–6 replace this for battles and land with the real contest rules: meeting engagements, two movement ticks, split claims.
- War declaration, occupation, Cede, the clearing market and the other v2 systems are still v1 (steps 3–10).
- CPU plans still use v1 heuristics on the snapshot; they do not yet predict rivals' plans.

## New stats

`orders`, `orders_failed`, `failed_<kind>`, `plan_orders`, `home_only_plans`, `card_returned`.
