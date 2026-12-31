# Twilight of the Old World V6.5 development

V6.5 runs on the V4 Godot campaign. Select **V6.5 · Development** under **Game version** on the title screen, then start a local or online game. **V4 · Classic** runs the V4 starter decks, Dispatch and trade rules. Continue, Load, and the online lobby read the selected version’s saves. Hosts and guests select the same version. The industrial orders use the existing hand and map, and the Goods panel shows paid projects and the last workshop results.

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

Each starting deck has twelve cards. Existing cards, movement, diplomacy, scoring and the Veil operate under V4 rules. Four industrial starter copies and Survey Expedition use goods and Works. The other cards still use Energy where printed. Works flow into the same project queue and budget as other construction.

| Card | Cost and result |
| --- | --- |
| Farm Machinery, two starter copies | 2 Works and 1 Materiel. Install machinery where Grain is produced. Fully staffed output is 2 additional Grain. The existing card upgrade costs 2 Materiel per play and builds a larger farm yielding up to 3 Grain. |
| Deep Boring | 2 Works and 1 Materiel. Build a shaft on Fuel land for up to 2 additional Fuel. |
| Machine Works Program | 2 Materiel and 1 Gold up front. The project consumes 6 spare Works before the card retires. A staffed plant converts 1 Fuel and 1 Materiel into 2 Works per batch, up to two batches per Upkeep. |
| Survey Expedition | 1 Works and 1 Grain. Survey eligible home or frontier territory. Its lead reaches Dispatch after resolution. |
| Old Surveyors’ Almanac | When a ruin leads to a Veil-using nation, the Almanac can spend 1 Works and 1 shared Veil to find a hidden Wonder. The card retires after use. |
| Housing Association | 2 Works and 1 Materiel. Add room for 3 residents. Crowding can make this an offer in the existing Dispatch. |

Installations need secure territory and a free building place. Newly installed assets enter service at the following Upkeep. A recurring order waits until cleanup to rejoin the discard pile. Program materials are paid at acceptance, then spare Works fund the project oldest first. Occupied, restless and besieged sites pause their programs. Loss or wrecking of the site returns the program to discard. Completed programs leave a physical asset on the map. Workshops run after regular food and supply upkeep. They use staffed whole batches for now, and returned Works enter the next plan's existing labour budget. Workshop production is absent from Levy. Goods shows actual batches and any shortfall from the last Upkeep. These pilot values have no balance or pacing validation.

Offline and hosted saves use `user://v65-saves`. V6.5 uses version 4 for command logs, simulation saves and online compatibility. V4 files remain in their original directories. Earlier command-log versions belong to earlier feature-branch revisions.

## Migration register

| System | Current integration | Open work |
| --- | --- | --- |
| Campaign, multiplayer and UI | V4 Match, Orders, snapshots, seat views, ink map, drawing and assets provide the live game. Paid cards and projects use their normal paths. | The loopback host sealed a round with four paid orders and restored the hosted checkpoint. Verify reconnect during planning and an interrupted save. Add more readable next-round previews. |
| Geography | V4 regions, holdings, territories and mini-hexes support three political openings. Survey rewards use geography, ruins and the current Veil. | Develop alternate means of incorporation and test whether populated borders yield negotiated concessions or stall the opening. |
| Production | V6's limiting-input recipe principle applies to new plants. Staffing, morale, siege and occupation come from the existing campaign. Goods still use V4 pooled stocks and passive land yields. | Import the reviewed V6 regional graph and residual-capacity accounting into the same economy. Establish local deposits, extraction and stores, then replace pooled costs in order, food, upkeep and trade callers. |
| Industry and deck | V4 draw, discard, targeting, upgrading and Dispatch support the four original industrial starter copies, plus housing. | Move the remaining economy and recruitment orders onto real capacity. Add workload specialization, manufactured goods, paid refits, thinning and meaningful character, institution and discovery content. |
| Commerce and political institutions | Bilateral spot routes use the V6 residual-capacity rule on V4 paths, with consent, shared freight, delivered goods and real payments. Independent charters and scheduled diplomatic payments still use V4 accounting. | Connect independent treasuries and firm deliveries to the physical network. Add imports directed by charter owners, freight expansions, provenance, political trade priorities and migration. |
| Conflict | V4 simultaneous march substeps, frontage, armies, fleets, occupation and cession remain live. | Reuse footprints and playback for a real tactical trace. Make control of productive sites affect supply and standing. |
| Victory | The existing V4 race provides the playable ending during migration. | Implement 80 live plus 20 legacy points from material outcomes, and the short crisis, after commerce and industry can supply meaningful measures. |

