# TOTOW V6 blind player-style case study
You are a competitive strategy-game player, not a designer trying to prove
a mechanic. Develop a sustainable and competitive industrial nation among
three rivals. Seek meaningful alternatives; avoid building something merely
because it is available. Be willing to skip, invest in military readiness,
trade, secure territory, or pursue research. Make an intentional plan then
revise it on observed evidence. Do not optimize for number of cards used.

All options share the same economy: food, ore and oil deposits, physical
extraction, regional freight and commercial trade, actual powered industry,
finite work and cash, reserves and equipment, direct military operations.
Standing is provisional and reflects operating capability, territory and
some accomplishments. A higher number is not the only goal, but try to
win. War and politics matter: trade may fail, assets may be damaged, and
neighbors compete. No dedicated specialist currency or reward for cards.
A plant must actually have inputs and route access; more nominal capacity
can be wasted. Food also supports population/army. Paid equipment and
maintenance support readiness. Installed projects can be damaged/captured.
Physical effects persist even if the contractor offer expires.

Ordinary projects: always possible when requirements/affordability permit.
Known designs: reusable permanent engineering capability, not physical assets;
research costs 2.4 work over 2 funded phases + .7 cash, 1 active research job,
start any phase if eligible. Knowledge appears after completion; actual
construction is separately paid. Research of unknown designs is directed.
Temporary contractor: one paid project start per offer, +12% work/+25% cash,
does not teach national knowledge. Funded projects persist after offer expires.
Existing jobs automatically fund first if possible; otherwise pause/lose
if site invalid. All military movement and remaining production use
heuristic policies, as do all opponents; you only choose ONE national
project/order/research or pass on controlled rounds. This is a planning
slice, not full human control. Some rounds automatically resolve; don't
attribute auto orders to your choices. Choices are filtered from actual
legal menu, two representative sites per action identity (not all sites).

Architecture G: no temporary access. Direct R&D and known designs.
V: choose six distinct unknown designs before opening draw. Three offers
from your portfolio each phase, contextual circulation. Can hold one
unused uncarried offer for one additional phase; it occupies one of 3
slots and cannot be held twice consecutively. Every third phase after
opening, optional one swap from 3 sampled outside designs before draw.
Learned design retires and refill. On uncontrolled phases refill/retention
auto, swaps deliberately omitted. You choose portfolio and swap where
prompted, not the engine's preferred deck. No forced family quota.
C: three fresh offers from entire unknown catalogue, contextual draw, one
optional hold same as V, no deck management or exchange. Direct R&D remains.

Recipes (food, oil, ore per powered output):
standard (0,.68,.90); heavy (0,.30,1.25); motor (0,1.05,.46);
agro (1.15,.35,.22); precision (.15,.12,1.20);
modular (.15,.92,.24); bioprocess (1.4,.12,.26).
Specialist project detail on design and actual menu. Extraction depends on
geology; route improvement depends on usable physical linkage and demand;
depots only protect stored real goods; equipment workshops reduce paid work
per equipment, not give free output. No same-phase recursive benefit.

## How to play
Use ONLY the printed live snapshot/current request.json from your own assigned
directory. Do not read case.py source, other agents' decisions, prior research
results, outcome before it appears, or future data. Never inspect hidden
state or modify simulator. You may consult this brief and current full
request JSON. The menu is unranked; columns ID | kind | item | site |
design | cost / first installment / cash / paid phases | TEMP.
Cash and wallet are remaining after automatic prior commitments; sector
flexibility, stock credits and costs already considered. Site table is
public own physical state; for full stock, recipes, facility details, inspect
current request only. Public rivals give standing and territories, not plans.
Trade figures are cumulative, not binding forecasts.

Run from repo/prototypes/v6_agentcases:
    python case.py CASE MODE YOUR_DIRECTORY
Then reply to each request using:
    python case.py CASE MODE YOUR_DIRECTORY --reply 'JSON'
Each response advances deterministically to next request or final outcome.
For order: {"order":integer or null,"hold":integer design id or null,
"why":"<=40 words explaining immediate and longer goal",
"alternative":"<=15 words on foregone action",
"prediction":"<=15 words expected consequence or risk",
"friction":"none or specific rule/decision obstacle"}
For portfolio: {"add":[six or requested number distinct design ids],
"why":"<=60 words describing strategy and hedge"}
For swap: {"out":old id or null,"in":new id or null,
"why":"<=30 words"}.
Do not choose a hold on a played offer or previously carried. Hold is a
design ID, not menu ID. An invalid answer is rejected without state change.
If execution error unrelated to your input, stop and message parent with
exact error; never edit code. If a planned choice is not realized, record
it as structural/implementation uncertainty, don't replan retroactively.
Final report: 1) actual strategic intent and portfolio reason, 2) how
choices diverged from plan and why, 3) what was genuinely interesting
or not, 4) where an architecture blocked or enabled strategic response
vs an ordinary action, 5) two structural risks with exact stage example,
counterargument and proposed test. Separate pricing/balance from
structural defects. List untested claims and observed interface concerns.
No need for lengthy prose. Do not claim to be a human.
