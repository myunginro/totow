# V6 deck architecture experiment results
 
## Scope and reproduction
 
From repository root, `python prototypes/v6_decklab/experiments.py STAGE` for core (176), refine (150), temporary (112), draft (84), stress (144), stress2 (72), final (144), long (54), polish (168), recovery (96), hybrid (108), rd (60). `python prototypes/v6_decklab/mixed.py` (64 seat-swapped matches, 60 wider-module campaigns); `python prototypes/v6_decklab/replayability.py` (90 campaigns, also 90 correlated salt pairs); `python prototypes/v6_decklab/cases.py` and `--replay` for three agent snapshots and three actual engine priority interventions (not included in headline totals). Total 1,582 programmatic campaigns. Raw CSV gzip and grouped summaries provided. Earlier sweeps predate added diagnostic no_offered column and dominated-variant filter; filter is off by default for historical comparators. Each stage uses matched seeds/roles across its configs; stages and repeated map/shock configurations are not independent humans. All metrics from simplified simulator, not the original Godot project; army composition uses paid templates/footprints, not unit-cohort inventory, navy proxy, estates are largely derived/read-only, no genuine human diplomacy. No claim of a statistically reliable leaderboard.
 
## Round 1 — architecture comparison
 
16 games/model, 4 seed × 4 maps, fixed 26 checkpoint horizon, all with the same elastic foundation and tangible production. Score = final mean standing; operational = supplied formation strength; options = initially affordable action/site variants, NOT clicks. Dud = hand visible, none affordable (not a blank turn). Terms plays and temporary designs per nation/checkpoint; R&D and permanent blueprint uses not counted as offers.
 
| mode | score | operational | term plays | dud | options |
|---|---:|---:|---:|---:|---:|
| none |31.38|3.01|0|n/a|87.4|
| A2 |29.44|3.04|0|8.3%|89.4|
| A2 exchange |29.72|3.00|0|8.3%|90.8|
| C2 |29.86|2.93|0|8.7%|95.9|
| G |29.51|2.92|0|9.1%|98.1|
| H |30.54|2.84|.350|5.1%|178.0|
| I |30.45|2.78|.541|4.1%|150.9|
| J |30.34|2.95|.422|4.6%|181.5|
| K |29.43|2.77|.358|11.3%|146.0|
| L |29.11|2.75|.341|4.6%|165.7|
| open |31.01|2.83|.937|3.4%|351.6|
 
A2 withheld a better-scored affordable known action in 5% phases vs 3.5% with exchange. Basic work remains. J/H have far more term options without requiring draws for knowledge. Card near-best phase proxy H 55%, I 68%, J 62%, G 35% (terms models include permanent choices, not direct comparable). Near-best distinct action kinds barely differ (1.56–1.68), not proof of richer decisions. More cards played in I/open not automatically better. K lock raises dud rate, L no persistent deck reduces control; lower-priority. No-card score competitive/strongest on this cohort; cards need to earn their complexity.
 
150 price/hand/policy refinements (6 games per condition, two maps). H/J/L neutral offer use .397/.469/.359; skeptical (-.22 valuation) .016/.032/.020, opportunist (+.22) 1.166/1.364/.733; skeptical standing as good or better in H/L. H five cards increases raw options 199→257, term use .397→.684, standing falls 36.06→34.70. Cheap or strong terms, random vs contextual, retention, directed vs uncertain R&D give mixed output and readiness, no reliable dominant tuning. Suggests price-only layer has fragile marginal value, not that all card choices are objectively unfun. Explicit heuristic bias stress, not empirical human preference. 
 
## Round 2 — actual project scope, not merely different prices
 
Temporary access offered new industrial recipes, bulk physically legal projects and retrofits; permanently known designs unaffected. 16 fresh games per model:
 
| mode | score | operational | temporary/term plays | dud | options | final recipe divergence |
|---|---:|---:|---:|---:|---:|---:|
| G |30.66|2.84|0|8.8%|100.1|.698|
| H |31.92|2.73|.378|7.5%|177.7|.720|
| J |31.56|2.90|.425|5.9%|182.0|.727|
| L |30.01|2.74|.309|6.5%|169.1|.700|
| T |31.76|2.85|.158|12.4%|113.7|.701|
| T random |31.51|2.85|.131|11.9%|113.5|.714|
| T trade-required |30.49|2.82|.045|10.3%|105.3|.698|
 
T low play count is a real tradeoff, partly due to premium and limited ability scope. Actual partner-dependent access alone too sparse; retain as one source, not universal acquisition. In separate 84-game acquisition round (12 per mode), G/T/U/V score 30.13/30.40/31.22/30.04; paid R&D completions per nation 2.81/2.64/2.06/1.90; V swaps 6.40. V five cards raises use .175→.251 and options 114→124. Cheap research increases completions, not necessarily standing. More directed access can reduce friction but may flatten discovery. Scope and temporary-access premiums need tuning.
 
