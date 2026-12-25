# Open war, radar and deal table: a strategy UX review

Desk review of rulebook v4 and the brief. Nothing was played, prototyped or checked in code. All numbers and timings are starting guesses.

## 1. Verdict

This is the easiest direction yet to learn: invade, promise, swap, be remembered. It beats Envoys on rules load, though the deal table is really v4's offer screen with fewer terms and no counter. That is fine.

Today it is permissive, not emergent. Emergence needs costs a player can see before acting and rivals can exploit after. Keep the Grievance ledger as the per-pair memory.

v4 still assumes a war state: War Weariness every third round, the Army's hate of peace, the Merchants' hate of war, peace cancelling battles, war score itself. Define one quietly: a **feud** opens at the first battle and closes after three rounds without one, or by truce.

## 2. Open war

Defender edge plus distance upkeep is not enough. Distance punishes far campaigns, not the neighbour stab, which will be the common attack. The defender edge is already in v4 and the attacker picks where to strike. Expect border turtling between equals and pile-ons on whoever just lost a battle.

Starting numbers:
- Count distance in territories from your nearest owned one; mini-hexes are too fine for a phone.
- Adjacent: normal. Two away: double Grain upkeep. Three or more: double, plus 1 Gold per 2 units.
- Your own rail counts as no distance.
- Keep the defender's +1 for holding and add +1 on home soil, inside v4's cap of 3.
- Entering land without a feud or a shared treaty: Aggression +1.

Show supply while painting the frontage: tint the reachable hexes and print "Upkeep here: 4 Grain (+2)".

## 3. The radar

| Spoke | Verdict | Effect at high or low |
| --- | --- | --- |
| Aggression | Keep | High: neighbours' garrisons +1 against you |
| Faithfulness | Keep | Low: breaking a treaty with you costs nothing |
| Commerce | Keep | High: routes into you pay +1 |
| Ambition | Cut | "Attack the ambitious for free" is a leader brake, which v4 rules out |
| Rationality | Cut | Nobody can say what moves it |
| Piety | Cut for now | The Clergy already covers it |

Three spokes do not make a radar. So **do not use a radar as the reading surface**. On a phone, seven rival radars are unreadable, shape area misleads and labels eat the space.

- Each trait runs 0 to 6. At 4 or more it becomes a named badge: **Warlike**, **Trusted** or **Faithless** (1 or less), **Merchant power**.
- Rival banners show badges only.
- Tapping a banner opens three labelled bars, the threshold marked, and the last three causes.
- Save the radar for the end screen.

Scores drift 1 step toward the middle every third round; Faithfulness recovers only by keeping treaties. No per-region radar: per-pair memory is the Grievance list.

"Most X" objectives invite last-round farming and ties. Use "hold the badge at game end".

## 4. The deal table

X-for-Y with yes or no is enough if the sheet allows two chips a side.

```
 To QOLLA    [Warlike]           1:10
 YOU GIVE            YOU GET
 [3 Gold]            [Ash Hills ▸]
 [+]                 [+]
 -----------------------------------
 Your estates   Merchants +1
 Their likely   Nobility hates ceding
 If signed      Army 2's order halts
 [ Send ]                  [ Close ]
```

**Territory picker.** One full-height popup with tabs **Theirs** and **Yours**.
- Open zoomed to the shared border, not the world.
- Legal territories are lit. Tapping a dim one says why.
- A list mirrors the map, since small clumps are bad touch targets.
- Theirs shows only what you have seen, stamped "last seen round 6".
- The selection card shows output, people, walls, wonder and your score change.

Never grey out a request according to their hidden stocks. That leaks the ledger.

**Cut and merge.** "End war" becomes **Truce**: it closes the feud, ends occupations and resets war score. Keep non-aggression, passage, goods and territory.

**War score and Claim.** Claim stays the forced path for occupied land. Yes/no is voluntary. A truce may demand occupied land only up to war score. Land given outside a truce keeps v4's three-round scoring delay.

**Collusion.** A minimum price is useless, since 1 Gold disguises any gift. So: no one-sided deals; every signed deal is announced in full; during the countdown only truces, with no goods or land.

**Timing under simultaneous Plan.**
- Offers leave instantly and are answered in the same Plan.
- One outgoing offer per round. At eight players you could still receive seven; show a numbered envelope and queue them.
- Sending closes at 0:45, answering at 0:15.
- In Ready mode an incoming offer un-readies you.
- Offered goods are reserved on sending and returned on no.
- Silence means no, without penalty.
- Non-aggression applies at once. Conflicting orders halt, and the sheet says which before either side agrees.
- Goods and land move at Deliveries. Nothing is spendable this Plan. If the land is occupied by then, the whole deal voids.

Never open an incoming offer over a frontage being painted.

## 5. Estates and people

Useful only if rare and exact. Show nothing computed from the other side's hidden favour; print their public likes and hates instead.

- Ceding land: Nobility −1, and people transfer with a Disorder Issue as usual.
- Signing non-aggression: Crown +1; Army −1 if you have a feud with no one.
- Selling Materiel or Fuel to a Warlike nation: Workers −1.
- Truce while ahead on war score: Army −1, Merchants +1.

For the people, use Restless, not a new meter. Cap deals at one favour change per estate per round, and give nothing for re-signing a pact with the same partner, or players will farm it.

## 6. Treaties

X is concrete and printed: a **5 Gold forfeit** to the victim (a Debt Due if unpaid), Faithfulness −2 and a Grievance. They live on the relations row, not in the deck. Painting into a partner's land turns the hexes red and needs hold-to-confirm: "Breaks pact: 5 Gold, Faithless."

## 7. A variant worth testing

Keep yes/no, but let "No" carry one optional chip: **Want more**, **Not that** or **Never**. It costs no second trip and teaches the sender what to try next. I would ship this over strict yes/no.

## CPU opponents

The small term list makes this easy. A CPU values each chip by its own need, adds its estate changes and the threat on its border, and answers in two or three seconds with a reason chip. It never signs away a winning score to another, sends at most one offer to a human per round, and does not repeat a refused offer for three rounds. It reads badges exactly as players do.

## 8. Concrete version

1. Invade anyone. A feud opens at the first battle; three quiet rounds close it.
2. Distance upkeep and home edge as in section 2.
3. Three traits, 0–6, shown as badges; effects as in section 3.
4. One offer a round, free of Energy, up to two chips a side, both sides non-empty.
5. Chips: Gold, Materiel, Fuel, territory, non-aggression (3 or 5 rounds), passage, truce.
6. Yes or No, with an optional reason. Locks at 0:45 and 0:15.
7. Breaking non-aggression or passage costs the printed forfeit.
8. Countdown: truces only.
9. Your estate effects are previewed exactly.

**Test first:** can a new player send a land swap in under 30 seconds, answer one in under 10, and say what breaking a pact will cost?

## Five-line verdict

1. Prototype it: simpler than Envoys, but it stays permissive until the neighbour stab has a visible price.
2. Replace the phone radar with three badges; cut Ambition and Rationality.
3. X-for-Y works with two chips a side, a border-zoomed two-tab map and a reasoned No.
4. Pacts must halt conflicting orders at signing, with send and answer locks on the clock.
5. CPUs can play it easily; gifting, pile-ons and estate farming need playtests.
