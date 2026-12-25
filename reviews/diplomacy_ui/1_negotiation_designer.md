# Diplomacy review 1: the negotiation designer

Lens: Diplomacy, Twilight Imperium, Cosmic Encounter, A Game of Thrones: The Board Game. I ask one question. Does the table bargain, bluff and stab, or does it fill in forms?

## Verdict

Right now it fills in forms. The core rule is right: what is on the screen binds, and everything else is your word. But the screen is a spreadsheet, betrayal carries four penalties, and spying is a four-tab console. In a 2-minute simultaneous Plan, nobody will build a deal on that screen. Cut hard. Keep binding terms that settle now, one treaty card that can be broken, and one spy verb.

## 1. The offer screen is a customs form

The screenshot shows ten steppers, two land buttons and four treaty toggles. Every field starts at zero. Most real deals have one or two terms: "3 Gold for your Grain", or "a pact and I stay off your border". The screen makes you scan twenty controls to enter two numbers.

"No treaty" as a selected toggle is a tell. The screen assumes a treaty is the main event and goods are extras. In practice goods are the common deal and treaties the rare one.

Cosmic Encounter deals are one sentence and a timer. Twilight Imperium trades are goods plus a promissory note. Keep the deal object that small.

Build the offer as a sentence. Start empty, with two columns: "I give" and "I want". Each has one "Add" button that opens a short list: a good, Gold, a territory, a treaty. The offer then reads back in plain words, like a letter. The opponent reads one line, not a grid.

## 2. Payments over time should not be enforced

Multi-round payments held in escrow are the most over-built piece. They remove the best moment in Diplomacy and Game of Thrones: "I paid you last round. Will you pay me this round?"

A binding deal should settle now. Goods and land move when it is accepted. Anything later is a spoken promise. That one cut removes escrow, the held-payments ledger lines and most Surety use cases. It also creates trust as a playable resource, which is the whole genre.

## 3. Betrayal is over-priced and over-explained

Breaking your word now costs 3 Renown, a Grievance, a Broken Seal Issue and any Surety. Add Pariah at Renown 2, and the Merchants and Crown hates. That is six consequences for one act. Nobody can hold that sum in their head mid-Plan, so nobody will stab with intent. They will stab by accident or not at all.

The last politics pass added Surety because betrayal was too cheap. The fix overshot. Pick one legible price.

- **Keep:** −3 Renown and a Grievance for the victim. Both are public and both feed other systems.
- **Keep the Crown's hate** of broken word. It is already there and costs no new rule.
- **Cut Surety.** If you want a bond, cede a territory now and promise to cede it back. That is a hostage province, which suits the setting better anyway.
- **Cut Broken Seal.** It is a third penalty, and the Crown's Grievance Issue already covers "trouble at home".
- **Cut Pariah.** Players already refuse to deal with a known liar. A lockout rule replaces judgement with a switch.

## 4. Four treaties is two too many

Trade Pact, Non-Aggression Pact, Defensive Alliance and joint Embargo each need their own card text, prerequisites and break rules. Embargo also exists as a law and a peace term. The Alliance needs a Trade Pact first.

Merge to two cards.

- **Pact** (set a length of 3 to 6 rounds). No attacks between you. Your routes to each other pay +1 Gold at each end. Played, it draws a card. Kept to term: +1 Renown.
- **Alliance** (no term). Includes the Pact. Shared sight and passage. Played, it sends 3 Works or calls your ally to your war.

Embargo stays a law and a peace term only. A joint embargo is just two players each passing the law, which they can promise out loud.

Make all treaties public. Secret treaties need Dossier rules to reveal them and a second visibility state on every card. Secrecy already lives in spoken promises, and that is where it belongs.

## 5. Intrigue: one card, one number

The intrigue screen shows four operations, each with three probabilities and its own disabled Run button. Every button says "You need an agent there". The first thing a player learns is that nothing here works yet.

Agents force a two-step: spend 1 Energy to place, then 1 Energy to act. At a 3-Energy budget over 12 rounds, that is a heavy tax. The 0-of-3 cap and "the target knows how many, not whose" add bookkeeping for little play.

