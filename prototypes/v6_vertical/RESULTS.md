# V6 physical development design lab — results

## Decision

Continue with physical, local, paid project packages and permanent reusable
knowledge. Do **not** finalize the three-specialist V draw architecture or
the eleven new card types wholesale. J (ordinary project term offers plus
permanent knowledge), V_bundle (three temporary designs) and a reduced
hybrid (one temporary design + two ordinary project terms, same three slots)
are viable comparisons. The hybrid is the next UI candidate, not a winner
established by the simulation. Full specialist hands create divergent
physical economies but cost too much and are weaker against J in duels.
One specialist slot reduces dead hands and restores competitive parity in
a small fresh sample while retaining some physical variation. The reduced
hybrid still requires direct RNG-variation testing, choice reviews, and
actual human playtests. Preserve basic actions if the entire deck is removed.

## Method

1,512 completed campaign executions in 14 batches (1,250 homogeneous
campaigns with numerical capacity and manufactured inventory residuals,
66 controlled paid projects, 196 mixed seat-swapped matches). Each row is a
campaign, not an independent human trial. Map types: 2-actor fixed continent,
3-actor frontier, 4-actor developed corridor and 6-actor maritime. Fixed
26-turn, crisis-triggered max 26-turn, 50-turn exploit-policy, 18-turn
controlled site openings. Matched map seed/roles within each batch.
Sequential experiments use different seed sets; compare only rows within
a batch. Same seed is not independent evidence across repeated modes.
Agents here are deterministic policies, not LLM or human playtesters;
no human enjoyment score inferred. Raw legal/affordable choices include
many sites and alternatives, not UI click counts. No-project means no new
project, not a literally actionless turn. Dead visible card hand means
no affordable option attached to that hand, not no ordinary action.

| Batch | N | Purpose |
| --- | ---: | --- |
| core | 120 | stand-alone specialist projects; ordinary, G, J, V, old catalogue, unrestricted controls |
| tuning | 162 | price, strength, policy sensitivity, opportunity rarity, draft, hand, geography, upkeep, R&D, stocks |
| bundle | 144 | anchor ordinary development with specialist projects; bias, cost, no-card controls |
| mil | 108 | formation composition changes works/arms demand |
| services | 108 | local institutes, practice, research access, recovery, one/dual/split stocks |
| stress | 252 | no shock / poor / oil / damage / port / trade; two maps |
| final | 176 | fresh crisis campaigns; four maps |
| long | 42 | 50 turns, cheap fast R&D, exploitation policy |
| replay | 90 | same map and role; only offer seed varied; 3 draws per configuration |
| controlled | 66 | 11 designs x 3 seeds x paired start; only one specialist package allowed |
| mixed + mixed2 | 160 | two fresh seat-swapped cohorts |
| hybrid + hybrid_mixed | 84 | one specialist + two terms, fresh homogeneous and mixed comparisons |

## Structural finding: development packages

In matched bundle batch, V stand-alone completed 0.562 specialist
installations/nation versus 4.062 packaged, 4.903 discounted, 5.583 with
combined rules. V stand-alone ending score 31.866 vs package 30.320:
real investment opportunity cost, not free upgrade. G_bundle 0.521,
J_bundle 0.917, all-known 9.944, unrestricted ordinary package 14.007
(28.488 score vs no-package ordinary 30.780). Unrestricted access inflated
raw choice count. Stand-alone was unhelpful despite cheaper prices; at
1.5 strength 2.972 vs baseline 0.292 installations in tuning, but ending
score fell 32.107 -> 29.575. Asset valuation heuristic mattered greatly:
skeptical policy built zero. These are warning signs against simply
strengthening cards or interpreting package count as a quality metric.

Paid anchor + specialty in one slot increases uptake without giving free
underlying factory; fixed completion cost, two/three payments plus factory
activation. This changes type of investment and actual resources, unlike
cosmetic discount cards. All 33 controlled bundles finished, ordinary
controls never got a specialist. The 18-turn paired fixture showed mean
incremental gross raw extraction 10.359 oil / 10.8 food / 11.755 ore;
reserve depot 32.869 sum of extra stock snapshots (NOT net production);
precision workshop 1.288, assembly .898, dock .726 capacity saved on
specialized manufacturing. Terminals and bureaus showed zero incremental
use in this fixture because routes lacked binding pressure / integration
targets. Institute all-known fixture cannot measure R&D; actual paid local
R&D acceleration was observed in service campaigns (V_slice .514 per
nation). Controlled results are not prevalence: deliberately seeded
eligible sites, one forced first project and unrestricted known designs.

## Crisis and adversarial comparison

Fresh crisis batch, 16 campaigns per row. Values mean ending standing,
readiness, assets/nation, visible hand dead %, raw alternatives/phase.

| Mode | Standing | Readiness | Assets | Dead | Choices |
| --- | ---: | ---: | ---: | ---: | ---: |
| none | 28.76 | 2.99 | 0 | n/a | 88.8 |
| G_bundle | 29.95 | 2.75 | .56 | 8.0 | 99.9 |
| J_bundle | 29.66 | 2.77 | .72 | 4.2 | 125.3 |
| V | 29.33 | 2.83 | .41 | 10.4 | 113.8 |
| V_bundle | 28.43 | 2.85 | 3.81 | 8.8 | 119.7 |
| V_slice | 28.79 | 2.61 | 5.42 | 8.6 | 120.6 |
| V_slice_direct | 28.26 | 2.80 | 3.86 | 8.5 | 118.8 |
| all_bundle | 30.50 | 2.75 | 8.84 | 7.8 | 222.6 |
| ordinary_bundle | 27.93 | 2.72 | 12.56 | n/a | 164.4 |

