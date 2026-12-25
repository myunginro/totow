# Open war, the radar and the deal table: military designer

*Desk review only. Nothing here has been simulated or playtested, and every number is a first guess to tune.*

## 1. Verdict

Right instinct, but as written it is **permissive, not emergent**: "invade whenever" is emergent only if the price is printed. In v4 a stab is nearly free. A 3-person farm defends with **one Militia**; **Claim** makes it yours two rounds after crossing; **Conquest pays 2 points**, so two quick Claims are a tenth of a 20-point game.

Defender edge and upkeep don't touch these. Price them, and this beats the Envoy package: one screen, no value table, CPUs can score yes or no. It isn't an alternative to the Grievance ledger; the ledger is its per-nation memory.

## 2. Open war: the costs, with numbers

**A war state still exists, derived.** War Weariness, the Merchants' hate, the Army's "four rounds at peace" and war score all need one:

- A pair is **Hostile** from its first hostile act (attack, occupy, Claim, blockade, or entering owned land without Open Border) until End War or 3 quiet rounds.
- Hostile armies fight when they meet; others pass on wild land unless ordered to **Engage**.

**Defender advantage.** The edge cap of 3 already stops the infinite turtle: envelopment (+2) and a card (+1) match a fort on hills. Add:

- **Home ground: +1 edge** in a territory your nation owns. Equal armies, defender Holding at home: about 66/34, so an attacker needs about 1.5 to 1 or a flank.
- **Wary garrisons:** +1 Militia against you per Grievance that nation holds against you, max +2. The first stab is cheap; the second needs a real army, which pays real upkeep.

Walls stay; artillery already breaks a capital in a round or two.

**Distance upkeep.** Distance is counted in territories from the army to your nearest owned, unbesieged territory. Your own rail and land under an Open Border count as distance 0.

| Distance | Upkeep |
|---|---|
| 0 | 1 Grain per 2 units, as now |
| 1–3 | Also **1 Gold per 4 units (round up) per step** |
| 4+ | Pay as for 3, and **out of supply**: −1 morale a round, as for hunger |

An 8-unit army pays 2, 4, then 6 Gold a round, against income of about 4–6. A Quartermaster halves it; a shortfall is Debt Due. Claimed land becomes home, so war **creeps**: take a border, supply moves up, push on.

**War score is the conquest currency.**

- Battle won: +2, but **only if the loser fielded 2 or more units or a walled garrison**.
- Each occupied territory: +1 a round. Each blockade: +1 a round.
- **Claim spends net war score:** 3 for a territory, 5 for a wonder's territory, 8 for a capital.

A stab on an undefended farm earns no battle score, so the attacker sits **3 Upkeeps**, paying Gold, before Claiming, and the defender has three rounds to answer. Beating their field army first (+2) cuts that to one. Break the army, then take the land.

**Conquest is held, delayed and smaller.** Land taken from a player, by Claim or in an End War deal, scores **1 Conquest point once you have held it for 3 Upkeeps**. Land given outside End War never scores Conquest.

**Turtling versus a stab-fest.** Expect **predation on the weak and stand-offs between the strong**: historically right. Armies still come out because idle armies eat growth Grain, the Army hates four rounds without a battle (old kingdoms and Horrors satisfy it cheaply), and wonders sit in the fog. The risk is the strong snowballing on the weak, with only Last Bastion as a backstop. Sim-test it.

## 3. The radar (military view)

- **Aggression:** unprovoked hostile acts, last 6 rounds. At 3+, all garrisons get +1 Militia against you.
- **Faithfulness:** treaties kept minus broken. At 0, Pledges to you don't bind.
- **Commerce:** active routes. At 3+, routes into you pay +1.
- **Cut Ambition:** "attacking you is free" is a leader brake, which the principles forbid. **Cut Rationality:** nothing measures it.

Use a 6-round rolling window, not decay. On a phone: a four-pip diamond on each banner. The radar is the ledger's global summary.

## 4. The deal table

X-for-Y with yes or no is enough. Diplomacy resolves before Movement, so **"Non-aggression, 1 round, for 4 Gold"** sent with your army on their border is an ultimatum, free. Let the composer link a deal to an army order: "if refused, march".

- **End War:** occupations return unless a Territory line keeps them; armies leave next round; war scores reset.
- **Open Border** is access plus supply. Revoking it takes effect at next Upkeep. A guest that attacks its host breaks the treaty.
- **Give Territory:** occupied land given with End War counts as a Claim. Other land arrives with Disorder and never scores Conquest.
- **Materiel and Fuel** to someone's enemy is proxy war. Good.
- **Missing:** **Withdraw from region X**. Cut nothing.
- **Countdown:** no Give Territory, and no new Pledges. Gold and goods are capped at 4 per pair. End War stays open.

## 5. Estate reactions

Signal, not noise, if they reuse existing likes and hates at ±1 and never become a new table.

- **Nobility:** hates Give Territory (already printed).
- **Army:** hates End War while you lead the war score by 3 or more, the "stab in the back" myth.
- **Industrialists:** hate giving Materiel or Fuel.
- **Merchants:** like an Open Border with a trading partner.
- **Crown:** likes any signed deal.

People: land given away puts Disorder in its old region.

## 6. Treaties: what is X?

Reputation alone is worthless in rounds 12–14. X must be **points**, like Twilight Imperium's Support for the Throne.

- Each nation owns one **Pledge**. Give it in a deal. The holder scores **+1** while holding it, and loses it if the holder attacks the giver.
- Breaking a Non-aggression deal also gives the victim **+3 war score at once** (a Claim's worth) and a Grievance.

Treaties live on the relations row, not in the deck.

## 7. Alternative

**Priced peace.** Free X-for-Y in peacetime; while Hostile, End War deals are capped by v4's peace table, so the side ahead asks only what its lead pays for. It stops "End War for 1 Gold" laundering a gift, and keeps war score meaningful beyond Claim.

## 8. My version

1. **Hostile** from the first hostile act until End War or 3 quiet rounds; hostile armies fight on meeting.
2. **Home ground** +1 edge (cap 3). **Wary:** +1 Militia against you per Grievance held, max +2.
3. **Distance upkeep:** 1 Gold per 4 units per step from home, max 3; beyond, −1 morale a round. Own rail and Open Border land are home.
4. **War score:** +2 per battle against 2+ units or walls; +1 a round per occupation or blockade.
5. **Claim** spends 3 net war score (wonder 5, capital 8). **Conquest:** 1 point per player territory held 3 Upkeeps.
6. **Deals:** X for Y, yes or no, in Plan. Terms: Non-aggression (N rounds), End War, Gold, Materiel, Fuel, Open Border, Withdraw, Territory, Pledge.
7. **Pledge:** one per nation, +1 to its holder, lost if the holder attacks the giver. Breaking Non-aggression: victim +3 war score and a Grievance.
8. **Countdown:** no Territory or Pledge; goods capped at 4 per pair.

## Five-line verdict

1. Open war works only if a stab's price is printed; v4 makes it free (1 Militia, a 2-round Claim, 2-point Conquest).
2. Price it with home ground +1, Wary garrisons, and Gold upkeep per step from home.
3. Make war score the conquest currency: no score for beating one Militia, and Claim costs 3.
4. X-for-Y with yes or no is enough. Diplomacy before Movement turns it into ultimatums at no extra cost.
5. Make X points, as TI's Pledge does, because reputation is worthless in the last two rounds; cut Ambition, a leader brake.
