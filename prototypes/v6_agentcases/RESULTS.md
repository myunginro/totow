# V6 blinded actual-agent case studies — G, V, C
Remote head verified 93d14b58976fa4193af8c06c2e0211f84ab33003.
Local dependencies: v6_finalists and v6_nations private research checkpoints.
Original production code untouched. Three actual gpt-6-luna agents at low
reasoning, isolated instruction context, each two cases, architecture
cross-over. See AGENT_BRIEF.md (the actual prompt) and runs/*_debrief.md
(independent player assessments). No human results.

## Protocol
Two paired focused-asymmetry starts: importer seed 542, developed/corridor;
hub seed 543, island_asym. External R9 industrial damage / route disruption
respectively, not attacker-controlled; agents were not told shocks in advance.
4 nations, 16 checkpoints, same opening, known recipes, one national project
start/phase, shared work/cash/equipment and physical effects. Directed R&D
allowed any phase (one active); all three rivals use G continuous policy
regardless of focal architecture. Military operations, ongoing project funds,
remaining manufacturing and intervening rounds are automatic. One national
choice at R1,2,4,5,7,9,10,12 or pass; agents cannot direct rival behavior,
manual diplomacy, military movement, or every turn. V actual agent chooses
six designs at setup and swaps at R4,7,10 before next draw; refills if needed;
holds manually at controlled turns, automatic other phases (no routine swaps
at uncontrolled phase). C manually chooses holds. Choices replay through
actual simulator. Agents see current own state, public rival scores/territory,
site and project menu, not hidden heuristic values or future data. Menu
includes up to 2 representatives of each action identity, not all sites;
this was consciously chosen to cap context and is a real limitation.

| Agent | First case | Second case |
|---|---|---|
| A | Importer G | Hub V |
| B | Importer V | Hub C |
| C | Importer C | Hub G |

6 actual-agent campaigns, 48 planning decisions, 2 setup portfolios and
6 swap decisions = 56 answered requests. All 48 selected numeric order IDs
realized; 4 explicit rationale/ID mismatches discovered, so execution
success is not intention success. One invalid hold retried per agent B.
6 automatic controls, 14 completed controlled branches (7 pairs),
6 emergency repair branches (3 pairs), 10 partial next-offer replays
(5 pairs), 2 extra proactive retrofit branches and audit replays.
Controls and counterfactuals are deterministic replay, not new agents.
Tests: four pass (matched public starts, invalid input rejection, exact
replay all six logs, offer/deck invariants); initial replay test failed
int vs JSON string keys only and normalized serialization before rerun.
Ledger residuals <1.34e-15 capacity, <2.67e-14 manufactured stock on six
agent campaigns. No exhaustive exploit assurance.

## Outcomes (context, not winner)

| Nation | Architecture | Standing | Rank | Power | Readiness | Actual chosen temporary starts | Chosen research starts |
|---|---|---:|---:|---:|---:|---:|---:|
| Importer | G A |22.845|2|3.029|2.628|0|1|
| Importer | V B |25.829|2|3.491|2.927|1|1|
| Importer | C C |23.641|2|3.162|2.448|1|0|
| Hub | G C |22.060|2|2.133|2.904|0|2|
| Hub | V A |22.042|2|2.430|3.139|4|0|
| Hub | C B |26.352|1|3.105|2.662|2|0|

Automated controls: all three identical within each case due to choosing
ordinary paths (importer22.798, power2.47, readiness4.145; hub18.721,
power1.819, readiness2.436). No special designs learned or acquired in
control. Agent choices create variation bots did not find. Score cannot
rank architecture: different agents, only two starts, one slot, altered
strategy and errors. Hub C actual two temporary starts include unintended
Agricultural improvement; importer V learned port corridor accidentally,
not intentional research. G hub would have reused terminal but wrong ID.
No interpretation of player skill or competitive balance from tiny cohort.

## G: deliberate long-term investment without random access?
**Provisional yes for meaningful strategic planning, not yet proven repeated
play delight.** Agent A initially secured oil, reinforced, claimed territory,
learned equipment assembly at R7, then damage forced repair. Knowledge
became permanent, never built assembly line: delayed investment may be
stranded at end of campaign or under crisis, not necessarily worthless.
G hub agent C intended a logistics nation: R1 learned rail terminal, R2
ordinary extraction, R4 built terminal at 18, R5 researched port corridor,
R7 built link at 19. R9 cut changed plan to domestic extraction. Intended
R10 second terminal at site 6, wrong menu ID executed oil extraction.
Counterfactual correction legally installs second terminal at 6 without
additional research; final standing 20.08 vs20.14 original truncated-to-R10
then automatic, same R12 power 1.936. Reuse is actual physical possibility,
not proof payoff. G hub no card RNG, deliberate direction and surprise
world shock created different path than importer G. Two research jobs each
need a paid project later; G requires transparent pipeline and payback.
R7 importer research vs directly mobilize counterfactual (prior decisions
matched, all later auto): score18.13 vs22.40, same shock R9 power .6;
one path doesn't prove research poor. Timing and option value matter.

## V: does deck construction add ownership?
**Promising concrete affirmative instance, not a broad endorsement.**
Importer B portfolio 3/8/9/16/18/19, focused oil reduction, extraction and
freight. Held Precision tools R1, commissioned it R2. No-hold partial replay
from same opening yields R2 Oilfield complex, Deep extraction works, Port
cargo terminal — precision absent. Holding directly made chosen project
accessible. R2 commission vs directed R&D same design (other prior
orders identical, later automatic) score22.78 vs20.18, avg power2.924 vs2.349;
both learn precision eventually via later auto in that branch, not instant
knowledge. Shows commissioning gives actual timing option in one case.
R4 swap port cargo terminal -> rail corridor; R4 hand didn't change, later
rail corridor appeared unavailable. Most portfolio never commissioned
because war/recovery/extraction consumed one order slot.
Hub A chose 6/9/10/11/18/19. Held rail terminal R1; no-hold replay removes
it from R2 (gets agriculture instead). R2 actual temporary rail terminal
site 6, R4 port terminal same site; both finished, final assets confirm
port+terminal. R4 exchanged Agricultural improvement for Precision tools
because food stable / oil imported, actually commissioned Precision R7.
R4 immediate hand same with/without swap, as intended: it changed prospective
access, not a reroll. R10 swapped Rail corridor for assembly in response to
readiness falling, then chose ordinary reserve plan and R12 mobile unit.
Assembly never used within study. This is the most compelling demonstration
of intentional portfolio composition, adaptation and execution in this lab.
However no observation guarantees the two terminals had important marginal
freight value: agent identified as hub, not shown route saturation or
forecast, and ordinary extraction also reduced imports. Nation label can
bias choices. Test same physical position without labels and give network
feedback; distinguish portfolio identity from theme-driven suboptimal play.
V: 5 actual temp starts in 16 manual decisions; 16 holds, 4 temporary starts
using carried design at controlled checkpoints; 3/6 exchanges exercised.
V exposed 6 and 7 unique offers per case. It guided the option space,
but also made some unavailable cards recur. Must compare stable vs mutable
after clearer legality and menu, not select V because it uses more cards.

## C: adaptation without helplessness?
**Provisional yes, under intact ordinary/research fallback.**
Importer C starts ordinary oil extraction twice, develops known agro, adds
food supply, then commissions an unexpected Modular process R7. This reduces
ore dependency but *increases oil demand*, a potentially dubious choice
during oil scarcity. Agent recognized tradeoff; visible menu lacked marginal
utilization predictions. Later damage forced repair, not waiting for offers.
Counterfactual R7 direct R&D modular instead of commission (future auto)
22.38 vs22.03, same shock R9 power .655. No conclusion about optimal choice.
Hub C built territory and Heavy plant, then unexpected offered Precision
R4, commercial office, oil security/military response after disruption.
One intended oil choice R7 accidentally Agriculture offer, R9 accidentally
ore. High final standing not reliable superiority evidence. No intentional
research; fallback ordinary actions sufficient. C 3 actual temp starts,
2 consistent with rationale, 10 holds across 16 decisions, only 1
temporary start using carried offer at controlled checkpoint. Importer
always held, hub rarely held. No-hold R1 partial replay changes R2 Oilfield
complex -> Port cargo terminal, but agent didn't use oilfield, and it was
not executable. Holding should mean a plan, not mandatory maintenance.
C exposed 13/14 distinct offers out of 19 unknown designs, V 6/7.
No entire hand was dead in any 32 V/C controlled checkpoints. C did not
make players helpless in these cases; opportunity decisions are plausible
but a lot of relevance/quality burden shifts to offer weighting.

## Cross-cutting problems, not mostly balance
1. **Planner's heuristic as legality.** Existing capabilities.variants
   permits retrofit only if current shortage-weighted benefit > .18.
   Audit 48 controlled checkpoints: 440 site/design alternatives meeting
   physical active-plant, no pending, different recipe, known/offered
   conditions were omitted, every one with diff <= .18 (G144,V131,C165).
   Multiple sites/rounds correlated, not 440 distinct strategic paths.
   This suppresses anticipation: a player cannot proactively reduce fuel
   dependence until shortage is sufficiently acute. In importer V R2, agent
   built new precision plant at capital. Experimental subclass exposes
   existing capital's physically eligible retrofit even without shortage;
   same effect, costs and scheduling, 1.546 work after local credit vs
   2.732 for new plant. It realizes successfully. Truncated future-auto
   standing22.94 vs22.78 and power2.672 vs2.924; one is demand substitution,
   other expansion. Do not declare retrofit superior. Make legality and
   auto heuristic separate; full legal player actions plus optional forecast.
   Audit every other candidate-generation threshold, not merely retrofit.
2. **Acquisition/access semantic conflict.** Of 48 offers per randomized
   architecture, V39 and C38 had at least one individually affordable menu
   candidate; 19 did not. Audit pre-filter variants: all 19 had zero matching
   candidate, not insufficient wallet. Bulk extract requires room for
   +.6 increment (site starting .6 => 1.2 >1); at importer original sites
   every extraction .6, Oilfield and Mining Complex can't apply; C importer
   saw Oilfield five unavailable phases. Rail corridor rejects any coast
   and requires 2 link increments; all hub opening owned sites are coastal
   yet rail freight terminal valid on land edges. This is physical scope/
   map semantics + weighting, not a contractor cost problem. Repeated
   unavailable offers particularly bad in V because consume portfolio slots,
   C because contextual draw seems to promise a remedy. Show reason and
   allow optional planning of prerequisites; correct rail eligibility to
   actual land access, cap-aware smaller scope or remove duplicate bulk
   cards, compare filter only hard impossibility vs context-based ranking.
   No guarantee of an individually ideal offer; important that unexpected
   opportunities are actionable and direct paths remain.
3. **Intent-to-action mapping.** 4/48 observed explicit mismatches:
   importer V R10 wanted repair, ID33 starts Port corridor R&D (repair ID31);
   hub G R10 wanted second terminal at 6, ID11 extracts oil (terminal ID14);
   hub C R7 wanted oil at6, ID9 agricultural food improvement at30 (oil ID10);
   hub C R9 wanted oil at6, ID9 ore at6 (oil ID7). Two recognized by agent
   debrief, two detected cross-check. All technically executed. Average
   menu rows G53–57,V59–63,C58–64, even after 2-site compression. Explicit
   semantic confirmation (action, material, location, knowledge/offer,
   first/total cost, intended effect) before lock; grouped project-first
   menu with site picker, no numeric-only identifiers; show unavailable
   reason. Correction branches: R10 V repair improves immediate/recent
   recovery while same final score in that truncated cohort; R7 hub C
   intended oil final28.48 vs26.48; R9 C oil power at R11 4.0 vs3.45;
   G second terminal actually installed. These demonstrate errors can
   affect conclusions, NOT estimate human error rate.
4. **Causal visibility.** All agents (directly or in debrief) flag difficulty
   explaining industrial readiness, terminal/port actual effect, material
   flows, repair progress, R&D funding/completion. Current snapshots omit
   precise route saturation and project delta; trade partners cumulative,
   not present deliveries. Port corridor is normal physical link, not
   'facility' report asset—display misleading, not lost physical project.
   Show actual throughput and source of constraint, marginal input and
   output with dependency ranges, maintenance/stock flow, project history
   and explicit changed map state; no hidden future or guaranteed forecasts.
5. **One-project recovery queue.** Damage shock forced repairs in all
   importer cases, 9-12+ phase time; project rights not primary restriction.
   V agent requested test. Add one extra *paid* repair slot only actor0
   R9, same exact earlier state and opponent policy; same cash/work, engine
   can pay both. All execute second repair. R10 power G1.05->1.05,
   V.839->1.739,C1.132->1.359. Final standing G22.23->21.99,
   V27.08->29.24,C22.77->21.66 (subsequent auto worlds diverge).
   A real cadence effect, not universal advantage. Consider paid grouped
   repair orders/disaster recovery queue, not arbitrary gifted slots or
   exclusive card relief. Test at original 2 slots before production.
6. **Automation and opponent incentives.** Interim automatic militaries
   and turns confound player intent. Agents not told shocks in advance,
   but real strategic game should signal vulnerabilities, routes, enemy
   threats, not scripted surprise only. Human control of mobilization,
   maintenance, settlement, trade goals, patrols and military operations
   still needed. Other nations' order policy reacts to world state, no
   actual negotiation among smart agents this cycle. Next multiplayer
   trial with independent agents sharing public state and private orders.
7. **Portfolio opportunity cost not yet earned.** All V opportunities
   compete with national work and immediate military/recovery. V hub
   genuine successes, importer largely ignores deck. Temporary vs permanent
   strategic timing is meaningful; some swaps are merely attempted
   correction for stale eligibility. Retention observed as near-default
   in two runs, sparse in C hub. Don't reward repeated hold or add draft
   mechanics without clear purpose. Compare same stable player-made deck
   vs deliberate swap vs C after legality/feedback fixed, actual players
   allowed to decide plan and not forced to commission.

## Recommendation
Do not select one finalist now. G serves as clarity baseline; V strongest
observed intentional acquisition sequence in hub, C simplest opportunity
management and broader discovery. Some possible strategy differences are
already compelling; relative architecture merits remain uncertain.
Fix shared action legality and offer eligibility BEFORE expanding cards
or tuning costs. Group project-first interface with semantic action IDs,
show real route/production forecast and progress, preserve direct R&D/
ordinary actions. Improve directed continuing-job/repair control.
Next paired same-player replays with architecture/seed permutation,
complete actual player national + military plans, same feasible menu,
then a 4-agent simultaneous multi-nation interaction case and human test.
No actual human play, fully autonomous agent military or coalition/diplomacy
assessment. 2 starts with roles and agent confound, model policy may
misunderstand. Do not generalize rates or infer enjoyment from generated
debriefs; qualitative hypotheses corroborated by actual engine traces.