## Round 3 — disruption/actual campaign pacing and polish
 
144 original shock/poor-opening runs, six per configuration/condition. Poor actor A2_fix/G/J/L dud 42.0/45.3/13.3/15.3%; final actor score 30.54/29.09/36.39/38.60. Different kinds of visible cards are counted, so not like-for-like physical capability availability. Follow-up 72 temporary-design shock runs: poor actor G/T/U/V score 30.30/28.59/23.54/24.67 and dud 34.7/39.3/48.0/46.7%. Novel designs do not replace basic recovery infrastructure. All modes use foundation fallback. This is an actual problem, not cured by larger decks alone.
 
Fresh crisis 144 campaigns (16/model; actual victory countdown enabled). Score / operational / crisis-declared:
 
| mode | score | operational | declared | affordable alternatives |
|---|---:|---:|---:|---:|
| none |28.71|2.95|62.5%|85.6|
| A2 exchange |29.56|2.85|81.2%|89.1|
| C2 |29.44|2.83|68.8%|94.4|
| G |29.35|2.74|68.8%|96.8|
| H |29.49|2.82|87.5%|175.3|
| J |29.89|2.68|68.8%|174.5|
| T |29.81|2.87|62.5%|109.5|
| U |29.44|2.90|62.5%|108.2|
| V |30.04|2.89|81.2%|108.5|
 
All support fighting, settlement, trade and crisis, little reliable separation. V vs no-card positive here, not in every cohort. No score for cards or their own parallel engine. 
 
168 polish games (12/mode, fresh seeds, 4 maps, crisis). J_prune identical score and actual use to J (29.10 and .434) but fewer raw choices 173.9→166.9: dominated haste offers removed without changing AI behavior. J_two 142.6 choices with .344 play rate, J_one 167.8/.398; neither removes underlying duplicated terms. V baseline / V_keep / V_living / V_living_keep score 28.71/28.77/29.69/30.14; opportunity use .152/.165/.185/.182; raw choices 108–110. V_living_keep mean operational 2.60 vs A2 exchange 2.71; no all-system dominance. V_direct 29.63, V_equal premium 28.97 with .292 plays, V_premium 29.63 with .130 plays; price is a balance lever, not reliable strategic quality. 
 
Seat-swapped mixed duels, 16 per pair: V_living_keep vs A2_fix 8/16 wins-equivalent, +.93 mean margin; vs G 10/16, +2.92; vs J_prune 7/16, -1.70; J_prune vs G 9/16, +.66. Small samples, mixed architectures for fair paired check, no clear winner. Wider-module 60 campaigns, twelve/model with foreign investment rights and targeted institutional services enabled: V_living_keep score 32.84, G 32.11, J_prune 31.26, A2_fix 30.88, none 31.28. V trade .421/nation/checkpoint vs G .413 and no-card .452, operational 2.95 vs G 3.00, no-card 3.12; actual rights ~6 per campaign (V mean campaign count 6.25, not per nation). Targeted services use zero in this cohort, so institution integration remains unvalidated; no claim of detailed estate politics. 
 
96 further matched normal/poor runs compare G_all, fixed deck, free-directed R&D. Poor disadvantaged actor score G 30.91, A2 exchange 29.45, J_prune 28.91, V_living_keep 27.90, V_open_rd 27.35, G_all 26.25, no-card 23.69. V poor dud 42%, J 10.7%, G 35.3%. Directed acquisition alone doesn't rescue V. Fully unlocking every capability increases G raw choices 106→148 in normal cases, with no decisive economic benefit. Fixed V deck scored comparably (35.89 all nations normal vs 35.48 mutable); cannot claim automated deck replacement itself meaningful yet.
 
108 hybrid tests (six/mode/condition): V_living_keep poor actor dud .540, score26.32; V_relief .420, score28.57; V_relief_open .407, score25.33; J_prune .173, score28.29; G .540, score25.51. Early actor power V and relief all 1.016; J 1.162. No project selected fractions averaged across nations ≤.006 during poor campaigns, so specialist duds do not imply a blank turn. Hybrid relief improves opportunities and some recovery, not strong calibrated advantage. Oil shock: V_living_keep actor during/recovery power .811/7.94, V_relief .842/7.68, V_relief_open 1.266/8.29. Not proof of immunity; real scarcity remains. Retain one narrowly targeted term slot as candidate, not universal financial-card overlay.
 
60 final R&D acquisition tests (six per mode/condition, new frontier and maritime seeds). V_living_keep poor actor score16.26/dud26%; V_open_rd18.63/24%; V_rd_offer (direct R&D with 20% cheaper paid current designs)21.57/24.7%; V_relief_open19.07/12%; V_rd_relief18.68/19.3%. Research completions poor 2.28/2.67/2.56/2.53/2.89 respectively. Cheap visible research may encourage adoption but not reliably more or better; explicit direct research plus optional temporary design opportunity remains defensible. No conclusion 20% is calibrated. Added to final working candidate as testable variant, not a mandatory discount.
 
