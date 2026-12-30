# V6 — national identity, acquisition and teachability
Provisional decisions, not production. Parent remote verified 93d14b5;
local parent v6_finalists (990 campaigns). See RULES_OPTIONS.md for complete
rules proposal; PLAYTEST.md participant copy; FACILITATOR.md + CASE_GUIDE.md
for human testing. No human responses collected.

## Experiment accounting
638 recorded integrated executions: 622 automated campaigns plus 16 forced
first-order branches, each using whole subsequent integrated game.
- matrix 120: four seeds 401–404 x two maps x 5 modes x 3 opening variants.
- portfolio 42: three seeds 431–433, curated and fixed curated x 2
  objectives x 2 focal salts, prior V/fresh3/no hold x 2 focal salts.
- stress 60: four seeds 441–444 x 5 modes x no shock/cut/damage.
- mixed 24: four seeds 451–454 x three pairings x two seat allocations; live crisis.
- holdout severe 30: three seeds 421–423 x 6/8-player layouts x 5 modes, live crisis.
- rules 40: four seeds 461–464 x two maps x G/continuous G/fresh3/uniform/diverse.
- refine 144: four seeds 471–474 x two maps; balanced, mild, mild heritage
  (4 modes each), strong isolated geo/plant/route (G and none).
- viable 96: four seeds 481–484 x two maps x 4 modes x balanced/focused/focused_recipe.
- viable_holdout 30: three seeds 491–493 x 6/8-player layouts x 5 modes, live crisis.
- priorities 36: four seeds 501–504 x three finalists x balanced/security/commerce;
  change actor0 only, same physical world, other actors respond.
- 16 opening interventions seeds 402/473, one national slot, G 2 and V/C 3
  orders each, all realized. See decision_outcomes.json and CASE_GUIDE.
2,668 actor-level rows across automated campaigns (not independent samples);
raw CSV gzip, compressed checkpoint JSON, summaries and paired calculations.
All parent system rules unchanged; no production implementation.

## 1. Strong national asymmetry is NOT necessarily worthwhile
Same 8 starts per mode with different physical starting distribution.
Means across 3 finalists, 24 actors of each condition (correlated).
| Condition | Balanced score / readiness | Strong physical score / readiness | Strong actual food shortage | Strong oil shortage |
|---|---:|---:|---:|---:|
| Fuel exporter | 25.40 / 3.55 | 23.96 / 5.18 | 1.26 | .23 |
| Food exporter | 24.76 / 2.59 | 20.36 / 2.00 | .04 | .85 |
| Industrial importer | 19.70 / 2.42 | 8.86 / .67 | 1.48 | 2.22 |
| Transport hub | 25.96 / 3.55 | 18.59 / 2.84 | .78 | 1.31 |

Importer gets ~4.12 factories vs 2.12 balanced, but after finite imports and
domestic supply, mean powered industry .82 vs 3.67. Fuel exporter gets
less factories but strong military readiness; food exporter sends 1.15
raw exports vs .39 baseline. No amount of deck novelty alone solves this.
All architectures lose standing in severe conditions: G 17.78, V 17.90,
C 18.15, open 17.02, none 17.02. Underlying forced interdependence is TOO
strong; world output falls because resources cannot reach actual demand.
Severe heritage grants one extra design: G 17.87, V 17.96, C 17.60, open
17.40, none unchanged. Helpful in specific circumstances, not cure.

## 2. Diagnose the cause then refine
Separate strong levers on fresh 8 starts. G industrial importer:
| Conditions | Starting plants | Avg power | Readiness | Standing | Food shortage |
|---|---:|---:|---:|---:|---:|
| Balanced | 2.25 | 5.20 | 2.41 | 32.18 | .70 |
| Geology only | 2.25 | .83 | .74 | 10.06 | 2.52 |
| Plants only | 4.38 | 4.84 | 2.65 | 30.01 | .57 |
| Routes only | 2.25 | 5.07 | 2.51 | 30.71 | .68 |
| Mild all | 3.50 | 2.58 | 1.83 | 15.37 | 1.13 |
| Mild plus knowledge | 3.50 | 2.27 | 1.68 | 15.47 | 1.20 |
Resource redistribution is principal confound for these fixtures, not
increased factory count by itself. Mild .45 all-resource deviation still
harsh. Strong geology only combines food, oil and ore; can't infer single
commodity cause there. Food and fuel constraints co-bind.

