# Woven diplomacy: a strategy UX review

## Verdict

Yes, remove diplomacy as a system. Do not remove it as a surface. Players still need one place to see who offered what, and who keeps their word.

My answer is one gesture and one card. Drag anything onto a banner. A signed Oath is a card in both decks.

This is a desk review of rulebook v4 and the last review. I did not playtest or check the code.

## Where the obvious ideas fail

- **Treaties only as drawn cards.** If peace waits on a draw, players blame the shuffle. Offering must always be possible.
- **A Grievance as a card.** A just cause buried in your discard is unreadable. It clogs a hand of five if held. Make it a badge.
- **Reputation through estates alone.** Each nation has only four common estates. Some have neither Crown nor Merchants. Renown must stay the universal signal.
- **No screen at all.** A two-sided swap has to be composed somewhere. Compose it on the banner, not in a form.

Two rulebook conflicts would also confuse players. Treaty cards cost 0, and the Non-Aggression card draws. Yet "cards that cost 0 never draw". Offers also "bind at once", while step 4 says offers are answered. Pick resolution time.

## What can go

| Removed | What already does the job |
| --- | --- |
| Offer screen and diplomacy panel | Banners, map and resource bar |
| Trade Pact, Non-Aggression Pact, Alliance | One Oath card |
| Surety, escrow, multi-round payments | Send again next round |
| Broken Seal, Pariah | Renown, Cause, Crown's hate, player memory |
| Secret treaties, shared Dossier | Secret orders already allow treachery |
| Spymaster, agents, caps, Watch, Sweep | Routes, borders and intrigue cards |
| Declare war button | Painting a frontage on their land |
| Embargo as a treaty | Closing a route on the map |

## The screen

Rival banners are always on screen, even under fog. They are the only new home, and they already exist in spirit.

```
 [QOLLA 9]        [VASK 14]          [SIREPIS 12]      [Old: Ambra]
 Renown ooooo     Renown oo          Renown oooo       arrears 3
 OATH with you    AT WAR, budget 6   CAUSE (yours)     relations 4
 (1) parcel in    broke oath, r7
 ----------------------------------------------------------------
                               MAP
 ----------------------------------------------------------------
 Gold 9  Grain 4  Materiel 2  Fuel 3        Energy 2/3     1:12
 [Region] [Region] [Oath: Qolla] [Incite] [Issue]
```

**Send.** Drag the Gold icon onto Vask. A parcel tag opens under that banner, showing 1 Gold. Scroll or click to add more. Release, and you are done.

**Ask.** Drag from their side onto your resource bar, or click their banner and click a good. Land is dragged straight from the map.

```
 To VASK
   you give   4 Gold
   you get    hill territory (outlined on map)
   [+ Oath]
   Your Crown +1 if signed.
                                   [Seal]
```

**Accept.** An incoming parcel drops under the sender's banner. Hover to see it on the map and ledger. Click the seal, or ignore it. To counter, drag something in; the parcel flips back to them.

**Read.** Banners show Renown pips, Oath, war, Cause and last betrayal. Lines between banners show Oaths among rivals. The reveal news strip lists every delivery, signature and betrayal.

**No drag.** Click an item, then click a banner. This covers touch, controllers and trackpads.

## How deals, trust and betrayal still happen

A deal is a parcel with things on both sides. A gift is a parcel with one side. A threat is said aloud.

Trust is visible history. An Oath is a promise with a face on it. Betrayal is simply marching.

When your frontage touches an Oath partner's land, it turns red. A tag reads "Breaks your Oath: -3 Renown. Your Crown -1." Hold to confirm. The victim sees nothing until Reveal.

That warning matters. Nobody should betray by mis-drag.

## Spying

Spying needs a way in. A route or a shared border is that way. Your standing route shows the partner's stocks on their banner.

Intrigue becomes ordinary cards from the Dispatch and Market: Rob, Wreck, Incite. Drag one onto a reachable building or banner. The card shows one number: "60%". On failure you are named, lose 1 Renown, and they gain a Cause.

The defence is to close the route on the map. You lose its income too.

The cost is real. Spying now depends on draws. I accept that, because it is optional pressure, unlike peace.

## Risks

- **Kingmaking by gift.** Nothing here stops it. Public deliveries make it visible. Land gifts already score nothing for 3 rounds. Test countdown gifting before adding a ban.
- **Staged wars.** Two friendly battles can buy Conquest points, and winning earns Renown. Rule 8 blocks the quick version, not patient collusion.
- **Discoverability.** Drag targets are invisible to new players. Dragging any item should light every legal banner. Empty banners read "drop to offer".
- **Accidents.** A dropped good must not send instantly. It stays editable until 0:30.
- **Volume.** Eight players can mean seven incoming parcels. One per pair keeps that bounded.
- **Clarity at Reveal.** A betrayal, a delivery and a spy can land together. Play them in resolve order on the map.

## Exact rules

1. **Send.** In Plan, put any goods, Gold, land or captured merchants on a rival's banner. You may ask for theirs. *Replaces the offer screen.*
2. **One parcel per pair.** Either side edits it, which passes it back. Offered goods are reserved. *Replaces counter-offers and multiple offers.*
3. **Seal window.** Parcels change until 0:30; then only accept or ignore. Ready mode adds a 15-second window. *Replaces "answer any time".*
4. **Delivery.** Accepted parcels sign at step 4 and goods move at step 6. Nothing received is spendable this Plan. *Replaces instant binding and escrow.*
5. **Oath.** A parcel may carry an Oath. Both decks gain it. While it stands: no attacks, shared sight, routes +1 Gold. *Replaces all three pacts.*
6. **Aid.** Play the Oath card for 1 Energy: send 3 Works, or join your partner's war with cause. *Replaces treaty card effects and Defensive Alliance.*
7. **Leaving.** Pay 1 Energy on their banner; the Oath ends next round. Attacking sooner costs 3 Renown and gives them a Cause. *Replaces terms, Surety and Broken Seal.*
8. **No friendly spoils.** A nation under Oath with you in the last 4 rounds gives no Conquest, Honours or battle Renown. *New hook against staged wars.*
9. **Peace.** A parcel carries a white flag. War score shows as a budget; affordable land highlights on the map. *Keeps war score, replaces the peace screen.*
10. **Cause.** A sword badge on their banner. War without it costs 2 Renown. *Replaces the Grievance list and avoids the estate Issue name.*
11. **Old kingdoms.** Drag 3 Gold onto their banner to pay arrears. *Same gesture, same relations rules.*
12. **Intrigue.** Rules as in the Spying section. *Replaces the whole Intrigue section.*

Rule 7 is also a small, good Energy decision: leave politely, or keep your Energy and pay in reputation.

## Test first

Use a paper or click prototype with a real timer. These targets are my guesses:

- A new player sends a gift in under 8 seconds, unprompted.
- Anyone answers a parcel in under 5 seconds.
- After Reveal, players can say who betrayed whom.
