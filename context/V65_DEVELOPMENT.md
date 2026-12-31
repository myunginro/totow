# Twilight of the Old World V6.5 development

V6.5 runs on the V4 Godot campaign. Create a normal local or online game to try the current rules. The industrial orders use the existing hand and map, and the Goods panel shows paid projects and the last workshop results.

## Sources and baseline

| Line | Verified GitHub head | Role |
| --- | --- | --- |
| `v4-map-ui-online` | `219a1735680cbc62b7e850fc4935f9fe50852a69` | Base of `v65-development` |
| `v6-economy-lab` | `3383add445409b5ac5a77e8d67999719539b515e` | Design alpha and prototype research |
| `v6-godot` | `15e3299b92c56c7716d7b752e7c209290efa42a3` | Native supply, route and occupation reference |

Design context comes from the V4 rulebook and build notes, V5 draft, project handover, V6 philosophy and research roadmap, network7 and network8 alpha notes and catalogue, native implementation status and the expanded world bible. The world bible describes overlapping historical claims, independent kingdoms, regional industry and knowledge of the Veil that varies by place and witness. These give footholds for future survey and estate content.

- [V6.5 design alpha](https://github.com/myunginro/totow/blob/3383add445409b5ac5a77e8d67999719539b515e/context/V65_DESIGN_ALPHA.md)
- [V6 economy implementation status](https://github.com/myunginro/totow/blob/15e3299b92c56c7716d7b752e7c209290efa42a3/godot/docs/V6_IMPLEMENTATION_STATUS.md)
- [V4 rulebook](docs/rulebook_v4.md) and [V5 draft](docs/design_v5.md)

## Current rules

Each starting deck has twelve cards. Existing cards, movement, diplomacy, scoring and the Veil operate under V4 rules. Four industrial starter cards use goods and Works. The other cards still use Energy where printed. Works flow into the same project queue and budget as other construction.

| Card | Cost and result |
| --- | --- |
| Farm Machinery, two starter copies | 2 Works and 1 Materiel. Install machinery where Grain is produced. Fully staffed output is 2 additional Grain. The existing card upgrade costs 2 Materiel per play and builds a larger farm yielding up to 3 Grain. |
| Deep Boring | 2 Works and 1 Materiel. Build a shaft on Fuel land for up to 2 additional Fuel. |
| Machine Works Program | 2 Materiel and 1 Gold up front. The project consumes 6 spare Works before the card retires. A staffed plant converts 1 Fuel and 1 Materiel into 2 Works per batch, up to two batches per Upkeep. |
| Housing Association | 2 Works and 1 Materiel. Add room for 3 residents. Crowding can make this an offer in the existing Dispatch. |

Installations need secure territory and a free building place. Newly installed assets enter service at the following Upkeep. A recurring order waits until cleanup to rejoin the discard pile. Program materials are paid at acceptance, then spare Works fund the project oldest first. Occupied, restless and besieged sites pause their programs. Loss or wrecking of the site returns the program to discard. Completed programs leave a physical asset on the map. Workshops run after regular food and supply upkeep. They use staffed whole batches for now, and returned Works enter the next plan's existing labour budget. Workshop production is absent from Levy. Goods shows actual batches and any shortfall from the last Upkeep. These pilot values have no balance or pacing validation.

Offline and hosted saves use `user://v65-saves`. V6.5 uses version 2 for command logs, simulation saves and online compatibility. V4 files remain in their original directories.

## Migration register

| System | Current integration | Open work |
| --- | --- | --- |
| Campaign, multiplayer and UI | V4 Match, Orders, snapshots, seat views, ink map, drawing and assets provide the live game. Paid cards and projects use their normal paths. | Verify host reconnect and save recovery for funded programs. Add more readable next-round previews. |
| Geography | V4 regions, holdings, territories and mini-hexes provide placement, control, roads and movement. | Compare opening structures on matched geometry. Add survey rewards and alternative incorporation. |
| Production | V6's limiting-input recipe principle applies to new plants. Staffing, morale, siege and occupation come from the existing campaign. Goods still use V4 pooled stocks and passive land yields. | Import the reviewed V6 regional graph and residual-capacity accounting into the same economy. Establish local deposits, extraction and stores, then replace pooled costs in order, food, upkeep and trade callers. |
| Industry and deck | V4 draw, discard, targeting, upgrading and Dispatch support the four original industrial starter copies, plus housing. | Move the remaining economy and recruitment orders onto real capacity. Add workload specialization, manufactured goods, paid refits, thinning and meaningful character, institution and discovery content. |
| Commerce and political institutions | V4 route pathing, bilateral offers, estate voices and population remain live. | Integrate firm and spot deliveries with finite freight, route permissions, real payments, migration and estate- or policy-driven opportunities. |
| Conflict | V4 simultaneous march substeps, frontage, armies, fleets, occupation and cession remain live. | Reuse footprints and playback for a real tactical trace. Make control of productive sites affect supply and standing. |
| Victory | The existing V4 race provides the playable ending during migration. | Implement 80 live plus 20 legacy points from material outcomes, and the short crisis, after commerce and industry can supply meaningful measures. |

## Verification and playtesting

Godot 4.8 ran the V4 baseline before changes. The suite reported five failures and script errors in tests for retired Trade Pact, Renown and City mechanics and the clone checklist. The revised V4 fixtures exercise current peace, treaty breach, reputation, population scoring, battle, cloning and replay. The suite finishes with zero failures. The V6 branch's economy fixture separately matches all 16 native opening, firm-order and denial checkpoints within its original tolerance.

The V6.5 industry fixture covers the 12-card setup, target validation, major program progress, card retirement and circulation, accounting, occupation, Dispatch and private online views. It replays a serialized industrial command through the shared rules. A headless campaign-scene smoke also selected an actual map target and placed a paid order. No human pacing or enjoyment result has been collected.

```sh
godot --headless --path godot --editor --quit
godot --headless --path godot -s res://tests/test_core.gd
godot --headless --path godot -s res://tests/test_v65_industry.gd
```
