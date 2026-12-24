# Population, labour and Fuel: the Eurogame designer

**Verdict:** the core trade is right. Works leaves the resource bar and Fuel joins it, so the stockpiled goods stay at five. Population is a good engine. But the proposal adds about nine thresholds and four new upkeeps. Half of them must go, and population should replace older rules rather than sit on top of them.

## 1. The goods count is fine; the threshold count is not

After the change a player tracks five stock goods, Works capacity and population, plus Energy, Renown and the Veil. That is one more system, not two. Good.

The thresholds are the real cost. A territory would care about half room, 6 pop twice, 8 pop, room, 1 per 3 and 1 per 2. Eight players planning in secret will not read seven breakpoints. Keep two per territory: **room** and **City**.

## 2. Works as capacity: right idea, one fix needed

Labour as throughput is how Anachrony and Through the Ages make workers matter. It also cleans the offer screen, since labour cannot be traded.

The risk is two throughput caps. Energy limits plays; Works limits how big those plays are. Rough maths for a typical nation:

| Round | Territories | Pop | Works capacity | Works wanted by 3 to 4 plays |
| --- | --- | --- | --- | --- |
| 1 | 6 | 9 | 4 + 2 (capital) = 6 | 9 to 12 |
| 7 | 11 | 18 | 9 + 3 = 12 | 12 to 15 |
| 13 | 15 | 28 | 14 + 5 = 19 | 14 to 18 |

Early, Works binds and Levy becomes the filler play. Late, Energy binds and labour goes to waste. That arc is a good shape. But late waste feels bad every round for every player. The projects rule already contains the fix. **Leftover Works flow into your open projects, oldest first.** Nothing is stockpiled, so this respects "leftover gets wasted" whenever you have no project. It also turns waste into a visible decision: start a project now so next round's spare labour has a home.

Make projects one sentence, not a subsystem: "Any build may be paid over several rounds: goods when you start, Works as you go." Cap it at **two open projects per nation**, so Energy stays the bottleneck. Starting a project costs the Energy; feeding it costs none.

Knock-on fixes:

- Estate rewards of "4 Works" become "+4 Works next round".
- A Defensive Alliance sends 3 Materiel, not 3 Works.
- The Market's "development for 6 Gold" lets Gold buy past the labour cap. Keep it; merchant nations need it.
- Delete "leftover Works become Gold" from Upkeep and the resources table.

## 3. Population: let it absorb old rules

The self-balancing loop is elegant. Population rises until it eats the surplus. But define "spare Grain" carefully, or it eats three other rules.

If growth eats all spare Grain, the stockpile never grows. Expand's Grain bonus, the Workers' like and Grain deals all die. The fix: **growth takes spare Grain only while a territory has room.** A nation with full room banks Grain and trades or Expands with it. Room becomes the throttle that matters.

Check the Grain arithmetic first. At 1 Grain per 3 pop, a starting nation with 9 pop, 4 Grain and 4 units runs at −1 and starts in Famine. Use **1 Grain per 4 pop**. Equilibrium is then pop = 4 × (Grain − army upkeep). That sets a starting nation at about 8 to 12 pop.

What population should replace:

- **Famine Issue: cut it.** Starving now means losing pop. A territory that loses pop to hunger takes a Disorder Issue. One fewer Issue type, same bite.
- **Garrison "+1 per development": replace it** with 1 Militia per 3 pop, plus the Fort, Garrison Town and capital Line. Crowded land defends itself, which is Kahedriya's whole fantasy.
- **City as a purchase: cut it.** A City is the most populous territory in a region with 8 or more pop. Keep one per region, or Development scoring inflates and Grain-rich nations win the Build plan by default.
- **Trade-route income: replace the formula.** Destination pays 1 Gold, +1 per 3 pop there. That deletes "+1 per development, +2 for a City, +1 for 10 territories".
- **The 8 Works City row**, and its 2 Luxuries, leave the build table.

What to cut from the proposal itself:

