# V6 acquisition II — experimental checkpoint

Parent: 0663f7c08082eb5a928686a6b44fdfd078a16b88 (playerlab, not the
older handoff). No changes to Godot, underlying campaign modules, or production
rules. This lab inherits the corrected contract target identity implementation.

## Scope / reproducibility

881 synthetic campaign executions, not independent humans:
- 117 core: 13 modes x three seeds 51–53 x 3/4/6 actors on frontier,
  developed corridor, maritime; fixed 22 checkpoints.
- 120 replay: 10 modes x two seeds 61–62 x developed/maritime x three salts;
  only offer RNG and initial ordinary contract portfolio changed, not map,
  roles or capability RNG. 60 actor-level replay pairs per mode; correlated.
- 128 stress: eight modes x two seeds 71–72 x developed/maritime x
  none/poor/oil/port; reduced bundle valuation .30 and skeptical contract policy.
- 72 mixed: six matchups x three seeds 81–83 x developed/maritime x two flips.
  Alternate architecture by seat, reverse architecture allocation on same
  roles/starts; dynamic crisis up to 26 checkpoints.
- 12 long: six modes x two seeds 91–92 x developed, 44 checkpoints, exploit
  policy; not an exhaustive extreme-fee or long-run adversarial search.
- 99 ablation: 9 matched default-valuation open cases + 90 fresh seed 101–103
  reduced valuation/skeptical cases; same starts within each set.
- 90 matched_bias: 10 modes x same nine core starts, bundle valuation .30
  instead of .60, balanced contract policy held fixed (isolates valuation).
- 72 price: 12 modes x seeds 111–113 x developed/maritime; fee and term-slot
  variants at default valuation.
- 48 mixed_open: four pairings x seeds 121–123 x developed/maritime x both
  flips; .30 valuation/skeptical policy, live crisis.
- 54 documentation: six modes x seeds 151–153 x three maps.
- 42 sea: seven modes x three seeds 131–133 x cut/no-cut, purpose-built
  import-dependence, four actors, 24 checkpoints.
- 27 decision: three seeds 141–143 x oil/food/ore x ordinary/commission/
  research-first, three actors, 18 checkpoints, one national slot.

Only the new directory changes. Run from repo root:
    python prototypes/v6_acquisition/study.py core
    # also replay stress mixed long ablation matched_bias price mixed_open documentation
    python prototypes/v6_acquisition/focused.py sea
    python prototypes/v6_acquisition/focused.py decision
    python prototypes/v6_acquisition/analyze.py
    python prototypes/v6_acquisition/test_study.py

Actor raw CSVs archived as .csv.gz; summary CSVs readable directly.
Earlier cohorts predate documentation columns, which are zero for those modes.
Analyze accepts either raw or gzip. The ablation summary combines the nine
default-price open cases with the 90 lower-bias fresh cases; split by bias in
raw data before comparison. All 881 runs archived; actor averages weight a
6-actor campaign more than 3-actor. Mixed comparison instead pairs campaign
mean standings by map/seed/seat swap. No significance claims.

## Core (9 campaigns, 39 nation rows/mode)

| Mode | Standing | Readiness | Installations / actor | R&D / actor | Temporary near-best phase |
|---|---:|---:|---:|---:|---:|
| None | 28.08 | 2.52 | 0 | 0 | — |
| Ordinary (open base price) | 24.70 | 2.52 | 11.23 | 0 | — |
| G directed | 28.24 | 2.37 | .85 | 1.82 | — |
| J terms | 27.74 | 2.39 | .54 | 1.64 | — |
| V three specialist offers | 28.69 | 2.36 | 2.46 | 1.77 | 33.5% |
| H one specialist + two terms | 28.41 | 2.42 | 1.28 | 1.46 | 17.8% |
| H fresh | 27.41 | 2.48 | 1.05 | 1.59 | 13.6% |
| H conditional hold | 28.04 | 2.48 | 1.13 | 1.72 | 14.5% |
| Program (three chosen for four rounds) | 27.33 | 2.34 | 2.62 | 1.49 | 38.9% |
| H program (one chosen + terms) | 28.04 | 2.42 | 1.15 | 1.69 | 25.6% |
| H exposure | 27.09 | 2.29 | 1.21 | 1.90 | 8.5% |
| H practice | 27.54 | 2.43 | 1.44 | 1.62 | 13.6% |
| H family R&D | 28.19 | 2.47 | .87 | 1.51 | 13.1% |
| Open premium commissioning (matched 9 ablation runs) | 28.14 | 2.20 | 5.26 | 1.62 | 52.9% |