From my lens, intrigue matters for one reason: it is how you catch a liar. Dossier's view of who a rival sent offers to is the best piece here. Keep it at the centre.

- **Cut agents.** Odds come from public numbers: your base, +1 per trade route into the target, against its Security.
- **One verb: Spy.** Spymaster (1 Energy) picks a target and one of two effects. **Look** is the Dossier. **Strike** hits a territory you click on the map: wreck its development and loot half its cost, or add Disorder if it has none.
- **Cut Steal as its own operation.** Strike's loot covers it, and the goods picker goes with it.
- **One odds number.** "62% success. Otherwise exposed." Quiet failure doubles the reading for a mild middle outcome.
- **Cut Watch's hidden Security.** It makes the shown odds lie, which breaks "contests show the odds". Instead, Spymaster played at home is **Guard**: +2 Security this round, visible after Reveal. Now spying is a simultaneous guess, like Diplomacy's support-cut.
- **Cut Sweep.** Without agents it has nothing to expel.

Exposure stays: −2 Renown, and the target gains a Grievance.

## 6. Renown and Grievance tables

Renown has eight earn and lose rows. Battle wins should not earn it: Renown is your word, not your army. Losing a capital is punishment enough.

Renown, trimmed: +1 for a treaty kept to term, +1 for paying arrears, +2 for closing a Rift. −3 for breaking your word, −2 for war without cause or an exposed spy.

Grievance sources, trimmed: you were attacked, betrayed, or spied on. Cut the border-dispute source and the "no cession after a spy Grievance" sub-rule.

## 7. Reading the panel in 2 minutes

Seven rivals, 120 seconds. A player reads at most two offers and sends one. The panel must put incoming offers first. Each is one line with Accept, Refuse and Counter. Counter opens the same builder, prefilled and mirrored.

"Declare war" is the largest, reddest control and sits above "Make an offer". That inverts priority and invites misclicks. Move it to the foot of the panel. Show the cause, or its absence, beside it.

Digital play loses the table's voice. Give every offer a free-text line under the binding terms: "Also: I will not march on Velm." It is visibly unenforced. This is the genre's split between paper and word, made physical. CPUs ignore it, which is honest.

## The simplified system

**Rules**

- An offer is "I give" and "I want", any mix of Gold, one good, a territory, Pact, Alliance or peace. Everything settles at acceptance. Nothing is held by the game.
- Offers can be accepted during Plan and expire at Reveal. One counter is allowed, as in peace now.
- Two treaty cards, Pact and Alliance, always public. Breaking one: −3 Renown, the victim gains a Grievance.
- Spymaster: Look or Strike at a rival, one shown percentage, failure is exposure. Or Guard at home.
- Renown and Grievance sources as trimmed above.

**Cut:** Surety, escrow, multi-round payments, Broken Seal, Pariah, joint Embargo treaty, Trade Pact and Non-Aggression Pact as separate cards, secret treaties, agents, agent caps, Steal, Watch, Sweep, quiet failure, battle and capital Renown, border-dispute Grievances.

**Merged:** Trade Pact and Non-Aggression into Pact. Sabotage, Incite and Steal into Strike. Watch into Guard.

**Stays:** the binding-screen rule, live acceptance, peace and war score, Renown and Grievance as the price of a lie, Dossier, old kingdoms.

**Screen sketch**

```
LORDS OF SIREPIS            Renown 5 · Pact (3 rounds left)
------------------------------------------------------------
INCOMING
  "3 Grain for 2 Gold."      [Accept] [Refuse] [Counter]

YOUR LETTER
  I give:  2 Gold  [x]     [+ Add]
  I want:  Pact, 4 rounds  [+ Add]
  Note (not binding): ____________________
                                   [Send]

SPY   Look 62% · Strike: click a territory · [Guard home]
------------------------------------------------------------
Declare war   (no cause: −2 Renown, they gain a Grievance)
```

War sits on one line at the bottom, in quiet red.
