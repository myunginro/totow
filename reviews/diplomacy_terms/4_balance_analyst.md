# Terms: balance analyst

**Verdict: do not ship the draft. Go back to the single Oath.** Six transferable, auto-breaking Terms create attacks that cost the attacker nothing.

Desk review of the brief, rulebook v4 and the six woven reviews. Nothing was simulated or played.

## Answers

- **Better than Oath and Send?** No. It adds deferred payment, at a very high price.
- **Better than v4?** Easier to operate, but more exploitable than the offer screen.
- **A menu in costume?** Yes: six contracts, six break rules, a custody system, recall and face-down state.

## Exploits, worst first

**1. The one-way Oath is a weapon.** The Oath binds only its owner. Nothing stops the holder attacking.
- A gives B an Oath. B sends it to C, who is at war with A.
- C invades A. A's army cannot "attack holder's army" without breaking, even at home.
- C occupies and Claims. A either watches or pays the break.
- A swap does not clearly fix this. If C attacks, nothing says A's own Oath is void.

**2. Auto-break lets others spend your Renown.** Pass A's Oath to a nation whose land A's army already stands in. Pass A's Charter to a nation A is already blocking. As written, A breaks without doing anything.

The cost is brutal. Renown starts at 3, and a break costs 2. That leaves 1, which is **Pariah**: every nation gets a Grievance. One break from the start opens free war and free Claims for the whole table. The brief does not say Pariah is gone.

**3. Seal of Favour is unlimited kingmaking.** A leader can collect one from every rival.

| Players | Max Seals held | Share of target |
| --- | --- | --- |
| 4 | +3 | 15% of 20 |
| 5 | +4 | 20% of 20 |
| 8 | +7 | 39% of 18 |

The countdown ban is too late, since Seals can *trigger* the countdown. It also does not clearly stop passing. Friends will swap Seals for +1 each, so it becomes a pairing tax. It is Support for the Throne without enough restraint. Cut it.

**4. Writs break the Send cap and the countdown ban.** Playing is not sending.
- Seven friendly Writs move 21 goods to one player, during the countdown if they like.
- A hostile holder names a good you have just spent. You default: −2 Renown, Pariah.
- Open Books plus a Writ makes that default certain.
- A buyer can pass your debt to your worst enemy, and you cannot recall it.

"Up to 3" and "can't pay" also conflict. Does holding 1 count as paying? Is Gold a good?

**5. Face-down bluffing does not work.** The preview warns you before a break. So drag an army over X, read the warning, and cancel. That reveals X's face-down Oath for free. Remove the warning, and players get ambushed by rules they could not see. There is no good version. Owners also know what they issued, and there are only six possibilities.

**6. Banner launders Grievances.** A holds one Grievance against V. A's Banner goes to B, who attacks freely. B passes it to C next round. One grudge arms the table in turn. The holder may also walk through A's land and then attack A, with no break.

The one-shot is also cheap. Two mercenaries cost the owner 2 Gold, while a Market charges 4 Gold a unit. They count towards Grand Army, a 2-point award. Three Banners add six units.

**7. Charter prints points.** A start-size Capital (5 people) pays 2 Gold for 8 rounds: 16 Gold and 1 Commerce point. It skips the Caravan cost and the journey. It returns, is re-given and is played again. Nothing limits countdown use.

**8. Claim permits staged point farming.** The brief does not say whether Claim scores Conquest. If it inherits cession's 2 points:
- A Claims one territory from B; B Claims a different one from A.
- Realm is unchanged, and each gains 2 Conquest.
- Being claimed from grants a Grievance, so later swaps cost nothing.
- Three swaps give 6 points, plus 3 War plan bonus. That is half of 18.

This exists without Terms, and needs fixing first.

**9. Renown and favour farming.** Battle wins still give +1 a round, so friends can trade skirmishes to reach 6 or 9. If giving a Term counts as "signing a treaty", give-and-return feeds Crown favour every round.

**10. Sell and recall.** Sell an Oath for goods, then recall it at once. The buyer paid for one round, and you pay no penalty. Banning recall makes exploit 1 worse.

## Cognitive load

Six Terms plus a unique one gives 28 objects at four players and 56 at eight. Each has an owner, holder, face and break condition. Passing destroys the one easy memory aid: "I gave mine to Vask." A two-minute Plan cannot absorb this. Computer players must also value every Term against every possible future holder.

## Ranking

| Rank | Term | Call |
| --- | --- | --- |
| 1 | Oath of Peace | Keep: make it mutual and non-transferable |
| 2 | Writ | Only new idea worth a later test, heavily restricted |
| 3 | Trade Charter | Fold transit and blocking into the Oath |
| 4 | Banner | Cut: laundering and cheap troops |
| 5 | Open Books | Cut: leave spying to Dispatch |
| 6 | Seal of Favour | Cut outright |

## Decks and timing

Keep the Oath on the table row. In a deck, its force would depend on the draw. Only the Broken Word Issue belongs in the deck.

Use same-Plan conditional swaps. Answering next round lets the board change under the offer.

## What I would ship

> **Oath.** Each nation has one Oath for each rival. Two nations swear by sending matching conditional Oaths across a border or route. Both take effect together, or neither does. Oaths are public and cannot be passed on.
>
> **While sworn.** Neither may enter the other's land, attack its armies or routes, block its routes, or embargo it. Transit between them is free. Swearing ends a war, and each side's armies withdraw home at once.
>
> **Leaving.** Declare it openly in Plan. The Oath ends after the next Upkeep.
>
> **Breaking.** Do a forbidden thing by your own order. Both Oaths end at once. You lose 2 Renown, the victim gains a Grievance, and you gain Broken Word. Nothing another player does can make you break. The order preview warns you.
>
> **Broken Word.** A dead Issue. While you hold it, you can swear no Oaths. Resolve: 2 Energy and 3 Gold to the victim.
>
> **Grievance.** It is yours alone and cannot be shared. It lapses after 4 rounds, or when you swear an Oath with that nation.
>
> **Claim scoring.** A Claim scores Conquest only if you beat that owner's units in battle for that territory. Land you Claim from a nation cancels against land it Claimed from you. Nothing scores from a nation that swore with you in the last 4 rounds.
>
> **Countdown.** No new Oaths and no Sends.
>
> **Pariah.** Removed.

If playtests show people badly want credit, test one **Writ** afterwards. Make it a fixed 3 of a named good, due in 3 rounds. It is non-transferable, issued only against a matching payment, and dead in the countdown.

## Test

- Two scripted colluders should win under 1.25 times their fair share.
- A betray-when-profitable bot should not beat a loyal one.
- The patient version of staged Claims still needs a run; my guard may not stop it.
