# Constituency experiments — 2026-12-28

## Matrix

1,464 runs: 408 integrated 24-checkpoint campaigns (17 models, 8 seeds, 3/4/6 nations, continental/corridor/island); 384 paid transformation/shock runs; 288 locality cases; 192 material-matched commercial-partner cases; and 192 integrated campaigns embedding organization into existing institutions (8 variants, 8 seeds, 3 scopes). Every matrix is paired by seed within map/fixture. These are synthetic policies, not human playtests or balance claims. Raw and aggregated CSVs and scripts accompany this report.

Reproduce from the root with Python 3: `python prototypes/v6_constituencies/experiments.py`, `python prototypes/v6_constituencies/fixtures.py`, `python prototypes/v6_constituencies/fixtures.py locality`, `python prototypes/v6_constituencies/relationships.py`, and `python prototypes/v6_constituencies/embedded.py`. Use per-directory unittest discovery with prototype directories on PYTHONPATH.

## 1. Derive capacity from real assets and activity

In a paid industrial expansion fixture, industrial organization strength changes from 0.667 to 1.333 (one factory to four), while landed strength stays 1.021. Paid agrarian development moves landed strength from 1.021 to 1.096 while industry stays at 0.667. Idle matched scenario has no industrial growth. Material industrial output summed across the fixture is 52 vs idle 16. These are simple diagnostic transforms, not proposed visible stats.

At fuel shutdown, four factories produce zero actual output. The pure stock proxy stays 4, pure flow goes to zero, hybrid falls from 3.898 to 1.712 (44% retained), then recovers to 3.924 after restored fuel. This avoids both pretending nothing changed and erasing organization merely because production paused. With 80% damage to one factory, actual output falls to 3.2, hybrid base to 3.187. Average hybrid automatic service still saturates at the cap in the fuel case, exposing a design failure in the bonus layer.

Across the hybrid campaigns, about 70% of nations changed their dominant derived constituency between start and finish. This is model-generated salience, not evidence the player can strategically manipulate real politics.

## 2. Reject direct assistance as a second economic layer

Means per integrated campaign; each row 24 campaigns, 24 checkpoints.

| Version | Standing | Actual industrial output | Trade / nation / checkpoint | Supported orders / nation-turn | Mean battles |
|---|---:|---:|---:|---:|---:|
| No new estate mechanics | 26.06 | 3.28 | .468 | 0% | 13.75 |
| Fixed equal interests + automatic assistance | 27.93 | 3.56 | .390 | 90% | 13.50 |
| Hybrid assets/activity + automatic | 27.19 | 3.52 | .395 | 90% | 13.04 |
| Hybrid interest bias only, no assistance | 27.33 | 3.45 | .389 | 0% | 14.50 |
| Hybrid assistance only, no preference bias | 26.10 | 3.26 | .478 | 87% | 13.38 |
| Diminishing automatic assistance | 27.53 | 3.50 | .394 | 90% | 13.25 |
| Only individually unaffordable order | 27.33 | 3.45 | .389 | 0% | 14.50 |
| Preparation-time assistance | 27.98 | 3.53 | .372 | 29% | 14.46 |

The fixed baseline performs similarly to the richer automatic model. Interest-bias effects mostly reflect AI action scoring; no player receives extra legal options or proof of interesting choices. An order selected almost every turn is not a meaningful priority. The narrow time model still delivers nearly 26 of 28 services to industry per campaign. The individual affordability filter grants none; it does not test aggregate multi-order scarcity. A compact grants ~51 services, ~49 industrial, zero switches. Adding public alternatives still produces zero switches. No compelling reason to keep these independent layers.

## 3. Locality and commercial relationships

A functioning remote hub supplies .409 modeled coordination savings to an empty target while the route is intact. Sever all connections, and local service becomes zero, while national/remote assistance remains .409. A pre-existing academy at the target provides an alternate .315. Campaign local vs remote aggregate results are close (isolation not often binding). These probes do not award resources, and the academy is supplied in the fixture, so they establish causality, not whether building it is worthwhile.

In the island fixture, external route loss vs a paid voluntary sanction causes matched interruptions to actual shipments (4.2 units before loss). Hybrid relationship mode withdraws after self-initiated sanction for six checks without an alternate, three with a viable alternate (actual delivered shipments restore support). External loss does not impose that flag. Output over no-alternate scenarios is 36 for both; with an alternate ~48 for both. A pre-existing public service offers a fallback during withdrawal. The extra state affects only the probe, not actual output in this fixture. Do not add automatic withdrawal independently of actual commitments.

## 4. Embedded institutional service comparison

A replacement test, without estate assistance. Existing readiness and specific service hooks operate unchanged for legacy. Delegated uses connected current assets and prior applied organizational snapshot; public pays .5 additional generic capacity and .4 cash for more independent governance (still physically vulnerable); choice selects using the local network when building the same institution. No new type of order or direct points. Here the public-vs-delegated variant remains an AI policy, not a player-visible two-button choice.

| Variant, without interest bias | Standing | Output | Trade | Arrivals | Training days saved | Rights days saved | Logistics steps saved |
|---|---:|---:|---:|---:|---:|---:|---:|
| Legacy | 26.06 | 3.278 | .468 | 12.13 | 3.17 | 1.33 | 1.63 |
| Delegated | 26.24 | 3.282 | .478 | 12.33 | 3.46 | 1.38 | 1.38 |
| Public | 25.20 | 3.210 | .477 | 12.58 | 3.21 | .88 | 1.21 |
| Choice | 25.85 | 3.258 | .463 | 12.63 | 3.21 | 1.08 | 1.04 |

All means across 24 matched campaigns each. Choice built 7.63 delegated and 4.54 public projects, but no material advantage to justify a universal extra decision. No admin days saved in any group; not tested effectively in these campaign conditions. Interest-biased groups show more differentiation in AI behavior than authority choice. Legacy matches the no-new-mechanics baseline exactly for listed metrics. Keep the existing services as the reference, with delegated governance a candidate for later specific asymmetry; do not make authority modes mandatory.

## Limitations and implementation notes

- Sites are territory-scale in this prototype; map asset damage/contestation inherited from existing hex model. No individual estate-owned assets or workforce shares are implemented. Flow is apportioned from group accounting, not exact provenance. Home territories proxy landed interests.
- Potential is a heuristic conversion and smoothed at applied checkpoints, not a stock of spendable resources. The embedded variant uses the last applied observation during pre-observation logistics; current ownership and physical institution availability are rechecked. Its threshold, costs and coefficients are trial parameters.
- Relationship fixtures impose outages and prebuilt academies; these aren't proof that the additional public institution is a good investment. Embedded campaign comparisons use independently simulated actions, not fixed player-equivalent orders.
- Mean standing is a diagnostic in the inherited endgame, not a measure of player enjoyment, robustness to exploitation or winning archetype balance.
- Existing commercial and logistics readiness checks were factored into a virtual method, with identical legacy behavior; existing recruitment administrative service unchanged unless subclassed in this experiment.
- No production mechanic has been adopted from this lab. The conclusion is subtraction, not the addition of all tested prototypes.
