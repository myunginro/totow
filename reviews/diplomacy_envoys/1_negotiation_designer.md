# Envoys review 1: the negotiation designer

Lens: Twilight Imperium, Diplomacy, Cosmic Encounter. This is a desk review: I read rulebook v4, the brief and the earlier diplomacy reviews. Nothing was played or simulated.

## 1. Verdict

It isn't bad. It's the first draft that fixes the real problem. Under a 2-minute clock, v4's offer screen died from the blank page: nobody can build and price a 4-line package while also painting frontages. Terms and the Grievance ledger fixed the vocabulary but left the blank page. "Which of these three?" takes ten seconds to answer.

It sits on top of the ledger rather than replacing it: Grievances become leverage, and forgiving one becomes a bundle line. Leverage reads the board, so that part is woven in. Two parts are bolted on: the corps as a separate rank track built by a new development, and "value points" as a hidden second economy players will have to reverse-engineer.

## 2. Generated versus free choice

These deals become impossible:
- **Tailored asks**, like "leave the Olt pass" or "let me keep this one Mine." This loss hurts.
- **Three-way deals** and **conditional deals**.
- **Exact quantities.**
- **Gifts and kingmaking.** This loss is good.

Talk plus Send cover most of it ("pick the Land bundle and I'll Send you 2 Grain"). Tailored asks are where the system feels like a vending machine. **Fix: the Ask.** Before the bundles are drawn, the opener names one item, and at least two bundles are built around it.

The deeper flaw is that the value table treats every item as a transfer with one price. Deals happen because two sides value things differently. An Oath matters to the side under threat and little to the side making the threat. A Charter matters to whoever sends the route. With one price for both sides, peacetime bundles that lean toward one side will just be refused. Price each item **per side**, so a bundle can lean toward the side with leverage and still be worth taking for the other.

## 3. Snowball

Yes, the leader gets the leverage, as "no leader brake" intends; everyone it hits gains a Grievance worth +1 against it. The corps is the right size because it changes choice, not amount. But rank 3's "nudge a line by one step" *is* a change to the numbers. Cut it.

## 4. Propose-and-counter or simultaneous match

**Simultaneous match is a coordination game, not a negotiation.** If each side draws its own bundles, they almost never match. If both share one draw, it's a guessing game about which bundle looks fair: nobody can bluff, and a miss teaches you nothing. Kill it.

**Propose-and-counter once** mirrors v4 peace, so players already know it. Its weakness is that the counter is final, which gives the second mover the power. That's acceptable if net leverage sets how far the deal leans *no matter who proposes*. Then proposing and countering only choose the **form** of value (land, Gold or commitments), and form is where the two sides' values differ.

**Timing:** one deal takes one Plan; the clock rules are in section 8. Bundles are drawn from the start-of-round board, as Plan is. Accepted goods are reserved so they can't also be spent, and signing in the Diplomacy step lets a peace cancel that round's battles.

## 5. Formula, table, exploits

**Leverage formula:** the Renown −1 duplicates Pariah; use a Renown gap instead. "More than half their route income" can't be checked on a phone; count routes instead. **Armies are missing**: in Diplomacy, leverage is units on the border. Cap net leverage at ±2 outside war. (Fixes in section 8.)

**Value table:** points have no price, so a wonder (2–3 points, +2 war score a round) is priced like a farm; set 1 point = 4. Price the Oath at 1 per round (max 4) and discount Writs by 1. Add the deals the map actually produces: settle a border dispute (2), lift a siege or blockade (2), return a merchant (2), spare developments (1 each). And say whether Honours is dead.

**Collusion.** A bundle only leans toward the side with leverage, so friends get even swaps, which is just trade. The danger is a staged war. Rule: a war in which no unit has been lost gives no war-score leverage. Land ceded in a bundle scores as Claimed land, never as Conquest.

**Envoy spam** (fishing for a lucky draw): hold noise to ±1; being one card in the deck limits the rest.

## 6. Card and deck fit

The Envoy as a Keep court card fits, but **peace must never need it**: losing a war because your Envoy is in the discard is a feel-bad, not a decision. Drop the rank track and the Chancery development. The name collides with the Chancery estate, and **card upgrades** already do this job. The corps should be your Envoy cards and their upgrades.

## 7. UX and AI

**Phone:** swipeable bundle cards, each with "you give" and "they give" icons and a 5-pip lean meter, never raw numbers. Counters appear under the proposal. One inbox with a timer ring per deal and "decline all": at 8 players you can face 7 deals at once.

**CPUs** play it well: score 3–4 options by the per-side table and their plan. Make them refuse barely-positive bundles, or humans will farm them.

## 8. My version

> **Envoy** (court card, Keep, 1 Energy). Name a rival you have no open negotiation with, and an Ask (one item) or none. *Peace needs no Envoy:* either side at war may open it for free.
>
> **The corps is your Envoys.**
> - Envoy (+) shows 4 bundles. Cheaper costs 0.
> - More Envoys, one per open negotiation, come from Crown, Merchants or Chancery rewards, the Market and the Dispatch.
> - *Plenipotentiary* (rare Dispatch card): reroll one draw.
>
> **Leverage**, from the board at the start of the round:
> - (war score − theirs) ÷ 2, rounded down. A war in which no unit has been lost gives none.
> - +1 for a Grievance you hold against them.
> - +1 if more of their routes cross or end in your land than yours in theirs.
> - +1 for more units within one move of the shared border.
> - +1 if your Renown is 3+ higher.
> - Net leverage is capped at ±2 outside war.
>
> **Bundles.**
> - Each side draws 3: Resources, Land and Commitments. Land appears in war only, and only for occupied territory.
> - Each bundle leans toward the side with net leverage by 2 × net, ±1.
> - Items are priced per side, and 1 point is worth 4.
> - An Ask appears in at least two bundles.
> - Bundles are shown as icons and a lean meter.
>
> **Resolution.**
> - The opener sends one bundle by 1:00.
> - The recipient accepts, declines, or counters with one of its own by 0:30.
> - The opener accepts or declines by lock.
> - An open deal carries over once, frozen, then lapses.
> - Declining is free. Accepted goods are reserved, and the deal signs in the Diplomacy step.
>
> **Commitments** (Oath, Charter, Banner, Writ) go on the ledger. Breaking one gives the victim a Grievance and costs you 2 Renown. An unpaid Writ becomes Debt Due instead. Land ceded in a bundle scores as Claimed land. Every peace includes a free 3-round mutual Oath. **Send** stays, capped, for side payments.

## Five-line verdict

1. Not bad: bundles cure the blank page that killed v4's offer screen, and they sit on top of the Grievance ledger rather than replacing it.
2. Keep propose-and-counter once, within one Plan; simultaneous match is a guessing game, so kill it.
3. Let net leverage set how far a deal leans and the bundle choice set its form; price items per side or no peacetime deal will be accepted.
4. Add the Ask, price points and wonders, add border armies to leverage, and give no leverage to a war in which no unit was lost.
5. Drop the rank track and the Chancery development: the corps is your Envoy cards and their upgrades, and peace never needs an Envoy.
