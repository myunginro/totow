# Envoys: a strategy UX review

Desk review of rulebook v4 and the Envoy draft. Nothing was played, prototyped or checked in code. Timings are guesses.

## 1. Verdict

The core is good: tap a rival, pick one of three, send. It is far faster than v4's offer screen and much easier to read than Terms. The wrapping is bad. A drawn card, a corps track, a value table, a leverage sum and a counter round are five things to learn around one choice.

It is half woven. Board-built bundles are woven. The corps track is bolted on. Against the Grievance ledger, it handles trading better but adds more system.

## 2. What deals become impossible

You cannot ask for the thing you want: that hill, 3 Fuel before your engines stall, or an embargo on the nation about to win. Three-way arrangements and "not this, that" also go. The capped Send covers gifts, not swaps.

The loss is worth it for speed only if the draw usually contains the obvious want. So guarantee it. Before sending, the proposer taps one **ask**: a theme, or on peace a territory. Bundle 1 is built around that. This is not a free offer menu.

## 3. The screen

One full-height sheet per rival, readable without scrolling:

```
 QOLLA  Renown 5                               0:58
 LEVERAGE   you +2  [War +1][Grievance +1]  them 0
 ------------------------------------------------
 LAND          get  Ash Hills (3 people) [map]
               give 3 Gold
 RESOURCES     get  2 Fuel    give 3 Grain
 COMMITMENTS   get  Oath, 3 rounds
               give passage
 ------------------------------------------------
 [ Send ]                              [ Close ]
```

- Show leverage as chips, each naming its cause. Never show the formula or point values.
- Show tilt as one bar per bundle: "favours you", "even", "favours them".
- Two lines a side at most. Land highlights on the map when tapped.
- Flag anything irreversible or restrictive: "Blocks your army 2's order."
- Four cards will not fit. Rank 1 should not add a fourth.
- The recipient's banner gets an envelope. No pop-up may interrupt painting a frontage.

**Information leaks.** "Get 2 Fuel" reveals that they hold Fuel. A route-share chip reveals their income. Ledgers are meant to be hidden. Either accept that Envoys scout, or build goods lines from public facts, such as developments you can see.

**Fishing.** Fix the draw per pair per round, from the start-of-round board. Closing and reopening must show the same three. Looking is free; you pay on sending.

## 4. Timing

**Reject the simultaneous match.** With separate draws, the two sides will almost never hold identical bundles. With one shared set, a tilt toward the proposer has no meaning. It also makes both players compose blind on a clock.

**Propose-and-counter works if the offer leaves at once.** It cannot be a hidden order revealed at step 4, or each leg costs a round. A three-leg deal would then take three of about 13 rounds.

One Plan, at most three touches:

1. Send, closing at 0:45 remaining.
2. Accept, refuse or counter, closing at 0:20.
3. Accept or refuse the counter, until Plan ends.

In Ready mode, an incoming offer un-readies its target for 15 seconds. Accepted goods are reserved at once, signed at step 4 and delivered at step 6. Commitments start next round, because current orders were written without them. Peace still cancels this round's battles.

If both players open the same pair, the first sheet wins and the second card is refunded. Eight players can send one nation seven envelopes. Queue them by deadline.

**The draw breaks this.** In an 8-card deck drawing 5, a given card shows up 62.5% of the time. At 15 cards it is 33%. Peace cannot wait on a shuffle. Keep the Envoy docked beside the hand, not in the deck.

## 5. Leverage and value: what breaks

- **War score is counted twice or contradicts itself.** Land is allowed "up to war score", then also netted against a value table. At 7 against 2, leverage is 2.5 and the tilt about 5. A 3-person territory is worth 7. The winner pays to take land they are standing on. For peace, use v4's war score price list as a budget, with no value table.
- **Rounding** of the halved score is unstated.
- **Pariah stacks.** Low Renown gives −1, and every rival also gains the +1 Grievance.
- **The route test is a cliff.** With one route, 100% runs through one partner.
- **Missing:** military threat at the border, need, and Honours, which v4 scores.
- **Flat goods values** ignore hunger. 1 Grain is not 1 Gold when armies starve.
- **Collusion.** A friend accepts a lopsided bundle. The draw limits the shape, not the intent. Show every accepted deal to the table.
- **Staged wars.** Friends trade battles for leverage, Renown and Conquest. An Oath or deal in the last 4 rounds should void war spoils.

**Snowball.** The winner of a war gets better bundles, which is correct. Peacetime leverage barely scales with size, which is good. But a leader with spare Chancery slots and Gold gets the corps first.

## 6. Corps and cards

A Chancery development is a poor home. The pool offers 2 random developments plus an anchor, so access is luck. Six of the 18 nations have neither Crown nor Merchants, so that route is uneven too. Rank 3's "nudge one line" brings back steppers and legality checks, the clutter being removed.

Cut ranks. Make the corps one Rider, the **Chancery**: one reroll per negotiation.

## 7. CPU players

Yes, and more easily than with v4's free offers. A CPU scores three options and compares each with refusing. It can generate its counter instantly.

It needs need-weighted values, not the flat table, or humans will farm it. It must refuse deals that hand a leader the target score. Its army planner must treat commitments as hard limits. It should answer within a few seconds and open at most one negotiation a round. The risk is predictability: show a reason on refusal, such as "we need our Grain".

## 8. My version

1. Each nation has one **Envoy**, docked beside the hand. It costs 1 Energy, paid on sending. One send a round.
2. Tap a rival and choose an ask: Resources, Land or Commitments. See three bundles; the first honours the ask.
3. The draw is fixed per pair per round. Looking is free.
4. Leverage is chips: war lead, Grievance, trade dependence, low Renown. It only shifts the tilt bar.
5. The recipient sees your bundle above their own three. They accept, refuse, or send one of theirs.
6. A counter is final. It costs no Energy.
7. Locks: 0:45 to send, 0:20 to counter. Goods are reserved on acceptance.
8. **Peace:** either side opens it without the Envoy or Energy. War score is a budget at v4 prices. Bundles never exceed it. A level war offers white peace.
9. Land moves only in peace. Outside war, bundles hold goods and commitments.
10. A **Chancery** Rider grants one reroll. There are no ranks.
11. Breaking a commitment gives a Grievance and costs 2 Renown.
12. Send stays, capped, for gifts.

**Test first:** can a new player answer an offer in under 15 seconds and say why it tilted?

## Five-line verdict

1. Worth prototyping: pick-one-of-three beats v4's offer screen and Terms on a clock.
2. Drop the simultaneous match; propose-and-counter within one Plan is the only workable timing.
3. Take the Envoy out of the deck, and keep peace free of draw and Energy.
4. Cut corps ranks and the peace value table; war score is already the price.
5. CPUs can play it; hidden-information leaks and accept-my-friend collusion remain open.
