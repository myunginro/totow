# Energy or goods: digital strategy and card UX lens

## Verdict

Keep Energy. Do not do the full goods refactor. Fix the flat feeling with three changes: a free Levy once a round, a wider cost spread, and a one-point carry-over.

Nothing below is measured. Time and behaviour claims are my judgement and need a playtest.

## What Energy is really doing

Muster, Develop and Expand already cost labour or goods. Energy only truly limits Levy, court cards, rites, intrigue and Issues. Your premise is half right: for big region actions, Energy is a second lock on a locked door.

But it does one job nothing else does. It is the only budget that does not grow with territory. Goods, labour and region cards all grow with land. Energy holds a 20-territory empire and a 6-territory nation to similar tempo, without a leader brake.

## Model G at the table

**What limits play.** Early on, labour and goods. A start has few Works, and Expand alone takes 3. Later, rich nations are limited only by the draw of 5. They play the whole hand. Poor nations hold cards they cannot afford.

So G does not remove the flat play count for leaders. It turns "3 plays" into "5 plays, no choice". The interesting choice survives only in the middle.

**Snowball.** Yes, more sharply than now. More land pays for more plays, which buy more land. Upkeep, food and Fuel push back, but mostly in proportion to size. I see no clean brake that is not either Energy again or a leader brake.

**Draw more.** For a rich nation, a Draw upgrade becomes a whole extra action. Cost disciplines it only while you are poor. Thinning and Draw stack, so the best engine is a small deck that cycles.

**Draw also hurts the interface.** A card drawn mid-plan reveals information, so that play cannot be undone. Chains of draws make planning sequential, while seven people wait.

**Levy.** If free, you Levy every region card you are not using. That is a click tax. If it costs goods, it pays to play itself. The only sound version costs labour: 2 Works, and it returns goods and Gold, never Works.

**Non-region cards.** The fair mapping is this:

| Card | G cost | Problem |
| --- | --- | --- |
| Decrees and laws | 2 to 4 Gold | Gold becomes the card currency, so Gold-rich nations rule the court |
| Intrigue | 2 to 3 Gold | Fine thematically |
| Rites | 1 Veil, 2 Luxuries | Nations without Plantations are squeezed |
| Issues | 2 to 3 Gold | A rich nation shrugs them off |

Do not charge Renown. It scores points, so players will simply not play those cards.

**Other systems under G.**

| System | Effect |
| --- | --- |
| Issues | Resolving no longer costs a play elsewhere. Penalties must be retuned |
| 4th Energy | Deleted. Ten estates need a new marquee reward |
| Restless, Cheaper | Become "+1 Gold" and "1 less of one good". Both are fiddlier to read |
| Dispatch and Market | Cards now compete with upkeep, so skipping rises. A Market buy adds a future bill |
| Deck thinning | Stronger, since every drawn card can be played |

**Plan time.** E asks you to pick about 3 of 5 cards, then actions. G asks you to solve a budget across five goods and labour. Every chosen card changes what else is affordable. Experts will optimise, and novices will undo and retry.

With 8 players, a round lasts as long as the slowest planner. I expect G to add noticeable time, mostly from round 6. You have about 9 minutes a round, including watching resolution.

**A specific bug to design out.** An accepted offer binds at once, during Plan. If someone accepts yours, your Gold leaves while cards are queued. In G any card can then become illegal. You would need to reserve offered goods when the offer is sent.

## Reading costs on a card

The current card face has one cost seal (`fm_card.gd`). One number in one corner is read instantly across a fanned hand.

G needs up to six icons, and a region card has four actions with different prices. The seal cannot show that. You would need cost rows per action, plus a "which good am I short" state. At hand size this is crowded, especially with developments also printed.

Restless and Cheaper are easy on a number. On a mixed goods price, the player must ask which part changed.

## Learnability

"You have 3 Energy" is understood in seconds, and many players know it from other card games. G is also easy to state: play what you can pay for. It is harder to do well.

The new-player trap in G is spending upkeep on cards. You play a strong hand, then take hunger, unfed armies or Debt Due. With morale falling faster each hungry round, that spiral is brutal. The ledger would have to forecast Upkeep live, after every queued card.

G is also harder to learn from failure. In E you see "I ran out of Energy". In G you see "several things went wrong later".

## What Model E really costs

- One more currency to teach.
- Two prices on most region actions.
- A fixed count of plays when nearly everything costs 1.
- Levy becomes filler for the last point.
- The Draw upgrade often just widens choice.

The third and fourth are what you dislike. They come from flat costs, not from Energy itself.

## Recommended rules

1. **3 Energy a round, 4 with the estate reward.** Consider renaming it Orders, which explains why a decree costs one.
2. **Carry over 1.** One unspent Energy is kept. Maximum held is 4, or 5 with the estate.
3. **Levy costs 0 Energy, once a round.**
4. **Develop, Muster, Expand:** 1 Energy plus current goods and labour.
5. **Court cards:** about 20% cost 0, 55% cost 1, 20% cost 2, 5% cost 3.
6. **0-cost court cards** are small effects, or carry a Gold price.
7. **3-cost cards** are big turns, such as a general mobilisation. Carry-over makes them plannable.
8. **Rites:** 1 Energy and 1 Veil. **Intrigue:** 1 Energy, sometimes Gold.
9. **Issues:** unchanged. Resolving one should cost you something else.
10. **Restless +1, Cheaper -1,** minimum 0.
11. **Draw:** the extra card arrives next Plan. Planning stays fully undoable.

This gives rounds of one to six plays, with a real "spend or save" choice. It keeps one number on the card.

The free Levy is near automatic. The decision is only which region. That is acceptable for one click, and the UI can preselect the best.

## Retuning and size

The recommended rules are a small change: card costs, the Levy line, the energy meter and CPU budgeting. Levy income rises a little, so check early economy.

G is a rewrite. It touches every card, every Issue, Restless, Cheaper, estate rewards, income, upkeep, the card face and the AI. Energy appears on 44 lines across 11 script files, and that understates the balance work. The code also still predates v4's Levy.

## If you still want to test G

Test it as one toggle: draw 5, no Energy, Levy 2 Works, decrees in Gold. Then compare both on humans:

- Median and slowest Plan time per round.
- Share of rounds where the leader plays all 5 cards.
- How often a new player hits hunger or Debt from card spending.
- Undo count per Plan.

For E, watch how often players play exactly 3 cards. If it stays above 70%, the cost spread is not wide enough.
