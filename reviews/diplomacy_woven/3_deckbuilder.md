# Review 3: the deckbuilder designer

## Verdict

The rulebook already says "your treaties and your troubles are all cards." Then the Diplomacy chapter ignores it. It builds an offer screen, a Renown ledger, an agent board, Security numbers and three-outcome odds. None of these touch the deck. That is the real clunkiness: diplomacy is the one place where the core engine switches off.

The fix is not a smaller diplomacy system. It is a few cards that travel. Dominion attacks with Curses that clog a victim's deck. Slay the Spire taxes Energy with dead cards. We just need treaties, spies and grudges to become cards that enter other people's decks.

## What can go

- **The offer screen.** Steppers, land buttons, treaty toggles, Start over. All of it.
- **Surety, escrow and multi-round payments.** Unenforced promises are where trust lives. Cut them.
- **Four treaty types.** One Pact card does the work.
- **Agents, Security, Watch, Sweep and the odds lines.** A spy becomes a card in the victim's deck. Detection becomes "you drew it."
- **The Renown earn and lose table and Pariah.** Reputation becomes something you can read off a deck.
- **The Declare War button.** You declare war by marching in, as the rulebook already allows.

## The minimal hooks

Four new cards and one verb. Nothing else.

**Envoy** replaces Spymaster as the basic outward card. It costs 1 Energy and has Keep. It does one of three things: offer a Pact, plant a Guest, or offer peace. That 1 Energy matters. Diplomacy now competes with Levy and Muster for the same budget. That is the texture the Energy system wants.

**Pact** is a treaty card held in both decks. An offered Pact arrives in the target's **Dispatch** as an extra option, framed as news: "An envoy from Qolla waits at court." Accepting costs your Dispatch pick. Refusing costs nothing. It puts a real price on signing and needs no accept button.

**Guest** is a spy that lives in the host's deck. It travels along one of your trade routes into the target. It behaves like an Issue. While it sits in the host's hand, you see that hand. The host can spend 1 Energy to expel it, revealing whose it was. Or they can pay a Market's removal fee to bin it quietly. Every spy is an Energy tax on its host. That is a Slay the Spire curse with a face.

**Cause** is a Grievance as a card, naming one nation. Play it at 0 Energy to make a war against that nation just. Unplayed, it is a dead draw. Grudges literally clog your government.

**Send** is the one verb. Drag goods or Gold onto a nation's banner. They move at Deliveries. No consent, no enforcement.

## How deals, trust and betrayal still happen

**Deals** are two sends in the same Plan. Both resolve at Deliveries, at once. Either side can cheat. That is a prisoner's dilemma every round, with no bookkeeping.

**Alliances** emerge from Pacts. When your Pact partner is attacked, you gain a Cause against the attacker. You now have a just war and a reason. No call-to-arms rule needed.

**Betrayal** is attacking a nation while its Pact is in your deck. Your copy flips into a **Broken Oath** Issue. Theirs flips into a Cause against you. The Crown's hate already fires. The clean exit is to send the Pact back. It ends at the end of the round, publicly. So a peaceful exit is always a visible warning, and a surprise attack is always a broken oath.

**Reputation** is derived from the deck. Your Renown is your Pacts kept, minus your Broken Oaths and unjust wars. Everyone can see the count on your banner.

**Spying** follows trade. A route into a rival is income for you and a channel for Guests. An Embargo cuts the channel. So the Merchants and the Chancery now pull on the same decision: whom do I trade with, and whom do I trust to trade with me?

## What the screen becomes

Nothing new. Each nation's banner shows its routes, its Pact seals, its Broken Oath count and the Causes you hold against it. You drag goods onto it to send. You aim an Envoy at it to offer. Offers arrive in the Dispatch or, for peace, in your hand.

## Risks

**Kingmaking by gifting.** Unilateral sends let a losing player feed the leader. Cap sends at 4 goods a round to any one nation. Land never moves by send. Cession outside war already scores nothing for 3 rounds.

**Staged wars.** Two friends could fight to farm battles, Army favour and Honours. Rule: cession or Honours between nations that held a Pact in the last 4 rounds scores nothing. War Weariness still bites both.

**Spy spam.** Guests are strong because they are free information. Limit each sender to one Guest per host deck. A Guest needs a live route, so cutting the route strands it.

**Dispatch crowding.** If three nations send Pacts, the Dispatch fills with diplomacy. Cap it at one Pact offer per Dispatch; others wait a round. The oldest goes first.

**Loss of clarity.** Cards in other people's decks can confuse. The host always sees "a foreign card entered your deck" at Deliveries. They learn its type when drawn and its owner when expelled. That is three clear beats.

## The design

| Rule | Exact text | Replaces |
| --- | --- | --- |
| Envoy | Basic court card, Keep, 1 Energy. Choose: offer a Pact to a nation you border or trade with; plant a Guest along one of your routes; or offer peace terms to a nation you are at war with. | Spymaster, offer screen, peace screen |
| Pact | Offered Pacts appear as one extra option in the target's Dispatch. Taking it puts a Pact card in both decks. While both hold it: share sight, armies may pass, routes between you pay +1 Gold at each end. Play it (1 Energy): gain 2 Gold; your partner gains 1. | Trade Pact, Non-Aggression Pact, Defensive Alliance, accept button |
| Ending a Pact | Send your Pact back. It ends at the end of the round, publicly, with no penalty. | Repudiation rules |
| Broken Oath | Attacking a nation whose Pact is in your deck flips your copy into a Broken Oath Issue. Penalty: you cannot offer Pacts. Resolve: 2 Energy and send the victim 3 Gold. | Broken Seal, Surety, Pariah |
| Cause | You gain a Cause card naming a nation when it attacks you or your Pact partner, breaks a Pact with you, or has a Guest expelled from your deck. Play it at 0 Energy to make your war on that nation just. Spent when played. | Grievance tracking |
| Unjust war | Attacking without playing a Cause adds a War Weariness Issue and gives the target a Cause. | −2 Renown rule |
| Guest | Planted by Envoy into the target's discard pile at Deliveries. While in the host's hand, its sender sees that hand and ledger. Host may play it (1 Energy) to expel it and reveal the sender. One Guest per sender per host. Removed if its route ends. | Agents, Dossier, Security, odds, Sweep |
| Guest variants | Dispatch cards for the sender: Saboteur (if unexpelled at end of Plan, wreck a development at the route's end), Agitator (adds a Disorder Issue), Thief (take 3 Gold). Each is removed after it fires. | Steal, Sabotage, Incite |
| Customs House | A law: you see the type of each Guest as it arrives. | Watch |
| Send | Move up to 4 goods or Gold a round to one nation, at Deliveries. Free, unilateral, unenforced. Goods on a cut route are seized by the army cutting it. | Gifts, deal payments, escrow |
| Renown | Start 3. +1 per Pact held to the end of play, +1 per Rift closed. −2 per Broken Oath or unjust war. Scores and breaks ties as now. | Earn and lose table |
| Peace | Peace terms arrive as a card in the loser's hand. Play it (0 Energy) to accept; battles between you are cancelled that round. War score limits terms as now. | Peace screen and counter-offer |
| Staged war | Cession and Honours between nations that held a Pact in the last 4 rounds score nothing. | None (new guard) |
