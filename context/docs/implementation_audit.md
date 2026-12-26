# Planned vs built (rulebook v4, Dec 24, 2026)

Method: the modules in `godot/core/v4/` were written from rulebook v4 and checked with small scripts and one 14-round
all-human game, then one CPU game (below). Where each rule lives: [v4_build.md](v4_build.md).

The population rules (people, food, labour, projects, Fuel) landed after that and have been checked by scripts, hand-made
positions and all-human rounds only. Four CPU games followed (below).

## CPU games under the population rules (Dec 24; seeds 6000-6003, 6 seats, 14 rounds, no script errors)

"Off the land" is the rule that the first 2 people of a territory feed themselves, together with coal Mines at 25% and computers that
farm when hungry and soak up spare Works. One set of four games each, so the parts can't be told apart and small differences mean nothing.

| All four games | First population rules | Off the land |
| --- | --- | --- |
| Winners' scores; median (target 18) | 14, 14, 17, 12; 8 | 13, 15, 21, 18; 12 |
| First to 18 | never | round 12 and 13, in two games |
| Nations making less Grain than they eat: start, all rounds | 22 of 24, 69% | 8 of 24, 40% |
| People per nation: start, after 7 rounds, end | 14, 16, 29 | 14, 24, 48 |
| Fewest and most people at the end | 8, 60 | 21, 83 |
| Works unspent when planning | 56% | 25% |
| Fuel in store at the end | 35 | 35 |
| Land units per nation at the end; nations with none | 2.5; 9 | 6.6; 0 |
| Wars on record; wonders restored | 5; 0 | 11; 1 |

- Real hunger all but vanished: people went short in 4 of 336 nation-rounds, and stores cover the rest.
- Fuel still piles up: Mines in Coal and Oil regions always give it, and 1.9 a round is burnt against 3.4 made.
- A turn took 87-125 ms at the median and 867 ms at worst, with four games running side by side (152 and 349 ms alone, late positions). Since Dec 24 they plan in the background while people plan, so this is only waited for when a person seals at once.

## CPU games, before and after the economy fix (Dec 24; seeds 6000-6003, 6 seats, 14 rounds)

| All four games | Before | After |
| --- | --- | --- |
| Median score (target 18) | 5 | 6 |
| Winners' scores | 9, 9, 7, 9 | 11, 11, 9, 8 |
| Developments | 55 | 109 |
| Trade routes standing at the end | 2 | 14 |
| Wars on record | 4 | 11 |
| Works unspent, per nation and round | 1.6 | 0.6 |

- Nations started a round with 3.5 Works on average and no wonder was restored; projects now let one be paid for over several rounds.
- Materiel still piles up (up to 118): nothing but later developments, forts and rail uses it.
- Nobody comes near 18, so the race never ends a game early.
- 8 to 28 orders fail a game, many of them offers to other nations.
- A turn takes 35-66 ms at the median, 307 ms at most.

Reading a recording (`SimRecord.load_file`) plays the whole game again.

## Built but not exercised by any test

| Area | What |
| --- | --- |
| War | Three-way wars, coastal batteries, rail-only units, some general specialties, Admiral |
| Interface | The besieged text, Restore as a project, dots for people leaving |
| CPU | Restoring wonders, closing Rifts, razing, claiming rebels |
| Balance | Everything: game length, race to 18, plans, nations |

## Missing or thin

| Feature | What is missing |
| --- | --- |
| Titles for computers | Merchant Prince and Militarist are not weighed |
| Balance of open war, deals, morale, titles and Energy | Checked by scripts and hand-made positions only, no CPU games |
| Choosing 1 of 2 plans at setup | The deal offers nations only (`Match.deal`); the plan is picked freely or at random in setup |
| Muster rider in a card's (+) slot | `war.muster_cost` doesn't see it, so its discount isn't shown or charged |
| Pirate havens | The rules spawn pirate fleets, but no state field says where a haven stands, so its model never shows |
| CPU play | Paying inside a besieged territory, a Rail Junction's second action, the Grand Terminus, breaking treaties, over-strength rites |
| National mechanics | Deferred by the rulebook; see [unique_nation_mechanics_proposal.md](unique_nation_mechanics_proposal.md) |

Rulings made where the rulebook is silent are listed in v4_build.md, section 11.

## Suggested order

1. The user plays a few rounds; fix what is unclear.
2. More CPU games, with the user's go-ahead, to measure length and scores and hunger under the population rules.
3. National mechanics, after they are chosen.
