# Population v2: the wargame and logistics designer

Lens: Here I Stand, Paths of Glory, Hearts of Iron, Twilight Imperium. I ask what limits an army, what war costs the people, what a siege actually denies, and whether the prize can be priced.

## Verdict

Most of my v1 complaints are fixed. Battles cost no people. Growth reads Grain without spending it. Manpower is a Muster cap, not an upkeep penalty. Garrisons come from people, not developments. Mercenaries ignore the cap. That is a clean base.

The new siege rule is the right idea and the wrong size. As written, besieging a capital empties it in two rounds and can make it rebel. Armies also never go hungry; only people do. Both need one sentence each.

## What works

**Recruitment is a flow, not a pool.** A Muster raises up to 1 unit per 3 people in the region, and people are never spent. This is Paths of Glory replacement points, not Hearts of Iron manpower. For a 2-hour game that is correct. Nobody tracks a depleting stock.

**The binding constraint moves around.** Take a typical region of 9 people: 3 places. Infantry at roughly 3 Works means 3 units eat 9 of about 12 labour. Early, labour binds. In a small frontier region, places bind. Late, with a 20-person capital region and 7 places, cost and Energy bind. Artillery and armoured trains are limited by Fuel and Materiel. That rotation is exactly "the most restricting thing wins".

**Guns versus butter through Grain.** A unit eats as much as 2 people. Armies eat first. A large standing army therefore eats your growth. No leader brake is needed.

**Garrisons drain with the siege.** 1 Militia per 3 people, and each siege round costs a person. The starving city weakens itself without a special rule.

**Sieges as cash-flow cuts.** The local store is lovely. A besieged capital's 5 Works and Gold vanish from your ledger but are not destroyed. The defender feels it now; the attacker gains nothing until the walls fall. That makes relief worth an offensive.

**Routes respond for free.** Route income reads destination people, and routes avoid foreign armies. Besieging a rival's trading town hurts every nation sending caravans there. That is a third-party lever, and it emerges.

## What breaks

### 1. Capitals starve in two rounds

The Capital produces no Grain. Under the new rule its people eat only local Grain, which is zero. Demand meets supply only when nobody is left.

Rough numbers, round 6. Capital has 8 people. The nation owns 9 territories, so the shortage cap is 3 a round. Add the siege's 1. That is 4 people a round. The capital is down to 1 or 0 people by the end of round 2. Base walls fall in 3 rounds. So the people die before the walls do.

Worse, the worst-hit territory takes a Disorder Issue each round. Two Disorders make a territory rebel. A capital could break away to an old kingdom from a 2-round siege. That is a game-ending swing from one army sitting still.

Cities held because they stockpiled. The game needs **provisioning**: a store inside the walls, filled from national Grain in peacetime.

### 2. Armies never starve

Armies eat first, then people shrink "until demand meets supply". So a 20-unit army eating 10 Grain on an 8-Grain economy is always fed. The people pay, at a slow capped rate, for many rounds. A warmonger can run an army it cannot feed indefinitely, taking one Disorder a round.

Armies that outgrow the harvest should melt. People should starve only for their own shortfall.

### 3. Siege scope is vague

Several gaps need one line each:
- Does an army inside the walls eat from the national pool or the local store?
- Do the capital's people count toward the region's Muster cap while it is besieged?
- Mercenaries "arrive at your capital". Can you hire them into a besieged capital with national Gold? That breaks the cut-off.
- When the walls fall, who gets the local store?
- Does local starvation count against the national 1-per-3 cap?

### 4. Occupation is soft on people

Occupied land produces nothing, but nothing says its people stop eating or stop scoring Prosperity. If they keep scoring, occupation costs the defender no points. Occupied wonders score nothing; occupied people should match.

### 5. Burning the land is under-specified

"Burning (razing) takes 2" reads as an extra effect of razing. Make it an alternative verb, with loot, so it is a choice. Its real use is denial: fewer recruits, thinner routes.

### 6. Capacity can drop under people

Razing Tenements or a national development going dormant lowers capacity. Nothing says what happens to people above it. Effectiveness above 100% must not exist.

### 7. Muster edge cases

A region with 2 people raises 0 units. A new colony could never defend itself. Ships need a ruling. And Muster is region-level while sieges are territory-level, so name where units appear.

## Placement and frontage

Weighted random with one priority region is the right control for a wargamer. I want to rebuild a war-torn frontier, and the priority mark does it. Region-by-region food would add a logistics layer the siege rule already gives me, in the one place it matters.

Frontage needs 1 unit per mini-hex, so people now set how wide a front you can raise per round. Small nations mass; crowded ones screen. That geometry holds.

## Numbers over 14 rounds

Start: 15 people, 1 Prosperity point. Growth at 1 per 3 territories, Grain permitting, is about 1.5 a round. Round 14: roughly 35 people, 3 to 4 points out of 20. A sacked capital of 10 people is 1 point. A cession is 2. So war targets land and wonders, and people are the multiplier on what you take. That is the right weight.

Watch the start. With 2 Farmlands and a Pasture, 5 Grain feeds 15 people (4) plus a 4-unit army (2) only at a deficit of 1. Nations without 2 Farmlands open in shortage. Simulate this.

## Minimum UI

- On each walled territory: a store icon with rounds of food left.
- On a besieged territory: walls progress, local store, people lost per round.
- The Muster panel: places available, and which resource limits the count.
- The garrison number on every undefended territory.
- A warning when army upkeep exceeds Grain income.

## Rule changes

1. **Stores.** Each walled territory holds up to 2 Grain per Walls level. At Upkeep, when not besieged, it refills from national stock. Capital: 6 Grain.
2. **Local famine.** In a besieged territory, starvation takes at most 1 person a round, on top of the siege's 1. It is outside the national cap and causes no Disorder Issue.
3. **Garrison eats inside.** Units inside a besieged territory eat from its store first, at 1 Grain per 2 units.
4. **Nothing comes in.** No national goods, Gold or mercenaries enter a besieged territory. Mercenaries arrive at your nearest unbesieged territory.
5. **Muster under siege.** A besieged territory may Muster only from its own people, paid from its own store.
6. **The sack.** When walls fall, the attacker loots half the local store. The rest is lost.
7. **Hungry armies desert.** If Grain cannot cover army upkeep, 1 unit per 2 Grain short deserts, your choice. People shrink only for their own shortfall.
8. **Muster cap.** At least 1 unit. Count only owned territories not Restless, occupied or besieged. Ships count. Units appear in one chosen territory. Units are never projects.
9. **Burn the land.** An occupying army spends its round to raze one development or burn the land: −2 people (minimum 1), loot 2 Grain, +1 war score.
10. **Occupied people.** They do not eat, grow, count for Muster or score Prosperity.
11. **Over capacity.** People above capacity leave 1 a round, with no Issue. Effectiveness caps at 100%.
12. **Playtest variant, later.** A territory cut off from your capital by enemy frontage counts as besieged even without walls.
