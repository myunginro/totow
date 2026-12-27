# V6 economics laboratory — experiment 02: adaptive agents and scale

This extends experiment 01 without modifying its controlled simulator. This is a **diagnostic, agent-driven economic prototype**, not a balanced game or a validated prediction of human play.

## What changed

- Generated, connected territory graph with 3–12 actors and configurable total land count. Every actor starts with two adjacent territories; remaining land is initially unclaimed. Four abstract starting traits recur; starting resource/industry conditions differ. The same seeds produce the same initial map across economic models. On fixed-size maps varying actor count can change starting assignments and trait-adjusted deposits, so density is not perfectly isolated.
- Production has more useful sinks: extraction upgrades, industrial projects, transport infrastructure, academy development, settlement, repairs, operational military costs and limited reserve investment. Projects require time and condition to mature; region-level estates and full mini-hex geometry are not yet modeled.
- Integrated territory must have an owned, integrated connection to its national capital (fallback hub if lost). Infrastructure increases development space, baseline production, and bilateral trade throughput. Trade is automatic, bordering partners exchange existing supply for treasury payments, and recent hostilities suppress trade. Full network routing, treaty duration, and diplomacy are still absent.
- Agents evaluate prospective economic value of border locations, domestic resource shortages, available force, estimated defense, time remaining, and development alternatives. They select growth, defense, settlement or attack before resolving contested actions. Attack success is probabilistic and depends on relative power; the army budget, casualties, occupation integration and persistent damage feed back into the economy. These are simplified rules and heuristics, not learned or optimized strategies.
- Active standing derives from connected territory, operational industry, and combinations of capabilities. Each capability may unlock its permanent milestone once. Scores are compared at a fixed end round; no sustained victory threshold is implemented.
- Paired reference runs use the same seed/map/model with offensive attacks disabled; other choices, including defensive investment and trade, remain endogenous. Once paths diverge, random draws and choices differ. Attacker delta means the simulated initiating nations' final standing minus their individual score in that paired reference. This is a diagnostic, not proof of the causal value of a particular war or expected return at initiation. Groups are selected after observing who attacks. Non-initiators can be attacked; an untouched nation means neither initiating nor defending in a resolved battle.

## Sweep

**2,640 configured runs plus 2,640 paired no-offensive-war references.** Some fixed-map configurations duplicate density configurations; do not count them as independent observations. All are stochastic game runs, not human playtests. Normal starting population unless specified.

| Experiment | Actors | Land | Models | Rounds | Seeds per cell | Runs |
|---|---|---|---|---:|---:|---:|
| Density | 3,4,6,8 | 3,5,8 territories/actor | A,B,C | 18 | 40 | 1440 |
| Fixed world | 3,4,6,8 | 24 total | A,B,C | 18 | 40 | 480 |
| Short | 4,6,8 | 5/actor | B | 12 | 30 | 90 |
| Long | 4,6,8 | 5/actor | B | 24 | 30 | 90 |
| Cautious | 4,6,8 | 5/actor | B | 18 | 30 | 90 |
| Hawkish | 4,6,8 | 5/actor | B | 18 | 30 | 90 |
| No trade | 4,6,8 | 5/actor | B | 18 | 30 | 90 |
| Labor stress | 4,6,8 | 5/actor | A,B,C | 18 | 30 | 270 |

### 1. When does the opening become contested?

Model B, 18 rounds, average first resolved battle **among runs with battles**.

| Actors | 3 territories/actor | 5 territories/actor | 8 territories/actor |
|---:|---:|---:|---:|
| 3 | 3.7 | 6.3 | 10.6 |
| 4 | 3.6 | 6.6 | 9.8 |
| 6 | 3.4 | 5.1 | 9.4 |
| 8 | 3.1 | 4.5 | 8.5 |

At fixed 24 territories, increasing actors from 3 to 4, 6, 8 moves first conflict from round 10.6 to 7.3, 3.9, 3.1. Territory availability clearly matters more than a rigid peace timer in this model. There is nevertheless a hard minimum of round 3 in the attack heuristic. Three territories per actor (two starting, one available) is crowded; eight permits a long expansion opening. Five is a plausible test midpoint, not a proposed balancing target.

### 2. Workforce and mobilization influence conflict and trade

Pooled over 4, 6, 8 actors, 5 territories per actor, 18 rounds, normal map, 40 seeds per actor count/model. Battles and deals per actor per game are equally weighted across actor counts. A deal is a per-resource transfer in one round, not a new unique treaty.

| Model | Battles/actor | Trade transfers/actor | Attacker standing delta vs paired no-offense reference | Idle production |
|---|---:|---:|---:|---:|
| A | 4.35 | 8.64 | -4.04 | 27.8% |
| B | 2.82 | 10.06 | -1.54 | 29.5% |
| C | 1.55 | 12.18 | +1.44 | 27.7% |

Labor-stress runs (30 seeds/model/actor count): A 4.83, B 2.77, C 1.17 battles/actor. C suppresses conflict strongly, but the initiating agents in the normal test are more selective and finish above their paired no-offense scores on average. This disconfirms the simplistic assumption that frequent war is the goal. B remains a reasonable middle baseline; C is worth additional parameter sweeps, not yet recommended as a permanent rule.

