# Review 2: the intrigue designer

Lens: espionage and hidden information. My touchstones are Twilight Struggle coups, Civ VI spies, Crusader Kings schemes and Cold War games. My test is simple. Is a spy a few sharp bets against a person, or a form to fill in?

## Verdict in one line

The current intrigue panel is a form. It asks for five or six inputs before one roll, and the roll is mostly a loss. Cut it to one card, one target, one choice and one number. Let the defender bet back with the same card.

## What the screenshot shows

The intrigue screen asks, in order: place an agent, pick a good to steal, choose a territory, then pick one of four Run buttons. Every Run button is grey because there is no agent yet. So the first visit teaches the player that spying is a two-round chain they have not started.

The odds read "success 26%, quiet failure 37%, exposed 37%". The bad outcome is more likely than the good one. Four lines of near-identical odds give the player nothing to act on. Under a 2-minute simultaneous Plan, almost nobody will touch this.

The prior politics review fixed real holes, but each fix added a part. Each part is defensible. Together they are clunky.

## What is over-built

**Agents and the cap of 3.** Placing an agent is a whole Energy and a whole round spent on nothing visible. The cap, the hidden count and "not whose" are three rules for one idea: you have access to that court. The game already has a perfect access object. A trade route into a nation is a standing line with merchants walking through it. Merchants were the classic spies of the old world, from Venice to the Hansa. Make routes the cover. Cut agents.

**Four operations.** Dossier, Steal, Sabotage and Incite are really two intents. You want to look, or you want to hurt. Steal needs a good picker. Sabotage and Incite need a territory picker. Those pickers are where the clunkiness lives. "The deck is the state" offers a better way to hurt: put a card in their deck. Then the harm is felt as lost Energy, and no territory need be chosen.

**Three outcomes.** Quiet failure is a non-event that soaks up a third of the odds. It also softens the bet. A spy game is tense when failure has a face. Use one number: the chance of success. Failure means exposed.

**The security formula.** Court 2, territory 1, +1 army, +1 capital or 6+ people, +1 per agent, +1 per route. Nobody can do that sum in a timed Plan, and nobody needs to. With no territory targets, most terms vanish.

**Watch.** Hidden security that the odds do not show breaks the promise of shown odds. Players will read the number, lose, and feel cheated. Cut it.

**Sweep.** Expelling every agent is a clean-up verb against a system I am cutting. It goes too.

**The cession exception.** "A Grievance from an exposed agent allows war, but that war's peace can't include cession or Honours." That is a footnote rule nobody will remember. Cut it. If friends fake exposures to farm Grievances, they spent cards and Renown to do it.

## A timing flaw worth fixing

Offers are sent and accepted during Plan, and an accepted offer binds at once. Intrigue resolves afterwards, in Resolve step 3. So a Dossier that shows "which nations it sent offers to this round" reports old news. The deal is already signed. The most valuable thing a spy can see is a betrayal in progress. Make Read a standing effect for the next Plan. You then watch their offers arrive live, as they are sent. That is the one moment in the game where a spy changes what someone does.

## The defender's bet

Plan is simultaneous and secret. That is the best possible stage for a guessing game, and the current design wastes it. Twilight Struggle works because the coup and the defence are both cards, and you never quite know which is coming.

So the defender uses the same Spymaster card. Played at home, it is **Guard**: every operation against you this round fails and is exposed. Guard costs the same Energy as spying. You are spending a turn's attention on a hunch. If nobody came, you wasted it. If someone came, they are named before the whole table. That is one decision, and it is a read on people, not on a formula.

## What stays

- **Public exposure, plus a Grievance for the victim.** The social cost is the real cost. Keep the Renown loss too, but only one figure: −2.
- **Read sees secret treaties.** Secret treaties are the game's best hidden information. They need a way to leak. Read is that leak.
- **The Chancery's like and hate.** It ties spying to estates without new rules.
- **Embargo as a law.** It now also cuts the routes that give a rival cover. That is a clean, readable defence, and it falls out of systems already there. The treaty and peace-term versions of Embargo can go.

## Offers, from my lens

The offer screen is the real hidden-information surface. Its secrets are who you are talking to and what you promised. It does not need ten steppers to protect that. One line is enough: "You give [Gold 3] and [Pact]. You get [Grain 2]." Add a term with a plus button, and show only terms in use.

Keep the public or secret toggle on treaties. Without it, Read has nothing to find. Cut Surety and multi-round escrow. Betrayal needs something to betray, and a Pact already is that thing. Breaking it costs Renown, gives a Grievance and is public. That is enough weight. Merge Trade Pact and Non-Aggression Pact into one **Pact**. Keep Defensive Alliance as the deeper tier. Two treaty types give one clean question: are we friends, or are we sworn?

## The simplified system

**Rules**

1. **Spymaster** (Keep, 1 Energy). Choose one target nation, or your own.
2. **Against a rival, choose Read or Ruin.**
   - **Read:** see their hand, ledger and secret treaties now. Through the next Plan, see every offer they send, as it is sent.
   - **Ruin:** shuffle a **Saboteurs** Issue into their deck. When drawn, it costs 1 Energy to clear. If left in hand, one development idles at Upkeep.
3. **One number.** Success is 40%, +20% per trade route you run into that nation, max 80%. On failure you are exposed.
4. **Exposed:** public, −2 Renown, and the target gains a Grievance.
5. **Guard** (your own nation): every operation against you this round fails and is exposed.
6. **Other intrigue cards** come from the Dispatch and the Market. Each states its own single odds number. Steal-style effects live there, not on the base card.

**Cut:** agents, agent caps, hidden agent counts, Watch, Sweep, quiet failure, the security formula, Steal and territory pickers, Sabotage and Incite as separate operations, the cession exception, Embargo as treaty and peace term, Surety, multi-round escrow.

**Merged:** agents into trade routes; Sabotage and Incite into Ruin; Watch and Sweep into Guard; Trade Pact and Non-Aggression Pact into Pact.

**Stays:** Dossier as Read, public exposure, Grievances from exposure, secret treaties, Embargo as a law, the Chancery, shown odds.

**Screen sketch: the Intrigue row on a nation's panel**

```
INTRIGUE  ·  Lords of Sirepis
Cover: 1 route into Sirepis (+20%)

[ Read  60% ]   [ Ruin  60% ]         Spymaster · 1 Energy
Fail = exposed: named to all, -2 Renown, they gain a Grievance
```

**On your own panel**

```
INTRIGUE  ·  Your court
[ Guard this round ]   Anyone spying on you now is caught.
Last round: 1 plot against you (Ostmark, exposed)
```

Two buttons and one number per nation. The interaction is richer than before, because both sides now guess at each other.
