# Cross-review: Economy designer

I read military.md, growth_map.md, scoring_society.md, arcane_intrigue.md and nations.md against my economy.md.

## 1. Conflicts and recommended resolutions

| # | Conflict | Resolution |
|---|---|---|
| 1 | **Number of goods.** I proposed 3 goods (Steel+Fuel → Materiel). Four other designers build on Steel and Fuel being separate. Military: Artillery/Engineers use Steel, Landship uses Fuel. Nations: Rocket Batteries use Fuel instead of Steel; Balloon Corps need Fuel; Arms Exporter pays per Steel. Scoring: petitions such as "deliver 2 Fuel" and the Protection law. | **Keep 4 goods (Grain, Steel, Fuel, Luxuries) and still delete CATEGORY.** Tier 3 needs access to Grain, Luxuries and one of Steel/Fuel. The 4-good split carries real identity; the category layer is what made it formula soup. |
| 2 | **Region-card menu explosion.** Mine: Work, Harvest/Specialty, Trade. Military: muster with tag affinity, commission. Growth: Expand, Sail, Sway (3 targets), Buy-out. Arcane: court, infiltrate, operation, counter-intel, plus three expedition reaches. That is ~15 modes on one card. | **The card UI shows 6 faces, each opening a sub-menu:** Work · Harvest/Specialty · Trade · Muster (land/sea) · Reach (expand, voyage, survey/expedition) · Influence (sway a city-state/region/nation, court a circle) · Covert (infiltrate, operation, counter-intel). Court merges into Sway: a circle is just another Sway target. |
| 3 | **Muster discounts.** My SIG rewrite turned free-unit specialties into muster discounts. Military's tag affinity (−1 Industry on a matching tag) already does that job. | **I drop my unit-specialty rows.** Arsenal, Fortress, Garrison and similar regions get "Martial tag: any unit, −1 Industry". This removes double discounts. |
| 4 | **Trade VP.** My "Trade network" counted partners. Scoring's Commerce Ledger keeps route milestones 3/5/7, imports (cap 2) and concessions (cap 3), scored *live*. | **Adopt the Commerce Ledger, filled with my items, scored live:** +1 when a route to a *neutral* has been held 3 rounds (max 3); +2 when a route to a *rival nation* has been held 3 rounds; +1 per concession matured 4 rounds (max 2); cap 8. Points can't be lost, so embargoes deny future points, not past ones. Imports VP is cut entirely. |
| 5 | **Wonders.** Scoring says 3 VP in the Works Ledger and keeps a 60% refund. I proposed a goods cost and a 40% refund paid in goods. Arcane re-points the Mirror of the Fey Court; Philosopher's Foundry hooks Transmute. | 3 VP; cost in Works + its material good; **50% refund, paid in goods.** Arcane owns the Mirror and Foundry effects. |
| 6 | **Pilfer vs Steal vs Sabotage vs Pillage.** Mine: Pilfer goods. Arcane: Steal (Gold or relic) and Sabotage (no production). Military: Pillage (steal production). Nations: Vantaro sabotage. | **Drop my Pilfer.** Arcane's Steal becomes "2 Gold *or* 2 goods from the warehouse" (stockpiles are a target). Define one shared ledger status, **Idle**: the region produces nothing next ledger. It is used by Sabotage, Blight, Pillage, Unrest, Rift and unpaid colonies. I implement it in `income()`. |
| 7 | **Route slots from 7 sources:** Ports (mine), Merchants Minister (+1), Admiralty Minister (+1 sea), Mercantile Patron (+1), Far-Coast Charter (+1 sea), the Charter card, and Zanjar (Port = full slot). | **Slots = 2 + 1 per Port (max +2) + at most 2 bonus slots** from Minister, Patron or Charter, combined; hard cap 6 (Zanjar 7). The Charter *card* is cut. |
| 8 | **Embargo vs nation powers.** Pashar's "may refuse a route" is now a general rule. Morwen's Blockade overlaps the military's Blockade mission. | Pashar's Caravanserai becomes: rival routes ending in Pashar pay it +2 instead of +1. Morwen: its warships count as a Blockade mission without being at war with the route owner's *partner* (it skims half). Embargo is not an act of war and does not break a Non-Aggression Pact (growth). |
| 9 | **Market hooks in nation powers and Laws.** Novgara (goods never spoil), Bonded Warehouses/Granary (per-good storage), Free Trade/Protection. | With a shared warehouse: Novgara gets **+4 capacity, and overflow sells at full price**. Laws give flat shared capacity (Granary +3, Bonded +2 and +1 export). Protection gives Steel/Fuel +1 *price*. These fit the visible price track cleanly. |
| 10 | **Name collisions.** "Charter" is used three times (scoring's plan bonus, growth's Far Coasts, my card). "Patronage" is used twice (wonder funding, city-state patron). "Favour" is used twice (estates, circles). | **Rename:** scoring's Charter → *Mandate*; my wonder funding → *Commission*; circle favour → *Devotion*. |
| 11 | **More goods from overseas.** Growth deletes overseas leg loss: +90 goods per game. | This is fine. My dump-to-market rule and Gold→goods buying absorb it, and growth's cluster upkeep (1 Gold) plus my admin replace the old tax. |
| 12 | **Gold pressure.** Military moves upkeep heavily into Gold (Guards 8/14) and adds mercenaries at 2× Industry in Gold. I remove flat sig Gold. | Keep the market at real prices (2–6 Gold per good) so Gold income stays near today's level. Flag `probe_gold` as the first batch metric. |

