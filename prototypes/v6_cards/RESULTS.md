# V6 card lab — 2,288 campaign experiments

## Reproduction

From repository root: run Python 3 `prototypes/v6_cards/experiments.py` (576), `stress.py` (256 mixed, 160 shock, 312 long), `refinements.py` (512), `finalists.py` (72 direct duel, 72 neutral-policy comparisons, 40 advanced long), `boundary.py` (216 boundary, 72 boundary shock). Each writes raw CSV and grouped summaries in this directory. Raw results archived gzip. Unit tests `python -m unittest discover -s prototypes/v6_cards -q`; full historical suite 198 tests including 1 skipped (197 passed), 13 new tests. Maps 2 developed continental / 3 frontier continental / 4 developed corridor / 6 island/frontier; 6–8 paired seeds per map, 26 fixed checkpoints except long=50. Comparative AI roles rotate by seed; head-to-head swaps seats with both mixed policy roles. All architectures in a homogeneous campaign share one rule set. Trials are correlated, not 2,288 independent observations. No real player playtest.

## Architecture and timing

Mean outcomes across 32 campaigns per original variant. Starts per nation/checkpoint, dead share structural legal-opportunity absence (not affordability/stock/org), output=mean actual industrial power throughout game, score=mean final standing. All card plays include actual site effects, not VP.

| Variant | starts | starts / all selected orders | dead | output | standing |
|---|---:|---:|---:|---:|---:|
| no cards | 0 | 0% | — | 6.089 | 31.96 |
| A circulation | .096 | 2.5% | 11.2% | 6.142 | 31.54 |
| B consumable | .123 | 3.4% | 5.7% | 6.124 | 32.13 |
| C staged organization | .667 | 17.3% | 4.7% | 6.132 | 32.02 |
| D living | .087 | 2.3% | 11.0% | 6.180 | 32.75 |
| E upgrade | .140 | 3.7% | 12.4% | 6.173 | 32.50 |
| F hybrid | .640 | 16.5% | 9.5% | 6.100 | 32.96 |

C had 97.3% completed, 26% org utilization, and 6.7% gross capacity used for ongoing installments. Card effects generate ~7.2 available blueprints and 141 candidate action/site alternatives vs 92 baseline, not a measured UI click count. Initial timing was confounded: A/B/D/E paid up front then waited extra project time, while C/F spread cost. Removing that artificial extra delay yielded A .493, B .474, D .510, E .524 starts; staging A .598, B .527, E .604. C upfront .139, C staged without org .848, C with neither .160. Removing explicit AI valuation bonus for smoothing lowers C to .214 (card share 5.8%), without changing its rules. Thus not proof that organizations or C are inherently more engaging. The hybrid C with advanced permission, living+directed acquisition and upgrades had .635 starts, standing 33.15, power 6.25, but no reliable dominance.

Advanced exclusive projects with equal pricing: A specialized full-cost .036 starts, C staged specialized full-cost .631 with smoothing bonus. Removing bonus and retaining mixed acquisition/upgrade reduces C to .157 starts on a smaller 12-case subset. In that subset C neutral-special .293 vs .686 with bonus; advanced starts .102 vs .135. No clear evidence that cost discounts are inherently required for specialist-only projects. Comparing C mixed advanced to A/B/F advanced over seat-swapped 72 games, C won 7/12 frontier and 6/12 developed vs each (39/72 overall, 54.2%); standing margins A +4.41 frontier/+0.10 developed, B +2.17/+0.91, F +2.27/-.51. Small sample, no definitive winner. Original C vs control 37.5% frontier and 62.5% developed.

## Integration boundary (24 games each)

| model | power | standing | starts | raw site/action choices | advanced starts |
|---|---:|---:|---:|---:|---:|
| no cards | 6.053 | 31.89 | 0 | 91.4 | 0 |
| overlay C mixed | 6.221 | 33.04 | .631 | 142.0 | .119 |
| overlay C full cost neutral | 6.080 | 31.88 | .139 | 147.1 | .054 |
| overlay A advanced | 6.295 | 32.04 | .489 | 118.7 | .071 |
| specialist A | 5.947 | 31.87 | .259 | 98.8 | .136 |
| specialist B | 5.875 | 31.51 | .247 | 114.1 | .136 |
| specialist C | 5.759 | 31.28 | .204 | 116.3 | .118 |
| broad gate A | 4.857 | 26.78 | .708 | 61.3 | .108 |
| broad gate C | 4.900 | 26.86 | .712 | 84.7 | .101 |

