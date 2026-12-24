# Population v2: the Eurogame designer

**Verdict:** the structure is now right. People are effectiveness, not a currency, and armies compete with growth through Grain. But three things undercut the decisions. Effectiveness is a ratio, so building dilutes. Grain, not capacity, binds almost every nation. And base Works makes labour too plentiful for factories to matter. Each needs one rule change, not a new subsystem.

## 1. Capacity versus effectiveness: the ratio fights the player

Scaling Yields by people ÷ capacity has three defects.

- **Building dilutes.** Every development adds capacity. A full 3/3 Farmland with a Granary drops to 3/5 when you add a Steam Mill. The Granary gets worse the moment you build.
- **Rounding down kills small Yields.** Most Yields are +1 to +3. A +2 Granary at 4/5 gives 1. A +1 Yield gives 0 anywhere below full.
- **It is circular for housing.** Tenements is a Yield of "+2 room". If Yields scale with fill, its room depends on a fill that includes its own room. Riders also add housing, so a Telegraph Office lowers the Granary next to it.

The Euro fix is staffing, as in Through the Ages or Anachrony. People fill base capacity first, then each Yield's housing in build order. **A Yield works once its own housing is full; otherwise it does nothing.** No division, no rounding, and new buildings never dilute old ones. The bar becomes segments: base, then one notch per building, lit or dark. Riders add no housing.

This also answers "develop or wait?" well. A new mill is dark until 1 or 2 people arrive. So you build where growth is going, which makes placement and the priority region a real decision.

## 2. Grain binds, capacity doesn't

Rough maths with the current numbers, for a median nation:

| | Round 1 | Round 13 |
| --- | --- | --- |
| Territories | 6 (Capital, 2 towns, 3 land) | 15 |
| Capacity | 8 + 10 + 9 = 27 | about 56 base + 15 housing = 71 |
| People | 15 | limited by Grain |
| Grain income | 1 Farmland, 1 Pasture: 3 | 4 Farmland, 1–2 Pasture, Granaries: about 12 |
| Army eats | 4 units: 2 | 8 units: 4 |
| People eat (1 per 4) | 4 | at most 32 people: 8 |
| Result | **3 short: famine in round 1** | **fill about 45%** |

Two problems follow. A typical start starves, because only Farmland and Pasture make Grain and the Capital makes none. And late game, people settle near 4 × (Grain − army). Capacity is never reached, so development housing is irrelevant. Placement weighted to "biggest gaps" spreads people evenly at 45%.

Prosperity then rewards farms, not development. One point is roughly 2.5 net Grain. The Build plan becomes the Farmland plan.

The good arc is: **Grain binds early, housing binds late.** Early you farm and grow; late your surplus piles up for Expand, deals and the Workers' like, and you build to make room. To get there:

- Farmland makes **3 Grain**. The Capital makes **1 Grain**.
- People eat **1 Grain per 5**, rounded up.
- Base capacity: Wilds 1, land **2**, towns **4**, Capital 8. Starting land is then full, so the first new people staff buildings.

Round 1 with two Farmland: 7 Grain − 2 army − 3 people = 2 spare, so 1 new person. Round 13: about 17 Grain − 4 = 13, which feeds 65 people. Capacity is about 39 base plus 15 housing, so 54. Housing binds from about round 9. Prosperity ends near 5 points, a fair share of a 20-point target.

## 3. Define "spare Grain" as this round's surplus

"If Grain is left over" reads as stock. A hoard of 20 Grain would then drive growth at the cap for many rounds. People overshoot income, eat the hoard and crash into famine. Write: **spare Grain is this Upkeep's income minus what armies and people eat.** Expand's Grain bonus and the Workers' like should read the same number. Delete Farmland's "Also" text; it restates a general rule.

## 4. Base Works floods labour

