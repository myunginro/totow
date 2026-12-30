# Twilight of the Old World V6 — development system options for playtest
**Provisional, not production rules.** G (Engineering Knowledge), V (Specialist Portfolio),
C (Specialist Opportunities). All use the same economic and military base.
Open commissioning and no-specialist development remain controls, not proposed
rules for the first human test. Constants below are prototype tuning, not final prices.

## What the player is trying to do
Become a powerful, sustainable nation among other self-interested nations.
Industrial output, supported forces, secure territory and trading access matter;
stockpiling or playing more specialist cards does not score by itself.
Nation starts differ in geography, infrastructure and possible inherited knowledge.
No nation is assigned a mandatory economic or military class.

## Common language — four different things
- **Ordinary order:** expand extraction, build a standard plant, repair,
  improve a link, construct storage, trade, settle land, issue military orders.
  Always available where legal and affordable. No draw required.
- **Design:** reusable engineering instructions. A known design permanently
  permits its project wherever ownership, site, capacity and other conditions
  allow. Knowledge does not grant a factory, unit, stock or discount stack.
- **Temporary offer:** access to a contractor who can deliver one specified
  specialist project at a premium. Not free; does not teach the design.
- **Physical asset/project:** a paid local change to the map or plant recipe.
  Once completed it stays even if the offer disappears. It can be damaged,
  shut down, captured or repaired. A finished project does not automatically
  teach its builder or captor its national design.

## The same turn in all three
1. **Read the checkpoint.** Existing extraction, trade routes, production,
   reserve flows and maintenance resolve from the existing world. Reveal
   usable work capacity by sector, budget, shortages, readiness, active
   projects and local needs. Establish common simultaneous snapshot.
2. **Plan privately.** Fund continuing jobs and choose new investment,
   research, logistics and military activity from the SAME ledgers. Standard
   work and military orders remain available. Check location and supply.
   Show first installment, total work, cash now, expected paid phases and
   conditions on delivery. Cash/stock credits reserved only once. No extra
   specialist currency or card-action allowance.
3. **Lock.** One plan per nation. No first-come market or card reaction.
   Ordinary moves, mobilization, attack, defense, negotiation remain
   independent of card lifecycle. Final eligibility and capacity checked.
4. **Resolve.** Work and cash are spent; jobs may pause without funding,
   or fail if their site becomes ineligible. Existing rules determine
   territorial transfer, damage, mobilization and supply. Completion and
   newly learned designs visible at next checkpoint; no recursion.
5. **Review.** Compare predicted vs realized effects and show why output changed.
   A blocked shipment or outage is not an invisible nerf of a card.

### Shared numbers (test constants)
- One underlying capacity ledger, partially sector-affine/flexible; conversion
  costs and finite procurement. National investment slots inherited from reference.
- Research costs 2.4 work over two funded phases, .7 cash up front; one active
  research at a time, starts on odd phases in original tested baseline
  (compare every phase with same one-job limit). Existing capital must be active;
  capital loss research fallback remains an unresolved design problem.
- Specialist contractor costs 1.12 times direct project work and 1.25 times
  direct project cash, subject to same eligible stock credits and capacity.
- Local specialist facility effects have upkeep (.10 cash per operating facility
  in lab, subject to conditions), two specialist installations per site.
  Facilities take 2–3 funded phases, depend on actual prerequisites; combined
  anchor and specialist projects are one paid work package, not two timers.
- No specialist-only scoring, research points, or card mana. No requirement
  to use offers, even when all are affordable. No new resource generation.

### Project categories and real consequences
| Project | What changes | Constraint / counter |
|---|---|---|
| Deep extraction | Marginal usable oil | Geological deposit, access, sabotage, market need |
| Irrigation / ore beneficiation | Food / ore yield | Deposit, local use, distribution, upkeep |
| Rail or port freight terminal | Actual capacity on adjacent routes | Saturation, supply, cut routes; port needs coast & sea edge |
| Reserve depot | Store more actual raw and manufactured supply | Pay for reserves first; cannot release what was never stored |
| Assembly line / precision workshop / dry dock | Lower paid work per appropriate equipment unit | Powered plant, real demand, local supply, coastal dry dock |
| Precision / bioprocess / other recipes | Substitute industrial inputs | New raw dependencies, retrofit time and cost |
| Bulk works (oilfield, rail, agricultural etc.) | Greater scope of ordinary development | Same territory, materials and work; not automatic superior choice |

