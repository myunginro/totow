# National identity and specialist architectures — V6 research candidate
Parent remote head verified 93d14b58976fa4193af8c06c2e0211f84ab33003.
Local predecessor: v6_finalists (private research checkpoint; not on remote).
Research-only extension, no production balance decisions. Read RULES_OPTIONS.md
and PLAYTEST.md separately; RESULTS.md records measurements.

## Hypotheses and discriminators
- Physical asymmetry should create different *problems*, not predetermined
  faction builds or passive buffs. A fuel supplier should have export and
  denial opportunities independent of whether it chooses war or trade.
- An extra inherited design can alter the route into specialization, but
  should not make essential work exclusive to one nation. Test inherited
  designs separately from distribution/industry/transport differences.
- G supplies player-directed, predictable reusable knowledge. Test whether
  an arbitrary every-other-phase research window matters vs every phase.
- V gives a deliberately curated portfolio. Test strategy-specific initial
  orientation and three-phase revision against prior auto-context V, fixed
  curated V, and contextual fresh3. If player direction shifts access but
  not plans, V may be too elaborate.
- Contextual fresh3 gives three temporary opportunities with a one-round
  carry, no portfolio. Compare no carry, uniform offers, family-diverse
  weighted offers. Should create recovery and flexibility without forcing play.
- Open and no specialist controls keep us honest. No architecture gets a
  different physical effect, R&D price, ordinary action, or bonus for use.
- Do not call an increase in offer utilization a win. Compare resource
  shortage, industrial throughput, military readiness, order/recipe variation,
  trade exposure, territorial identity, and win/standing only as provisional.

## Experiment construction
Four role labels assigned (seat + seed % 4) % 4; independently rotate
pre-existing policy roles by seed. These are experimental economic conditions,
not official named nations or historical lore. In all starts multiply initial
oil geology .55, ore .8, oil stock .55 to increase relevance of constraints.
Balanced is matched baseline with original relative physical distribution.
Physical redistributes geology with fixed global totals, redistributes initial
owned factory counts with at least one at each capital and biases existing
physical edge capacities toward the transport hub (normalized global sum).
Neutral geology is altered according to home, potentially contestable.
No new route, factory, population, stock, gold, unit, asset, or knowledge is
gifted by the physical contrast. Prior geographic and base-policy skew remains.
Heritage then adds exactly one design to each specialist nation: Oilfield
complex, Agricultural improvement, Precision tools, Rail corridor, respectively.
This is extra knowledge on top of 3 common starting recipes (not a replacement);
no-card control cannot receive it, hence heritage vs physical meaningful
within specialist modes, not a clean talent-matched comparison against none.
Asymmetry combines geography, factory placement and route quality; cannot
separately attribute to any one lever. Nor is equal world totals equal nation
starting strength. Seat rotation mitigates, not eliminates, confounding.

## Portfolio rule in code vs human proposal
V_plan samples up to 4 initial family-favored designs and two from remainder.
A strategy directive is supply (heavy/agrarian), works (heavy/light), or
network (civil/naval). Native directives assigned by condition, not role
policy. No changes to ordinary action valuations. Every third phase after
opening (4,7,10,...) it considers 3 outside designs; weighted fit plus .85
for declared family determines whether to replace the least valuable design
with the best alternative (threshold .35). Same 6 unknown design maximum;
draw 3 in context-weighted no-replacement cycle, 1 unused non-carried can
be kept one extra phase. V_fixed_plan uses same initial orientation and no
routine swaps (research retirement still refills). Prior V automatically
exchanges on phase 1 and every third thereafter. Human-facing proposal
offers manual choice of six and manual swap: this is NOT actually modeled
as a human decision, only the orientation proxy is tested.
Fresh3 is same costs, 3 offers context sampled from all unknown, no portfolio,
same 1 extra phase retention. Fresh_uniform ignores fit; fresh_diverse
adds a soft preference for underrepresented families, not a guarantee.
G_continuous uses existing one research job limit but permits start each
phase, without adding a slot or accelerating funding.
All ordinary sector capacity, stock manufacturing, upkeep, military, politics,
standing and crisis from existing reference. No individual units or deep
negotiation simulation added.

## Reproducibility
From repository root (prior v6_finalists dependency necessary):
    python prototypes/v6_nations/nations.py matrix
    python prototypes/v6_nations/nations.py portfolio
    python prototypes/v6_nations/nations.py stress
    python prototypes/v6_nations/nations.py mixed
    python prototypes/v6_nations/nations.py holdout
    python prototypes/v6_nations/nations.py rules
    python prototypes/v6_nations/test_nations.py
    python prototypes/v6_nations/analyze.py
Each stage stores compressed actor CSV and compact opening/offer/decision/
economic checkpoints (JSON gzip). Phase metrics reflect plan snapshot, not
human cognitive cost. Stress actor0 suffers external route cut R9–14 or
industrial damage R9; no assertion that enemy chose that action. Salt only
changes actor0's offer RNG in portfolio; opponent reactions endogenous.

## Adaptive follow-up (after extreme importer failure)
Refine stage uses balanced, strong geology-only, plant redistribution only,
route-capacity only, mild combined (.45 interpolation of geology weights,
.4 plant quota weights, .5 route weights), and mild plus inherited knowledge.
Isolated strong levers for G and none, all three finalists/none for mild.
Viable stage uses balanced, focused (food weight .10, oil .30, ore .20 of
strong deviation; same mild factory and route weights), focused_recipe
(one already installed common heavy recipe in importer capital, identical
plant count/deposit; not a free project after game starts). Other content
unchanged. Focused recipe also applied to ordinary control because existing
physical capability is not the same as national knowledge.
Further focused 6/8-nation holdout (same live crisis) and single-focal
security/commerce vs balanced priority tests. Two real opening snapshots
(402 severe and 473 mild), 16 forced legal starts across finalists, then
default policy. Do not interpret branch final scores as optimal play.
Run in addition:
    python prototypes/v6_nations/nations.py refine
    python prototypes/v6_nations/nations.py viable
    python prototypes/v6_nations/nations.py viable_holdout
    python prototypes/v6_nations/nations.py priorities
    python prototypes/v6_nations/decision_cases.py
