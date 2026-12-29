# V6 player-decision lab — acquisition, adaptation, menus

Experimental follow-up to ../v6_vertical. No production game rules changed.
242 homogeneous scripted campaigns: 84 acquisition, 108 resilience/start
expertise, 32 corrected contracts, 18 targeted maritime. Six agent-selected
checkpoint trajectories plus six exact-mode scripted baselines, one explicit
retention case. Replays and fixtures are not independent trials.

## Acquisition
See acquisition_notes.md, acquisition_summary.csv. Seven modes, 12 runs
each, two maps/seeds, three offer salts. Only offer RNG (and initial
portfolio) changes; prior vertical replay also reseeded capability RNG.
Fresh contextual offers performed similarly to a persistent deck.
Automatic 3-turn hold had highest standing in this small sample.
Offer-bound research reduced learning 1.882 -> .569 per nation, with
little hand benefit. Keep directed paid R&D. Role draw weighting had modest
effects. No final deck mechanics or competitive winner established.

## Agent decisions
play.py exposes individually affordable national options, commitments,
capacity, money, stocks, sites and units, not hidden policy valuations.
Player selects up to 3 national orders R5,9,13. Prior decisions actually
execute before next snapshot. Orders hard-filter national options; military
operations, ongoing payments, residual manufacturing, other rounds and
opponents automatic. Initial affordability isn't joint feasibility; priority
is heuristic boosted, not strictly ordered. Not full agent/human campaigns.
Maritime initial agent stopped after H9, replacement chose H13; see
sea_notes.md. Land agent saved choices/results, not full notes, but
reported commodity-menu defect. Baseline computed after decisions.

| Case | Mode | Agent standing | Auto standing | Agent rank | Auto rank | Realized/requested |
|---|---|---:|---:|---:|---:|---:|
| land | J | 42.11 | 40.30 | 3 | 3 | 7/8 |
| land | V | 36.42 | 28.92 | 4 | 4 | 6/6 |
| land | H | 42.26 | 33.61 | 3 | 4 | 6/7 |
| sea | J | 38.66 | 20.74 | 2 | 3 | 9/9 |
| sea | V | 37.22 | 44.97 | 2 | 1 | 9/9 |
| sea | H | 30.02 | 35.40 | 3 | 2 | 9/9 |

46/48 selected orders realized. Land H/V used assembly line + ordinary
oil R5; J consortium factory + oil. All emphasized oil extraction R9,
H/V also ore. H land will fell .73 -> .62 despite improved score.
Sea V/H ordinary extraction under pressure; J no deficit on own path,
not evidence J prevented it. H13 Rail corridor unusable (all sites
coastal); Rail bond general offer useful. Maritime H/V scored below
baseline despite all orders executing. No architecture winner.
Ledgers balanced within numerical tolerance.

## Contract menu bug
Old J used project exclusion key to deduplicate offers, hiding oil/ore
despite compatible terms. H Resource concession inherited shortage-only
relief filter; dominance pruning could compare different commodities.
contracts.py preserves exact target identity and separate same-site
exclusion, compares identical projects and never wraps specialists.
4 fixtures: 27 eligible extraction options now all present; old J 9
for both Cash conservation/Resource concession, old H concession 9,
old H cash 27. Same-site lock remains. 32 campaigns (8 per row):
J standing 31.30 -> 32.99, dead hand 4.21% -> 3.13%, alternatives
134.34 -> 186.98; H summary score/readiness unchanged, alternatives
136.78 -> 140.09. Earlier agent tests preserve old behavior, so prior
rankings are not definitive.

## Decision presentation
present.py groups losslessly by project, site, variant; bundled specialist
shares ordinary anchor, research separate. Across 18 agent checkpoints
112–172 individual choices -> 15–28 project groups, 80–136 site groups;
20–21 research choices. This is organization not proven UI time reduction.
Need constraint-first view, actual marginal output/resource requirements,
route congestion, joint queue affordability, funding vs activation and
future capacity, geographic vs transient ineligibility. Keep option
comparison within same site rather than card-first nested menus.

## Explicit voluntary retention
One frontier R5–7 case, corrected contracts and grouped menu. R5 held
age-2 Modular process while doing familiar Motor factory and food. R6
age-3 Modular still available, agent paid for factory and released.
R7 Bioprocess replaced it, agent did ordinary oil/warehouse and released.
All 5 actions realized. No counterfactual advantage proven; input/output
and activation previews inadequate to justify extra price. Hold after
age 3 should be disabled; use clears it. An alias error accidentally
exposed later score from wrong R6 trajectory; source fixed and subsequent
current snapshots correct. Not strictly blinded; no rank claim.
See retention_notes.md for actual reasoning and observations.

## Asymmetric starting knowledge + shocks
108 campaigns, 3 seeds x 3 scenarios x J/V/H x symmetric/role-specific
3 tier-1 starting concepts x shock on/off. 54 pairs matched pre-shock
score; max capacity/stock residual 5.5e-15 / 1.1e-13. Industrial heavy/
motor/mining; fortress heavy/rail/depot; commercial motor/port/office
(rail when inland); expansion agro/rail/agriculture; maneuver heavy/
motor/oil. Equal count not equal value. No gifted installations.
Asymmetric vs symmetric actor0 mean standing 37.46 vs 35.55, recipe
diversity .617 vs .605, asset diversity .416 vs .397, assets 1.98 vs
1.94, R&D 2.35 vs 1.78. Small effect, not faction balance proof.
Symmetric land oil shutdown mid-powered industry falls 9.69/9.91/11.52
J/V/H, readiness .76/1.08/1.99. Late score unreliable indicator of
mid-crisis harm (J final +3.63). Frontier industrial damage mid-power
falls .72–1.44. Natural maritime cut barely changes power/imports:
weak generated trade dependence, not proof naval warfare inherently weak.

18 targeted maritime campaigns: actor0 home oil geography/extraction/
stocks zero; other islands have extractable oil; R9–14 cut external
sea edges. Other routes and captured oil fields remain. Corrected
contracts. Matched opening. Mid oil imports baseline/cut J 1.08/.79,
V .54/.46, H .80/.38; mid powered industry J .92/.67, V .60/.52,
H .73/.33; H late .91/.61. Partial maritime cut, not complete blockade
or typical scenario. Physical balances pass. Improve map-generated
resource/route dependence, not arbitrary bonuses.

## Direction
Keep paid physical development and directed permanent R&D. Compare
hybrid retained design + two short-term contracts, fresh contextual
offers, mutable portfolio, J and V. Prove player tailoring choices
rather than add deck management for its own sake. No new science points,
card currency, or faction classes. Project-first UI with physical
forecasts before adding more cards. Next: deliberate portfolio tailoring,
asymmetric starting physical geography/industry, constrained freight,
deeper formation logistics. Human enjoyment remains unvalidated.

Reproduce: python acquisition.py; python resilience.py; python
contracts.py; python maritime.py; python compare_agents.py; python
present.py; python test_playerlab.py. Historical trajectories play.py
with JSON; retention.py finish retention_choices.json.