Temporary near-best = any temporary design within 85% of the top individually
affordable national option's heuristic net value (threshold .4). Does not
test joint affordability, procurement/foundation fallbacks, or true optimality.
See source. V three slots and H one slot incomparable for any-live; per shown
slot V and H both 76.4% affordable proxy. H dead visible hand 7.7% vs V 12.0%;
the H statistic counts ordinary price contracts, not desirable physical
projects. Conditional hold selected on 33.3% of phases, did not raise near-best
frequency (14.5% vs fresh 13.6%); no evidence of player hold value yet.
Program H had no visible specialist in 7.6% of phases due to learning within the
locked window; promote a refresh-on-learning comparator if humans want planning
access. Family R&D cuts eligible RD menu 8.70 to 1.87 options/phase compared
with fresh and slightly fewer completions; no meaningful advantage demonstrated.
Exposure missing in 48.1% of phases, trade 49.9%, practice 3.8% (can overlap);
symmetric knowledge explains the empty opening. Historical commerce is
cumulative, present embargo/hostility checked; NOT bilateral paid licensing.
Practice alone has tiny/confounded effect (existing institute valuation .45
higher when practice enabled); no claim skill discount improved outcomes.

## Valuation and price overturn installation-count narrative

Matched same nine starts, identical balanced term policy, .60 -> .30 bundle
valuation, not a rules change:
| Mode | Installs .60 -> .30 | Score .60 -> .30 |
|---|---:|---:|
| None | 0 -> 0 | 28.08 -> 28.08 |
| Ordinary | 11.23 -> 3.97 | 24.70 -> 25.89 |
| G | .85 -> 0 | 28.24 -> 28.56 |
| V | 2.46 -> .31 | 28.69 -> 28.15 |
| H | 1.28 -> .03 | 28.41 -> 28.33 |
| Fresh | 1.05 -> .08 | 27.41 -> 27.48 |
| Program | 2.62 -> .15 | 27.33 -> 28.72 |
| H program | 1.15 -> 0 | 28.04 -> 28.51 |
| Open premium | 5.26 -> .82 | 28.14 -> 28.16 |

This is the strongest argument AGAINST inferring benefit from uptake. We did
not prove a rational player should never build packages; the existing policy
does not estimate multi-turn marginal outputs, lost capacity, route saturation
and future demand accurately. The ordinary control is not cost-identical to
open premium: ordinary facility k=-1 can use foundation flexibility, no legacy
R&D, and known-vs-contractor price distinction is absent. Fresh low-bias
holdout again open 27.80, V 27.27, none 26.43, H 25.64. Other cohorts change
seed and agent; don't attribute that comparison solely to one knob.

Price cohort: open equal/default/high installs 7.63/5.07/2.47, score
27.08/27.17/27.92, readiness 2.66/2.65/2.71. H installs 1.30/1.27/.50,
score 27.43/27.14/26.87. Stronger access price suppresses usage, not a
universal optimal premium. Fresh with/without two terms stood 27.37/26.91;
H-program with/without 28.65/27.78. Terms add ~22–25 individually feasible
variant-site rows per phase; small sample, no proof they deserve interface
space. Candidate trim to visible resource/time contracts, not duplicate cards.

## Replay, competitive mixing, time

Offer-only replay (60 correlated actor pairs per mode):
| Mode | Score absolute swing | Final recipe TV | Final asset TV |
|---|---:|---:|---:|
| None, ordinary, G, deterministic program | 0 | 0 | 0 |
| V | 3.23 | .370 | .442 |
| H | 5.37 | .439 | .633 |
| Fresh | 4.79 | .475 | .460 |
| Hold | 4.93 | .421 | .583 |
| H program | 4.65 | .416 | .217 |
| J | 4.51 | .383 | 0 |