Base Works adds 1 per land territory on top of the table. The Capital is 2 Works in the table plus 3 base, which is two numbers for one thing. A start of 6 territories makes about 14 Works. Three plays want 9 to 12. Labour never binds, nothing becomes a project, and a +4 Steam Mill solves a problem you don't have. Late game, 15 territories make 25 or more before factories. Energy caps you at 3 or 4 plays, so most of it is wasted every round.

Labour must be scarce for Works developments to be a decision, as coal and iron are in Brass. Fold base Works into the table: **land 0, towns +1, Capital 3 in total.** A start then makes about 7, slightly under demand. Late game makes about 10 base plus 8 from developments, roughly matching demand.

Also fix a contradiction. Projects only exist when a build costs more than your labour, yet spare labour "flows into" them. A rich nation never opens one, so its spare is wasted. Write: **any build may be started as a project.**

## 5. Slots: three brakes on tall play

Tall play is now limited by slots, by Develop's rising cost per card, and by staffing. Three brakes on one thing is one too many. Keep slots, because they are spatial, visible and needed for the "keep what you capture" rule. Keep staffing, because it is the pace of growth. Flatten Develop's cost: **3 Works and 2 Materiel each** after the first, which costs 3 Works. Slots already stop the fourth and fifth buildings in a region.

## 6. Placement: random is fine, with one guarantee

Region-by-region food would be a per-round allocation puzzle for eight players. Keep one national pool.

But pure weighted random breaks the staffing promise: you build a mill and nobody comes. Give one guarantee. **The first new person each round goes to the priority region, to its oldest unstaffed building. The rest are drawn at random.** Drop "biggest gap" from the weights; keep road, rail and "just finished". Dispatch migration cards remain the other lever, which keeps the deck as the state.

Shortage currently hits "furthest over half full" first. That punishes the territories you worked to fill. Reverse it: **off-road first, then the newest, least-staffed buildings go dark first.** One Disorder Issue per shortage, on the territory that lost most.

## 7. Recruitment and sieges

Recruitment works. 1 unit per 3 people per Muster rarely binds alongside costs, which is correct. Armies already compete with people through Grain: 2 units eat as much as 8 to 10 people. That is the real military-economy clash, and it is clean.

Sieges now matter. But the local store adds a second ledger per territory. Cut it. **A besieged territory feeds its own people from its own Grain; the rest of its output is lost.** Its projects pause. Its people leave the national food demand. Cap its shortage at 1 person per round plus the siege's 1.

## 8. Interactions

- **Trade routes.** 1 Gold plus 1 per 3 people means only Capitals reach 4.
- **Estates.** Define "Hunger" for the Workers as any shortage. Define "territories making Works" for the Industrialists as printed output, staffed or not.
- **Security at 6 people.** Keep it. It is now the only population threshold.

## Minimum UI

- Each territory: a segmented bar (base, then one notch per building, lit or dark), and a growth pip if a person is likely next round.
- Each Yield: its live output, such as "Steam Mill: dark, needs 1".
- The food line: income − armies − people = spare, then "+1 person, likely to Valley".
- The Muster card: "up to 3 units here".
- A besieged territory: a cut-off icon and its own food balance.
- The labour meter: available, committed to projects, wasted.

## Rule changes

1. Replace proportional effectiveness with staffing. A Yield works once its housing is full. Riders add no housing.
2. Base capacity: Wilds 1, land 2, towns 4, Capital 8.
3. Farmland 3 Grain; Capital adds 1 Grain.
4. People eat 1 Grain per 5, rounded up.
5. Spare Grain is this Upkeep's income minus eating, not stock.
6. Base Works folded into the table: land 0, towns +1, Capital 3 total.
7. Any build may be started as a project; 2 open at most.
8. Develop costs 3 Works for the first, then 3 Works and 2 Materiel each.
9. Placement: the first new person each round goes to the priority region. Drop the "biggest gap" weight.
10. Shortage: off-road first, then the newest buildings go dark. One Disorder Issue per shortage.
11. Sieges: own Grain feeds own people; other output is lost, not stored; projects pause.
12. Delete Farmland's "Also" text.
