# Population v2: balance analyst

**Verdict:** the structure is good, but the numbers fail at the start. A typical nation is in famine by round 2. Fix food, staffing and army hunger before anything else.

## Assumptions

- Start: Capital and five other territories, 15 people, capacity 23, 2 stored Grain, army of 4.
- The rulebook gives no army size. It does not say what types a start contains.
- A territory is gained in rounds 3, 5, 7, 9 and 11. Two are Farmland.
- New land arrives empty. The rulebook does not say this either.
- Shortage spends stored Grain first. Growth reads this round's net only.
- No Levy, cards, trade or Grain developments. This is a floor, not a full game.

## The rules as written

People at rounds 1, 4, 7, 10 and 14:

| Starting Grain land | Grain | People | Prosperity at end |
| --- | --- | --- | --- |
| One Pasture | 1 | 13, 7, 4, 4, 5 | 0 |
| One Farmland | 2 | 13, 7, 7, 7, 9 | 0 |
| Farmland and Pasture | 3 | 13, 7, 7, 7, 11 | 1 |
| Two Farmland, Pasture | 5 | 15, 12, 13, 13, 17 | 1 |
| Three Farmland | 6 | 15, 15, 17, 17, 21 | 2 |

- **Famine is the default.** Fifteen people eat 4 and four units eat 2. Six Grain is more than most starts make.
- **The Capital feeds nobody.** Nor do towns, Forests or Mines.
- **Growth barely happens.** Even three Farmland adds only 6 people in 13 rounds, against a capacity of 38.
- **The "biggest gap" weights rarely matter.** There are few arrivals to place.

Levy helps: a Farmland gives 2 more Grain, which feeds 8 people. That makes Levy a compulsory food card, using one of three Energy.

## Degenerate lines

1. **Starve the people, keep the army.** Armies eat first and nothing disbands them. Only people leave. Base output and base Works ignore people. With 8 units, my typical nation reaches 4 people and fights on normally.
2. **Countdown muster.** Shrinking is capped at 2 a round. In the last two rounds you lose at most 4 people.
3. **Hoard growth.** If "left over" includes stored Grain, one hoard gives maximum growth for ever. State that it means this round's net.
4. **Siege relieves the defender.** A besieged Capital stops eating from the pool. That saves the nation 1 or 2 Grain.
5. **Cheap siege.** Only Farmland and Pasture feed themselves. Every other walled territory loses 1 to siege, plus shortage.
6. **Farm sieges hit elsewhere.** Holding back one Farmland's 2 Grain unfeeds 8 people. This one is good; keep it.

## Effectiveness

Rounding down breaks it.

- A +1 Yield gives nothing until the territory is completely full.
- A Mine at 2 people builds a Steam Mill. Capacity becomes 4, so +3 Works gives +1 and burns 1 Fuel.
- A Develop adds capacity, so it lowers every other Yield there. Tenements make a factory worse.
- A Develop and an Expand add more capacity than growth can fill. Bars stay empty.

"Develop or wait" is therefore not a choice. You develop Riders and ignore Yields.

Base Works ignores people, so population hardly affects labour. That protects the losing player, but it weakens the reason to grow.

## Recruitment

- The limit is per Muster, and people are not spent. It resets every time.
- A typical Capital region allows 3 units, and the neighbour allows 2. Works usually binds first.
- It bites only on small or starved regions. That is acceptable.
- The real army cost is food: each unit eats what 2 people eat. That is a fine trade, once armies can starve.

## Snowball, catch-up and war

- Grain land decides everything. The best start ends at 21 people, the worst at 5.
- A poor start has no recovery: no migration by rule, and no spare Grain for better expansion.
- Cession moves Grain, people, Works and 2 points together. That is strong, but war should be.
- The rate cap softens war well. Recovery is just as slow, so fix food before judging it.
- Prosperity is 0 to 2 points of a target of 18 or 20. It is too weak to replace a City.

I do not miss formal Cities. Drawn density is enough, provided the Prosperity counter shows the next threshold.

## Placement

Keep one national pool. Supplying food region by region adds bookkeeping every round and solves nothing here.

Weighted random is fine, but doubling a region's weight is too faint to feel. Let the player guarantee one arrival instead.

## Rule changes, with numbers

1. **Free mouths.** Your first 12 people eat nothing. Above that, 1 Grain per 4, rounded up.
2. **Capital:** add 1 Grain to its base output.
3. **Growth:** 1 person per 1 spare Grain from this round's net. Keep the cap of 1 per 3 territories, rounded down.
4. **Armies can starve.** If Grain is still short after people shrink, disband 1 unit per missing Grain.
5. **Staffing:** Yields work fully at the territory's *base* capacity or more. Below that, half, rounded up. With no people, nothing.
6. **Housing** raises the ceiling for Prosperity, Muster and garrisons. It never lowers Yields.
7. **Priority:** mark one territory. The first arrival goes there; the rest are random.
8. **New land** arrives with 1 person.
9. **Siege:** people lose 1 per round in total, from siege and hunger together.
10. **Occupied people** eat from nobody's pool and do not change.
11. **Prosperity:** keep 1 per 10 people, and retest after these changes.

## The same model with changes 1 to 3

| Starting Grain land | People at rounds 1, 4, 7, 10, 14 | Prosperity at end |
| --- | --- | --- |
| One Pasture | 15, 11, 15, 17, 23 | 2 |
| Farmland and Pasture | 16, 17, 22, 25, 31 | 3 |
| Three Farmland | 17, 23, 30, 35, 38 | 3 |

- The typical and rich starts are famine-free. The Pasture-only start still loses 4 early.
- Guarantee every start at least one Farmland to remove that case.
- Losing 2 Grain in rounds 6 to 9 costs the typical nation 1 person by round 14.
- Rich nations still pile up Grain, about 38 by round 14. Trade or armies must absorb it.

## Fix in the text

- Capital Works: the table says 2 and the added base says 3. Is the total 3 or 5?
- Steam Mill is +3 in one place and +4 in another.
- "Towns" is never listed, yet capacity and slots depend on it.
- Say whether "1 Grain per 4" rounds once nationally or per territory.

## Minimum UI

- One Grain line: made, armies, people, spare, and people gained or lost next Upkeep.
- A bar per territory, with a mark at the staffing threshold.
- Each Yield shown as current over printed, for example 2/3.
- A warning before Muster if the new units will starve people.
- A siege preview: food inside, people lost, and Grain the nation loses.