Focused (fresh seeds 481–484, two maps) protects staple food and moderates
fuel/ore differences, maintains plant asymmetry and route position.
Same world total, different distribution.
| Mode | Balanced score / power | Focused score / power | Focused oil shortage | Focused readiness |
|---|---:|---:|---:|---:|
| G | 24.79 / 4.00 | 25.24 / 3.85 | 1.11 | 3.04 |
| V curated | 24.74 / 4.05 | 25.26 / 3.93 | 1.02 | 2.98 |
| C fresh3 | 25.54 / 4.02 | 25.92 / 4.01 | 1.02 | 2.99 |
| None | 23.52 / 3.62 | 23.48 / 3.61 | 1.40 | 2.90 |
No dramatic overall collapse now. National profiles still diverge:
| Type | Balanced standing | Focused standing | Focused oil shortage | Focused food shortage | Focused imports / exports |
|---|---:|---:|---:|---:|---:|
| Fuel | 26.89 | 32.96 | .63 | .18 | .95 / .51 |
| Food | 24.16 | 22.31 | 1.06 | .04 | .33 / .96 |
| Importer | 27.57 | 24.13 | 1.55 | .39 | .33 / .27 |
| Hub | 21.46 | 22.50 | .96 | .28 | .70 / .56 |
Fuel position too advantageous; actual raw exports not necessarily oil-only.
A "fuel exporter" may choose to consume fuel domestically and import other
goods. Importer can be food or fuel constrained and less economically
successful than factory count suggests. This is a more interesting starting
point but NOT proven balanced. Design national opportunity profiles rather
than force pure exporters. Existing planted heavy process (one capital
plant) improved importer power 3.30 -> 3.48, oil shortage 1.55 -> 1.43,
standing 24.13 -> 24.71; small cohort, no panacea. Keep inherited process
as promising physical asymmetry, don't gift country-exclusive tech tree.

Matched balanced-to-focused order TV / recipe TV / territory Jaccard
mean actor-level: G .569/.567/.241, V .554/.564/.246,
C .548/.476/.241, none .534/.384/.221. Total-variation distance compares
normalized counts, not temporal order. Geography changes both options
and constraints; divergence doesn't establish agency or fun.

## 3. Strategic control and deck structure
Curated V explicit supply vs network directive changes only focal starting
orientation and draft ratings, not raw action priorities; holdings native
other actors. Six correlated pair comparisons per V mode, 3 starts x 2 salts.
| Mode | Directive order TV | Recipe TV | Territory | Score swing | Salt order TV | Salt recipe TV |
|---|---:|---:|---:|---:|---:|---:|
| V curated | .111 | .168 | 0 | 2.74 | .160 | .259 |
| V fixed curated | .136 | .190 | 0 | 3.67 | .140 | .162 |
| C fresh3 | — | — | — | — | .147 | .178 |
C salt = 3 pairs; prior contextual V .111/.081 (also 3).
Focal family share V curated .628, fixed .720; prior V .446, but prior
different directive grouping and small starts. Focal score mutable 33.35,
fixed 45.12 (both share same 12 samples); fixed used 3.42 temporary projects
vs 4.67 mutable. Under common *supply* directive compare 6 starts each; see
raw data. Fixed composition wins this cohort, not enough to declare fixed
better. Crucial: changing deck orientation produces much less variation
than changing actual strategy or geography; V must earn overhead.
Fresh3 vs no retention matched three starts x2 salts: focal standing
37.61 vs34.01; temporary choices 3.33 vs2.33; near-best both .19.
Retention is credible, not proven. Do not infer player delight.

Fresh rules 8 starts/mode with hard asymmetry:
| Mode | Score | Readiness | Oil shortage | Completed R&D | Temp near-best phase |
|---|---:|---:|---:|---:|---:|
| G odd start | 18.14 | 2.50 | 1.21 | 1.84 | — |
| G any phase | 18.55 | 2.46 | 1.21 | 2.12 | — |
| C contextual | 18.40 | 2.54 | 1.15 | 1.78 | .14 |
| C uniform | 18.28 | 2.48 | 1.15 | 1.69 | .09 |
| C diverse weighted | 17.40 | 2.48 | 1.14 | 1.78 | .15 |
Recommend human-test G any phase (one active research; same price/time);
simpler and no apparent large adverse effect. Tutorial common text says
current baseline odd cadence, test continuous across all if adopted.
C retain contextual preference, not mandatory family diversity. Uniform
lower near-best availability but similar score. Offer quality ≠ fun.