Specialist A reduces raw menu alternatives vs overlay C ~30%, near baseline, more genuinely new industrial plays without generic discount, and no large standing drop. Specialist C loses power ~4.9% vs baseline and ~3.2% vs specialist A with extra project duration and org competition. Specialist family count naturally lower because only six recipes in two families; not comparable with broad portfolios. Broad gating increases played cards while reducing industrial power ~19–20%, score ~16%, and trapping basic response; high card count not a success. Breadth, loss of direct options and initial card set differ by design. Not an architecture-only causal comparison; specialist openings include heavy/motor/agro, broad has standard/ore/food/rail/depot/repair. Specialist may still be too narrow for full game; add distinctive nonindustrial effects after selection. Preserve baseline direct actions, integrate card-backed variants into same development interface, and evaluate project scheduling as a common economic mechanism.

## Disruption and acquisition

Oil extraction at affected homeland set to zero checkpoint 9, rebuilt assets allowed, prior baseline restored at 15; compare same seed with no disruption. 160 main, 72 boundary cases. C main oil resource starts .109 pre -> .458 during shock vs .375 no shock; C living .078->.688 vs .542 no shock, modest response improvement at best. C main power 2.862 vs 10.196 without shock, next phase 12.722 vs 11.588. No prevention by cards; physical effects and ordinary actions essential. In boundary cases the mean actor-0 power during interruption was 2.36 control, 3.01 C overlay, 2.88 specialist A, 2.79 specialist C, .87 broad A, .96 broad C; no-shock output differs. Afterward 11.91, 14.44, 12.12, 12.51, 7.59, 9.12 respectively. Do not treat recovery differences as significant or isolate cards from physical effects. Broad gate actively harms resilience.

Living/directed offers, upgrade vs add, and double refresh do not establish macro improvement. Upgrades small, no stack. A dual-purpose fallback reduced structural dead from 11.2% to 3.3% but identical campaign actions and inflated site options 118 to 177. Discard generic fallback for now. C stock extra .2 commodity charge lowers starts from .667 to .254, because local stocks already support real production; don't impose universal double cost. Specific physical inputs (steel equipment, oil for relocation) may make sense where ledger not already charging. C organization scaling and cancellation showed little useful macro difference; retain possibility, not automatic new mechanics.

## Scaling and simultaneous plans

352 50-checkpoint campaigns (312 initial + 40 advanced), including aggressive repeated manufacturing/extraction, offers every checkpoint, .5 relative cost, .4 floor, one .2 upgrade, hand 6, portfolio 12 and physically scaled organizations. No recorded budget violations (max 0), no end outstanding projects in these runs. Control mean output 16.09, score 62.53, peak capacity 46.70; extreme C output 15.86, score 60.84, peak capacity 48.18; advanced C mixed output 16.20, score 62.87, capacity 48.03; advanced A 16.29, score 62.88, capacity 45.67. Positive feedback exists in physical economy but no observed extra card-specific runaway. Not a proof for any future arbitrary cards, rare effects, permanent cost reductions or extra actions. Current strict library cannot directly create cash/capacity/points/cards, only paid existing project. Need authored card validation, loop analysis and adversarial optimizer once real card effects broaden.

Unit tests cover one draw/offer per phase, positive bounded cost, no duplicate same-phase card use, completed projects paid, pause, loss without refund, independent plan selection order, shared organization, no negative stock, exact no-card control, campaign ledgers and projects, specialized recipe gating, native action completion. Inherited resolver phases not fully audited for simultaneous tie breaks. No claims on human cognition, player fun, hidden information, negotiation, crisis declarations (fixed horizon), or complete national asymmetry.

## Recommendation

Keep two finalist branches of one system: persistent capability/project board with common real project scheduling and specialist circulating hand with guaranteed basic actions. Test a third minimal alternative: permanently acquired specialist capabilities with neutral market opportunities, no draw or extra discount. Evaluate whether organization commitments provide actual conflict between building, resupply, freight and reconstruction; no standalone org currencies. Cards as distinct opportunities beat broad gating; avoid discount menu overlay. Test specialist logistics, military readiness/depot/training, port/shipping services, and institutions acting through existing economy before deciding C or simple hand. Random acquisition should offer directional choices, not compel a specific national build or determine baseline permissions. Rarity/comeback, real card combos, crisis timing and human decision traces deferred until a small meaningful catalogue exists.