Retain broad categories; consolidate redundant bulk/specialist names in UI
by project rather than by card. Catalogue of 22 lab designs is not a shipping
target. Obsolete bureau/institute excluded here.

## A. G — Engineering Knowledge
**Promise:** I decide what my nation knows; I build around it.

Opening: all share basic standard actions and initial recipes; optional
inherited design identifies expertise, not faction-exclusive action.
Research screen groups unlearned projects by constraint solved, not by
tier or rarity. Choose any design from legal research catalogue.
Spend cash and commit finite work over two funded phases. At completion it
joins a permanent library, accessible in site-based build menu. Actual
construction is separate, optional and paid. No offers, no deck, no redraw.
A known design may be used for further projects; no need to reacquire it.
The rule prototype may reserve one active research slot. Start at next
legal planning window. Test removing odd-only window without adding a slot.

Example: industrial importer with too little oil may research precision
engineering and retrofit plants; or use existing heavy process and reserve
work for military security. Exporter may study bulk oilfields, but if market
routes are saturated it might instead acquire rail engineering. An opponent
can observe finished changes, contest routes, threaten supply and adapt
composition. A destroyed precision factory does not erase national precision knowledge.

UI: site project menu shows basic and known designs, grey optional learn
button with separate research cost and delivery preview. Research panel
shows one running project and estimated delivery. No hand icons.
Risk: sterile tech tree, mechanically obvious payback, startup wait.
Retain directed path and compare narrower catalogue before adding branches.

## B. V — Specialist Portfolio
**Promise:** I decide which kinds of contractors my nation cultivates, then
adapt to which opportunities become available.

Opening: choose six different *unknown* designs from a publicly inspectable
catalogue. In tutorial, suggest four toward a goal and two hedges, but no
hard family quota. (Simulation proxy favors selected families; manual six
choice is human-test specification, not validated by bot.) The portfolio is
a list of contractor relationships, not a bag of physical assets. Three
offers are exposed per planning checkpoint from a circulating set, with
context weighting and no duplicate within hand. An offer authorizes one
project start at the premium; once funded, job survives offer expiry.
Do not roll again after seeing other plans. Pass freely. After committing,
retain one unused offer into the next phase; it occupies one of the three
slots and cannot be deliberately held twice consecutively. Unretained
offers return to cycle, not permanent destruction. Already seen designs
do not recur within remaining cycle except a held design; refresh cycle
when needed. No new offer arrives mid-plan.

Every third phase after opening (4,7,10...), choose at most one replacement
from three displayed outside designs or keep current six. Replacement is
not a purchase or research; no free construction. Preserve pending projects.
A learned design retires from portfolio and becomes always available; refill
vacant capacity from unknowns before next draw, with a visible choice in
the human version. If fewer unknown designs remain, portfolio shrinks.
Directed permanent research remains identical to G even for absent cards.

Example: fuel exporter cultivates extraction, rail and storage contractors,
draws rail plus two optional paths, retains terminal while improving line.
Later rival occupies key corridor: swap toward reserve or alternative process
instead of chasing the same export objective. Could deliberately build an
industrial importer around bioprocess, modular processes and arms manufacture.
Enemy sees the resulting infrastructure and dependencies, not private hand.
An unused card cannot be sold for cash or used as military orders.
Risk: drafting busywork, initial catalog burden, back-to-back cycling,
opportunity gate during crisis. Test stable portfolio vs periodic exchange.
Never add cards to deck as reward merely for spending real resources.

## C. Contextual Specialist Opportunities
**Promise:** I respond to a small set of temporary engineering opportunities,
without maintaining a deck.

Opening and each checkpoint: expose three distinct unknown designs from
whole catalogue (context-weighted by visible local problems; no hidden
enemy orders). One previously retained unused card may occupy one of three
slots; draw two others. A held offer cannot be deliberately retained twice
in succession. No deck list, draft window or replacement decision.
Use one contractor offer for one legal paid project; no permanent unlock.
Allow multiple different offers if the shared national project and capacity
limits permit. Unused offers expire; can reappear later by chance. No refund,
no obligation to use. Directed research exactly as G, including designs
not currently offered; learned designs leave temporary pool. No ordinary
discount cards in first tutorial. If fewer than three unlearned designs,
show fewer. Only hard impossible eligibility should be clearly marked,
not promise every offer will be useful.

