# Diplomacy and spies: narrative designer's review

## Verdict

The panel reads like a customs form, and the intrigue section reads like a probability worksheet. Neither feels like sending anyone anywhere. Replace the offer screen with a letter, and the four operations with one agent.

The world bible hands you this. Each nation has a foreign correspondence section: envoys, missions, embassies, delegations and letters. Aio's successors argue over seals, marriages, receipts and inherited signatures. Diplomacy should be the part of the game written in that voice.

## What is clunky on screen

- The first object in a nation's panel is a red "Declare war" button. An embassy does not open with that.
- Ten steppers stand at zero. The panel asks you to build a contract before you know what you want.
- "The offer is empty" and "Start over" are software talking.
- "Steal what" asks for loot before you have an agent.
- Four operations carry their own odds, buttons and refusals. Two buttons are dead, and two lines ask for a territory.
- Nothing shows the relationship: no past betrayal, no pact, no cause for war, no letter from them.

I did not find these two panels' code under the named path, so this rests on the screenshots and rulebook.

## Story or bookkeeping

| Piece | Verdict | Why |
| --- | --- | --- |
| Offer and answer inside Plan | Keep | A letter arrives while you are still deciding |
| Secret treaties | Keep | Secret articles are the best thing here |
| Breaking your word | Keep | The moment players will retell |
| Arrears to old kingdoms | Keep, promote | Paying a garrison to win a province is pure setting |
| Honours | Keep | Humiliation with a name |
| Surety | Cut | A second negotiation about the first one |
| Escrow and instalments | Cut | Accounting |
| NAP and Trade Pact | Merge | Both mean "we are on terms" |
| Embargo | Law only | It is currently a law, a treaty and a peace term |
| Renown and Pariah | Cut | A score nobody can picture |
| Agent caps and counts | Cut | Inventory |
| Three outcomes times four operations | Cut | Twelve numbers for one decision |

## Problems beyond clutter

**Renown is far harsher than it looks.** It starts at 3, and Pariah begins at 2. One exposed agent, or one war without cause, makes you a Pariah. Your screenshot shows a 37% exposure chance. A first spy attempt can hand every nation a cause against you. I doubt that is intended.

**Words collide.** "Grievance" is both an estate's Issue and a cause for war. Call the second one **Cause**.

**Broken Seal has no card text.** It is named as an Issue but is missing from the Issue table.

**The Trade Pact pays twice.** It adds Gold to routes and also has a card paying 2 Gold. Pick the card.

**Estates already judge you.** The Crown hates broken words, the Chancery hates exposed agents, and Merchants hate war with partners. That is a domestic price with faces. Renown duplicates it without them.

## The simplified system

### Letters

1. A letter has three lines: **I ask**, **I offer**, **Sealed as**.
2. Ask and offer each take one thing, or nothing. Choose Gold, one good, occupied land, a Dossier or a captured merchant.
3. The seal is **nothing**, a **Pact**, an **Alliance** or **Peace**.
4. You may have one letter out to each nation per round.
5. The reply is Accept or Refuse. To counter, write your own letter.
6. Everything changes hands at once. Later payments are only spoken promises, and may be broken.

A spoken promise with no enforcement is good drama. Surety and escrow tried to remove it.

### Two treaties

- **Pact:** neither attacks the other, and routes are welcome. Its card pays 2 Gold.
- **Alliance:** a Pact, plus shared sight and passage. Its card calls your ally to war or sends 3 Works.
- Either may be public or secret.
- Either may be renounced openly. It lapses at round's end, with no penalty.
- Each treaty card prints both nations, the round and the place it was signed.

### Breaking your word

- Attacking under a seal puts **Broken Seal** in your deck, naming the victim.
- While you carry it, you cannot sign an Alliance. It costs 1 point at game end.
- Resolve it with 1 Energy and 4 Gold, paid to the victim.
- Ties go to the nation with fewer Broken Seals.

This removes Renown, Pariah and Surety. The deck stays the state.

### Cause

A Cause is a wax mark on a rival's portrait, with one line: "Burned our mill, round 5." War with a Cause is free. War without one puts War Weariness in your deck at once. Peace clears it.

### Peace

Peace uses the same letter, and may carry up to three demands. Show only the demands your war score allows. Hide the score table behind a tooltip. Keep cession, reparations paid at once, Honours and forced annexation. Cut the forced embargo and counter-offer procedure.

### One agent

Spymaster stays: 1 Energy, **send an agent**. You can reach any nation you border or trade with. Your merchants are your cover.

- **To their court:** you read their hand, ledger, army and secret letters.
- **To a territory:** you wreck a development. Where there is none, you stir Disorder.
- **To a fleet:** you keep it in harbour, so blockades still have an answer.

Each nation has one **guard**, placed on the court, a territory or a fleet. It stays until moved, and only you see it.

The attacker sees one line: **70%, unless they are guarding it.** On a miss, nothing happens. Against a guard, the agent is caught and named. The victim gains a Cause.

This keeps hidden contests. It turns arithmetic into reading a person. "They were waiting for us" is a story. "Quiet failure 37%" is not.

Cut Steal, Sweep, Watch as a law, agent placement, security sums and the pickers.

### Old kingdoms

Put **Settle their arrears** on the kingdom's panel: one button, 3 Gold. Show each patron's seal hanging from the kingdom. Players should see who is buying a province.

## Screen sketch

```
 LETTERS WAITING (2)                                    1:41
 [seal] Qolla asks 3 Fuel, offers 5 Gold.     [Accept] [Refuse]
 [seal] Savona proposes a secret Pact.        [Accept] [Refuse]

 -------------------- LORDS OF SIREPIS -----------------------
 [portrait]  "We are on no terms."
             Cause: they took Orr Ford, round 5.

 WRITE TO THEM
   I ask     [ 2 Grain      v ]
   I offer   [ 4 Gold       v ]
   Sealed as [ nothing | Pact | Alliance ]   [ ] secret
                                             [ Send letter ]

 SEND AN AGENT  (Spymaster, 1 Energy)
   [ Their court ]  or click a territory on the map
   70%, unless they are guarding it.

 ......................................  [ Declare war ]
```

Letters waiting sit above everything, on every screen. A sent letter shows as a single line with "Withdraw" until answered. Each dropdown opens a small grid: thing, then amount. During war, "Sealed as" reads **Peace**.

## What to watch in play

- Do one-thing-each-side letters block deals players actually want? If so, allow two, never five.
- Is 70% with one guard enough defence at eight players?
- Do spoken promises get broken often enough to matter, without ending all deals?
- Point targets may need lowering slightly, since Renown's points are gone.
- Removing Renown also removes rewards from Rifts and arrears. Check both still feel worth it.