## Replayability holding map fixed
 
90 campaigns, same map/roles/physical seed with three independent card salts for each of 6 map+seed cases per model (18 salt-pairs each). Absolute standing difference, final realized recipe share total variation (0–1), applied action mix TV and known-capability Jaccard distance:
 
| model | standing spread | recipe TV | action TV | knowledge distance |
|---|---:|---:|---:|---:|
| G |0|0|0|0|
| A2_fix |2.03|.190|.128|.161|
| J_prune |4.04|.187|.180|.145|
| V_living_keep |7.00|.264|.169|.288|
| V_open_rd |4.05|.220|.127|.192|
 
V gives more varied actual realized industry and knowledge without merely sampling different physical maps. Greater standing spread can be unfair randomness, not automatically replay value; test human perceived control and matched catch-up before celebrating. Action mix variation comparable to J. G deterministic control behaves as expected.
 
## Scaling / adversarial
 
54 50-turn campaigns with cheap .6 R&D, aggressive industrial preference, opportunist term user, upgraded capabilities; no protected free loops. Mean peak capacity no-card40.43/A2 38.86/G38.60/Hstrong37.79/Jstrong38.56/T41.24/U41.23/V39.87/open39.92. H/J terms >1 play per checkpoint under this policy, open 2.26, V .116. Long idle ~47–50% from finite slots/useful demand; don't add spending for spending's sake. Maximum audited capacity residual below 6e-15, stock residual below 1.4e-12 (stock audit across homogeneous main batches). This does not prove safety of future arbitrary rare cards/combos; effects here are bounded and positive cost. Mixed and replayability campaigns exercise engine ledger assertions (not aggregate residual fields). 
 
## Three limited player-style reviews
 
All on same industrial role/map seed 12, turn 8 normal, 10 disrupted, 15 recovery; independent actual trajectories per model. Agents received available choices, wallet, stocks, geographic sites, known capabilities and project state but not heuristic value or choices. Shortlisted actions by kind/item/card for compactness; no hidden opponent details, but actual route forecasts, exact refinery inputs/outputs, army details and local incremental yields omitted. No formal UX or player-fun score.
 
- **A2:** three initial recipes remained available at all sampled times, little recognizable deck building. Ordinary oil and connectivity were primary; one speculative agro retrofit. Missing net input/output forecasts and future hand visibility.
- **J:** frontier charter saved .64 capacity for +.28 cash in a cash-rich slot-limited nation, making the card mostly bookkeeping. Emergency works on already instant mundane projects was strictly worse. Oil crisis hand didn't directly answer oil shortage but ordinary action did. Retain tempo/scope changes, remove dominated options.
- **V:** picked temporary Port Corridor and later Oilfield Complex; actual larger scope potentially meaningful. Rail corridor unavailable in coastal-owned geography; temporary recipes too opaque to compare under oil collapse. Ordinary oil extraction remained clear priority. Wants effect/routing/recipe delta, project grouping.
 
Each agent's exact turn-8 priorities were replayed using same planning kernel with priority boost (other legal choices filled by heuristic). A2 score 53.54→49.61, J63.99→53.54, V57.80→58.31. These are single path interventions, not skill comparisons or treatment effects. Later snapshot choices are from unchanged trajectory and weren't replayed after earlier divergence. Choices and original/replayed decisions saved as JSON. 
 
## Design judgment
 
Advance V_living_keep / contextual relief as the primary prototype, keep J_prune as a deliberately constrained alternative for financing/mobilization and A2/G comparators. Do not commit to making all cards price variants or access exclusively draw-gated. Keep direct R&D as safety candidate (mixed evidence), optional opportunity retention, paid physical commitments, and simple basic actions. Retain meaningful card acquisition/upgrade choices but do not add large catalogue until each genuinely unlocks a distinct physical or temporal decision. Remove general duplicate menus, dominated options, mandatory cooldown on permanently known capabilities and program locks that perform no additional real job. Broad-sector methods are at most action-group UI, not a whole extra deck. K/L remain useful comparator but little additional rationale after common funding rules. The strongest positive result is different physical paths for the same map, not a superior macro score. The strongest negative result is temporary specialized availability alone doesn't reliably help a weak start; ordinary foundational actions and possibly one targeted paid support contract are critical.
 
All metrics are synthetic and policy-dependent; no raw choice count equals player cognition. Exact fleet equipment, institutional actual service usage and estate interactions, card family breadth/rarity/synergy and economic specialization still need physical vertical slice. No claim finalist selected as final production deck builder.

Regression: 239 tests across the existing prototype suite (238 passed, one inherited skip), including 12 new deck lifecycle tests. Ledger checks performed inside all executed campaigns.
