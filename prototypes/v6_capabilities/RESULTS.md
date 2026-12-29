# V6 national capabilities and R&D laboratory — 1,746 campaigns

## Reproduction and scope

From root: `python prototypes/v6_capabilities/sweep.py --stage all` (552 core, 350 acquisition/policy, 156 oil shock, 104 long, 48 crisis, 120 seat-swapped head-to-head = 1,330); `python prototypes/v6_capabilities/refine.py` (288 refinement, 128 holdout = 416). Raw CSV archives and grouped summary/map/role CSVs in this directory. Six core seeds x four map sizes/topologies (2, 3, 4, 6 actors) x 23 models. Acquisition compares five paired seeds on two maps. Holdout uses new seeds 10–13 across all four maps. Counts include correlated repeated configurations; not independent human games. Score = common existing National Standing, not a new score. Output = realized industrial power averaged over checkpoints. Operational = supplied formation strength across nations/turns, not matchup-specific combat balance. Raw alternatives count individual sites; not player clicks. Sector blocks count generated candidate attempts that ran into mismatch; not number of player actions denied. Known differences measure mean pairwise Jaccard distance, recipe difference mean pairwise total-variation distance of realized recipe output shares. Baseline's empty knowledge sets are not comparable to knowledge variation.

## Core outcomes

24 campaigns each, common paid R&D and full shared project scheduling. Values mean per campaign.

| mode | score | output | operational | card starts/nation/turn | R&D completed/nation | known | raw alternatives |
|---|---:|---:|---:|---:|---:|---:|---:|
| original baseline |31.89|6.05|2.97|0|0|0|91.36|
| scheduled baseline |29.62|5.59|2.91|0|0|0|91.73|
| A2 generic |29.81|5.60|2.86|.37|3.42|6.42|97.24|
| C2 generic |29.90|5.49|2.82|.39|3.25|6.25|104.91|
| G generic |28.62|5.66|2.79|.66|2.77|5.77|107.68|
| A2 soft |30.16|5.90|2.68|.42|5.41|8.41|83.86|
| C2 soft |30.17|5.91|2.66|.49|5.41|8.41|97.45|
| G soft |30.39|6.15|2.62|.66|5.24|8.24|100.86|
| A2 hard |26.01|5.48|2.40|.35|7.74|10.74|69.65|
| C2 hard |26.00|5.57|2.37|.48|7.60|10.60|83.90|
| G hard |25.75|5.71|2.38|.59|7.33|10.33|87.84|
| A2 elastic |29.80|5.58|2.87|.39|3.52|6.52|95.11|
| C2 elastic |30.14|5.56|2.88|.42|3.36|6.36|103.61|
| G elastic |30.20|5.78|2.92|.61|3.16|6.16|106.98|
| G expertise |29.89|5.64|2.83|.68|2.76|5.76|108.87|
| G science |29.80|5.98|2.59|.59|2.96|5.96|96.01|
| G elastic science |30.06|5.76|2.84|.62|3.00|6.00|105.63|

Full schedule alone depresses economy because native build time remains. This is a rules cost, not a card failure. G generally uses more capabilities, but extra plays often represent retooling, not superior outcomes. Hard sector split reduces operational strength/trade (mean trade .19–.25 vs .42–.46 generic); 42% of typed capacity idle, candidate mismatch 20–28 per nation-turn. 40% typed improves actual production, but worsens military and trade metrics; elastic keeps operational strength near original baseline, with lower mismatches ~3/nation-turn and real conversion loss. Single-pool expertise competitive, simpler, not stronger. Dedicated R&D does not establish decisive macro advantage; compare G soft 5.24 R&D completed vs science 2.96 vs generic 2.77, partly because generic research spends otherwise stranded typed sector capacity whereas dedicated research limits it. Do not reward acquiring many capabilities by itself.

## Acquisition and genuine diversity

Ten campaigns per acquisition/policy condition. Free offers every two turns (13-template pool, initially 3): all nations ended knowing all 13, exact knowledge convergence. Paid base mean known A2 6.83/C2 6.42/G 5.73, Jaccard distance .47/.51/.51; paid uncertainty 5.95/6.03/5.41, distance .48/.45/.49. Free tends to raise final standing (A2 34.41, C2 34.46, G 34.23 vs paid 33.37,33.49,30.53) because real acquisition cost removed. That is not evidence of better game design. Cheap R&D produced ~4.6–5.1 acquisitions/nation; costly ~.67–.95. High/low R&D valuation changes behavior substantially (e.g. G 4.96 vs .61 acquisitions), so tuning outcomes highly policy-dependent. Paid R&D consumes ~2–3% gross capacity at base (particular policies go to 5%+). One bounded efficiency upgrade has no clear dominant benefit. A2/C2/G native scheduling tends to improve production vs scheduling every physical action, as expected. G no-retrofit raises standing 33.18 vs base 30.53 despite fewer specialist starts (.39 vs .65). Retrofit can be useful but the heuristic may overinvest; do not interpret high card usage as strategic success.

In core G soft and G science mean realized recipe difference .61 vs original baseline .53; G generic .55, A2 generic .50, C2 generic .47. Paid knowledge variation therefore does NOT automatically become meaningful physical production variation. Glimmers of stronger differentiation in slightly sectorized economies, requires downstream industry and military effects.