## 2. Changes to my own proposal

1. **Revert to 4 goods**; keep CATEGORY deleted. Price bases: Grain 2, Steel 3, Fuel 3, Luxuries 4.
2. **Drop Pilfer**; adopt the shared Idle status.
3. **Drop the free-unit → discount SIG rows**; use military tag affinity.
4. **Drop my per-region Development VP.** Use scoring's milestones (4/7/11/15/20), now scored live in the Works Ledger. My other build fixes stay: the national Works pool, goods build costs, and admin with a City −1.
5. **Trade VP becomes Commerce Ledger items**, scored once a route has been held 3 rounds (see conflict #4).
6. **Wonder refund 50%, paid in goods**; "Patronage" renamed *Commission*.
7. **Cut my "Grain above 6 rots" rule.** It is one rule too many now that the dump rule exists.
8. **Route slot formula** as in conflict #7; the Charter card is cut.
9. **Embargo stays**, but only the initiator and the target lose routes, and it can't be re-declared on the same nation for 6 rounds.

## 3. Complexity: what I'd cut across all proposals

The combined design adds roughly 15 new visible counters: strain, Veil, Heat, agents, weariness, Infamy, Influence, Hold/Pull, relations, estate Favour, circle Devotion, Discovery, 4 Ledgers, prices, war score. A new player can't hold that. Cut or merge:

- **Military:**
  - Merge **Infamy into relations**: an attack without a casus belli costs −2 relations with everyone, and growth's city-state casus belli already supplies coalitions.
  - Cut the **Probe** approach (Scout units already reveal posture), giving a 2×3 table.
  - Cut the **Commerce raid** mission: Blockade and pirates cover it.
  - Cut war goals to 2: **Conquest** and **Plunder**. Humiliation becomes a peace term.
- **Growth:**
  - Cut **Buy-out** and **Vassals** (Sway-annex is enough).
  - Cut **terrain Hold** in loyalty (army + capital only; growth's own fallback).
  - Keep **one pact type**: the Defensive Alliance only.
  - **The Partition** should be triggered by players (garrison below half), not scripted.
- **Scoring:**
  - Cut **Loyal Estates VP** and **Law exclusivity rows**.
  - Mandate steps **+2 at 4 and 8** (max 4), not 3/6/9.
  - **4 awards, not 5**: drop the separate Society family and fold Long Peace and Contented Realm into the Build family.
- **Arcane:**
  - Cut the **Fey Court** as a standing market; bargains appear only as Far-deck encounters.
  - Cut **Delve** as a reach.
  - Covert ops 7 → 4: **Steal, Sabotage, Incite, Dossier**. Seed the Veil, Suborn and Assassinate become rites or Great-success riders.
- **Mine:** cut the Specialty converter table to the ~8 non-goods regions; every goods region just **Harvests**. Keep Embargo, because it is the only offset for trade.
- **Nations:** fine as written. Re-point any power that depends on a cut system (Albis's mercenaries are fine; Tarkhan's looting = military Pillage).

## 4. VP budget

Use **scoring's table as the cap: ≈27.5 VP per nation, ≈110 per 4-seat table.** Every addition must fit inside a Ledger or replace something.

| Proposed addition | Keep / drop |
|---|---|
| Economy: Trade network rework (+9) | **Keep, but as the Commerce Ledger** (cap 8; replaces Imports, Trade network, Concessions; net ≈ 0) |
| Economy: Development per T3/City (+5) | **Drop** (use scoring's milestones) |
| Economy and scoring: Wonders 3 VP (+2.5) | **Keep** (Works Ledger cap) |
| Growth: Dominion milestones lowered (+5) | **Drop.** Keep 12/15/18/22/26; explorers get the Discovery Ledger |
| Growth: Far-Coast Charters +1 VP each (+3–4) | **Keep, as Discovery Ledger items** (no separate track) |
| Growth: Patronage VP, 1 per city-state (+2) | **Drop.** Keep the Kingmaker award instead (scoring keeps it; growth cut it, so it can't stay both ways) |
| Arcane: Arcana track (+5) | **Merge into the Discovery Ledger** as follows: relic held 1 VP (not 2); landmark held 1 VP; Door 3 VP; Rift closed = Renown only |
| Arcane: Intelligence first-of-type (cap 4) vs scoring's Dossiers | Use arcane's rule with cap 3 for everyone; scoring's subvert overlay on top |
| Military: "Realm defended" +2 | **Drop**; Liberation +1 in the Conquest Ledger covers it |
| Scoring: Loyal Estates | **Drop** (−1.1 per nation) |
| Scoring: Mandate steps 3/6/9 (max 6) | **Reduce to 4/8** (max 4) |
| Negatives (Debt Due −2, Fey Debt −1) | Keep; they are self-inflicted |

Net: with these drops the table lands at ≈ 108–112, inside the current total. Petitions (≈4 per nation) then don't need a further cut.