Crisis declared in 50-81% of rows; battles and captures still occurred. No
claim that cards improve frequency of war. Mixed seats (16/matchup):
V_slice beat G_bundle 25% (mean margin -10.58), J_bundle 31.25%
(-10.97), ordinary 43.75%. Simple V_bundle against G_bundle 50% (-.22),
J_bundle 18.75% (-4.45), ordinary 62.5% (+.75); direct slice against G
50% (-.37) and J 37.5% (-2.29). Do not choose the elaborate slice merely
because it creates more assets. Mixed games test the architectures under
these fixed heuristics, not actual faction fairness or optimal play.

## Stress, limits and replayability

V_bundle poor-opening visible dead hand 13.9% vs 9.8% normal, yet
no-project .2%; V_slice poor 12.7% vs normal 8.6%, no-project 0%.
J_bundle poor 7.1%. V_slice damage 29.887 score vs its normal 30.240,
while V_bundle damage 29.221 vs 31.298. These are modest populations;
oil, damaged capacity, sea cut and attempted embargo tests do not establish
full economic resilience. The embargo can be renegotiated and the sea cut
affects maritime edges; not identical damage to each map.

50 turns (6 per mode) with cheap, frequent R&D and opportunistic policy:
maximum mean peak gross 45.597 in no-card, 42.785 V_bundle, 39.719
V_slice. No-card standing 54.323 vs V_bundle 47.231 and V_slice 48.020.
Cheap research increases installed count but no stock or capacity creation
loop was found. Across numerical rows max capacity residual 4.89e-15,
stock residual 7.06e-13 (floating-point roundoff). Not exhaustive proof
against exploits; no actual human optimizer or exhaustive combination search.
Long-game idle capacity remained 40–48% and needs separate investigation.

Replay: 18 paired observations/mode, same map/roles, only offer RNG
perturbed, actor 0 final comparison. G deterministic across offer salts.
V without packages mean recipe total-variation .166, known Jaccard
distance .182, installation L1 .22, score difference 5.38. Packages .320,
.309, 4.11, 6.10. Slice .288, .337, 3.33, 8.58. More variation in the
physical economy is desirable but score swing not inherently desirable.
This is variation from offers under a fixed policy, not player agency
demonstrated. Final output recipe shares exclude stocks/consumption.

## Smaller hybrid follow-up

A separate subclass draws at most one actual temporary specialist design
and two weighted basic-work term offers; no extra slots, no stacking terms
on specialists, prune dominated terms. It uses the same V retention,
directed R&D and installed packages. Same 12 fresh campaigns each:

| Mode | Standing | Readiness | Assets/nation | Dead hand | Choices |
| --- | ---: | ---: | ---: | ---: | ---: |
| G_bundle | 32.19 | 2.49 | .42 | 6.4% | 103.6 |
| J_bundle | 32.45 | 2.60 | .26 | 2.1% | 133.2 |
| V_bundle | 32.32 | 2.69 | 4.56 | 8.4% | 123.2 |
| hybrid | 31.82 | 2.68 | 1.76 | 2.5% | 133.2 |

Hybrid within .64 standing of every control; less specialist investment,
more usable hand, installation diversity .581 compared to V .574
(conditional on nations having positive mixes, not probability of being
diverse). 12 seat-swapped mixed per pairing: hybrid vs G won 7/12, margin
-.40; vs J 6/12, -.48; vs V 6/12, +2.32. Small, fresh sample; do not
infer statistical superiority. It is worth a player-facing prototype.
Caution: the hybrid is not exactly J plus V: it uses weighted contracts
every turn, not a separately customizable terms deck, and the parent
relief implementation wraps only base work. It is a proof of slot mix,
not a final acquisition mechanic.

## Recommendations

- Prototype the one-site ordinary/specialist project comparison and a
  three-slot hand; default candidate one specialist + two general terms,
  test whether terms themselves could be replaced by more substantial
  project-scope opportunities, but keep J and V controls.
- Start with five functional families (works/equipment, extraction, freight,
  reserves, local development/R&D); do not implement 11+ unique mechanics
  before purpose-built bottleneck tests. Drop settlement bureau from initial
  playable deck unless real integration pressure emerges. Port/rail need
  controlled actual cross-region freight saturation, not passive link buff.
- Keep actual military orders separate; test whether split goods are worth
  exposing versus dual goods. Composition and maritime choices need
  individual formation/cohort depletion, naval manufacture and targeted
  scenarios. No scientific resource or separate culture/VP track.
- Next test agency: players pick/retain/research against concrete upcoming
  risks; compare with J, visible full known and no-card control. Test
  national asymmetric starting expertise, not arbitrary rarity. Inspect
  hand predictability, actual projects avoided/changed, counterfactual
  regret under unlucky draws, route bottlenecks, cost/benefit forecasts,
  and simultaneous lock UI. Do not make every ordinary build a duplicate
  card or make specialist prerequisites so strict that draws are wasted.

## Reproduction and caveats

From this directory: python experiments.py core (or tuning, bundle, mil,
services, stress, final, long, replay); python controlled.py; python
mixed.py; python mixed2.py; python hybrid.py homogeneous; python hybrid.py
mixed; python replay_stats.py; python test_vertical.py. Regression:
cd ../v6_decklab && python test_lab.py. Eight new and twelve prior tests
passed. Early core/tuning runs preceded bundled same-site locking and
capture-counter correction; their capture metrics undercount and rerun
with current code may differ. Early mil preceded final institute-service
refinements. Raw historical batch files retained as run. Old catalogue V
is the new vertical sampler limited to old cards, not exact replay of
the previous lab. Metrics are aggregate/site abstraction, not final hex /
territory / region implementation. No production game changes.
