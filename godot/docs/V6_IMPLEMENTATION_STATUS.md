# V6 Godot implementation status

## Play the first slice

Open the existing Godot project and choose **V6 Experimental** from the main menu. Select the **Industrial corridor** or **Maritime interdependence** opening. Play seat 1 against three simple CPU policies or pass the screen among four human seats. The exercise ends after checkpoint 6 and presents the resulting economy.

Select a site to inspect resources, supply areas, physical consumption and construction options. Compare route utilization and choose whether to expand extraction, build or retrofit industry, improve transport, or add a warehouse. Checkpoint 2 opens the first contextual specialist window. Use the specialists panel to learn a design, accelerate research with an offer, or keep an unused offer for one checkpoint. The agreements panel handles consent to deliveries and mutual transit. The plan panel lists work in progress and allows friendly redeployment when fuel and the route permit it.

The interface uses existing field-manual assets from the legacy Godot project, including paper, frames, typography and resource icons. The scenario graph uses the actual research site positions and edges. The V6 replay save is versioned separately at `user://v6-session.json`.

## Source and scope

- Both remote V6 branches originally pointed to migration plan `025af2667316cf33f0d1518e69a987c5b78ad8e5`, the direct child of the pinned research commit `1e69f8d326aeb06efff9e784af3924a595125ad7`. At checkout, the merge base with remote `main` was its tip, `310477231870f27ab377e8db275cc5ea826ddaea`.
- Economy revision `v6-economy-1` and manifest `core13-1` use the research Core catalogue. Engineering and excluded entries remain in the manifest with their original status. The runtime exposes the 13 Core designs.
- The openings are the developed corridor at seed 801 and four-player island asymmetry at seed 802. They preserve research geography, site resources, starting treasuries, knowledge, formation compositions and fuel needs. The research map named `maritime` has six players. The initial maritime scenario uses the four-player island opening.
- Mechanical reference paths are `v6_network8/catalogue.py` and `prepared.py`, `v6_network7/bundles.py`, `v6_political_economy/engine.py`, and `v6_statecraft2/coupled.py`. Python regenerates the checked-in JSON and has no game runtime role.
- M is the tested geography for this slice. A is the intended first endgame. The six-checkpoint exercise has no victory condition. The other geography and crisis combinations are awaiting integrated validation.

## Verified mechanics

- Native resolution covers selective gateways, connected supply pools, common residual route capacity, local use, domestic redistribution, firm delivery, reachable-market prices, cash and freight transfers, trade-first withdrawal, actual recipe inputs, military fuel demand, warehouse capacity and waste.
- Sixteen checkpoints match the reference within `1e-6`. The fixtures cover four no-order checkpoints on each opening, a corridor delivery agreement, and maritime asset denial followed by release. Compared fields include groups, route capacity and utilization, commodity budgets, shortages, contracts, treasuries and each site's warehouse stock. The fixtures isolate the physical checkpoint and omit policy, post-checkpoint politics, manufacture and standing.
- Native session tests exercise meaningful orders on both openings across all six checkpoints, including duplicate rejection, rollback of a queued order, construction completing into the economy, accelerated knowledge, retention, buyer consent, delivered quantities, deterministic serialized replay and disk save recovery. Routing checks cover own/foreign access, expiry, per-operator freight and shared capacity.
- Both native openings finish under the headless CPU policy. This verifies the runner and economy loop. These exercises supply no evidence about strategic diversity, balance or player enjoyment.
- Godot 4.6 stable `89cea1439` was tested using the official macOS release. A clean baseline and the V6 working tree each recorded the same legacy core test failure, `a saved sim re-runs to the same result`. Both legacy hotseat runs ended on turn 24 with 524 orders. The legacy six-seat seed-6000 batch produced identical gameplay summaries. The existing landing and V6 board rendered in the graphical compatibility renderer. The environment also reported macOS CA and editor cache permissions errors in headless runs.

## Provisional decisions and remaining gates

- The short session pays cash at seal and funds work in installments from checkpoint output. It uses a common work budget. It still needs the reference manufactured-output, maintenance and project-slot integration. Permanent research and opportunities use the research figures with a simpler deterministic eligibility draw and player-selected acceleration. The opportunity distribution, pricing interactions and CPU choices have no campaign parity claim.
- Firm offers and transit proposals persist to the next planning turn for consent. A confirmed term starts with the following checkpoint. This timing makes hotseat consent explicit. The research compacts, coercion, contractual assurance and synchronized multiplayer planning remain separate work.
- The map currently presents a site's opening owner. Friendly formations redeploy and change the location of fuel demand. Both scenarios now include the exact research cells and asset positions. The economy responds to externally supplied occupation state by interrupting the relevant deposits, factories, roads or ports. Parity verifies release and recovery of access. The next military gate is to produce that occupation state through authoritative engagements, holds and withdrawals, together with reinforcement and reconstruction. Title transfer needs the migration plan's reconciliation of occupation, conquest and negotiated cession before full territory resolution.
- Complete Milestones 3–6 with the coupled military, territory, diplomacy and politics systems, crisis A/B, the rest of the integrated rulesets, human playtests, and V6 networking. Add intermediate outcome fixtures for each sequence. The existing baseline replay failure also remains open.

## Reproduce

Run from the repository root with Godot 4.6 on the executable path.

```sh
godot --headless --path godot --editor --quit
godot --headless --path godot -s res://v6/test_v6.gd
godot --headless --path godot -s res://v6/test_routes.gd
godot --headless --path godot -s res://v6/test_session.gd
godot --headless --path godot -s res://tools/v6/run_exercise.gd
python3 godot/tools/v6/export_openings.py
```