Partial share sensitivity (G on two maps): typed 20/40/60% output 6.62/6.74/6.65, score 32.30/33.11/31.38; readiness often falls as constraints grow. Not a calibrated optimum.

## Refining scheduling and fresh holdouts

Major-only schedule keeps ordinary resources/transport/repair direct, stages industry, retrofit and specialist projects. Initial-retrofit option recognizes implicit standard plants. Refine 12 games per condition: G generic all scheduled score 30.62, implicit initial retrofit 30.96, major-only+initial 32.77. G soft major 34.97 power 6.78 vs baseline 33.96/6.57 but operational 2.30 vs 2.71. A2 soft major 34.47/6.58. C2 soft major 33.88/6.42. Major-only reduces committed share vs all scheduling, relatively restores investment agility. Different scopes and implicit retrofit are separated by G_initial but remain partly confounded in other architectures.

Fresh seeds 10–13 x four maps, 16 each:
| mode | score | power | operational | starts | known | recipe difference | options |
|---|---:|---:|---:|---:|---:|---:|---:|
| baseline |30.48|5.65|3.12|0|0|.52|91.85|
| A2 generic major |30.25|5.56|3.06|.39|5.84|.49|97.68|
| A2 hand5 major |30.91|5.57|3.02|.44|5.70|.51|105.42|
| C2 generic major |29.62|5.42|3.03|.37|5.88|.47|104.89|
| G generic major |30.34|5.72|3.01|.62|5.57|.56|108.03|
| G elastic major |30.66|5.70|2.96|.65|5.57|.58|107.61|
| G soft major |29.56|5.90|2.50|.77|8.19|.59|105.53|
| G uncertain major |29.56|5.57|3.01|.64|4.95|.57|103.61|

G elastic and A2 hand5 among strongest, but small differences and no human test. Hard budget not retained for next slice; soft may favor industrial focus at actual military cost rather than strictly dominate. G, A2 and C2 not proven equivalent; mixed duels used original generic full-scheduled variants (not holdout): G vs A2 14/24 wins-equivalent, G vs C2 8/24; G vs elastic 12/24, G vs expertise 12/24, G vs baseline 13/24. G-developed baseline average margin -8.03 despite 6/12 wins. No winner claimed.

## Disruption, long horizon and crisis

156 oil shock pair runs (13 modes x 6 seeds x 2 conditions). Destroy actor-0 oil extraction in homeland at checkpoint 9, allow rebuild immediately, restore at least previous values in checkpoint 15. Mean actor-0 output during/recovery: original baseline 2.26/11.85; scheduled baseline 1.90/11.73; A2 generic 1.84/10.99; C2 generic 1.62/11.35; G generic 2.08/12.99; G elastic 2.25/14.13; G soft 2.18/12.42; G science 1.98/11.62. Not universal resilience and small sample; starting output differs. Flexibility helps some recovery but no prevention of real supply failure. No absolute oil outage because rebuild allowed. 

104 long runs, aggressive investment policy, very cheap R&D .6, one checkpoint, every phase, bounded upgrades. Baseline average output 11.77, peak capacity 37.88; G generic 11.30/37.13, G elastic 11.31/41.87, free G 11.88/40.17, A2 11.79/38.10, C2 12.02/39.10. No additional uncontrolled compounding observed. Almost all capabilities acquired under extreme R&D, flattening knowledge differentiation; a few projects remain unfinished at deadline in hard/science cases. No material budget violation across recorded trials. These positive-cost projects with bounded effect library cannot establish safety for future arbitrary rare cards.

48 crisis games (4 seeds 2 maps 6 modes). Declared in 75% baseline, 50% A2, 62.5% C2, 37.5% G generic, 50% G elastic/expertise; mean game lengths 23.38–24.50. Not proof of balanced endgame eligibility. Original simultaneous order resolver's combat tie rules not newly audited; capability plan reversal test covers independent choice selection only.

## Test and design limitations

Fourteen added unit tests: gross partition conservation, hard mismatch, paid elastic conversion, positive R&D cost, realized not nameplate, basic actions, acquisition not free output, research delayed and paid, site loss, plan order independence, blueprint multiplicity, lifecycle and capacity ledgers, bounded bulk effects. The actual broad campaign operates on previous simplified map economy, not production Godot or fully detailed equipment, discrete sector factories, actual shipyards, scientific institutions, labor or civilian-goods allocation. Land/naval production route modeling remains abstract. R&D stock does not exist; actual knowledge is a capability set. No explicit separate production order queue; operating industry automatically yields usable capacity, then development/research/mobilization compete. Prior material inputs already charged by engine; no new double-counted raw costs. Actual mature industrial output, standing and declared crisis are kept unchanged as metrics. User-controlled pause/cancel, R&D location choice, institution effects, practice-weighted innovation, and human judgments deferred. Current project priority oldest first; not a final agency design.

**Recommendation:** keep A2 and G as strongest alternatives; simplify C2 if real physical commitments already provide concurrency. Use shared national capacity with elastic specialization or bounded single-pool sector efficiency, test modest partly typed portion as contender. Make R&D paid directed capability development competing with production, not separate score or science currency. Treat construction commitments as major-only and leave routine maintenance swift. Add concrete non-industrial project effects, equipment supply, shipyards and actual sector upgrading before larger card catalogue. Re-test with a human-readable decision trace and deliberately adversarial player policies.

