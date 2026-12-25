# Terms review 1: the negotiation designer

Lens: Twilight Imperium, Diplomacy, Cosmic Encounter, A Game of Thrones. Do promissory notes survive the move to a 2-hour, simultaneous, 4–8 player digital game?

This is a desk review. I read rulebook v4, the six woven reviews and the brief. Nothing was played or simulated.

## 1. Verdict

Read the six Terms against the v4 offer screen. Oath of Peace is the Non-Aggression Pact. Trade Charter is the Trade Pact. Banner is the Defensive Alliance. Writ is instalments plus Surety. Open Books is Share a Dossier. Seal of Favour is Honours. That is the old menu, row for row, with wax on it.

So yes, as drafted it is a menu wearing a costume. The costume does change two real things. Each Term exists once, so friendship is scarce. And a Term is an object someone holds, so you can see it. Those two properties are worth keeping.

But the draft gets Twilight Imperium backwards on the point that matters. In TI almost no note "breaks". Ceasefire is a weapon in the holder's hand. Trade Agreement just stops paying. Support for the Throne is lost by the holder's own attack. Reputation is the table's memory, not a rule. Here, every Term has an owner-side break condition, auto-detected, with three penalties. That is v4's treaty enforcement returning by another door.

Against the single Oath, Terms win only if cut hard: four Terms at most, public, and only one of them able to break. Against v4, even the draft is better, because Send replaces the offer form.

## 2. Cognitive load

Six Terms times eight nations is 48 objects, plus 8 uniques. No one can hold that in a 2-minute Plan. TI copes because it lasts 6–8 hours, turns are sequential, and notes sit secretly in hand.

Two features make it untrackable, not merely heavy. **Face-down notes** put a question mark on every row, and only third parties are fooled, since the owner knows. **Passing on** means nobody can say who holds your enemy's Oath.

Public, and returned only to their owner, four Terms per nation are trackable. Banners show the seals, and the order preview does the rest.

## 3. Ranking the six

1. **Oath of Peace.** Essential. It is "your word". But it has a structural bug. Each Oath exists once, and peace is a swap of Oaths. A nation at war with two rivals can end only one war. Peace must not depend on the unique Oath alone.
2. **Trade Charter.** Keep. It hooks into routes, rerouting and transit, which already exist. "A middle nation sells safe passage" is the best emergent idea in the draft. Cut its one-shot. A free standing route into the owner's capital is worth up to 4 Gold a round for 8 rounds, plus a Commerce point. And with passing, a stranger can claim it.
3. **Writ of Tribute.** Keep. It is the most TI-like Term, because debt becomes currency. It is the one Term that should be passable. Fix its default: see section 4.
4. **Banner.** Keep, minus Grievance sharing. Passage, sight and paid mercenaries make a clean alliance.
5. **Open Books.** Cut. It is the Dossier again. Spying already lives in Dispatch cards, as decided.
6. **Seal of Favour.** Cut. It is Support for the Throne without TI's long game to absorb it.

## 4. Exploits

- **Seal of Favour and kingmaking.** Seven losers can hand seven Seals to one player before the countdown. That is 7 of an 18-point target. The countdown ban only moves the gift earlier. Support for the Throne is TI's most complained-about note, and TI has 10 points and 8 hours. Here it also gives CPU players an easy, abusable heuristic. Cut it.
- **Writ chains.** Debt as currency is good. The default rule is the problem. The holder chooses when to play, so they can strike when the owner is poor. With Open Books they can even see the moment. A default then hands the holder a Grievance and a just war. That is an engineered casus belli. Fix: a Writ the owner can't pay becomes a Debt Due Issue, which already exists. No Renown, no Grievance.
- **Passing a rival's Oath to their enemy.** This one breaks the draft. Suppose I hold A's Oath, and A's army sits in B's land. I send A's Oath to B. Either A breaks it instantly, losing 2 Renown, or the rule must be patched. A third party can now fire penalties at you. Fix: only Writs may be passed on.
- **Face-down bluffing.** Low value, high noise. Cut it.
- **Banner Grievance laundering.** A Banner passed around hands each holder a just war in turn, and waives the Claim's Renown cost. Cut the clause; coalitions can form from Sends and talk.
- **Claim and staged wars.** Claim makes land movable by consent. A friend steps aside, you occupy, you Claim for 1 Renown. That is the Send of land you just banned. If a Claim scores Conquest, it is 2 points a territory. Rule: Claimed land counts for Realm, never for Conquest. Conquest needs a battle won in a war with a Grievance. Also apply the existing rule: land changing hands outside war scores nothing for 3 rounds.