Composition TV includes one-zero vector = 1, both-zero = 0; high TV with
few installs can simply be presence/absence. J variance without specialist
assets shows recipe variation alone is not evidence of deck agency. Deterministic
program is stable under offer-salt perturbation by construction, not a claim
of homogeneous nations across geography or players. H highest score swing in
this cohort; fresh gives comparable variety, another problem for mutable decks.

Mixed averages by campaign-average architecture standing, reverse seats,
six paired map/seed comparisons per matchup (12 campaigns, correlated):
H vs G +1.21 (5/6 positive pairs), vs ordinary +.64 (4/6), vs fresh +.35
(3/6), vs program +.29 (3/6), vs H program +.14 (3/6); V vs program +.73
(3/6). No reliable H superiority.

Open follow-up at lower bundle valuation, held-out seeds:
| Open vs | Paired mean standing margin | Positive pairs |
|---|---:|---:|
| H | +2.11 | 5/6 |
| V | +1.84 | 6/6 |
| G | +2.96 | 6/6 |
| None | +1.59 | 4/6 |

Architecture winner rates only .233 vs .167 in each open pairing; mean relative
standing is more persuasive than raw wins but still small sample/heuristic.
Open expands choices ~219–249 per phase vs H 125–130 and G ~96–99; multiple
sites count as multiple actions, not actual clicks. Project-first grouping
must earn this advantage in player decisions. Open is the serious challenger,
not established final architecture.

44-turn exploratory runs under exploit policy (two starts/mode) idle 37–42%:
ordinary 56.59 standing, 23.75 installs, H 54.31/3.63, V 52.58/6.00,
G 52.22/1.50, program 49.08/6.13. Nothing demonstrates a stable endgame
preference or broad exploit proof. Ordinary's short-horizon disadvantage
reverses; value of long-lived asset depends on horizon and utilization.

## Scarcity and route stress

Poor-start actor0: no-card mean final standing loss vs own matched control
13.81, ordinary 14.30, G 9.89, H 6.68, fresh 6.18, exposure 5.01, program
11.11, H-program 8.44 (four pairs each; poor opens with no factories).
Exposure's relative loss doesn't make it a superior absolute recovery tool:
measure final standing and physical power, and it often has no offer. H and
fresh mitigate some burden here, not guaranteed recovery.

Oil shock: all modes lose ~7.8–8.6 mid-shock powered industry for actor0 on
average; final score sometimes increases (exposure +2.05), masking material
damage. Maritime port cut mostly weak on natural maps, two paired island
starts per mode. Purpose-built import-dependent sea fixture with oil-zero
home geology, other islands productive and cut external edges R9–14
(three pairs/mode) finds lower actual mid imports across all modes:
open -.149, H -.195, G -.119, none -.284; mid readiness open -.210,
H -.417, G -.312, none -.391. Open had less baseline mid oil imports (.33
vs H .56); not like-for-like vulnerability magnitude, no superiority claim.
All sea and delayed shock arms match pre-shock score; no new resources or
bypassed cut; residual routes/captured oil can still matter. Need naturally
binding routes and dynamic war/capture threats. Estates and individual
formations remain insufficiently modeled.

## Practical learning and concrete choice

Documentation (9 campaigns/mode): doc-open vs open: .51 documented
knowledge completions/nation, separate R&D 1.41 vs 1.49, installs 5.13 vs
4.97, score 25.79 vs 26.38. Doc-fresh vs fresh: .13 documents,
R&D 1.87 vs 1.90, installs 1.77 vs 1.00, score 25.92 vs 26.27.
Doc-open has 306 raw feasible choices vs open 226. This optional paid
route was rarely used, and replaces directed facility learning in this variant.
Neither the surcharge nor the current repeat-savings forecast is validated.
Do NOT ship separate duplicated variants at every site; if revived, put a
single documented-project checkbox in an existing project plan, keep direct
R&D as recovery and block concurrent duplication. Capture doesn't confer
design, and documentation is only credited after successful payment.