- **+1 output at half room.** Pop already gives Works. Double-dipping makes Farmland too good.
- **Second slot at 6.** Fold it into City.
- **Luxuries at 6.** Fold it into City: each City needs 1 Luxuries at Upkeep or takes a Disorder Issue. This also gives Luxuries a steady sink, which it lacks today.
- **Migration.** It moves numbers without a decision. Cut it.
- **Pillage −2.** Fold it into razing, which costs 1 pop.

## 4. Fuel: earns its place only as an Upkeep cost

A good earns its place only if its sink creates a choice no other good can. Fuel passes as a running cost, like coal in Brass: the engine stops when the burn stops.

Per-move rail Fuel fails. It is checked mid-resolution, in a simultaneous game with refunds for failed orders. Move every Fuel cost to Upkeep. **Each 2 rail burns 1 Fuel; unfuelled rail counts as road next round.** Steam units and industrial developments also burn at Upkeep. Anything unfuelled is idle next round. No new Issue is needed.

Sources: Forest gives 1 Materiel and 1 Fuel. Mines are printed at map generation as **ore** (2 Materiel) or **coal** (2 Fuel). This avoids a new territory type. The capital's 1 Fuel covers the early game, when almost nothing burns.

Fuel also helps trade. With no world market, deals need asymmetric goods: coal-rich Aurebor selling Fuel to rail-hungry Qolla.

The Veil link is the right theme and the wrong maths. At 1 Veil per Fuel, eight industrial nations would drain the reserve in about four rounds. Park it at 1 Veil per 10 Fuel burned worldwide.

## 5. Military and other systems

- **Manpower** at 1 unit per 2 pop also limits frontage width. Mercenaries ignore it; that is their point, and Haus Rang de Fre's.
- **War pop loss:** a battle or siege round in a territory costs it 1 pop. Conquerors now want sieges short.
- **Snowball.** Land, Grain, pop and Works compound. Room is a linear brake, not a leader brake. Populous land is the juiciest conquest target, and taking it costs pop. That is organic catch-up.
- **Nations.** Kahedriya: room +1 on Farmland. Dyspek: 1 unit per pop for manpower. Gyomori: spires add +3 Works and burn 2 Fuel, and neighbouring territories drop to room 1. Aurebor: starts with a coal Mine.

## Recommendation: the rules to write

> **Population.** Each territory shows its population (pop). Room: Wilds 2, Farmland 4, other types 6, Capital 10. Tenements and Granary add 2.
>
> **Works.** Each round your Works are 1 per 2 pop in your nation, plus what territories and developments add. Builds spend them in Home. Leftover Works go to your open projects, oldest first; otherwise they are lost.
>
> **Projects.** Any build may be paid over several rounds: goods when you start, Works as you go. At most two open projects. Progress pauses while occupied and is lost if razed.
>
> **Upkeep, in order.** Income. Armies eat 1 Grain per 2 units. Pop eats 1 Grain per 4. Fuel burns. Then each 2 spare Grain adds 1 pop to a territory with room. If Grain runs short, lose 1 pop per 2 short; each territory that shrinks takes a Disorder Issue.
>
> **City.** The most populous territory in a region with 8+ pop. +1 slot, +1 Walls, scores 1 point. Needs 1 Luxuries at Upkeep or takes a Disorder Issue.
>
> **War.** Armies may total 1 unit per 2 pop; units beyond that eat double. Garrison is 1 Militia per 3 pop. A battle, siege round or razing in a territory costs it 1 pop.
>
> **Fuel.** Forests give 1 Materiel and 1 Fuel; coal Mines 2 Fuel; capitals 1. At Upkeep, each 2 rail, each steam unit and each industrial development burns 1. Unfuelled, it is idle next round.

**Cut:** Works to Gold, the Famine Issue, City as a build, the old garrison and route formulas, half-room output, the 6-pop slot and Luxuries rule, migration, per-move rail Fuel, and the Fuel-Veil link for now.

**Ledger:** a Works meter (capacity, used, flowing to projects); a pop number and growth arrow on each territory; a nation line for pop, manpower and Fuel burn. Every new cost appears at Upkeep, so the ledger can forecast all of it.