The penalty stack also matters. A Broken Word Issue, −2 Renown and a Grievance is three punishments for one act. Players won't break, and a betrayal game where nobody betrays is dead. Keep two: Renown, which is decided and universal, and the Grievance, which is the real consequence. The Issue stays only as the Term card itself, flipped. That way it is no extra object.

## 5. Deck or table row?

Table row, like laws. In a deck, passives would flicker with the draw and a Writ could not be timed. TI notes are always available in hand; the row is our equivalent. The deck touches Terms once: a broken Oath flips into the owner's deck as Broken Word.

## 6. Deal timing

Same-Plan conditional. A deal answered next round costs one of only 12 to 14 rounds, and lets the other side see your board first.

Use the UX reviewer's parcel: one parcel per pair, editable by either side, locked at 0:30. Both sides seal, or nothing moves. An unsealed parcel carries into the next Plan.

One timing rule avoids broken previews. A Term received this round works from the next Plan. The one exception: an Oath swap between nations at war cancels this round's battles between them.

## 7. What I would ship

> **Terms.** Each nation has four Terms: Oath, Charter, Banner and Writ. Each exists once. A Term is given by Send, alone or in a sealed swap. It sits face up on the holder's row and works from the next Plan.
>
> **Returning.** The holder may return a Term at any time. The owner may recall an Oath, Charter or Banner in Plan. It returns after the next Upkeep. Only a Writ may be passed to a third nation.
>
> **Oath.** Held: the owner's armies may not enter the holder's land or attack the holder's armies or routes. Swapping Oaths at war ends the war and cancels this round's battles between you. *Breaks* if the owner does any of these. The owner loses 2 Renown. The holder gains a Grievance. The Oath flips into the owner's deck as Broken Word (penalty: you cannot give Terms; resolve: send the victim 3 Gold).
>
> **Charter.** Held: the owner's armies don't block or reroute the holder's routes. The holder pays no transit through the owner. If the owner embargoes the holder, the Charter returns. No penalty.
>
> **Banner.** Held: shared sight, and the holder's armies may enter the owner's land. Play (0 Energy): 2 Mercenaries for 2 rounds, paid by the owner. If the owner attacks the holder, it is the Oath rule if an Oath is held, otherwise an ordinary war.
>
> **Writ.** Play (0 Energy): take up to 3 of one good from the owner. If the owner can't pay, they take a Debt Due Issue instead.
>
> **White peace.** A war with no battle, siege or occupation for 2 rounds ends. Neither side needs an Oath.
>
> **Claim.** Claimed land never scores Conquest.

Not shipped: Open Books, Seal of Favour, face-down notes, passing anything but a Writ, and the 18 unique Terms. Design those later, after the base four survive a timed table.

Test first. Run a timed 6-player paper game. Then ask each player, cold, who holds their Oath and who holds their rivals'. If more than one player gets it wrong, cut to Oath and Writ.

## Five-line verdict

1. As drafted, Terms are the v4 offer screen renamed, with three penalties per break: a menu in costume.
2. The real gains are scarcity (each Term exists once) and visibility (a held object), and they are worth keeping.
3. Cut Seal of Favour, Open Books, face-down notes and all passing except Writs; drop Banner's Grievance sharing.
4. Fix the bugs: unique Oaths block multi-war peace, passed Oaths let third parties trigger breaks, and Writ defaults manufacture wars.
5. Ship four public Terms where only the Oath breaks; if a timed table still loses track, fall back to Oath plus Writ.