## Verification and playtesting

Godot 4.8 ran the V4 baseline before changes. The suite reported five failures and script errors in tests for retired Trade Pact, Renown and City mechanics and the clone checklist. The revised V4 fixtures exercise current peace, treaty breach, reputation, population scoring, battle, cloning and replay. The suite finishes with zero failures. The V6 branch's economy fixture separately matches all 16 native opening, firm-order and denial checkpoints within its original tolerance.

The V6.5 industry fixture covers the 12-card setup, target validation, major program progress, card retirement and circulation, accounting, occupation, Dispatch and private online views. It replays a serialized industrial command through the shared rules. A headless campaign-scene smoke also selected an actual map target and placed a paid order. A four-human fixture played through the round-eight result without changing game state directly, used both factory programs and surveys, and reproduced its final state from 102 JSON-round-tripped commands. The freight fixture covers bilateral consent, a shared unpaved bottleneck, Gold and goods conservation, zero payment on failure and wartime route cuts. Human pacing and enjoyment remain open. [Trial setup and rules](docs/v65_trial.md)

```sh
godot --headless --path godot --editor --quit
godot --headless --path godot -s res://tests/test_core.gd
godot --headless --path godot -s res://tests/test_v65_industry.gd
godot --headless --path godot -s res://tests/test_v65_survey.gd
godot --headless --path godot -s res://tests/test_v65_world.gd
godot --headless --path godot -s res://tests/test_v65_freight.gd
godot --headless --path godot -s res://tests/test_v65_campaign.gd
```


## Matched opening comparison

The opening fixture compares three exported four-seat maps at seeds 5000–5002. The three political starts share the same territory geometry, land yields, home holdings, extraction sites and free cities. Counts below pool the openings across seeds. Neighbour and target counts cover the twelve starting seats.

| Measure | Frontier | Mixed | Established |
| --- | ---: | ---: | ---: |
| Unclaimed territories | 697 of 1,031 | 588 of 1,031 | 82 of 1,031 |
| Adjacent free settlement targets per seat | 5–13 | 3–13 | 0–2 |
| Seats with zero adjacent free targets | 0 | 0 | 11 |
| Distinct independent neighbours per seat | 0–2 | 0–3 | 1–4 |
| Direct player borders | 0 | 0 | 0 |

Frontier adds quick expansion and survey targets. The risk is repeating cheap claims without much bargaining to force a different investment. Mixed gives each seat an expansion fallback and offers some seats a nearby independent government. Established makes land scarce immediately and gives every seat at least one independent neighbour, but current diplomatic access and high annexation costs limit what those encounters can offer. Its succession pressure should be tested with actual concessions and integration before it becomes a default opening.

All three retain the same opening differences in farmland and fuel. Survey can lead into commercial or industrial cards based on the site. Route permissions, freight and shortages now decide which bilateral charters can export profitably. Direct early conflict among players calls for closer cores or shared strategic objectives, since extending neutral jurisdiction alone left direct player borders at zero. These counts measure opening structure. They do not establish how much time negotiations or claims take at a human table. Mixed is the current trial default because it preserves an immediate legal expansion option for every measured seat while retaining independent authorities.


## Bilateral freight rules

A Market or Harbour still opens a paid Caravan or Merchantman. National destinations grant access through Open Border. Third-party land requires transit consent. Ownership, occupation, hostility, embargoes and route danger can interrupt deliveries. Once the route is running, it sells surplus Grain, Fuel and Materiel from the chartering nation into unmet demand at the destination. The buyer pays 1 Gold per Grain and 2 per Fuel or Materiel, plus 1 per unit to each actual third-party transit nation. The seller keeps enough for baseline domestic needs. The buyer keeps its ordinary Gold upkeep in reserve. A sale moves stock and cash together, with zero payment for undelivered goods. Goods shows the last delivery.

A route can carry up to four units per Upkeep, further bounded by each leg. Unpaved land carries one, road two, working rail four, sea and harbour three. Shared legs and ports draw from the same residual capacity across all bilateral routes, including in opposite directions. Existing routes are processed in creation order. National stocks remain pooled. Independent destinations are still paid charters; they have no simulated buyer treasury. Scheduled diplomatic payments still take precedence without drawing freight capacity. These are remaining migration seams.
