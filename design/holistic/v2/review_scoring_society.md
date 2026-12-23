# Cross-review: scoring, society and politics

I read the other seven v2 proposals and the reviews of round_engine, economy and cards. Where the other side is better, I concede it.

## Hot spots

**1. Tie ladder: settled.** round_engine, economy and cards all signed my ladder. I adopt round_engine's text from its §B as canon, including shared firsts. Two clarifications:
- **Awards still split ties**, as in v1. An award pays positions; it is not one exclusive thing.
- **Coast Primacy and other end-game counts** have no incumbent. They start at step 2, using the round-18 Standing.

**2. Land claims.** Growth's split wins; this is not my domain. Two notes:
- A minority holding's Lean must use my tug-of-war, so the sign-off text is in the Other conflicts section.
- **"No nation power touches the ladder" (nations): agreed.**

**3. Step order.** I accept round_engine's canonical list. My rules fit it: the push sum is in 3b, and Patron and then the annex check are in 3c. The market clears at one price (economy). This does not affect my domain.

**4. War: concede to military, with two fixes.**

*Occupation and Cede.* Land changes hands only by Cede, so the Conquest Ledger becomes:
> *Conquest: +2 per region ceded to you and held 3 rounds (cap 6 VP, × 6/seats); +2 per Honours term (max 2); +1 per Rift closed outside your own land. Occupations score nothing.*
- A ceded region costs 4 war score, so it is rarer than a v1 capture. Paying 2 VP per region keeps the war plan's Ledger near 7 rather than 4.

*Mutual attacks.* round_engine's rewording is right, because the ultimatum makes declarations the act that counts:
> *Mutual declarations in one round: neither side is unprovoked, and both count as having declared war.*

*Loyalty on occupied land.* Military did not cover it:
> *Occupied regions skip the loyalty ladder and cannot defect. A ceded region arrives Restless, with no Lean.*

*Balance and the ultimatum.* Censure lasts 3 rounds. A war declared under Balance must not lapse halfway through:
> *A war declared under Balance keeps that casus belli after Censure ends.*

**5. Intel: no edge, agreed.** Two things touch me:
- **Censure's "operations 1 easier"** still fits arcane's deterministic formula: difficulty −1.
- **Dossier hand-reveal** shows the target's Diet Gifts in hand. That is fine.

**6. 4th Energy: accept round_engine's merge.** The Caretaker becomes available from **Diet 9**.
- With initiative gone, the effective round-10 floor is the cheapest catch-up.
- The Minister keeps its power, plus 3–6 rounds of earlier Energy. That is still a real choice.
- Cards conceded Diet 12, but the referee's middle ground is better for trailing seats.
- Fallback: Diet 12 only, if more than 90% of nations have 4 Energy by round 10.

> *4th Energy: your first Minister (from Diet 6; Early Minister for 2 Renown at Support 4). From Diet 9, a nation with no Minister may name its highest-Support estate Caretaker: 4th Energy, no power.*

**7. Concert: kept as a vote.** I concede that Motions are deferred to an expansion. I keep the fallback of a cap of 3 free votes per side at 7–8 seats.

**8. Banking: concede Commerce, keep Grandeur live.**
- Economy is right: an Embargo in round 18 is free, cannot be answered, and is a dominant last move. Locking is the fix that needs no timing rule.
- Economy itself drops Grandeur banking, because Cede-only already protects builders.

> *Commerce: a route held 3 straight Ledgers locks its point (+1 neutral, +2 rival). Each partner locks once per game. Cap 7. Embargo and war stop future locking, not locked points.*

- **Coast Primacy accepted.** It replaces Landfall VP; ties use ladder step 2. Landfall is now Renown plus a find, shared on a same-round landing, which answers nations' worry about Tavaru.
- **The locked/at-risk bars** now show Commerce as solid once it locks.

**10. Gold credited when queued.** Not my domain. I am neutral, leaning toward round_engine's plan ledger.

## Other conflicts touching me

| Issue | Ruling I'd sign |
|---|---|
| **Minority holdings Lean to the majority holder** (growth) vs my one-Lean tug-of-war | *A minority holding has the majority holder as Lean at Influence 1, which adds +1 to the holder's push each round. It is not Pressure; the holder must Sway to add Pressure.* |
| **Route Claim uses "Influence pips in that polity"** (economy), but neutrals have relations, not pips | *Route Claim = Gold offered + 1 if relations 6+, + 2 if Patron.* |
| **Hanlin is Patron at relations 5** | Fine. It still loses a tie to an incumbent. |
| **Nations' offset "Novgara: contest its Ministers"** | Ministers are private, so nobody can contest them. Rewrite: *"Novgara: Sway against it; its estates can't help abroad."* |
| **Coronation** | Accept cards' "one extra estate comes forward". |
| **Petition wording under the ultimatum** | Clergy "start no war" becomes *"declare no war"*. Nobility's "gain 2 regions" counts Settle, Cede and annexation. |
| **Debt from overdraft** (economy, 0.2–1 per nation) | Same −1 VP rule. It raises Debts in the budget. |

## Timing flags in other domains
- **None found that reintroduce reactions or seat order.** Several rules are fixed step orders and are fine: Embargo before routes, Home Rift closing before armies arrive, the ally call answered in the Plan before the first crossing, and Black Chamber's "this round and next".
- **One watch item: Desk draws during Plan "can't be taken back"** (cards). This is private sequencing inside your own Plan, not act-before-you-see against rivals. Acceptable.

## VP budget re-check (4 seats, per nation)

| Source | v2 (mine) | Re-check | Driver |
|---|---|---|---|
| Conquest | 3.5 | 2.9 | Cede-only (−1.2); 2 VP per ceded region (+0.4); Rift +1 non-own (+0.2) |
| Commerce | 3.5 | 3.6 | banking (+0.3); cap 8→7 (−0.2) |
| Grandeur | 4.75 | 4.6 | 3rd wonder scores 1 |
| Discovery | 3.4 | 4.1 | Primacy +1.7, Landfall VP −1.0 |
| Ambition | 2.5 | 2.5 | — |
| Realm | 3.4 | 3.7 | great-power sheds +0.3 Dominion |
| Petitions / Awards / Intelligence | 3.5 / 4 / 0.75 | same | — |
| Debts | −0.3 | −0.5 | overdraft |
| **Total** | **29.3** | **≈29.1 per nation, ≈116 per table** | inside 112–118 |

- **Plan spread:** war about 27.5, explore about 30.5, trade and build about 29.
- **Watch the explore–war gap.** Two triggers:
  - If explore wins more than 1.10× its fair share, cut Primacy to +1 (growth's own fallback).
  - If war wins less than 0.9×, raise the Conquest cap to 8.
- **Instrumentation:** `vp_<source>_<plan>` is still required before any of this can be checked.
