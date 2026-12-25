# Diplomacy woven in: balance analyst

**Verdict:** do it, but not on pure emergence. The diplomacy system can go; five small hooks cannot. Without them, betrayal is free for some nations and gifting is unlimited.

Method: this is from reading v4 and the last review. Nothing is simulated.

## What can go entirely

| Cut | What already does the job |
| --- | --- |
| Offer screen, escrow, Surety, instalments | Goods move physically on routes |
| Trade Pact, Non-Aggression Pact, Alliance, terms, secrecy | A welcomed trade route (below) |
| Grievances, the causeless war penalty | Army, Merchants, War Weariness, rivals |
| War score, peace terms, Honours, forced annexation | Occupation over time |
| Agents, Spymaster, odds, Watch, Sweep | Route sight and a few Dispatch cards |
| Renown from battles and kept treaties | Nothing; both can be farmed |

I would not make Grievance a card. War starts by marching, so a cause card is only a penalty switch you may not draw.

## Where emergence fails on its own

**Betrayal.** Estates cannot carry reputation alone. Six of 18 nations have neither Crown nor Merchants. They are Jubal Haikhor, Gyomori Tal'ad, Qolla, Amoridad, Sirepis and Delavresse. Army estates even like winning the war. So one universal cost is needed.

Lost trade is not enough either. A route's sender earns more and scores the point. An attacking destination loses less than its victim.

**Gifting.** A free "send" button is a kingmaking button. It needs a carrier, a cap and a closing time.

**Staged wars.** If land still moves by signature, it is a gift with a ceremony. If occupation alone moves it, a friend can simply step aside. Netting and a cap are still required.

**Spy spam.** A repeatable theft gets used every round. It must cost a scarce pick.

## The risks that remain

- **Kingmaking** is bounded, not solved. A friend can still hand over a wonder by not defending it. It takes at least two Upkeeps in public, so others can intervene.
- **Unwritten promises** will break often. Only one-round swaps and welcomed routes are enforced. I accept that.
- **Coalitions** lose their tool. Nobody can bind a joint war. Dogpiling a leader becomes table talk, which suits computer players poorly.
- **Clarity** is the biggest risk. Emergent costs are invisible until they bite. Every order must preview them.
- **Route dependence.** A nation with no route can neither trade nor sign. Early rounds may feel silent.

## Concrete design

### 1. Send

Each rule names what it replaces.

- You may send one load per nation per round, along a route between you.
- A load is Gold or goods, at most that route's income (1 to 4).
- It leaves in Plan and arrives at Upkeep. Both are public.
- An army cutting the route before arrival seizes the load.
- You may attach a price. The load then moves only if they accept and pay in Plan.
- The price obeys the same limit as the load. Otherwise "1 Grain for 10 Gold" is a gift.
- Nothing is sent once the countdown starts.

Replaces: the offer screen, payments, reparations, gifting rules.

The cap reuses a number already printed on the route. A kingmaker must have built the route earlier.

### 2. Welcome

- When a foreign route reaches you, you may **welcome** it. This is now a pact.
- Both decks get its Pact card: 0 Energy, gain 2 Gold.
- While it stands, attacking the other side breaks your word.
- A nation may be in at most 2 pacts.
- The pact ends when the route ends, after its 8 rounds.
- Either side may close it in Plan. It ends after the next Upkeep.

Replaces: all treaty types, terms, durations and sharing effects. The "Shared" Energy example needs a new card.

Two pacts stop a table-wide peace and limit the free Gold. The route's natural expiry removes the old one-round Renown farm.

### 3. Broken Word

- March on or attack a pact partner, and you lose 3 Renown.
- You also gain **Broken Word**, an Issue you cannot resolve. It costs 1 point at game end.
- While you hold one, you can welcome no routes and none of yours is welcomed.
- That lock lasts 3 rounds. The point loss stays.

Crown and Merchants react through their printed hates.

Replaces: Broken Seal, Pariah, Grievances, Surety.

The point is the part that still bites in the final round. A large prize will still justify betrayal. That is good play.

Renown stays at 6+ and 9+ for points and ties. It rises only from Rifts and once per old kingdom's arrears. Repeat arrears raise relations only.

### 4. Occupation is the peace treaty

- An occupied territory counts toward nobody's Realm, people or wonders.
- Both sides may press **Stop fighting**. Each keeps land it has occupied for 2 Upkeeps; the rest returns.
- Without that, land you occupy for 3 Upkeeps running becomes yours.
- Conquest scores 2 per net territory against each nation, at most 4 per nation.
- Net means yours taken from them, minus theirs taken from you.
- Nothing converts to ownership once the countdown starts.
- Last Bastion stays. No land can be given any other way.

Replaces: cession, war score, Honours, forced annexation, gifted land rules.

This reverses the standing decision that land changes hands only by peace deal. The designer should choose that knowingly. Keeping that rule alone lets a loser refuse peace forever.

Occupation denying points matters most. A late war still hurts a leader, without creating last-round transfers.

A staged war now yields at most 4 Conquest points per friend. The land and any wonder still move. The friend pays two visible rounds and real Realm.

### 5. Spying comes with the merchants

- A route of yours into a nation shows you its stocks. This is free.
- Theft, sabotage and incitement exist only as rare Dispatch cards, spent on use.
- They target only nations your routes reach. One result, no odds.
- The victim sees the deed, not the culprit.

Replaces: Spymaster, agents, four operations, three outcomes, exposure.

The victim can list who has routes in. That is deduction without a rule. Incite loses its purchased annexation.

Swap the starting Spymaster for another court card, so deck size holds. Chancery needs a new like and hate, since exposure no longer exists.

Embargo remains an ordinary law card. It closes routes, and so closes sends and pacts.

### The screen

There is no diplomacy panel.

```
On your route to Sirepis:   [Send 3 Grain]  [price: 2 Fuel]
On their route to you:      [Welcome]
On a war banner:            [Stop fighting]

On any march at a partner:  "Breaks your word: -3 Renown, -1 point"
On a nation's banner:       Renown 4 · Pacts 1/2 · Broken Word 0
```

Incoming prices appear as one line with Accept. Nothing else opens.

## Test before locking

- A scripted colluding pair wins no more than 1.25 times its fair share.
- A betray-when-profitable player wins about as often as a loyal one, including the six estate-free nations.
- Count rounds before each player can first send anything.
- Compare 2, 3 and 4 Upkeeps for occupation.
- Check whether Pact Gold alone makes welcoming automatic. If so, lower it to 1.
- Check that theft cards are taken sometimes, not always.