Focused paired extraction choices, three starts/design: base orders realized
18/18, commission 13/18, learn-first 21/27 (including research), all nine
research orders complete. Actual planned installations 13/18 for commission
and 12/18 for learning. These are planned checkpoints filtered by a scripted
intervention, other turns/opponents automatic, not optimal/human policies.
Some choices show large gross capacity yet are not selected: sector-specific
and ongoing military work matter; the option preview is not joint feasibility.
Early timing and incomplete orders confound final score. All three mean
base scores exceed commission and learning arms on these selected scenarios,
not proof every package is dominated. Need a future demand-binding comparison
rather than assume these abundant fixture geologies are scarcity cases.

Example seed 141 oil: on R1 ordinary 2.30 capacity / 1 cash / one funding
round, commissioned drilling package 5.936 / 2.375 / two funding rounds,
or direct research 2.40 / .70 / two rounds then known package quoted at R3
4.331 / 1.90 / two rounds (different later stock credit). Without credits
the R1 known bundle would be 5.30/1.90. Premium .636 capacity/.475 cash;
~4 repetitions to recoup 2.4 capacity research cost, ~2 to recoup cash,
before timing, slots, output or disruption. In that trace the learning arm
completed research but neither intended later bundle; commission completed
one. This is precisely why the player needs to see future physical demand,
not simply 'permanent is better'. Ordinary work pays for less output and
activates earlier; drilling improves real existing extraction and can be
disabled/captured. No automatic VP.

## Provisional design decisions
- RETAIN direct foundational actions, real paid physical features (not all
  eleven designs), persistent reusable knowledge, and independent directed R&D.
- REFINE open contractor commissioning as the new leading *challenger* to
  H/V/fresh, not production selection. Need a concrete competing minimal
  project-first UI with no deck or broad acquisition currency. If cards survive,
  make them bounded offers that alter terms, speed, available contractor
  capability/physical access, not permission for a known routine capability.
- REFINE fresh and optional one-off retention before investing in portfolio
  exchange. A deliberate program yields more near-best opportunities but
  can strand its only offer; weak adoption and unclear interaction. Compare
  player-chosen procurement brief/refresh-on-learning in decision cases.
- DISCARD mandatory draw-gated learning and sole trade/practice exposure;
  don't require a family track. Trade licensing as a supplementary explicit,
  mutually paid diplomatic agreement remains untested. Practice may justify a
  modest local discount, not a separate points track.
- DEFER mandatory four-round portfolio, upgrades/replacement of known
  capabilities and documentation UI. Meaningful upgrades should replace a
  physical method/asset, not erase knowledge or stack percent discounts.
- UNRESOLVED whether any temporary deck earns its friction; open/no-card
  must remain in next round. V offers more physical variation, but V's
  higher installation rate was highly bias-sensitive; H offers lower naked
  dud risk but much score swing and extra term menus. Better UI before adding
  catalogue content. Human decision quality is not simulated.

Next: reduce to the physically consequential oil/food, logistics and kit
families, forecast downstream output under actual shortage and route
capacity, compare base/commission/research with the same jointly affordable
queue and same physical site, let real decision-makers choose and revisit.
Run truly constrained freight/damaged-site/captured-asset and long-run,
aggressive adversarial scenarios with stronger economic forecasts, then
compare open/brief/V/H under actual 4–8 seat player control. No 8-seat or full
estate/individual logistics test, no production recommendation yet.

## Ledger / regression

All cohorts: max capacity residual 4.663e-15, max produced-stock residual
2.416e-13; six new focused tests plus 4 playerlab, 8 vertical, 12 decklab
regressions (30 total). Assertions cover paid capacity, slot limit, stock
conservation, no free installations, permanent access, no free knowledge
via exposure, actual embargo, program expiry on learning, hold/use/age, price,
replay control, documentation completion counts. These are not exhaustive
cash/stock/capture exploits or human playtests.