### 3. Density and attacker profitability

Model B, 18 rounds, 40 seeds/cell. Attacker VP delta is averaged per run; runs without initiators count as zero.

| Actors | 3 territories/actor | 5 territories/actor | 8 territories/actor |
|---:|---:|---:|---:|
| 3 | +4.88 | -1.14 | -1.21 |
| 4 | +2.82 | -0.87 | -1.65 |
| 6 | +0.73 | -2.16 | -1.68 |
| 8 | +1.34 | -1.58 | -2.18 |

Dense maps make acquisition pay better in this setup, but early battles can be too frequent. With open land, after settlement agents often make attacks that reduce their own standing versus the reference. This does **not** yet establish that a rational human would attack: the heuristic estimates nearby asset values imperfectly and may initiate losing wars.

Between 50% and 59% of recorded battles in the B density sweep were revisits to already contested sites, a useful signal for testing attrition and negotiation/ceasefires. Untouched nations are scarce (usually fewer than one per game on average), so the non-initiator comparison should not be interpreted as a neutral national advantage. We need explicit limited-war and neutral scenarios or smarter agents that accept peace.

### 4. Duration, aggression and trade sensitivity

Model B, 4, 6, 8 actors, five territories per actor, same seeds 0–29 per actor count. Compare the row estimands, not pooled sample counts.

| Variant | Battles/actor | Trade transfers/actor | Attacker VP delta | Idle capacity |
|---|---:|---:|---:|---:|
| 12 rounds | 0.46 | 6.62 | +2.50 | 11.8% |
| 18 rounds | 2.77 | 10.08 | -1.45 | 29.5% |
| 24 rounds | 6.39 | 12.09 | -3.93 | 38.7% |
| Cautious (0.65) | 2.30 | 10.18 | -0.34 | 30.8% |
| Hawkish (1.35) | 3.16 | 10.09 | -2.00 | 28.5% |
| No trade | 2.17 | 0 | +1.92 | 28.3% |

The attack utility explicitly uses the declared horizon; duration comparisons change both behavior and simulation length. The aggression multiplier scales positive utility relative to the minimum threshold, not a calibrated personality distribution.

Trade on this test map actually correlates with more battles, rather than suppressing them. This is encouraging evidence against treating commerce as an automatic pacifier, but causality is ambiguous: trade changes economic development, supply, treasury and army effectiveness. It does not demonstrate actual shifting alliances because the diplomacy system is not yet present.

Late idle capacity grows sharply. Compared with experiment 01's 90% idle domestic capacity in one baseline, the new prototype makes substantially more investment possible, but 26–33% aggregate idle capacity on most 18-round configurations is still large. At 24 rounds many territories hit limited slot, resource, and upgrade ceilings. Some ceiling is desired; these agents need meaningful choices for surplus beyond repetitive military buildup.

## Recommendations / next hypothesis

- Use **B, 5 territories per actor and 18 rounds** as the next provisional comparison environment; evaluate 4, 6, 8 players separately. Keep 3-player runs as stress tests outside target game size. Vary starting land and neutral expansion space independently in the next iteration; land per player alone cannot capture geography.
- Keep C as an experimental variant and test partial mobilization separately. Do not add manual labor assignment.
- Improve war evaluation: target value discounted by actual capture chance, expected losses, reconstruction/integration delay, and alternatives such as continued trade, dependence and substitute expansion. Add explicit war goals and offers for limited peace rather than repeated attacks. Test profitability of successful wars against neutral and peaceful counterfactuals, not merely average of all initiators.
- Add economic specializations beyond industry and a flexible development ceiling, then test scoring vs reserve allocation and latent investments. Assess sustainable threshold/endgame timing.
- Introduce actual strategic policy variation (mixed priorities, scouting quality, conditional response and adaptive diplomacy) and evaluate against held-out maps. Identical heuristic agents are not a substitute for playtests.
- Still no production-ready rules, mini-hex simulation, tactical military doctrines, decks, full 4X engine, or human UX/usability results.

## Reproduce

From the experiment directory, use Python 3.10+ (standard library only).

    python -m unittest -v
    python adaptive.py --seeds 40 --rounds 18 --csv adaptive_density.csv
    python adaptive.py --seeds 40 --rounds 18 --scope fixed --fixed 24 --csv adaptive_fixed.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models B --rounds 12 --csv adaptive_short.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models B --rounds 24 --csv adaptive_long.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models B --aggression .65 --csv adaptive_cautious.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models B --aggression 1.35 --csv adaptive_hawkish.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models B --no-trade --csv adaptive_notrade.csv
    python adaptive.py --seeds 30 --actors 4 6 8 --sizes 5 --models A B C --labor --csv adaptive_labor.csv
    python summarize.py
    python adaptive.py --actors 6 --sizes 5 --models B --trace

The aggregated data is in adaptive_summary.csv; raw runs can be regenerated. Fifteen unit tests (seven controlled, eight adaptive) passed, covering map connectivity and size, supply conservation, staffing, reserve bounds, project maturation, milestone persistence, reproducibility, ownership accounting and no-war/no-trade reference behavior.
