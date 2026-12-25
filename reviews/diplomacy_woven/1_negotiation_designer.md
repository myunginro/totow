# Diplomacy woven in, review 1: the negotiation designer

Lens: Diplomacy, Twilight Imperium, Cosmic Encounter, Root. Does the table bargain, bluff and stab, or fill in forms?

## Verdict

The goal is right, and most of the work is already done. The game has goods, land, cards, routes, war score and estates that care about your word. Diplomacy rebuilds them as a parallel ruleset. Delete it. Keep two things: a **Send** verb and a handful of **notes**, which are cards that live in another player's hands.

The last review's Pact and Alliance were still treaties with terms and break rules. A note is different. It is an object one player holds over another.

## What can go entirely

- **The offer screen.** Moving goods, land and cards needs one verb, not twenty steppers.
- **Trade Pact, Non-Aggression Pact, Defensive Alliance, joint Embargo.** Each is a relationship pretending to be a contract. Notes replace all four.
- **Surety and escrow.** A hostage province is just a territory you send. Payments over time are just promises. "I paid last round, will you pay this round?" is the genre's best moment. Do not automate it away.
- **Broken Seal and Pariah.** The Crown and Merchants hates, falling Renown and players' own memory already carry the cost.
- **The Declare War button.** Marching in already declares war. The order preview can show the cost.
- **Agents, Spymaster, Watch, Sweep, four operations.** Spying becomes Dispatch cards whose odds come from your trade routes. The Chancery's like already pulls some nations toward them.

## The minimal hooks

**Send.** During Plan, you can send any mix of Gold, goods, a territory or a card to one nation. It arrives before battles. A send can carry one **ask**: it moves only if the other side sends the ask back that Plan. That single rule makes swaps safe without escrow. Anything promised for later is your word.

Sends travel. A send needs a clear path, checked exactly like a trade route. A besieged territory cannot receive one. A blockade cuts subsidies.

**Notes.** Each nation owns three notes in its colour. Unsent, they sit beside your deck. Sent, they sit face up on the holder's table row, next to their laws. A note has a passive effect while held and a one-shot effect when played. Playing it returns it to its owner. So holding a note keeps the deal standing, and playing it ends the deal on your terms. That choice is the whole design.

**Grievances as cards.** A Grievance sits on your table row and names a nation. Play it to make war with just cause. You can also send it. "Here is my Grievance against Qolla, go and take your revenge" is a deal no current rule allows.

## How trust and betrayal still happen

Betrayal is attacking a nation that holds your Safe Conduct. The note is the evidence. Everyone can see it.

Twilight Imperium's Ceasefire gives the victim the weapon, and I steal that idea. The holder of your Safe Conduct can play it as a hard shield for one round. Then it comes back to you, and you are free. If I fear a stab, I can burn your note to block it. But that frees you next round. A suspicious player pays for suspicion. A trusting one risks a stab.

Root's Vagabond tracks relationships as a meter that rises with aid and crashes with attack. Do not add that meter between players. The notes each nation holds of yours *are* the meter, and they are cards you can count. Old kingdoms keep their relations track, and arrears become an ordinary send.

## What the screen becomes

Click a nation. You see its table row: your notes it holds, its notes you hold, Grievances between you. Below, one **Send** tray. Drag goods, a card or a territory in, add an ask, write a non-binding line, send. Incoming sends sit at the top with Accept and Send-back. A border with a Safe Conduct on it shows a wax seal on the map. Ordering an army across it shows "Breaks your word: −3 Renown, Crown −1, they gain a Grievance" in the order preview.

## The risks

- **Kingmaking by gift.** Unlimited sends let a losing player feed the leader. Cap goods per round at 2 plus 2 per standing route between the two. Generosity then needs a trade relationship first. Land sent outside war still scores nothing for 3 rounds. Gifts during the countdown remain a real, unsolved risk. Watch it in playtests.
- **Staged wars.** Two friends could trade battles for Honours and Army favour. Keep the two-battle rule and Honours once per game. Cut Renown for battle wins; Renown should be your word, not your army. Honours should need a war begun with a Grievance.
- **Loss of clarity.** Passive effects on a table row are easy to forget. Every note must show on the map and in the order preview. If a player can break a note without a warning, the system has failed.
- **CPU players.** Simple note heuristics are far easier than judging arbitrary offers.

## Concrete design

1. **Send.** In Plan, send Gold, goods, one territory or one card to one nation, with an optional ask. Swaps move together or not at all. Sends need a clear path, as routes do, and arrive before battles. Goods are capped at 2 plus 2 per standing route between you. *Replaces:* the offer screen, escrow, multi-round payments, Surety, Return a captured merchant, Share a Dossier.

2. **Notes.** Each nation has three: Safe Conduct, Trade Charter and Banner. A sent note sits face up on the holder's table row and works from next round. Playing it returns it to its owner, who gains 1 Renown for a word kept. *Replaces:* treaty cards, public versus secret, term lengths, "kept to term".

3. **Safe Conduct.** Held: the owner may not attack you, and anyone who attacks you gives the owner a Grievance against them. Played (1 Energy): this round the owner's armies cannot enter your land or fight yours. *Replaces:* Non-Aggression Pact and Defensive Alliance.

4. **Trade Charter.** Held: routes between you pay +1 Gold at each end and pay no transit fee across the owner's land. You see the owner's routes. Played (0 Energy): gain 1 Energy this round. *Replaces:* Trade Pact.

5. **Banner.** Held: your armies may enter the owner's land, and you share its sight. Played (1 Energy): the owner sends you 3 Works at once. *Replaces:* alliance passage, shared sight and the alliance's Works.

6. **Breaking your word** means attacking the holder of your Safe Conduct. Cost: −3 Renown and the holder gains a Grievance. The Crown and Merchants hates apply as printed. *Replaces:* Broken Seal, Pariah, Surety payouts.

7. **Grievances are cards** on your table row. Play one (0 Energy) to make war with just cause, which spends it. They can be sent. War without one still costs 2 Renown. *Replaces:* the Grievance ledger.

8. **Peace** is an exchange of Safe Conducts between two nations at war, sent as a swap. It cancels that round's battles between them. Occupied land sent in that swap counts as cession, up to the war score. Forced annexation at war score 6 stays. *Replaces:* the peace offer and counter-offer.

9. **Spying is Dispatch cards.** Informer shows a rival's hand, table row and private sends. Saboteur wrecks a development. Agitator adds Disorder. Odds are one public number: +1 per route into the target, against its Security. Exposure costs 2 Renown and gives a Grievance. *Replaces:* Spymaster, agents, Steal, Watch, Sweep, quiet failure.

10. **Arrears** are a send of 3 Gold to an old kingdom. *Replaces:* a separate arrears action.

11. **Renown** earns from kept notes, arrears and Rifts. It loses from broken word, war without cause and exposure. *Replaces:* the eight-row earn and lose table.