Example: agrarian exporter draws bioprocess, irrigation and depot.
Already ample food and exposed fuel supply may make bioprocess much more
interesting than growing another farm. Hold depot for anticipated disruption
or let it expire and see three new paths. Later a maritime opportunity is
interesting if access exists, otherwise use ordinary work or research.
Risk: random path feels arbitrary, weak strategic ownership, selection
algorithm overly helpful or opaque. Compare flat draw and family-diverse
context weighting. Do not promise a guaranteed good draw.

## Nation asymmetry and multiplayer
| Starting condition | Distinct actual situation | Viable choices | Counterplay |
|---|---|---|---|
| Fuel exporter | Oil-rich deposits, moderate factories | Extract/export, secure trade route, domestically convert oil, diversify | Cut or contest route, substitute inputs, competition for oil fields |
| Agrarian exporter | Food-rich, lower industry | Sell food, bioprocess, reserves, opportunistic industrialization | Rival reduces dependence; seize productive land; disrupt distribution |
| Industrial importer | More plants; little oil | Precision/heavy/bio retrofit, negotiated access, route protection, selective resource expansion | Cut imports, deny ore/food substitute, exploit retrofit delay |
| Transport hub | Better effective connections | Improve bottleneck, commerce, reserve redistribution, selective expansion | Bypass/cut corridor, deny supplier/customer, overextend |
The same condition can support defense, aggressive expansion or development.
No intrinsic score multiplier, random order refusal or exclusive military action.
Early knowledge may reflect estates and institutional history but not a
separate tech currency. Political alignment/will should follow actual welfare,
losses, provision and organizational commitments; currently not mature enough
to claim tested faction-specific institutional mechanics.
Trade is delivered surplus, not magic income. Simple nonhostile exchange in
lab; later rights and negotiated contracts tested independently. Doctrine
and equipment demand change project value through fuel and maintenance.
War damages real assets; reserve policies are useful insurance but sacrifice
current capacity. National Standing and Final Crisis are shared; no victory
category added for science, deck or trade alone.

## Player-facing requirements (proposals, not all coded)
Each offer: name, action ("retrofit plant" or "build terminal"), location
requirements, real price, expected measurable effect and limiting dependency.
Display **permanent knowledge**, **temporary access**, **physical built asset**
with distinct headings/status, never only color. State whether project can
be started now and why. Show work now vs remaining separately. Mark
forecast uncertainty; no promised production if network blocked.
On jobs show progress and continuation/paused/captured status. On national
map show visible completed assets and uncertainty about private intentions.
Research and ordinary order always accessible from project screen.
Prefer small decision groups (solve fuel / secure delivery / equip / reserve)
over 22-card wall. A change in icon count is not evidence of learnability.

## Shared failure and abuse cases
- No legal/affordable offers: normal play continues; no free catch-up grant.
- Offer used or expires during construction: job continues under paid schedule.
- Same project twice/site and same temporary offer twice in one phase: blocked
  by site and offer locks; distinct ordinary projects still constrained.
- Capital or project captured: ownership/condition recheck; no automatic
  cost refund or new knowledge. Provisional capital-loss fallback research.
- Technology acquired and drawn simultaneously: no second same-phase use;
  knowledge effective next snapshot, deduplicate pool before draw.
- Paused or damaged projects, upkeep, stock consumption, freight interruption:
  check with common ledger; never bypass through offer. Exact cancellation
  recovery and rehosting policy need explicit later test.
- End of crisis: show whether expected work completes before end, no score
  for merely queued jobs. No separate rewards for drawing cards.

## Decision gates before production
1. Can humans explain access vs physical output vs permanent knowledge?
2. Does a player choose portfolio composition for a reason other than raw strength?
3. Does an unexpected offer create a meaningful plan rather than a mandatory wait?
4. Do different starting conditions change actual decisions, not only ranks?
5. Can an opponent respond to a developed nation through real logistics/diplomacy?
6. Does overhead fit simultaneous planning in a two-hour session?
No locked design yet. If V cannot answer 2 and 6 better than C, simplify or cut V;
if C's uncertain access frustrates players despite directed research, prefer G;
if G produces solved build sequences, enrich physical tradeoffs before
adding random gates. Open remains a benchmark against needless restriction.
