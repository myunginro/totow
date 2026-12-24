# Population v2: the 4X designer's review

Lens: a veteran 4X economy designer (Civilization, Victoria, Anno, Endless Legend, Old World).

## Verdict

This is a big improvement. People are now an effectiveness gauge, not a currency. The loop is clean: Grain becomes people, people make Yields work, and armies compete with growth for the same Grain. Sieges finally have teeth.

Four things still break. The opening Grain maths is still in deficit. "Spare Grain" is undefined. Rounding down per development zeroes small Yields. Building a development can lower a territory's output. Each needs one sentence.

## What breaks

**1. Starts are still hungry.** Take a 7-territory start: the Capital at 5 and six others at 2 makes 17 people. They eat 5 Grain. A 4-unit army eats 2 more. Two Farmlands and a Pasture make 5. That is −2 a round, and the 2-Grain stock lasts one Upkeep. Even with a third Farmland, spare is 0, so nothing grows without a Levy every round. That is a chore, not a choice.

**2. "If Grain is left over" is ambiguous.** It could mean this Upkeep's surplus or the stock. If it means stock, a hoard of 10 Grain buys maximum growth while income runs negative. Then the nation crashes into shortage. Growth must read the flow: income minus what was eaten this Upkeep.

**3. Rounding down per development is a cliff.** A +1 Granary works only at 100% fill. A +2 Yield gives nothing below half. Most early Yields are +1 to +3, so most of them do nothing for most of the game. Round the territory's total Yield to the nearest whole number instead.

**4. Developments punish themselves.** A full town at 5 of 5 runs a +4 Steam Mill at +4. Add Tenements (+2 room) and it drops to 5 of 7, giving +2. A finished building that lowers output feels bad. Every completed development should bring 1 person at once, outside the growth cap.

**5. Shortage ordering fights itself.** "Off-road first" and "furthest over half full" can point at different territories. "Over half full" also strips your most effective territories first. That cuts Yields, including Granaries, which deepens the shortage. Use the growth draw in reverse: lowest weight shrinks first, priority region last. One mechanic, two directions.

**6. Disorder every shortage round is a spiral.** A Restless Farmland produces nothing. Its Grain loss causes the next shortage, which brings the next Disorder. Give the Disorder only on the second shortage round in a row.

**7. Two missing rules.** How many people does newly settled or developed Wilds land start with? Do occupied territories' people count for the owner's Prosperity? I suggest 1 and no.

## Placement

National food plus weighted random placement is the right amount of control for a 2-hour game. Food by region is Victoria-grade micromanagement. The siege rule already makes food regional exactly when it matters.

The priority region is weak, though. Doubling one weight among seven territories moves perhaps one person in three. You build a Steam Mill in A, and the people go to B. Make the first new person each round go to the biggest gap in your priority region. Draw the rest at random. Publish the weights: gap size, +1 on road or rail, +2 for a development just finished. The tooltip should show each territory's chance.

## Develop or wait?

Yes, and it has a nice arc. A development fills in about 3 to 5 rounds at 2 growth a round. Early Yields mature, but Yields built after round 9 rarely fill. Riders ignore fill, so they become the late-game buy. Riders also belong in empty territories and Yields in full ones. That gives Develop a placement choice beyond "which offer". This is the best new decision in the rework.

## Sieges

They work now. A besieged capital eats 2 Grain and makes none. It loses 2 people a round, and its garrison melts at 1 Militia per 3 people. Besieging a fortified Farmland denies its Grain to the whole nation. That can tip the defender into a national shortage. Both are good clashes.

Gaps remain. The rule covers food and projects, but not Muster, Develop, Fuel burn or Levy in that territory. Generalise it: "every cost paid in a besieged territory uses only its local store." Works are not stored, so say the local store holds goods only. Say the besieged people leave national demand. Otherwise they eat twice. Last, a capital starving from round 1 is too fast. Give walled territories a starting store of Grain equal to their walls.

## Recruitment

Raising up to 1 unit per 3 people with one Muster is good. Populous core regions become depots far from the front, which makes rail matter. Each unit eats what 2 people eat. So 4 units suppress about 1 person of growth a round. That is the soldiers-versus-workers tension, carried by Grain rather than a manpower pool. Keep it that way.

## No formal Cities

You lose a named milestone that estates, the Dispatch and AI targeting can point at. You keep one hidden threshold, though: Security at 6 people. Land tops out at 5 room, so this is really "a developed town". Make the visual density step happen at 6. The skyline then teaches the rule without naming it.

Prosperity is a fair replacement but small. Room tops out at land 5, towns 9 and Capital 14. A strong nation ends near 45 people, so 4 points against a target of 20. Feeding 45 people plus 8 units needs about 16 Grain a round, so Grain-poor industrial nations finish nearer 30. I'd score 1 per 8.

## Interactions

- **Trade routes.** 9 people reach the cap of 4 Gold. Capitals and full towns become everyone's destination, and starving one is a way to cut a rival's income.
- **Works.** Base Works give about 11 labour at the start. Materiel binds before labour does, which is healthy.
- **Estates.** The Workers' like now means growing. Add a hate: a territory shrinking.
- **Dispatch migration.** It should bypass the rate cap, not capacity. That makes it a catch-up valve.

## Minimum UI

- Every territory: a people bar against capacity, with a tick at 6.
- Each Yield icon: "+2 of +4".
- The Grain line: income, armies, people, spare (flow), and growth with its cap.
- The growth forecast: the guaranteed destination, plus chances for the top three.
- A shortage warning naming who shrinks.
- Under siege: the local store, and "starves in N rounds".
- The Muster preview: maximum units, and which limit binds (people, Works, Materiel or Fuel).
- Prosperity: "37 of 40 to the next point".

## Rule changes

1. People eat 1 Grain per 5, rounded down. The Capital makes 1 Grain. Every start includes at least 3 Grain territories. Target: spare 1 to 3 at the start.
2. Spare Grain = this Upkeep's income minus what was eaten. The stock is never read.
3. Fill is applied to the territory's total Yield, rounded to nearest.
4. A finished development brings 1 person at once, outside the growth cap.
5. The first new person each round goes to the biggest gap in the priority region. The rest are drawn with published weights: gap, +1 road or rail, +2 new development.
6. Shortage removes people by the reverse growth draw, priority region last. A Disorder comes only on the second shortage round in a row.
7. New territories start with 1 person. Occupied territories' people score for nobody.
8. A siege applies to every cost paid in the territory, goods only. Walled territories start a siege with Grain equal to their walls. Besieged people leave national demand.
9. Prosperity is 1 point per 8 people.
10. The visual city step happens at 6 people, matching Security.
11. Dispatch migrants ignore the growth cap but not capacity.
12. Workers hate: any territory shrinking.
13. Fix "cities of other nations" in Trade routes to "territories".
