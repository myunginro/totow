# Cards × round flow: conflicts and resolutions

This is the card-engine designer's review of round_flow.md. I accept simultaneous Plan/Resolve in full.

## 1. Reaction vs "no off-turn plays": round flow wins
**Resolution:** the keyword **Reaction** becomes **Standing**.

> **Standing:** played during Plan, paying its cost. It lies face down and triggers automatically during Resolve when its condition is met, then it is discarded (or Exhausted if marked). If it doesn't trigger, it goes back to your hand at the next Plan.

This is the same contingency model as round flow's Scout call-off, so it adds no new concept.

- **Change of Orders** (Standing, cost 0, Exhaust). Name an army or fort and give it a second posture for one named approach, for example "if Flanked, Counter". Postures are already pre-committed, so this buys a branch, not a peek. Upgrade: not Exhaust, costs 1.
- **Black Chamber** (Standing, cost 0). The first operation against you before the next Plan rolls at +3. Upgrade: every operation this round.
- **The counter:** a Dossier reveals armed Standing cards.
- **CPU:** arm Change of Orders on the most-threatened army (threat_map), keyed to Flank if the enemy has cavalry, otherwise Assault. Arm Black Chamber when rival agents are present.

**Edit in cards.md:**
- §3.5: the keywords become Retain, Exhaust, Standing.
- §3.6: rewrite both cards.
- §3.8: the Reaction hook becomes `battle` reading armed contingencies.
- §6: drop the interrupt-UI risk.

## 2. Every face tagged Now or Order: accepted
- **Order:**
  - Land Grant
  - Envoys
  - Expedition Grant
  - Old Map
  - Forced March
  - Charter when the route goes to a rival (Now to a neutral partner)
  - the expulsion part of Secret Police
- **Market-timed** (Now, cleared at the beat 3 Market):
  - **Trade Fair** becomes a standing sale outside export capacity.
  - **Speculation** becomes a Retain **limit order** ("buy up to 3 Materiel if price ≤ X"). This is a better card, and it drops the CPU timing hack.
- **Now:** everything else, including all Measures. Rites and Signatures are tagged by their owners.

**Edit:** add a Now/Order icon column to §3.6, and an hourglass under the Energy gem in §3.5.

## 3. Fizzles: one amendment
Energy is paid at queue and Gold and goods are refunded on a fizzle: accepted. But a **fizzled card should return to your hand next round**, instead of round flow's random Prepare 1. Otherwise a contested Old Map or Charter (both Exhaust) is lost for nothing, and a contested Settle burns its Land card for the cycle. Fizzled Land cards count toward the Land refill. This needs one sentence in each doc.

## 4. The 4th Energy
- **The conflict:** round flow allows Ministers at Diet 3, plus an Early Minister for Renown (Support 4). MERGED Support values put almost everyone at 5 by Diet 3, so the 4th Energy becomes a flat step at round 3.
- **Resolution, combining both:**
  1. **Ministers from the round-6 Diet.**
  2. **Early Minister** (2 Renown) lowers the threshold to Support 4 but doesn't move the date.
  3. **The round-10 floor** gives everyone 4.
- **The resulting curve:** 3 Energy in rounds 1–5, 4 if earned from round 6, 4 for all from round 10. That gives a 4-round window to win, plus a floor for a nation whose estates collapsed.
- **Edit:** cards.md §3.2 and §5. Flag to Society: the Minister date.

## 5. Works are turn-scoped
No conflict. **Edit:** "+N Works **this turn**" on Administration, Overtime, Royal Decree, Rail Bonds, Union Pact and Mass Production. Leftover Works already convert to Gold at 3:1, which makes Administration's "+2 Gold" half redundant, so it becomes **"+2 Works or Calm 1"**.

## 6. Offers as dispatches
Finds and Measures arrive as dispatches at the next Plan, and Gifts are picked in the Diet phase. The offer-or-Retire rule is unchanged. **Edit:** the "When" column in §3.3.

## 7. Renown
- Coronation (+3) and Living Legend (+1) fit the cap of 10.
- Patriotic Appeal and the Rally spend both cut weariness by 2, but they convert in opposite directions (the card buys Renown with a Court slot; the spend uses up Renown). Keep both.

## 8. A new name collision (please fix in round_flow)
"Order" is now both the timing tag on every card and the renamed loyalty Hold. Keep **Order** for the tag (the most visible use) and rename loyalty Hold to **Grip** (Grip vs Pull). Hereditary Estates and Sanctuary then read "+1 Grip". Diet costs on cards ("Workers −1 at the next Diet") are queued **Complaints**.

## 9. Lockstep
- Refills use the per-player RNG stream.
- Market cards read the snapshot price.
- Standing cards are hidden plan commands, like postures.
- A 3 Land + 2 Court hand fits the 150-second Plan.

## Summary of cards.md edits
1. Reaction becomes Standing; rewrite two cards.
2. Now/Order tags.
3. A fizzled card returns to hand.
4. Ministers from round 6 and a 4th-Energy floor at round 10.
5. Works this turn; Administration's new choice.
6. Dispatches.
7. Speculation becomes a limit order.
8. Loyalty Hold becomes Grip (a request to round flow).
