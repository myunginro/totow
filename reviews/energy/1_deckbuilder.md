# Energy review 1: the deckbuilder

**Verdict: keep Energy, but stop making every card cost 1.** The flat "3 plays" feel is a costing problem, not an Energy problem. Model G is a large rewrite that trades one well-understood constraint for three new problems. Fix the costs, and Energy becomes a Slay the Spire puzzle instead of a counter.

## What Energy actually does

Every successful deckbuilder separates two limits. One limits *how many things you do*. The other limits *how big those things are*. Dominion has Actions and coins. Slay the Spire has Energy and the hand. Race for the Galaxy has one action per phase and cards as money.

This game already has the "how big" limit: goods and labour. Muster, Develop and Expand all cost them. That is why Energy looks redundant. It isn't. Goods decide whether you can afford a Develop. Energy decides whether a Develop is worth more than a Levy, a Spymaster or a treaty this round. That cross-tension, government attention spread between the economy and the court, is the best decision in the Plan phase.

Model G collapses both limits into one stored currency. Stored currencies behave differently from per-round ones. They reward hoarding, then burst turns. They scale with size. And they make the decision an accounting problem.

## Model G under pressure

**What limits play?** Draw. With no Energy, the hand of 5 is the cap. Early on, goods are tight and the choice is real. By round 5 a mid-sized nation can afford its whole hand most rounds. Then "which cards?" becomes "all of them". The decision dies exactly as the game gets interesting.

**Does it snowball?** Yes, quadratically. More land means more goods, and more goods means more plays. In Model E, more land means more region cards competing for the same 3 Energy. That dilution is a quiet, organic brake on wide play, and it is not a leader brake. Model G deletes it. The only brakes I can find for G are an escalating cost per card played ("the 3rd card this round costs +2") or a play cap. Both are Energy in disguise. Every fix for G reinvents Energy.

**Does draw become dominant?** Yes. In G, a drawn card is a playable card whenever you are rich. The Draw upgrade, the Telegraph Office rider and the Wizard University rite become the best things in the game. In E, draw is held in check because a sixth card still competes for 3 Energy. G would need Draw removed or repriced everywhere.

**Levy.** Levy pays its base output again. In G it must cost less than it returns, or nobody plays it. If it does, it is free money gated only by draw, which feeds the draw problem above. The cleanest version is Levy costing Works: labour turned into goods. That is a fine idea, but it is not a reason to refactor.

**Thematic costing of non-region cards.** This is the smallest problem, not the largest. Decrees in Gold, intrigue in Gold, rites in Veil, diplomacy in Renown all read fine. The theme objection is weaker than the mechanical ones.

**Knock-on effects:**
- *Issues* bite in E because resolving one spends an Energy you wanted elsewhere. In G they become a goods tax that rich nations shrug off.
- *The 4th-Energy reward*, the clearest prize in the estate trees, has no equivalent. Its replacement would be draw, which is the broken thing.
- *Restless* +1 Energy is sharp in E. As +1 Gold in G, it is noise to a leader.
- *Cheaper* matters in E: on a 1-cost card it is a free play. In G, "1 Gold less" is trivial.
- *Deck thinning* gains little in G, since you play most of your hand anyway.
- *The Dispatch* stops having skips. Every card is near-free value to a rich nation.
- *The Market* prices all assume Energy. Draw at 5 Gold becomes the best buy.

**Time per round.** Count to 3 is instant. In G, every Plan is a five-good knapsack across five cards, armies and deals, with upkeep and food in the same pool. With 8 players on a Ready clock, the slowest accountant sets the pace. I would expect 30 to 60 seconds more per Plan for the heavy planners. Over 13 rounds, that is a real slice of a 2-hour budget.

**Rewrite size.** Every card's cost, every upgrade, every Issue's resolve cost, the Market, the estate rewards, the AI planner, and all income numbers, since goods now pay for play as well as upkeep. That is the whole economy, retuned twice.

## The real costs of Model E

Keeping Energy is not free, and the designer is right to be unhappy.

1. **Uniform cost.** Region actions cost 1. Most court cards cost 1. So Energy equals card count. That is the "3 plays" feel.
2. **Slack hand.** Draw 5, play 3 means two junk cards cost nothing. This blunts thinning and makes bloat harmless. Only Issues, which stay in hand, create real hand pressure.
3. **An abstract meter in a civ game.** Energy is the one resource with no map presence. Calling it "Orders" or "Attention" would help a little.

Slay the Spire also draws 5 with 3 Energy. It works because costs run from 0 to 3. A 0-cost card is a bonus play. A 2-cost card is a commitment. Players feel a puzzle, not a count. That is the fix.

## Hybrids I considered

- **Region cards cost labour, court cards cost Energy.** This makes two separate counters and kills the cross-tension between economy and court. Labour also grows with land, so region play snowballs. Reject.
- **Energy earned from Capital or developments.** Energy that scales with size snowballs the same way as G. Keep earned Energy to estates, where it is a one-time prize.
- **Banked Energy.** Yes, but capped at 1. It gives alternating 3 and 4 rounds, and a reason to pass a weak hand. An uncapped bank turns into G's hoard-and-burst.

## Recommendation: Model E+, varied and banked

Keep Energy. Change the costs and add three small rules.

- **Base Energy:** 3 a round. The 4th-Energy estate reward stays: once per game, favour 3+.
- **Bank:** up to 1 unspent Energy carries to next round. Shown as a pip. Most Energy in one round: 5.
- **Region action costs vary:** Levy 1, Muster 1, Expand 1, Develop 2. Restless +1. Cheaper takes 1 off the card's actions (minimum 0). A Rail Junction double action costs the two actions' total, minus 1.
- **Court card spread** across the pool: about 25% at 0, 40% at 1, 25% at 2, 10% at 3. Zero-cost cards are small: +1 Gold, scry 2, a minor edge. Three-cost cards swing a round: a general mobilisation, a grand embassy, an overchannelled rite.
- **Energy-granting cards:** a handful of spent court cards, such as "Emergency Session: 0 Energy, +2 Energy this round, gain a War Weariness Issue." They are uncommon, and every one carries a cost.
- **Keep the goods costs** on Muster, Develop, Expand, intrigue and rites exactly as now. Goods decide size; Energy decides count.
- **Issues** keep their 1 Energy resolve cost. This is their teeth.

**Retune list:** cost every court card on the spread above, check Develop at 2 against the expansion pace, and price the Emergency Session family. Also re-check the Draw upgrade once 0-cost cards exist, since draw gets better with them. That is one costing pass and four rule lines, against a full economy rewrite for G.

If playtests of E+ still feel flat, the next step is a smaller hand (draw 4, Energy 3, bank 1), not removing Energy.
