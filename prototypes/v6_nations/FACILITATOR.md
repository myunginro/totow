# Human test protocol — TOTOW V6
**Keep this separate from PLAYTEST.md. No human results yet.**
Purpose: evaluate comprehension, meaningful choice, strategy expression and
adaptation; not ask which card art or which final score they like.

## Pass 1: blind teach-back (10–15 minutes / variant)
Recruit 6–12 people in the first exploratory round, some strategy gamers,
some unfamiliar; collect consent to record anonymized written responses.
Counterbalance order (ABC, ACB, BAC, BCA, CAB, CBA), rotate nation conditions
independently. Let them read only the common and assigned one-page tutorial.
Do not call one design the favorite, show simulation metrics or explain
a rule until after first answer. Time reading and first decision; note
requests for clarification, wrong legal choices, and what was missing.
They may consult the page. Record independent first and corrected answers.
Use same artwork/terminology/complexity of underlying economy across variants.

### Teach-back tasks / answers
1. "Your only available contractor is irrelevant. Can you still repair a
   damaged factory and issue military orders?" Yes, usual rules/payments.
2. "You pay for research now. Do you have the facility next turn?" No; two
   funded phases then separate paid construction.
3. "You hire someone to build a terminal, then their offer expires. Does
   construction stop?" No, subject to funding, ownership and ordinary validity.
4. "Do you now know that design nationally?" No unless separately researched;
   a built asset and knowledge are different.
5. "A route is fully cut. Does a freight terminal transport through it?"
   No; boosts usable capacity, not access through cut edge.
6. V/C only: "If you keep one unused offer, how many brand-new slots next
   turn, and can you deliberately keep it twice consecutively?" Two, no.
7. V only: "If you learn a design from your portfolio, does it have to be
   drawn again to use it?" No, remove from deck and fill vacancy if possible.
8. C only: "The one project you need is not drawn. What can you do?"
   Ordinary action, directed R&D or other project; no deck exchange.
9. G only: "Do you pay research again every time you build?" No, pay
   construction; knowledge persists.
Use 5 common score items and normalize 2 applicable architecture items
(G includes question 8 reworded as "unknown design", plus 9). Record partial
answers and critical mistaken assumptions separately.

## Pass 2: matched scenario decisions (15–20 min / variant)
Use decision_openings.json.gz and decision_outcomes.json from experiment
bundle. Case 402 physical severe industrial importer, case 473 milder
agrarian exporter. Moderator can run decision_cases.py for alternate orders;
the archived branching trajectories are actual simulation runs with one
opening choice imposed, then default policy. Do not present as predictions
guaranteed to happen with humans. Show participant only initial visible
information and 3–5 compact legitimate options, not policy valuations
or future data. Give same site and common actions to each architecture.
For this demonstration one national project slot is available; routine
military plans and all other actors automatic. Present ongoing work clearly.
An individual option is affordable given initial state, not a promise that
all are jointly affordable. For free-form choices beyond archived outcomes,
run a new trial or treat as reasoning exercise, never invent results.
See CASE_GUIDE.md for real initial sample and actual branches.

For V give the person six blank portfolio boxes and list of 12 design names
covering supply, routes, reserves, recipes, arms and works. Allow any six
unknowns. Ask which two would be hedges. Then show archived preset portfolio
as a **separate scenario** (not claim participant's deck generated it);
if testing their own deck exactly, manually implement choice and replay.
No portfolio task in G/C. For C give three offers with same prices and
effects as V. Ask why they would hold/pass. In all variants give same
research catalogue and direct actions. Never force a specialist choice.
After choose, show R3 and R6 trajectory and verify what happened.
A conceptual choice absent from scripted dataset is still a valid response.
Ask why and what would change it; don't judge from unavailable outcome.

## Pass 3: changed circumstances
Same problem, independent possible intervention. Your fuel link becomes
unreliable; or an industrial site is damaged; or a food supplier no longer
has surplus. Show only current state and actual route conditions, no
fictional instantaneous resource grant. Ask what the player does next:
repair, develop domestic resource, substitute inputs, use stored supply,
negotiate, attack/defend, delay? V: present three exchange candidates
if at a window, ask which they remove (or none); C: reveal new offers,
ask retain or pass; G: choose research or physical response.
Explicitly acknowledge a full route cut stops terminal benefits. Need
delivered replacement supply, not just theoretical capacity. Record
whether players revise a plan intelligently rather than panic or repeat
card use. Distinguish planned pivot from reactive opportunity.

## Pass 4: short live games
After comprehension is acceptable, run 4-player matched starts with each
architecture homogeneous (mixed mode games useful for balance but teach
one rule set first), then 6 players. Rotate physical seats and player skill,
hold crisis and standing conditions constant. Aim 20–30 min slice, then a
full ~two-hour target session once base pacing is ready. Include a no-card or
open comparator if enough participants. Avoid using the severe combined
asymmetry as default; data shows lockout. Do not enforce strategic roles.
Collect real decisions, trade agreements, reasons for war/neutrality,
time per simultaneous planning phase and interruptions. Ask opponents to
identify each nation's strategy and possible counter. Replay same nation
with different goal or different nation with same architecture.

## Data sheet and provisional decision criteria
Case ID, player anonymous ID, experience group, order, nation, architecture,
reading time, decision time, 5 common accuracy items, 2 variant items,
critical misconception count, clarification count, chosen option,
stated alternative, why, forecast accuracy, meaningful opportunity cost,
opponent response, retain, exchange, plan divergence, ratings, free text.
Do not assign an "agency score" from a choice's standing; separate fun,
explanation, feasibility and downstream effect.
- First exploratory target: at least 80% correct common teach-back without
  coaching and no recurring fatal misconception (cards gate routine actions,
  temporary = permanent, research = free construction).
- Median architecture explanation <=2–3 min and no recurrent planning-time
  penalty after familiarization. These are pre-declared design targets,
  not proof from tiny sample or standards for a finished tutorial.
- At least two plausible plans explained in each nation case, and participants
  identify a real downside or counter for each, not just bonus hunting.
- V earns overhead only if players articulate portfolio-specific intent,
  make meaningful keep/swap or hedge decisions, and prefer that form of
  strategic control; compare C with the same 3-offer density.
- C succeeds if opportunities prompt real reflection without helplessness;
  if people repeatedly wait for cards despite ordinary/research options,
  redesign access/teaching before changing costs.
- G succeeds if intentional investment leads to distinct plans and
  visible reactions; if universally solved paths, address economic
  alternatives before adding arbitrary randomness.
- Reject nation profiles with persistent noncompetitive starts despite
  legal recovery. More diversity in scores is not inherently success.
Use descriptive stats and participant explanations, not significance claims
from 6–12 humans. Ask people to consider repeated games rather than one
lucky fixture. Holdout with a new layout and changed resource prices.