Focused priority interventions, four matched starts per comparison:
| Mode | Security order / recipe TV | Commerce order / recipe TV | Security readiness delta | Security power delta |
|---|---:|---:|---:|---:|
| G | .518 / .505 | .464 / .412 | +.459 | -1.783 |
| V | .493 / .325 | .460 / .348 | +.546 | -1.205 |
| C | .528 / .324 | .507 / .339 | +.193 | -.725 |
Priority policy changes ordinary and specialists; opponents' order TV
.296–.380 despite no change in rivals' policy. Positive security readiness
costs actual industrial power; security is not universally optimal or bad.
G score declines most under these policies in this tiny sample, V least;
do not claim optimal-player win rates. Compared with portfolio-only changes
(different seeds/starts) strategy seems stronger source of variety; previous
990-game finalist lab matched focal-salt vs priorities directly and agreed.

## 4. Mixed games, disruption, wide holdouts
Severe mixed seat-swapped comparisons (4 seeds each) G over V +1.79 (3/4),
G vs C -1.11 (1/4 positive), V over C +.25 (1/4 positive). No architecture
dominates; not identical to previous finalist cohorts.
Stress shock actor0 severe matched: damage final score delta G -10.81,
V -13.56, C -5.56; mid-power -2.84/-2.76/-2.39; cut final -2.03/-3.74/+3.99.
Pre-shock score errors exactly 0; lower shortage during damage may indicate
lower production demand rather than recovery. Small four starts only; do not
infer C crisis superior. No induced coalitions, real wartime diplomacy or
individual detailed units.
Fresh live-crisis 6/8-player focused holdout standing/readiness:
G18.15/2.65, V18.52/2.78, C17.53/2.74, open18.74/2.73, none18.02/2.77.
Fuel national rank 2.94 across 6/8 vs importer 4.77, food 4.39, hub4.27.
Not balanced; fixed horizon differs from crisis triggers, all mean scores
close. Fuel advantage in wide sample needs attention, no architecture winner.

## 5. What still fails
Physical facility installs are generally near zero across finalists, even
when temporary project starts and R&D are used. Focused G0,V.09,C.06 per
nation; wide G0,V.02,C.05. Under conservative forecast the useful paths
are mostly legacy methods and bulk scopes, not the new persistent facility
features. Previous 332 causal probes established conditional value; we
cannot claim frequency or replay value from installs yet. Before adding
a larger card catalogue, focus on 6–10 distinct system outcomes; validate
reserve defense, actual kit demand and route constraint benefits in longer
planning horizon, without direct score or a build-card reward.
Portfolio deck structures may be worth learning if actual human portfolio
choice produces distinctive patterns. Current curation proxy is narrow, not
a test of freely chosen six; no manual swap or retention prompts were
human-validated. Fixed vs mutable results conflicting with prior ablation.
Do not infer optimum cost, acquisition balance or enjoyment from bots.

## 6. Recommendation / human test
Three variants stay. Prioritize focused national asymmetry (not assign
mandatory strategy), paired no-card benchmark, avoid extreme resource
interdependence that locks industry. Explore differentiated starting physical
techniques and routes, moderate surplus/needs, then estates/institutional
alignment only after core causal mechanisms. Player tutorials separate the
four objects (ordinary order, knowledge, opportunity, paid project).
Teach once; G shortest; V extra 6 choices and one optional three-phase
swap; C bounded opportunity. Give same ordinary and research choices.
Use blind counterbalanced teach-back, two matched opening examples, crisis
follow-up and short live FFA. Record comprehension, time, explicit strategic
rationale and tradeoff, intent vs random variation, rival response and
play-again interest; not raw win rates or # of cards played.
No actual human playtesting or production changes undertaken.

## Verification and limitations
5 new tests passed, 7 prior finalist and 6 acquisition tests rerun passed
(18 this cycle; 30 prior regressions had passed). World totals checks,
initial recipe consistency, at least one capital plant, rotated labels,
offers unique/bounded/known excluded, carry one extra phase, actual
funded choices and conservation. Across 622 automated games and 16 forced
branches residuals capacity <= 5e-15 and manufactured stock <= 1.61e-13,
subject to floating-point; underlying economic engine checks freight/raw
goods/gold balances. Not exhaustive exploit proof. Raw results contain
correlated multiple actors and repeated seeds. Actor0 often large on some
maps, no extrapolation from that group. Seed rotation correlates role and
type in small cohorts; no complete orthogonal crossing. Asymmetry compound
scenarios, synthetic geography, no official nations. Market partner metrics
are cumulative *outgoing* shipment partners, not all relationships.
Crisis, national will, political effects and military composition inherited
and provisional; no validated estate asymmetry, exact unit lifecycle or
full diplomacy. Local forecast underweights some future benefits and
does not jointly optimize multi-turn finances. Player UI/text concepts
not yet executable production interface. Some tests deliberately engineer
scarcity, not estimated natural prevalence. No final selection.
