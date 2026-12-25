# Review 2: the systems designer

Lens: emergent strategy. My touchstones are Dwarf Fortress, Crusader Kings, Root, Oath and Pax Pamir. My test: does a relationship between two players arise from what they need from each other? Or do they sign one because a menu offers it?

## Verdict in one line

Most of the diplomacy chapter duplicates systems the game already has. Cut the offer screen, the treaty types, Surety, agents and the intrigue panel. Keep one card for a promise, one card for a grudge, and a Send action.

## Why the current design is a menu

Root has almost no diplomacy rules, yet its table negotiates constantly. Each faction needs something only another can give or withhold.

This game already has that interdependence. A route pays both ends. Transit pays the nation in between. Nearby armies stop routes paying. Merchants hate war with a trade partner; the Army hates long peace. Old kingdoms reward whoever pays arrears. The rulebook then lays a second, parallel diplomacy on top.

The Trade Pact pays 2 Gold from nothing. Friendship's real value should be that your routes keep running. The Non-Aggression Pact duplicates the Merchants' hate. Surety duplicates trust. Agents duplicate the access that routes already give.

## What can be removed entirely

- **The offer screen and its steppers.** Nobody fills in ten steppers in a 2-minute Plan.
- **All four treaty types, Surety, escrow and public or secret toggles.** Deals over time are kept by trust. That is the point of a betrayal game.
- **Broken Seal Issue and Pariah.** One broken promise currently carries four penalties. That is bookkeeping.
- **Agents, Spymaster, the four operations, Watch, Sweep and the security formula.** Routes become the access; the Embargo law becomes the defence.
- **The Declare war button, the peace counter-offer, and non-war cession.**

## The few hooks still needed

Pure reputation is not enough. Every army is hostile to routes by default. Something must switch that off between friends, or alliances have nothing to grip. Betrayal also needs an object to break, or the Crown's hate has nothing to trigger on. So I keep two cards and one verb.

**The Accord** is your word, held in someone else's deck. It changes three existing rules between you: sight, passage and route blocking. A recall is the visible warning before war. Attacking without one turns it into their Grievance. Mutual Accords are an alliance, with no separate rule.

**The Grievance** becomes portable. Send yours to a friend, and they join your war without losing Renown. That is the defensive alliance, built by choice. It is also coalition building, like Crusader Kings claims. A leader who angers three nations has handed out three causes for war.

**Send** moves goods, Gold and cards along the map, so gifts, bribes, tribute and arrears are one verb. A conditional send makes swaps safe without an accept step. Each side plans a matching send, and both resolve at Deliveries.

## How betrayal, trust and deals still happen

Betrayal is a timing play. A recall gives one round of notice. Attacking without recalling is the surprise strike, priced in Renown and in a Grievance the victim can give away.

Deals are spoken, then sent. "Three Fuel a round if your army stays off my road." Nothing enforces this, and nothing should.

Spying becomes a property of trade. A route shows you the partner's ledger and Accords. Operations need a route, and exposure ends it. Your trade partners are your spies and your biggest risk. Isolationists are opaque but poor. As in Pax Pamir, the same tie binds you and gives others leverage.

## What the screen becomes

A nation's panel has two parts.

1. **The ledger**, read-only, like Crusader Kings opinion lines. It lists routes, transit, Accords and Grievances each way, threatening armies, and Renown.
2. **A Send tray.** Drag goods, Gold or a card onto it, with an optional "only if they send" slot.

The order that crosses a border shows the cost before you commit. For example: "Enters Sirepis: war. Uses your Grievance." Or: "Breaks the Accord they hold: −3 Renown, Crown −1."

## Risks

- **Kingmaking by gifts.** Sends need a link and have a cap. Goods never score directly.
- **Grievance gifting.** A loser can arm one bully against the leader. That is intended pressure, capped at one card a round.
- **Staged wars.** Friends can farm Honours and war score. Cut Renown for battle wins; battles score only if units die.
- **Loss of clarity.** Emergent state is invisible state. Without the ledger and the border preview, this design is worse than the menu.
- **No reason to send.** Gifts need scarcity. Give some estate objectives a foreign hook, such as "receive 3 Luxuries from a nation".

## Concrete design

| Rule | Replaces |
| --- | --- |
| **Send.** In Plan, send Gold, goods or one court card to a nation you border or share a route with. Delivered at Deliveries. At most 6 goods or Gold to each nation a round. | Offer steppers, gifts, tribute, multi-round payments |
| **Condition.** A send may say "only if they send me X". It resolves only if their matching send exists. | Accept and refuse, escrow |
| **Accord** (0 Energy court card). Send one to make your word. Each nation holds at most one Accord from each sender. While they hold yours, your armies don't block or reroute each other's routes. You also share sight, and they may enter your land. Played, it gives the holder 1 Gold and returns to their discard. | Trade Pact, Non-Aggression Pact, Defensive Alliance, public and secret toggle |
| **Recall.** You may recall your Accord in Plan. It leaves their deck at Deliveries. This is not betrayal. | Treaty terms and expiry |
| **Broken Accord.** If you attack, run an operation against or embargo a nation holding your Accord, it becomes their Grievance against you. You lose 3 Renown, and your Crown's hate triggers. | Broken Seal Issue, Surety, Pariah |
| **Grievance** (a card kept face up, like a law). You gain one when a nation attacks you, breaks an Accord, is exposed spying on you, or wins a border dispute. You may spend it to make war on that nation, or send it to any linked nation, at most one a round. A war without one costs 2 Renown and gives the target a Grievance. | Grievance list, Defensive Alliance call, Declare war button |
| **Route intelligence.** An active route into a nation shows its ledger and the Accords it holds. | Dossier, agents |
| **Operations** are Dispatch cards that need your route into the target, with one shown success chance. On failure the route ends, the target gains a Grievance, you lose 2 Renown, and your Chancery's hate triggers. Defence is the Embargo law, or an army in the destination. | Spymaster, four operations, Watch, Sweep, three-outcome odds |
| **Peace.** A war lapses to white peace after 3 rounds without battle, siege or occupation. Otherwise the side ahead sends a Terms card priced by war score, and the loser may play it for 0 Energy. Forced annexation stays. | Peace offer and counter-offer |
| **War score.** A battle scores only if the loser lost a unit. Honours need 2 rounds of occupation. | Staged-war loopholes |
| **Renown.** It drops for a broken Accord, war without a Grievance or an exposed operation. It rises for closing a Rift or sending 3+ Gold to an old kingdom, which counts as paying arrears. At Renown 2 or less, Accords you send pay nothing, and old kingdoms refuse your Gold. End-game scoring and ties stay. | Renown table, Pariah, arrears action |
| **Embargo** stays as a law only. | Embargo treaty and joint embargo |
